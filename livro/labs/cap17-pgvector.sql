-- Capítulo 17 — pgvector: busca por similaridade
-- Rodar no contêiner 'vetor' (imagem pgvector/pgvector:pg18).

CREATE EXTENSION IF NOT EXISTS vector;
DROP TABLE IF EXISTS docs;
CREATE TABLE docs (id bigserial PRIMARY KEY, conteudo text, embedding vector(3));
INSERT INTO docs (conteudo, embedding) VALUES
  ('gatos', '[1,0,0]'), ('cães', '[0.9,0.1,0]'), ('carros', '[0,0,1]');

-- Vizinhos exatos (sem índice): ordena por distância L2
SELECT conteudo, embedding <-> '[1,0,0]' AS distancia
FROM docs ORDER BY embedding <-> '[1,0,0]' LIMIT 2;
-- Esperado: gatos (0) e cães (~0.14).

-- Volume maior para o índice fazer diferença
DROP TABLE IF EXISTS docs_grande;
CREATE TABLE docs_grande (id bigint PRIMARY KEY, embedding vector(128));
INSERT INTO docs_grande
SELECT g, (SELECT array_agg(random())::vector FROM generate_series(1,128))
FROM generate_series(1, 50000) g;
ANALYZE docs_grande;

-- Consulta exata (sem índice)
EXPLAIN (ANALYZE, COSTS OFF)
SELECT id FROM docs_grande ORDER BY embedding <-> (SELECT embedding FROM docs_grande WHERE id = 1) LIMIT 5;

-- Índice aproximado HNSW
CREATE INDEX docs_grande_hnsw ON docs_grande USING hnsw (embedding vector_l2_ops);
ANALYZE docs_grande;

EXPLAIN (ANALYZE, COSTS OFF)
SELECT id FROM docs_grande ORDER BY embedding <-> (SELECT embedding FROM docs_grande WHERE id = 1) LIMIT 5;
-- Esperado: Index Scan using docs_grande_hnsw.
-- Atenção: o índice é aproximado. Compare o resultado com a busca exata
-- (desligando o índice com SET enable_indexscan = off) para medir o recall.
