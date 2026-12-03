-- Capítulo 2 — MVCC, snapshots e níveis de isolamento
-- Este laboratório precisa de DUAS sessões psql (A e B), conectadas ao mesmo banco.
--   Terminal 1:  docker compose exec postgres psql -U postgres -d lab   (sessão A)
--   Terminal 2:  docker compose exec postgres psql -U postgres -d lab   (sessão B)
-- Os blocos marcados "-- [A]" e "-- [B]" devem ser colados na sessão indicada.

-- ============================================================
-- Parte 1 — Visibilidade: o que cada transação enxerga
-- ============================================================

-- [A] preparação
DROP TABLE IF EXISTS cap02_saldo;
CREATE TABLE cap02_saldo (conta int PRIMARY KEY, valor numeric);
INSERT INTO cap02_saldo VALUES (1, 100);

-- Antes de qualquer UPDATE, veja a versão inicial da tupla:
SELECT ctid, xmin, xmax, * FROM cap02_saldo;
-- Esperado: xmax = 0 (ninguém apagou a versão ainda)

-- [A] atualização dentro de uma transação aberta (não commitada)
BEGIN;
UPDATE cap02_saldo SET valor = 150 WHERE conta = 1;
SELECT ctid, xmin, xmax, * FROM cap02_saldo;
-- Na sessão A você vê o valor novo (150). A versão antiga ainda existe no disco.

-- [B] enquanto A não commitou:
SELECT * FROM cap02_saldo;
-- Esperado: valor = 100. B enxerga um snapshot anterior ao commit de A.

-- [A] confirma:
COMMIT;

-- [B] agora B enxerga o valor novo (em READ COMMITTED, o padrão, cada comando pega snapshot novo):
SELECT * FROM cap02_saldo;
-- Esperado: valor = 150

-- Veja as versões no disco. A tupla antiga ainda está lá, com xmax preenchido:
SELECT lp, t_xmin, t_xmax, t_ctid
FROM heap_page_items(get_raw_page('cap02_saldo', 0));
-- Esperado: duas linhas. A antiga (valor 100) com t_xmax diferente de 0.
-- Essas versões mortas só saem depois do VACUUM (capítulo 9).

-- ============================================================
-- Parte 2 — Níveis de isolamento: REPEATABLE READ
-- ============================================================

-- [A]
BEGIN ISOLATION LEVEL REPEATABLE READ;
SELECT valor FROM cap02_saldo WHERE conta = 1;   -- lê 150 e fixa o snapshot

-- [B] altera e confirma sem esperar A
UPDATE cap02_saldo SET valor = 999 WHERE conta = 1;
COMMIT;

-- [A] continua no mesmo snapshot:
SELECT valor FROM cap02_saldo WHERE conta = 1;
-- Esperado: 150 (não vê o 999 de B)
COMMIT;

-- ============================================================
-- Parte 3 — Write skew: a anomalia que REPEATABLE READ não impede
-- ============================================================
-- Regra de negócio: pelo menos 1 médico de plantão. Hoje há 2.
-- Cada médico tenta sair de plantão ao mesmo tempo.

-- [A] preparação
DROP TABLE IF EXISTS cap02_plantao;
CREATE TABLE cap02_plantao (medico text PRIMARY KEY, em_plantao boolean NOT NULL);
INSERT INTO cap02_plantao VALUES ('ana', true), ('bruno', true);

-- ---- Caso 1: REPEATABLE READ (permite a anomalia) ----
-- [A]
BEGIN ISOLATION LEVEL REPEATABLE READ;
SELECT count(*) FROM cap02_plantao WHERE em_plantao;   -- 2: pode sair

-- [B]
BEGIN ISOLATION LEVEL REPEATABLE READ;
SELECT count(*) FROM cap02_plantao WHERE em_plantao;   -- 2: pode sair

-- [A]
UPDATE cap02_plantao SET em_plantao = false WHERE medico = 'ana';
COMMIT;

-- [B]
UPDATE cap02_plantao SET em_plantao = false WHERE medico = 'bruno';
COMMIT;   -- commit funciona: ninguém quebrou a regra de forma que o Postgres veja como conflito

SELECT count(*) FROM cap02_plantao WHERE em_plantao;
-- Esperado: 0. A regra "pelo menos 1" foi violada.

-- Reset para o caso 2
UPDATE cap02_plantao SET em_plantao = true;

-- ---- Caso 2: SERIALIZABLE (o Postgres detecta e aborta uma transação) ----
-- [A]
BEGIN ISOLATION LEVEL SERIALIZABLE;
SELECT count(*) FROM cap02_plantao WHERE em_plantao;

-- [B]
BEGIN ISOLATION LEVEL SERIALIZABLE;
SELECT count(*) FROM cap02_plantao WHERE em_plantao;

-- [A]
UPDATE cap02_plantao SET em_plantao = false WHERE medico = 'ana';
COMMIT;

-- [B]
UPDATE cap02_plantao SET em_plantao = false WHERE medico = 'bruno';
COMMIT;
-- Esperado: ERROR  40001 — could not serialize access due to read/write dependencies...
-- A aplicação deve repetir a transação inteira (retry).

SELECT count(*) FROM cap02_plantao WHERE em_plantao;
-- Esperado: 1. A regra foi preservada.

-- ============================================================
-- Resultado esperado (resumo)
--  * Parte 1: B só vê o commit de A depois que A confirma (READ COMMITTED).
--  * Parte 2: REPEATABLE READ mantém o snapshot da transação.
--  * Parte 3: REPEATABLE READ deixa o write skew passar; SERIALIZABLE aborta
--    uma das transações com erro 40001, que deve ser repetido pela aplicação.
-- ============================================================
