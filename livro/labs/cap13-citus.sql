-- Capítulo 13 — Sharding com Citus
-- Rodar no coordenador. Pré-requisito: docker compose -f livro/labs/citus/docker-compose.yml up -d
-- (cada nó já executou CREATE EXTENSION citus pelo init).

-- 1) Registrar os workers no coordenador
SELECT citus_add_node('worker1', 5432);
SELECT citus_add_node('worker2', 5432);
SELECT nodename, nodeport, noderole FROM pg_dist_node ORDER BY nodename;

-- 2) Tabela distribuída por tenant_id (coluna de distribuição)
DROP TABLE IF EXISTS pedidos;
CREATE TABLE pedidos (
  tenant_id uuid NOT NULL,
  id        bigint GENERATED ALWAYS AS IDENTITY,
  valor     numeric(10,2),
  PRIMARY KEY (tenant_id, id)            -- a chave de distribuição deve estar na PK
);
SELECT create_distributed_table('pedidos', 'tenant_id');

-- 3) Dados de vários tenants
INSERT INTO pedidos (tenant_id, valor)
SELECT ('00000000-0000-0000-0000-' || lpad(to_hex(g % 50), 12, '0'))::uuid, round((random()*100)::numeric, 2)
FROM generate_series(1, 20000) g;

-- 4) Consulta com a chave de distribuição: vai a UM nó
EXPLAIN (COSTS OFF)
SELECT count(*) FROM pedidos WHERE tenant_id = '00000000-0000-0000-0000-000000000007';
-- Esperado: "Task Count: 1" (um único shard/nó).

-- 5) Consulta sem a chave: fan-out para todos os shards
EXPLAIN (COSTS OFF)
SELECT count(*) FROM pedidos;
-- Esperado: "Task Count" maior que 1 (todos os shards).

-- 6) Distribuição de dados entre workers
SELECT nodename, count(*) AS shards
FROM citus_shards GROUP BY nodename ORDER BY nodename;

-- 7) Tabela de referência: pequena e lida por todos os nós (ex.: catálogo)
DROP TABLE IF EXISTS planos;
CREATE TABLE planos (id int PRIMARY KEY, nome text);
INSERT INTO planos VALUES (1, 'basico'), (2, 'pro');
SELECT create_reference_table('planos');
