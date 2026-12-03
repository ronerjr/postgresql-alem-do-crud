-- Capítulo 5 — Planejador e executor
-- Uma sessão. Usa a tabela cap04_pedidos do capítulo 4 se existir; senão cria uma menor.
--   docker compose exec postgres psql -U postgres -d lab

\timing on

DROP TABLE IF EXISTS cap05_vendas;
CREATE TABLE cap05_vendas (
  id        bigserial PRIMARY KEY,
  regiao    text NOT NULL,
  cidade    text NOT NULL,
  produto   int  NOT NULL,
  valor     numeric(10,2) NOT NULL
);

-- Distribuição desigual de propósito: 'sudeste' tem 90% das linhas.
INSERT INTO cap05_vendas (regiao, cidade, produto, valor)
SELECT
  CASE WHEN g % 10 = 0 THEN 'norte' ELSE 'sudeste' END,
  CASE WHEN g % 10 = 0 THEN 'manaus' ELSE 'sao-paulo' END,
  (g % 50) + 1,
  round((random()*100)::numeric, 2)
FROM generate_series(1, 300000) g;

CREATE INDEX cap05_regiao_idx ON cap05_vendas (regiao);
ANALYZE cap05_vendas;

-- ============================================================
-- Parte 1 — Estatísticas: o que o planejador sabe
-- ============================================================
SELECT attname, n_distinct, most_common_vals, most_common_freqs
FROM pg_stats
WHERE tablename = 'cap05_vendas' AND attname IN ('regiao', 'produto');
-- Esperado: regiao tem most_common_vals = {sudeste, norte} com freqs ~0.9 e ~0.1.
--           produto tem n_distinct ~50.

-- ============================================================
-- Parte 2 — Valor comum vs. valor raro: o plano muda
-- ============================================================
EXPLAIN (ANALYZE, BUFFERS)
SELECT count(*) FROM cap05_vendas WHERE regiao = 'sudeste';
-- Esperado: Seq Scan. 90% da tabela; índice não compensa.

EXPLAIN (ANALYZE, BUFFERS)
SELECT count(*) FROM cap05_vendas WHERE regiao = 'norte';
-- Esperado: Bitmap Index Scan em cap05_regiao_idx. 10% da tabela.
-- Mesmo índice, plano diferente, porque o planejador conhece a frequência.

-- ============================================================
-- Parte 3 — Estimativa errada: estimated vs. actual rows
-- ============================================================
-- Colunas correlacionadas: cidade determina regiao, mas o planejador
-- assume independência e multiplica as seletividades.
EXPLAIN (ANALYZE)
SELECT count(*) FROM cap05_vendas
WHERE regiao = 'norte' AND cidade = 'manaus';
-- Compare "rows=" estimado com "actual rows=". Se a diferença for grande,
-- o planejador está errado sobre o tamanho do resultado.

-- Correção: estatística estendida sobre as colunas correlacionadas.
CREATE STATISTICS cap05_regiao_cidade (dependencies)
  ON regiao, cidade FROM cap05_vendas;
ANALYZE cap05_vendas;

EXPLAIN (ANALYZE)
SELECT count(*) FROM cap05_vendas
WHERE regiao = 'norte' AND cidade = 'manaus';
-- Esperado: estimativa mais próxima do real.

-- ============================================================
-- Parte 4 — Algoritmos de join
-- ============================================================
DROP TABLE IF EXISTS cap05_produtos;
CREATE TABLE cap05_produtos (id int PRIMARY KEY, nome text);
INSERT INTO cap05_produtos SELECT g, 'produto ' || g FROM generate_series(1, 50) g;
ANALYZE cap05_produtos;

-- Tabela pequena vs. grande: hash join geralmente.
EXPLAIN (ANALYZE, BUFFERS)
SELECT p.nome, count(*)
FROM cap05_vendas v JOIN cap05_produtos p ON p.id = v.produto
GROUP BY p.nome;
-- Esperado: Hash Join.

-- Poucas linhas com índice na tabela interna: nested loop.
CREATE INDEX cap05_produto_idx ON cap05_vendas (produto);
ANALYZE cap05_vendas;
EXPLAIN (ANALYZE, BUFFERS)
SELECT v.* FROM cap05_produtos p
JOIN cap05_vendas v ON v.produto = p.id
WHERE p.id = 7;
-- Esperado: Nested Loop com Index Scan, se houver índice em cap05_vendas(produto).
-- (Sem índice, o planejador escolhe Hash Join mesmo para uma linha.)

-- ============================================================
-- Parte 5 — Parâmetros de custo
-- ============================================================
SHOW random_page_cost;      -- padrão 4.0; em SSD, 1.1 a 1.5 costuma refletir melhor
SHOW effective_cache_size;

-- Mude só para a sessão, para comparar:
SET random_page_cost = 1.1;
EXPLAIN SELECT * FROM cap05_vendas WHERE produto = 7;
RESET random_page_cost;
-- Compare o plano com o padrão. Parâmetros de custo mudam a escolha, não o resultado.

-- ============================================================
-- Parte 6 — Executor: paralelismo
-- ============================================================
SET max_parallel_workers_per_gather = 2;
EXPLAIN (ANALYZE, BUFFERS)
SELECT regiao, sum(valor) FROM cap05_vendas GROUP BY regiao;
-- Esperado: Gather com Workers Planned: 2, e Parallel Seq Scan embaixo.
RESET max_parallel_workers_per_gather;

-- ============================================================
-- Resultado esperado (resumo)
--  * Parte 1: estatísticas mostram o valor dominante.
--  * Parte 2: o mesmo índice é usado para 'norte' e ignorado para 'sudeste'.
--  * Parte 3: estimativa errada antes de CREATE STATISTICS, mais próxima depois.
--  * Parte 4: hash join para a tabela inteira; nested loop para um produto.
--  * Parte 5: random_page_cost muda o plano.   Parte 6: Gather com workers.
-- ============================================================
