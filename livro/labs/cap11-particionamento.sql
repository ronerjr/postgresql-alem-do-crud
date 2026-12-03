-- Capítulo 11 — Particionamento
-- Uma sessão. Requer o contêiner de livro/labs.
--   docker compose exec postgres psql -U postgres -d lab

\timing on

-- ============================================================
-- Parte 1 — Tabela particionada por intervalo de data
-- ============================================================
DROP TABLE IF EXISTS cap11_eventos CASCADE;
CREATE TABLE cap11_eventos (
  id         bigint GENERATED ALWAYS AS IDENTITY,
  criado_em  timestamptz NOT NULL,
  tipo       text NOT NULL,
  payload    jsonb,
  PRIMARY KEY (id, criado_em)            -- a chave de partição deve estar na PK
) PARTITION BY RANGE (criado_em);

CREATE TABLE cap11_eventos_2026_01 PARTITION OF cap11_eventos
  FOR VALUES FROM ('2026-01-01') TO ('2026-02-01');
CREATE TABLE cap11_eventos_2026_02 PARTITION OF cap11_eventos
  FOR VALUES FROM ('2026-02-01') TO ('2026-03-01');
CREATE TABLE cap11_eventos_2026_03 PARTITION OF cap11_eventos
  FOR VALUES FROM ('2026-03-01') TO ('2026-04-01');
CREATE TABLE cap11_eventos_default PARTITION OF cap11_eventos DEFAULT;

INSERT INTO cap11_eventos (criado_em, tipo, payload)
SELECT timestamptz '2026-01-01' + (g * interval '37 minutes'),
       CASE WHEN g % 3 = 0 THEN 'pedido' ELSE 'clique' END,
       jsonb_build_object('n', g)
FROM generate_series(1, 200000) g;

ANALYZE cap11_eventos;

-- ============================================================
-- Parte 2 — Partition pruning: consulta por data lê só uma partição
-- ============================================================
EXPLAIN (ANALYZE, COSTS OFF)
SELECT count(*) FROM cap11_eventos
WHERE criado_em >= '2026-02-01' AND criado_em < '2026-03-01';
-- Esperado: só cap11_eventos_2026_02 aparece no plano (os outros foram "pruned").

-- Sem filtro por data, todas as partições são lidas:
EXPLAIN (COSTS OFF)
SELECT count(*) FROM cap11_eventos WHERE tipo = 'pedido';
-- Esperado: Append com todas as partições. Particionamento não ajuda aqui.

-- ============================================================
-- Parte 3 — Retenção: drop de partição em vez de DELETE
-- ============================================================
-- DELETE de 1 milhão de linhas gera bloat e WAL (capítulos 6 e 9).
-- DETACH + DROP é instantâneo e não gera dead tuples.
SELECT count(*) AS antes FROM cap11_eventos_2026_01;

ALTER TABLE cap11_eventos DETACH PARTITION cap11_eventos_2026_01;
DROP TABLE cap11_eventos_2026_01;

SELECT count(*) AS depois FROM cap11_eventos;
-- Esperado: a contagem total caiu pela quantidade de linhas do mês removido.

-- Em produção, use DETACH PARTITION ... CONCURRENTLY (PG14+) para não bloquear leituras.

-- ============================================================
-- Parte 4 — Índice por partição e a chave de partição
-- ============================================================
CREATE INDEX cap11_tipo_idx ON cap11_eventos (tipo);   -- cria em todas as partições
SELECT indexrelid::regclass AS indice, indrelid::regclass AS tabela
FROM pg_index
WHERE indrelid::regclass::text LIKE 'cap11_eventos%'
ORDER BY 2, 1;

-- Tentativa inválida: PK sem a coluna de partição.
-- ALTER TABLE cap11_eventos ADD PRIMARY KEY (id);
-- ERROR: unique constraint on partitioned table must include all partitioning columns

-- ============================================================
-- Parte 5 — Partição default: o que cai fora de todas as faixas
-- ============================================================
INSERT INTO cap11_eventos (criado_em, tipo) VALUES ('2030-01-01', 'futuro');
SELECT tableoid::regclass AS partição, criado_em FROM cap11_eventos WHERE tipo = 'futuro';
-- Esperado: cap11_eventos_default. Se a default crescer, falta criar a partição do mês.

-- Resultado esperado (resumo):
--  * Parte 2: pruning lê só um mês quando há filtro por data.
--  * Parte 3: DROP de partição é instantâneo.
--  * Parte 5: linhas fora das faixas caem na default.
