-- Capítulo 6 — WAL, checkpoints e durabilidade
-- Uma sessão. Requer o contêiner de livro/labs (docker compose up -d).
--   docker compose exec postgres psql -U postgres -d lab

-- ============================================================
-- Parte 1 — O WAL cresce a cada escrita
-- ============================================================
SELECT pg_current_wal_lsn() AS lsn_inicio \gset

DROP TABLE IF EXISTS cap06_eventos;
CREATE TABLE cap06_eventos (id bigserial PRIMARY KEY, payload text);
INSERT INTO cap06_eventos (payload)
SELECT repeat('x', 200) FROM generate_series(1, 50000);

SELECT pg_size_pretty(pg_wal_lsn_diff(pg_current_wal_lsn(), :'lsn_inicio')) AS wal_gerado;
-- Esperado: alguns MB para 50 mil linhas de ~200 bytes.

SELECT pg_walfile_name(pg_current_wal_lsn()) AS segmento_atual;
SHOW wal_level;           -- 'replica' é o padrão; 'logical' é necessário para replicação lógica
SHOW wal_segment_size;    -- 16MB por padrão
SHOW full_page_writes;    -- on: primeira escrita em página após checkpoint grava a página inteira

-- ============================================================
-- Parte 2 — synchronous_commit: quando o COMMIT retorna
-- ============================================================
-- \gexec executa cada linha retornada como um comando separado. Cada INSERT
-- sai em sua própria transação (autocommit), então cada um faz um commit real.

-- 2a) Padrão: synchronous_commit = on (COMMIT espera o WAL ir ao disco)
SHOW synchronous_commit;
\timing on
SELECT 'INSERT INTO cap06_eventos (payload) VALUES (''sync on'');'
FROM generate_series(1, 500) \gexec
\timing off

-- 2b) Desligado para esta sessão: COMMIT retorna antes do fsync do WAL
SET synchronous_commit = off;
\timing on
SELECT 'INSERT INTO cap06_eventos (payload) VALUES (''sync off'');'
FROM generate_series(1, 500) \gexec
\timing off
SET synchronous_commit = on;

-- Esperado: 2b é mais rápido. Em crash, 2b pode perder os últimos commits
-- confirmados (dezenas de ms), mas não corrompe o banco.

-- ============================================================
-- Parte 3 — Checkpoints
-- ============================================================
SHOW checkpoint_timeout;   -- 5min por padrão
SHOW max_wal_size;         -- 1GB por padrão

-- Estatísticas de checkpoint (PG17+: view pg_stat_checkpointer):
SELECT num_timed, num_requested, write_time, sync_time, buffers_written
FROM pg_stat_checkpointer;

CHECKPOINT;
SELECT num_timed, num_requested FROM pg_stat_checkpointer;
-- Esperado: num_requested cresce em 1 (checkpoint pedido manualmente).

-- Muitos checkpoints "requested" (forçados por volume de WAL) indicam
-- max_wal_size pequeno para a carga. Checkpoints "timed" são o caso normal.

-- ============================================================
-- Parte 4 — Recuperação após crash
-- ============================================================
-- Não derrubamos o servidor aqui para não afetar outras sessões.
-- Em um crash, o Postgres reaplica o WAL desde o último checkpoint (REDO).
-- Nos logs de um servidor que sofreu crash você vê:
--   "database system was interrupted"
--   "redo starts at ..."
--   "redo done at ..."
-- Para ver o log deste contêiner:
--   docker compose logs postgres | grep -i redo

-- Resultado esperado (resumo):
--  * Parte 1: WAL gerado cresce com as escritas.
--  * Parte 2: 2b é mais rápido que 2a.
--  * Parte 3: CHECKPOINT incrementa num_requested.
