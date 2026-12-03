-- Capítulo 3 — Locks, deadlocks e concorrência
-- Partes 1 e 2 exigem DUAS sessões (A e B). A parte 3 usa uma sessão.
--   docker compose exec postgres psql -U postgres -d lab

-- ============================================================
-- Parte 1 — Locks de linha: UPDATE bloqueia UPDATE
-- ============================================================

-- [A] preparação
DROP TABLE IF EXISTS cap03_estoque;
CREATE TABLE cap03_estoque (produto int PRIMARY KEY, quantidade int NOT NULL CHECK (quantidade >= 0));
INSERT INTO cap03_estoque VALUES (1, 10), (2, 10);

-- [A] trava a linha do produto 1
BEGIN;
UPDATE cap03_estoque SET quantidade = quantidade - 1 WHERE produto = 1;
-- não commitar ainda

-- [B] tenta atualizar a mesma linha: fica esperando
UPDATE cap03_estoque SET quantidade = quantidade - 1 WHERE produto = 1;
-- B fica bloqueada aqui

-- [C] (uma terceira sessão, ou outra aba) inspeciona o bloqueio:
SELECT pid, locktype, mode, granted, pg_blocking_pids(pid) AS bloqueado_por
FROM pg_locks
WHERE NOT granted;
-- Esperado: uma linha com granted = false e bloqueado_por contendo o pid de A.

-- [A] libera
COMMIT;
-- B é liberada e termina o UPDATE.

-- ============================================================
-- Parte 2 — Deadlock: duas transações travam uma à outra
-- ============================================================

-- [A]
BEGIN;
UPDATE cap03_estoque SET quantidade = quantidade - 1 WHERE produto = 1;   -- A trava 1

-- [B]
BEGIN;
UPDATE cap03_estoque SET quantidade = quantidade - 1 WHERE produto = 2;   -- B trava 2

-- [A] tenta o 2 (bloqueado por B)
UPDATE cap03_estoque SET quantidade = quantidade - 1 WHERE produto = 2;   -- espera

-- [B] tenta o 1 (bloqueado por A): ciclo
UPDATE cap03_estoque SET quantidade = quantidade - 1 WHERE produto = 1;
-- Após deadlock_timeout (1s no docker-compose), o Postgres aborta uma delas:
-- ERROR:  deadlock detected

-- Limpeza: a transação abortada precisa de ROLLBACK
ROLLBACK;
-- A continua e pode fazer COMMIT.

-- Regra prática: sempre travar linhas na mesma ordem (ex.: produto crescente).

-- ============================================================
-- Parte 3 — Fila com SKIP LOCKED: vários workers sem se bloquear
-- ============================================================

DROP TABLE IF EXISTS cap03_fila;
CREATE TABLE cap03_fila (id bigserial PRIMARY KEY, tarefa text, status text NOT NULL DEFAULT 'pendente');
INSERT INTO cap03_fila (tarefa)
SELECT 'enviar e-mail ' || g FROM generate_series(1, 5) g;

-- Cada worker pega UMA tarefa, sem esperar pelas que outro worker já pegou.
-- Rode este bloco em duas sessões ao mesmo tempo, sem commitar entre elas:
BEGIN;
SELECT id, tarefa
FROM cap03_fila
WHERE status = 'pendente'
ORDER BY id
LIMIT 1
FOR UPDATE SKIP LOCKED;
-- Na sessão 1 você recebe id 1. Na sessão 2 (sem commitar a 1) você recebe id 2.
-- Sem SKIP LOCKED, a sessão 2 esperaria a 1 terminar, e as filas ficariam em série.

-- Quando o trabalho termina, marque e confirme:
UPDATE cap03_fila SET status = 'feito' WHERE id = 1;   -- use o id retornado
COMMIT;

-- ============================================================
-- Parte 4 — Locks de tabela: o perigo das migrações
-- ============================================================

-- [A] simula uma migração que segura lock exclusivo
BEGIN;
ALTER TABLE cap03_estoque ADD COLUMN atualizado_em timestamptz;   -- ACCESS EXCLUSIVE na tabela
-- não commitar

-- [B] qualquer leitura fica esperando, mesmo um SELECT simples:
SELECT count(*) FROM cap03_estoque;
-- B bloqueada. Em produção, isso derruba o serviço inteiro até o COMMIT de A.

-- [C] veja o modo do lock:
SELECT locktype, relation::regclass, mode, granted
FROM pg_locks WHERE relation = 'cap03_estoque'::regclass;
-- Esperado: AccessExclusiveLock granted=true na sessão A; AccessShareLock granted=false em B.

-- [A]
ROLLBACK;

-- Boa prática: defina lock_timeout antes de qualquer DDL em produção.
SET lock_timeout = '3s';
-- ALTER TABLE ... (se não conseguir o lock em 3s, falha em vez de enfileirar tudo)

-- ============================================================
-- Parte 5 — Advisory locks: lock de aplicação no banco
-- ============================================================

-- Garante que só um processo execute uma tarefa por vez, sem tabela de controle.
SELECT pg_try_advisory_lock(42) AS conseguiu;   -- true na primeira vez
SELECT pg_try_advisory_lock(42) AS conseguiu;   -- na mesma sessão, true de novo (reentrante)
SELECT pg_advisory_unlock(42);
SELECT pg_advisory_unlock(42);

-- Resultado esperado (resumo):
--  * Parte 1: B espera o COMMIT de A.
--  * Parte 2: um dos dois recebe "deadlock detected".
--  * Parte 3: cada worker pega uma tarefa diferente, sem esperar.
--  * Parte 4: o SELECT em B espera a migração de A.
