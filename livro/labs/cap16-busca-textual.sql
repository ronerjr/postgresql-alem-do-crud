-- Capítulo 16 — Busca textual: Full-Text Search e trigramas
-- Uma sessão. Requer o contêiner de livro/labs (pg_trgm já criada em init).
--   docker compose exec postgres psql -U postgres -d lab

\timing on

DROP TABLE IF EXISTS cap16_artigos;
CREATE TABLE cap16_artigos (
  id        bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  titulo    text NOT NULL,
  conteudo  text
);

INSERT INTO cap16_artigos (titulo, conteudo)
SELECT
  CASE g % 4
    WHEN 0 THEN 'Otimização de consultas no PostgreSQL ' || g
    WHEN 1 THEN 'Índices B-tree e GIN para busca ' || g
    WHEN 2 THEN 'Replicação e failover em bancos relacionais ' || g
    ELSE        'Cache, Redis e alternativas simples ' || g
  END,
  'Texto do artigo ' || g || '. Discute desempenho, planos de execução e trade-offs de arquitetura.'
FROM generate_series(1, 200000) g;

-- ============================================================
-- Parte 1 — Sem índice: to_tsvector no WHERE (lento)
-- ============================================================
EXPLAIN (ANALYZE, COSTS OFF)
SELECT count(*) FROM cap16_artigos
WHERE to_tsvector('portuguese', titulo || ' ' || conteudo) @@ websearch_to_tsquery('portuguese', 'índices gin');
-- Esperado: Seq Scan; o to_tsvector roda para cada linha.

-- ============================================================
-- Parte 2 — Coluna tsvector gerada + índice GIN
-- ============================================================
ALTER TABLE cap16_artigos ADD COLUMN busca tsvector
  GENERATED ALWAYS AS (
    setweight(to_tsvector('portuguese', coalesce(titulo, '')), 'A') ||
    setweight(to_tsvector('portuguese', coalesce(conteudo, '')), 'B')
  ) STORED;
CREATE INDEX cap16_busca_gin ON cap16_artigos USING gin (busca);
ANALYZE cap16_artigos;

EXPLAIN (ANALYZE, COSTS OFF)
SELECT count(*) FROM cap16_artigos
WHERE busca @@ websearch_to_tsquery('portuguese', 'índices gin');
-- Esperado: Bitmap Index Scan em cap16_busca_gin.

-- ============================================================
-- Parte 3 — Ranking e destaque
-- ============================================================
SELECT id,
       ts_rank(busca, websearch_to_tsquery('portuguese', 'replicação failover')) AS relevancia,
       left(titulo, 50) AS titulo
FROM cap16_artigos
WHERE busca @@ websearch_to_tsquery('portuguese', 'replicação failover')
ORDER BY relevancia DESC
LIMIT 5;

SELECT ts_headline('portuguese', conteudo,
                   websearch_to_tsquery('portuguese', 'planos execução'),
                   'MaxFragments=1, MinWords=5, MaxWords=12')
FROM cap16_artigos WHERE id = 1;

-- websearch_to_tsquery aceita texto livre do usuário: aspas, OR (-), NOT (-).
SELECT count(*) FROM cap16_artigos
WHERE busca @@ websearch_to_tsquery('portuguese', '"cache redis" -simples');

-- ============================================================
-- Parte 4 — Trigramas: similaridade e substring com LIKE
-- ============================================================
CREATE INDEX cap16_titulo_trgm ON cap16_artigos USING gin (titulo gin_trgm_ops);
ANALYZE cap16_artigos;

-- Substring no meio: FTS não atende bem esse caso, trigram sim.
EXPLAIN (ANALYZE, COSTS OFF)
SELECT count(*) FROM cap16_artigos WHERE titulo ILIKE '%redis%';
-- Esperado: Bitmap Index Scan em cap16_titulo_trgm.

-- Erro de digitação: similaridade.
SELECT titulo, round(similarity(titulo, 'replicacao failovr')::numeric, 2) AS sim
FROM cap16_artigos
ORDER BY sim DESC
LIMIT 3;

-- ============================================================
-- Parte 5 — Armadilha: idioma e stop words
-- ============================================================
SELECT to_tsvector('portuguese', 'o banco de dados');   -- 'o', 'de' somem
SELECT to_tsvector('simple', 'o banco de dados');       -- nada some: útil para nomes próprios

-- Resultado esperado (resumo):
--  * Parte 1: Seq Scan com to_tsvector por linha.
--  * Parte 2: GIN sobre coluna gerada.
--  * Parte 3: ranking e destaque.   Parte 4: trigram atende LIKE com %.
--  * Parte 5: stop words variam conforme a configuração.
