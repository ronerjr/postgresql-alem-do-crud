-- Capítulo 12 — Consistência de leitura com réplicas (read-your-writes)
-- Requer o ambiente de replicação: docker compose -f livro/labs/replicacao/docker-compose.yml up -d
-- Primário: docker exec -i alem-do-crud-primary psql -U postgres -d lab
-- Réplica:  docker exec -i alem-do-crud-standby psql -U postgres -d lab

-- ============================================================
-- Parte 1 — No PRIMÁRIO: escrever e capturar a posição (LSN) do commit
-- ============================================================
DROP TABLE IF EXISTS cap12_pedidos;
CREATE TABLE cap12_pedidos (id bigserial PRIMARY KEY, cliente text, status text);

BEGIN;
INSERT INTO cap12_pedidos (cliente, status) VALUES ('ana', 'novo') RETURNING id \gset
COMMIT;
-- Após o COMMIT, a posição atual do WAL é um LSN que contém esse commit.
SELECT pg_current_wal_lsn() AS lsn_apos_commit \gset
SELECT :'lsn_apos_commit' AS lsn_guardado_pela_aplicacao, :id AS pedido_criado;

-- A aplicação guarda :lsn_apos_commit na sessão (cookie, token, header) e
-- envia junto com a próxima leitura.

-- ============================================================
-- Parte 2 — Na RÉPLICA: esperar até o LSN chegar antes de ler
-- ============================================================
-- Rode na réplica, substituindo o valor pelo LSN da Parte 1:
--
--   SELECT pg_last_wal_replay_lsn() >= '0/XXXXXXX'::pg_lsn AS pronta;
--
-- Se 'pronta' for true, a leitura na réplica vê o pedido.
-- Se for false, a aplicação espera (poll curto) ou lê do primário.
--
-- Sem função de espera nativa no PG18 neste laboratório: faça polling curto
-- (ex.: a cada 50 ms, até 2 s) e, se não alcançar, leia do primário.
-- (Versões mais novas podem oferecer função de espera; confira a documentação
--  da versão que você usa.)

-- ============================================================
-- Parte 3 — Sem a espera: a réplica pode estar atrás
-- ============================================================
-- Na réplica, logo após a escrita na Parte 1, a consulta pode NÃO ver o pedido
-- se o replay ainda não chegou. Para reproduzir o atraso, faça várias escritas
-- no primário e leia imediatamente na réplica:
--   (primário) INSERT INTO cap12_pedidos (cliente, status)
--              SELECT 'lote', 'novo' FROM generate_series(1, 300000);
--   (réplica)  SELECT count(*) FROM cap12_pedidos;   -- pode estar abaixo de 300000+1

-- ============================================================
-- Parte 4 — Medir o atraso de replay
-- ============================================================
-- Na réplica:
--   SELECT now() - pg_last_xact_replay_timestamp() AS atraso_aproximado;
--   SELECT pg_last_wal_receive_lsn(), pg_last_wal_replay_lsn();
-- Diferença grande entre receive e replay = a réplica recebe mas ainda não aplica.

-- ============================================================
-- Parte 5 — Alternativa: escrita síncrona para leitura imediata
-- ============================================================
-- No primário, para escritas que exigem visibilidade imediata na réplica:
--   SET synchronous_commit = remote_apply;   -- exige synchronous_standby_names
-- Custo: latência do commit inclui o replay na réplica (capítulo 8).

-- Resultado esperado (resumo):
--  * Parte 1: LSN capturado após o commit.
--  * Parte 2: a réplica só lê o pedido depois de replay >= LSN.
--  * Parte 3: sem a espera, a réplica pode estar atrás.
