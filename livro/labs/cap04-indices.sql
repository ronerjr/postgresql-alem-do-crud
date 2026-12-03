-- Capítulo 4 — Índices por dentro
-- Uma sessão. Dados: 1 milhão de pedidos (leva alguns segundos).
--   docker compose exec postgres psql -U postgres -d lab

\timing on

-- ============================================================
-- Preparação
-- ============================================================
DROP TABLE IF EXISTS cap04_pedidos;
CREATE TABLE cap04_pedidos (
  id          bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  cliente_id  int         NOT NULL,
  status      text        NOT NULL,
  valor       numeric(10,2) NOT NULL,
  criado_em   timestamptz NOT NULL,
  observacao  text
);

-- criado_em cresce com o id (correlação alta) e cliente_id tem ~10 mil valores.
INSERT INTO cap04_pedidos (cliente_id, status, valor, criado_em, observacao)
SELECT
  (random() * 9999)::int + 1,
  (ARRAY['pendente','pago','enviado','cancelado'])[1 + (random()*3)::int],
  round((random() * 500)::numeric, 2),
  timestamptz '2026-01-01' + (g * interval '1 minute'),
  CASE WHEN g % 10 = 0 THEN 'urgente cliente ' || (g % 500) ELSE NULL END
FROM generate_series(1, 1000000) g;

ANALYZE cap04_pedidos;

-- ============================================================
-- Parte 1 — Sem índice: sequential scan
-- ============================================================
EXPLAIN (ANALYZE, BUFFERS)
SELECT * FROM cap04_pedidos WHERE cliente_id = 42;
-- Esperado: Seq Scan. Lê todas as páginas da tabela.

-- ============================================================
-- Parte 2 — B-tree: busca por igualdade e intervalo
-- ============================================================
CREATE INDEX cap04_cliente_idx ON cap04_pedidos (cliente_id);
ANALYZE cap04_pedidos;

EXPLAIN (ANALYZE, BUFFERS)
SELECT * FROM cap04_pedidos WHERE cliente_id = 42;
-- Esperado: Index Scan (ou Bitmap Index Scan). Poucas páginas lidas.

-- Index-only scan: quando todas as colunas pedidas estão no índice
-- e a visibility map diz que as páginas não têm tuplas mortas.
VACUUM (ANALYZE) cap04_pedidos;   -- atualiza a visibility map
EXPLAIN (ANALYZE, BUFFERS)
SELECT cliente_id FROM cap04_pedidos WHERE cliente_id BETWEEN 40 AND 50;
-- Esperado: Index Only Scan (o planejador pode escolher Bitmap Index Scan se
-- a faixa for grande; nesse caso, reduza o intervalo para ver o Index Only Scan).

-- ============================================================
-- Parte 3 — Índice composto: a ordem das colunas importa
-- ============================================================
CREATE INDEX cap04_cliente_criado_idx ON cap04_pedidos (cliente_id, criado_em DESC);

-- Ótimo: filtra pelo primeiro campo e ordena pelo segundo.
EXPLAIN (ANALYZE, BUFFERS)
SELECT id, criado_em FROM cap04_pedidos
WHERE cliente_id = 42
ORDER BY criado_em DESC
LIMIT 10;
-- Esperado: Index Scan usando cap04_cliente_criado_idx, sem Sort.

-- Pior: filtra só pelo segundo campo. O índice composto não ajuda aqui.
EXPLAIN (ANALYZE, BUFFERS)
SELECT id FROM cap04_pedidos WHERE criado_em > '2026-06-01';
-- Esperado: Seq Scan ou Bitmap Index Scan em outro índice, nunca o composto.

-- ============================================================
-- Parte 4 — Índice parcial: indexa só o que a consulta usa
-- ============================================================
CREATE INDEX cap04_pendentes_idx ON cap04_pedidos (cliente_id, criado_em)
WHERE status = 'pendente';

SELECT pg_size_pretty(pg_relation_size('cap04_cliente_criado_idx')) AS indice_completo,
       pg_size_pretty(pg_relation_size('cap04_pendentes_idx'))      AS indice_parcial;
-- Esperado: o parcial é cerca de 1/4 do tamanho.

EXPLAIN (ANALYZE, BUFFERS)
SELECT id FROM cap04_pedidos
WHERE status = 'pendente' AND cliente_id = 42
ORDER BY criado_em;
-- Esperado: usa cap04_pendentes_idx.

-- ============================================================
-- Parte 5 — BRIN: índice pequeno para dados correlacionados
-- ============================================================
CREATE INDEX cap04_criado_brin ON cap04_pedidos USING brin (criado_em);

SELECT pg_size_pretty(pg_relation_size('cap04_criado_brin')) AS brin,
       pg_size_pretty(pg_relation_size(
         (SELECT oid FROM pg_class WHERE relname = 'cap04_pedidos_pkey'))) AS btree_pk;
-- Esperado: BRIN de poucos kB; um B-tree equivalente seria centenas de vezes maior.

EXPLAIN (ANALYZE, BUFFERS)
SELECT count(*) FROM cap04_pedidos
WHERE criado_em BETWEEN '2026-03-01' AND '2026-03-02';
-- Esperado: Bitmap Heap Scan com Bitmap Index Scan em cap04_criado_brin.

-- ============================================================
-- Parte 6 — GIN com pg_trgm: LIKE com % no meio
-- ============================================================
CREATE INDEX cap04_obs_trgm ON cap04_pedidos USING gin (observacao gin_trgm_ops);

EXPLAIN (ANALYZE, BUFFERS)
SELECT id FROM cap04_pedidos WHERE observacao LIKE '%cliente 42%';
-- Esperado: Bitmap Index Scan em cap04_obs_trgm. Sem o trigram, seria Seq Scan.

-- ============================================================
-- Parte 7 — HOT updates: atualizar sem tocar nos índices
-- ============================================================
-- HOT exige espaço livre na MESMA página. A tabela da Parte 1 foi preenchida
-- com fillfactor 100, então não há espaço livre e nenhum update seria HOT.
-- Por isso usamos uma tabela nova com fillfactor = 70.
--
-- 'valor' NÃO é indexada: atualizá-la pode ser HOT.
-- 'cliente_id' é indexada: atualizá-la NÃO seria HOT.

DROP TABLE IF EXISTS cap04_hot;
CREATE TABLE cap04_hot (id int PRIMARY KEY, cliente_id int, valor numeric)
  WITH (fillfactor = 70);
CREATE INDEX cap04_hot_cliente_idx ON cap04_hot (cliente_id);
INSERT INTO cap04_hot SELECT g, g % 100, 10 FROM generate_series(1, 10000) g;
ANALYZE cap04_hot;

SELECT pg_stat_force_next_flush();
SELECT n_tup_upd, n_tup_hot_upd
FROM pg_stat_user_tables WHERE relname = 'cap04_hot';

-- Update em coluna NÃO indexada: deve ser HOT.
UPDATE cap04_hot SET valor = valor + 1 WHERE id <= 1000;

SELECT pg_stat_force_next_flush();
SELECT n_tup_upd, n_tup_hot_upd
FROM pg_stat_user_tables WHERE relname = 'cap04_hot';
-- Esperado: n_tup_hot_upd cresce, mas não chega a 1000. Com fillfactor 70, cada
-- página tem ~30% de espaço livre, e ele se esgota depois de algumas versões.
-- Resultado observado: ~450 de 1000. Com fillfactor menor, mais updates viram HOT.

-- Update em coluna INDEXADA: não é HOT para esse índice.
UPDATE cap04_hot SET cliente_id = cliente_id + 1 WHERE id <= 1000;

SELECT pg_stat_force_next_flush();
SELECT n_tup_upd, n_tup_hot_upd
FROM pg_stat_user_tables WHERE relname = 'cap04_hot';
-- Esperado: n_tup_hot_upd não cresce; o índice cap04_hot_cliente_idx foi reescrito.

-- ============================================================
-- Resultado esperado (resumo)
--  * Parte 1: Seq Scan.   Parte 2: Index Scan, depois Index Only Scan após VACUUM.
--  * Parte 3: índice composto evita Sort.   Parte 4: parcial é menor.
--  * Parte 5: BRIN é minúsculo para dado correlacionado.
--  * Parte 6: trigram atende LIKE com % no meio.   Parte 7: HOT cresce.
-- ============================================================
