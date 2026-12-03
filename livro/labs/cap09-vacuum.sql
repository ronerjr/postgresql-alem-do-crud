-- Capítulo 9 — VACUUM, bloat e wraparound de XID
-- Uma sessão. Requer o contêiner de livro/labs.
--   docker compose exec postgres psql -U postgres -d lab

\timing on

-- ============================================================
-- Parte 1 — Bloat: UPDATE e DELETE deixam lixo
-- ============================================================
DROP TABLE IF EXISTS cap09_contador;
CREATE TABLE cap09_contador (id int PRIMARY KEY, valor int, payload text)
  WITH (autovacuum_enabled = false);     -- desligado de propósito, para observar
INSERT INTO cap09_contador SELECT g, 0, repeat('p', 100) FROM generate_series(1, 20000) g;
ANALYZE cap09_contador;

SELECT pg_size_pretty(pg_relation_size('cap09_contador')) AS tamanho_inicial;

-- 50 atualizações em todas as linhas: cada uma cria uma tupla nova.
DO $$
BEGIN
  FOR i IN 1..50 LOOP
    UPDATE cap09_contador SET valor = valor + 1;
  END LOOP;
END $$;

SELECT pg_stat_force_next_flush();
SELECT n_live_tup, n_dead_tup,
       pg_size_pretty(pg_relation_size('cap09_contador')) AS tamanho_com_bloat
FROM pg_stat_user_tables WHERE relname = 'cap09_contador';
-- Esperado: n_dead_tup perto de 1 milhão; o tamanho cresceu várias vezes.

-- ============================================================
-- Parte 2 — VACUUM: marca espaço reutilizável (não devolve ao SO)
-- ============================================================
VACUUM (VERBOSE) cap09_contador;
-- Veja na saída: "removable row versions", "pages: X removed/scanned".

SELECT pg_stat_force_next_flush();
SELECT n_live_tup, n_dead_tup,
       pg_size_pretty(pg_relation_size('cap09_contador')) AS tamanho_pos_vacuum
FROM pg_stat_user_tables WHERE relname = 'cap09_contador';
-- Esperado: n_dead_tup perto de 0. O tamanho do arquivo quase não cai:
-- o espaço fica reservado para novas linhas da mesma tabela.

-- Para devolver ao sistema operacional é preciso VACUUM FULL (bloqueia a tabela)
-- ou pg_repack. Não faça VACUUM FULL em produção sem janela de manutenção.

-- ============================================================
-- Parte 3 — Autovacuum: limiares por tabela
-- ============================================================
-- Fórmula: dispara quando n_dead_tup > threshold + scale_factor * n_live_tup
SHOW autovacuum_vacuum_threshold;        -- 50
SHOW autovacuum_vacuum_scale_factor;     -- 0.2 (20% da tabela)

-- Tabela grande e muito atualizada: 20% é tarde demais. Baixe o fator só dela.
ALTER TABLE cap09_contador SET (
  autovacuum_enabled = true,
  autovacuum_vacuum_scale_factor = 0.01,
  autovacuum_vacuum_threshold = 1000
);

SELECT reloptions FROM pg_class WHERE relname = 'cap09_contador';

-- ============================================================
-- Parte 4 — Idade dos XIDs e wraparound
-- ============================================================
-- Transações usam IDs de 32 bits. Após ~2 bilhões, o Postgres precisa "congelar"
-- linhas antigas (freeze) para não confundir passado com futuro.
SELECT datname, age(datfrozenxid) AS idade_xid,
       2147483647 - age(datfrozenxid) AS folga_ate_proteger
FROM pg_database
ORDER BY idade_xid DESC;

SELECT relname, age(relfrozenxid) AS idade_tabela
FROM pg_class
WHERE relkind = 'r'
ORDER BY age(relfrozenxid) DESC
LIMIT 5;

SHOW autovacuum_freeze_max_age;   -- 200 milhões: autovacuum força freeze antes disso

-- Freeze manual de uma tabela (sem bloquear leituras):
VACUUM (FREEZE, VERBOSE) cap09_contador;

-- ============================================================
-- Parte 5 — Quem está segurando o VACUUM?
-- ============================================================
-- Transação aberta antiga impede o VACUUM de remover versões que ela ainda pode ver.
SELECT pid, state, xact_start, now() - xact_start AS duracao, backend_xmin, left(query, 60) AS query
FROM pg_stat_activity
WHERE backend_xmin IS NOT NULL
ORDER BY xact_start;
-- Sinal de alerta: uma transação com dias de idade ou um "idle in transaction".

-- Resultado esperado (resumo):
--  * Parte 1: n_dead_tup alto e tamanho grande após muitos UPDATEs.
--  * Parte 2: VACUUM zera n_dead_tup, mas não devolve o espaço ao SO.
--  * Parte 3: scale factor por tabela controla a frequência do autovacuum.
--  * Parte 4: idade dos XIDs é monitorada.
