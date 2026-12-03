-- Capítulo 15 — JSONB, arrays e ranges
-- Uma sessão. Requer o contêiner de livro/labs.
--   docker compose exec postgres psql -U postgres -d lab

\timing on

-- ============================================================
-- Parte 1 — JSONB: armazenamento binário e operadores
-- ============================================================
DROP TABLE IF EXISTS cap15_produtos;
CREATE TABLE cap15_produtos (
  id       bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  nome     text NOT NULL,
  preco    numeric(10,2) NOT NULL,        -- colunas fixas: filtros e relatórios
  atributos jsonb NOT NULL DEFAULT '{}'   -- atributos variáveis
);

INSERT INTO cap15_produtos (nome, preco, atributos)
SELECT 'produto ' || g,
       round((random()*500)::numeric, 2),
       CASE g % 3
         WHEN 0 THEN jsonb_build_object('cor', 'azul', 'tamanho', 'M', 'tags', jsonb_build_array('novo','promo'))
         WHEN 1 THEN jsonb_build_object('cor', 'preto', 'voltagem', 110)
         ELSE        jsonb_build_object('cor', 'branco', 'peso_kg', 1.5)
       END
FROM generate_series(1, 100000) g;

ANALYZE cap15_produtos;

-- Acesso por chave e por caminho:
SELECT atributos->>'cor' AS cor, atributos#>>'{tags,0}' AS primeira_tag
FROM cap15_produtos LIMIT 3;

-- Operador de contenção @> (usa índice GIN):
EXPLAIN (ANALYZE, COSTS OFF)
SELECT count(*) FROM cap15_produtos WHERE atributos @> '{"cor": "azul"}';
-- Esperado sem índice: Seq Scan.

CREATE INDEX cap15_atributos_gin ON cap15_produtos USING gin (atributos);
ANALYZE cap15_produtos;

EXPLAIN (ANALYZE, COSTS OFF)
SELECT count(*) FROM cap15_produtos WHERE atributos @> '{"cor": "azul"}';
-- Esperado: Bitmap Index Scan em cap15_atributos_gin.

-- Índice por chave específica (menor e mais rápido para uma chave fixa):
CREATE INDEX cap15_cor_idx ON cap15_produtos ((atributos->>'cor'));
EXPLAIN (COSTS OFF)
SELECT count(*) FROM cap15_produtos WHERE atributos->>'cor' = 'preto';
-- Esperado: usa cap15_cor_idx (igualdade em expressão).

-- ============================================================
-- Parte 2 — Quando JSONB vira armadilha: campo usado em filtro e agregação
-- ============================================================
-- Agregar por um campo JSON exige extrair e converter em toda linha:
EXPLAIN (ANALYZE, COSTS OFF)
SELECT avg((atributos->>'peso_kg')::numeric) FROM cap15_produtos;
-- Sem coluna própria, cada linha é lida e convertida. Se o campo é usado
-- sempre assim, promova-o a coluna (ver Parte 4).

-- ============================================================
-- Parte 3 — Arrays
-- ============================================================
DROP TABLE IF EXISTS cap15_artigos;
CREATE TABLE cap15_artigos (id int PRIMARY KEY, tags text[] NOT NULL DEFAULT '{}');
INSERT INTO cap15_artigos SELECT g, ARRAY['a'||(g%20), 'b'||(g%7)] FROM generate_series(1,100000) g;
CREATE INDEX cap15_tags_gin ON cap15_artigos USING gin (tags);
ANALYZE cap15_artigos;

-- Contém todos (&&: alguma; @>: todas):
SELECT count(*) FROM cap15_artigos WHERE tags @> ARRAY['a3','b2'];
SELECT count(*) FROM cap15_artigos WHERE tags && ARRAY['a3','b2'];
EXPLAIN (COSTS OFF)
SELECT count(*) FROM cap15_artigos WHERE tags @> ARRAY['a3'];
-- Esperado: Bitmap Index Scan em cap15_tags_gin.

-- ============================================================
-- Parte 4 — Promover campo JSON a coluna gerada (sem reescrever a aplicação)
-- ============================================================
ALTER TABLE cap15_produtos
  ADD COLUMN cor text GENERATED ALWAYS AS (atributos->>'cor') STORED;
CREATE INDEX cap15_cor_col_idx ON cap15_produtos (cor);
ANALYZE cap15_produtos;

EXPLAIN (COSTS OFF)
SELECT count(*) FROM cap15_produtos WHERE cor = 'branco';
-- Esperado: usa cap15_cor_col_idx, com estatísticas de coluna.

-- ============================================================
-- Parte 5 — Ranges e exclusion constraint: sem sobreposição de reservas
-- ============================================================
CREATE EXTENSION IF NOT EXISTS btree_gist;
DROP TABLE IF EXISTS cap15_reservas;
CREATE TABLE cap15_reservas (
  sala     int NOT NULL,
  periodo  tstzrange NOT NULL,
  EXCLUDE USING gist (sala WITH =, periodo WITH &&)
);

INSERT INTO cap15_reservas VALUES
  (1, tstzrange('2026-06-01 09:00', '2026-06-01 10:00')),
  (1, tstzrange('2026-06-01 10:00', '2026-06-01 11:00'));   -- encostam: ok ([) e ())

-- Esta sobrepõe a primeira e deve falhar:
INSERT INTO cap15_reservas VALUES
  (1, tstzrange('2026-06-01 09:30', '2026-06-01 10:30'));
-- ERROR: conflicting key value violates exclusion constraint

-- Consultar sobreposição:
SELECT sala, periodo FROM cap15_reservas
WHERE periodo && tstzrange('2026-06-01 09:45', '2026-06-01 09:50');

-- Resultado esperado (resumo):
--  * Parte 1: @> usa GIN após CREATE INDEX.
--  * Parte 4: coluna gerada com índice comum.
--  * Parte 5: sobreposição é recusada pelo banco, sem SELECT antes do INSERT.
