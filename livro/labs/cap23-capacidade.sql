-- Capítulo 23 — Custo e capacity planning
-- Consultas de inventário e tendência. Somente leitura.
--   docker compose exec postgres psql -U postgres -d lab -f /dev/stdin < cap23-capacidade.sql

-- 1) Tamanho por banco e por tabela (onde está o custo de storage)
SELECT datname, pg_size_pretty(pg_database_size(datname)) AS tamanho
FROM pg_database ORDER BY pg_database_size(datname) DESC;

SELECT n.nspname || '.' || c.relname AS tabela,
       pg_size_pretty(pg_total_relation_size(c.oid)) AS total_com_indices,
       pg_size_pretty(pg_relation_size(c.oid)) AS so_tabela,
       pg_size_pretty(pg_indexes_size(c.oid)) AS indices
FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE c.relkind IN ('r','m') AND n.nspname NOT IN ('pg_catalog','information_schema')
ORDER BY pg_total_relation_size(c.oid) DESC
LIMIT 10;

-- 2) Índices que nunca foram usados (custo de escrita sem benefício)
SELECT schemaname || '.' || relname AS tabela, indexrelname AS indice,
       idx_scan AS usos, pg_size_pretty(pg_relation_size(indexrelid)) AS tamanho
FROM pg_stat_user_indexes
WHERE idx_scan = 0
  AND indexrelname NOT LIKE '%_pkey'
ORDER BY pg_relation_size(indexrelid) DESC;
-- Atenção: as estatísticas são desde o último reset (pg_stat_reset). Avalie com
-- janela de tempo representativa (um ciclo mensal, por exemplo).

-- 3) Consultas mais caras (exige pg_stat_statements)
SELECT round(total_exec_time::numeric, 0) AS total_ms,
       calls,
       round(mean_exec_time::numeric, 2) AS media_ms,
       left(query, 80) AS consulta
FROM pg_stat_statements
ORDER BY total_exec_time DESC
LIMIT 10;

-- 4) Tendência de crescimento: registre o total diariamente e compare.
--    Exemplo de tabela de histórico (crie uma vez, agende a inserção):
CREATE TABLE IF NOT EXISTS cap23_historico_tamanho (
  medido_em timestamptz NOT NULL DEFAULT now(),
  banco text NOT NULL,
  bytes bigint NOT NULL
);
INSERT INTO cap23_historico_tamanho (banco, bytes)
SELECT datname, pg_database_size(datname) FROM pg_database;

-- Crescimento estimado (bytes por dia), depois de algumas medições:
SELECT banco,
       pg_size_pretty(
         (max(bytes) - min(bytes)) / GREATEST(1, extract(epoch from max(medido_em) - min(medido_em)) / 86400)::bigint
       ) AS crescimento_por_dia
FROM cap23_historico_tamanho
GROUP BY banco;

-- Resultado esperado (resumo):
--  * Storage: tabelas e índices que mais ocupam espaço.
--  * Índices sem uso: candidatos a remoção, após validar em janela de tempo.
--  * Consultas caras: onde o tempo de CPU e I/O se concentra.
--  * Tendência: crescimento diário para dimensionar disco com antecedência.
