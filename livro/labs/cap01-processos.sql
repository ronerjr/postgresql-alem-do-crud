-- Capítulo 1 — Processos, memória e armazenamento
-- Rodar em: docker compose exec postgres psql -U postgres -d lab -f /dev/stdin < cap01-processos.sql
-- (ou colar no psql)

\timing off
DROP TABLE IF EXISTS cap01_pessoas;
CREATE TABLE cap01_pessoas (id int PRIMARY KEY, nome text, nota text);

-- 1) Cada linha vira uma "heap tuple" dentro de uma página de 8 kB.
INSERT INTO cap01_pessoas
SELECT g, 'pessoa ' || g, repeat('x', 50)
FROM generate_series(1, 200) g;

-- 2) Onde a tabela está no disco?
SELECT pg_relation_filepath('cap01_pessoas') AS arquivo_no_disco;

-- Tamanho em páginas de 8 kB.
SELECT relname, relpages, reltuples
FROM pg_class WHERE relname = 'cap01_pessoas';

-- 3) Inspeciona o conteúdo bruto da página 0.
--    Cada linha mostra lp (ponteiro), t_xmin/t_xmax (transações que criaram/apagaram
--    a versão) e t_ctid. É aqui que o MVCC vive (ver capítulo 2).
SELECT lp, lp_len, t_xmin, t_xmax, t_ctid
FROM heap_page_items(get_raw_page('cap01_pessoas', 0))
LIMIT 5;

-- 4) TOAST: valores grandes saem da página principal.
DROP TABLE IF EXISTS cap01_documentos;
CREATE TABLE cap01_documentos (id int, corpo text);
INSERT INTO cap01_documentos VALUES (1, repeat('lorem ipsum ', 5000));

-- A tabela TOAST associada (vazia para linhas pequenas, populada aqui):
SELECT c.relname AS tabela, t.relname AS tabela_toast
FROM pg_class c JOIN pg_class t ON t.oid = c.reltoastrelid
WHERE c.relname = 'cap01_documentos';

SELECT pg_size_pretty(pg_relation_size('cap01_documentos')) AS heap,
       pg_size_pretty(pg_total_relation_size('cap01_documentos')) AS total_com_toast;

-- 5) Memória compartilhada e processos.
SHOW shared_buffers;
SHOW max_connections;
SHOW io_method;   -- PG18: 'worker' por padrão (I/O assíncrono)

-- Cada conexão é um processo do SO ("backend"), não uma thread.
SELECT pid, backend_type, state, query
FROM pg_stat_activity
WHERE backend_type IN ('client backend', 'autovacuum launcher', 'checkpointer',
                       'background writer', 'walwriter')
ORDER BY backend_type;

-- Resultado esperado (resumo):
--  * pg_relation_filepath: caminho base/<oid>/<relfilenode>
--  * heap_page_items: uma linha por tupla, com t_xmin preenchido e t_xmax = 0 (ainda viva)
--  * total_com_toast maior que heap
