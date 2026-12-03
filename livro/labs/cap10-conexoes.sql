-- Capítulo 10 — Conexões, pooling e timeouts
-- Uma sessão. Requer o contêiner de livro/labs.
--   docker compose exec postgres psql -U postgres -d lab

-- ============================================================
-- Parte 1 — Quantas conexões existem e no que estão gastando tempo
-- ============================================================
SHOW max_connections;
SHOW superuser_reserved_connections;   -- slots reservados para superusuário

SELECT state, count(*) AS conexoes
FROM pg_stat_activity
WHERE backend_type = 'client backend'
GROUP BY state
ORDER BY conexoes DESC;
-- 'idle' conta memória e slot sem trabalho. 'idle in transaction' é o pior caso:
-- segura locks e impede VACUUM.

-- ============================================================
-- Parte 2 — Custo de conexão: abrir e fechar tem preço
-- ============================================================
-- Medimos o tempo de abrir uma conexão nova a partir de dentro do próprio banco:
-- dblink simula clientes. Se não estiver instalado, pule esta parte e rode
-- o script de pgbench descrito no capítulo.
--
-- O ponto do capítulo: cada conexão é um processo do SO (capítulo 1).
-- 500 conexões ociosas custam memória e um slot de max_connections.

-- ============================================================
-- Parte 3 — Timeouts: impedir que conexões travadas segurem recursos
-- ============================================================
SHOW idle_in_transaction_session_timeout;  -- 0 = desligado (padrão)
SHOW statement_timeout;                    -- 0 = desligado (padrão)
SHOW lock_timeout;                         -- 0 = desligado (padrão)

-- Valores sugeridos por papel ou banco. Aplique no nível do papel da aplicação:
--   ALTER ROLE app SET idle_in_transaction_session_timeout = '30s';
--   ALTER ROLE app SET statement_timeout = '5s';
--   ALTER ROLE app SET lock_timeout = '3s';

-- statement_timeout protege contra consultas que rodam para sempre:
SET statement_timeout = '2s';
SELECT pg_sleep(5);
-- ERROR: canceling statement due to statement timeout
RESET statement_timeout;

-- ============================================================
-- Parte 3b — (por último, pois encerra a conexão)
-- ============================================================
-- Demonstração (ATENÇÃO: encerra esta conexão. Rode este bloco por último,
-- ou em um psql separado. O \! sleep executa no contêiner, enquanto a
-- transação fica ociosa.)
SET idle_in_transaction_session_timeout = '3s';
BEGIN;
SELECT 1;
\! sleep 5
SELECT 2;
-- ERROR/FATAL: terminating connection due to idle-in-transaction timeout
-- (a transação ociosa foi derrubada, liberando locks)

-- ============================================================
-- Parte 4 — Pooling: quem está aguardando uma conexão?
-- ============================================================
-- Em uma aplicação com pool de conexões, o pool mantém N conexões reais.
-- Se a aplicação pede mais do que o pool tem, as requisições ficam na fila
-- do pool, e não no Postgres. Monitore a fila na aplicação, não só aqui.
SELECT count(*) AS conexoes_totais,
       count(*) FILTER (WHERE state = 'active') AS ativas,
       count(*) FILTER (WHERE state = 'idle in transaction') AS ociosas_em_transacao
FROM pg_stat_activity
WHERE backend_type = 'client backend';

-- ============================================================
-- Parte 5 — PgBouncer em modo transaction (configuração de referência)
-- ============================================================
-- O PgBouncer não está no compose deste capítulo. A configuração típica é:
--
--   [databases]
--   lab = host=postgres port=5432 dbname=lab
--
--   [pgbouncer]
--   pool_mode = transaction
--   max_client_conn = 1000
--   default_pool_size = 20
--
-- Em modo transaction, cada transação pega uma conexão real do pool e a
-- devolve no COMMIT. Cuidado: estado de sessão (SET, prepared statements
-- nomeados, advisory locks de sessão, RLS via set_config de sessão) não
-- sobrevive entre transações nesse modo. Use set_config(..., true) dentro
-- de cada transação (capítulo 10 do guia).

-- Resultado esperado (resumo):
--  * Parte 1: visão de estado das conexões.
--  * Parte 3: a transação ociosa é encerrada; o statement longo é cancelado.
--  * Parte 5: pooling em modo transaction e seus limites.
