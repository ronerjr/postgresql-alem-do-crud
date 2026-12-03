-- Capítulo 8 — Replicação física, lag e consistência de leitura
-- Requer o ambiente de replicação no ar:
--   docker compose -f livro/labs/replicacao/docker-compose.yml up -d
-- Primário:  docker compose -f livro/labs/replicacao/docker-compose.yml exec primary psql -U postgres -d lab
-- Réplica:   docker compose -f livro/labs/replicacao/docker-compose.yml exec standby psql -U postgres -d lab
-- (o psql da réplica precisa de -h localhost ou socket; ver nota abaixo)

-- ============================================================
-- Parte 1 — No PRIMÁRIO: quem está replicando e com que atraso
-- ============================================================
SELECT application_name, client_addr, state, sync_state,
       sent_lsn, write_lsn, flush_lsn, replay_lsn,
       pg_size_pretty(pg_wal_lsn_diff(sent_lsn, replay_lsn)) AS atraso_em_bytes
FROM pg_stat_replication;
-- Esperado: uma linha, state = streaming, sync_state = async.
-- application_name aparece como 'walreceiver' porque o compose não define
-- application_name em primary_conninfo. Para nomear a réplica, adicione-o lá.

-- ============================================================
-- Parte 2 — No PRIMÁRIO: criar dados e ver o efeito
-- ============================================================
DROP TABLE IF EXISTS cap08_pedidos;
CREATE TABLE cap08_pedidos (id bigserial PRIMARY KEY, status text, criado_em timestamptz DEFAULT now());
INSERT INTO cap08_pedidos (status) SELECT 'novo' FROM generate_series(1, 100000);

-- ============================================================
-- Parte 3 — Na RÉPLICA: confirmar que é standby e que recebeu os dados
-- ============================================================
-- Rode na réplica:
--   SELECT pg_is_in_recovery();          -- true
--   SELECT count(*) FROM cap08_pedidos;  -- 100000 (ou o valor atual do primário)
--   SELECT now() - pg_last_xact_replay_timestamp() AS atraso;
--
-- Tentar escrever na réplica falha:
--   INSERT INTO cap08_pedidos (status) VALUES ('x');
--   -- ERROR: cannot execute INSERT in a read-only transaction

-- ============================================================
-- Parte 4 — Replicação síncrona (conceito)
-- ============================================================
-- Para exigir confirmação da réplica antes do COMMIT, o primário precisa de:
--   synchronous_standby_names = 'FIRST 1 (standby)'
--   synchronous_commit = on   (ou remote_apply, para leitura imediata na réplica)
-- Este laboratório mantém replicação assíncrona (padrão). Veja sync_state
-- em pg_stat_replication após configurar.
SHOW synchronous_standby_names;

-- ============================================================
-- Parte 5 — Slots de replicação: o WAL não é apagado enquanto o consumidor não avança
-- ============================================================
SELECT slot_name, slot_type, active, restart_lsn,
       pg_size_pretty(pg_wal_lsn_diff(pg_current_wal_lsn(), restart_lsn)) AS wal_retido
FROM pg_replication_slots;
-- Em um primário sem slots, este SELECT retorna zero linhas.
-- Slot inativo retém WAL indefinidamente: monitore wal_retido.

-- Resultado esperado (resumo):
--  * Parte 1: streaming com atraso pequeno.
--  * Parte 3: réplica read-only, com os mesmos dados do primário.
