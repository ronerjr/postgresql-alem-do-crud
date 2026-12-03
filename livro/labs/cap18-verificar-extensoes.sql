-- Capítulo 18 — Extensões: inventário e verificação antes de adotar
-- Uma sessão. Rode em qualquer servidor, inclusive no provedor de produção (somente leitura).
--   docker compose exec postgres psql -U postgres -d lab -f cap18-verificar-extensoes.sql

-- 1) Extensões disponíveis para instalar neste servidor
SELECT name, default_version, installed_version, comment
FROM pg_available_extensions
WHERE name IN ('pg_stat_statements','pg_trgm','btree_gist','pgcrypto','citext',
               'vector','postgis','pg_cron','timescaledb','pgaudit')
ORDER BY name;
-- 'installed_version' NULL = disponível, mas não instalada.
-- Ausente = o servidor (ou o provedor) não oferece a extensão.

-- 2) Extensões já instaladas neste banco
SELECT extname, extversion, n.nspname AS schema
FROM pg_extension e JOIN pg_namespace n ON n.oid = e.extnamespace
ORDER BY extname;

-- 3) Bibliotecas pré-carregadas (algumas extensões exigem isto)
SHOW shared_preload_libraries;

-- 4) Quem é dono de cada extensão e seus objetos (registro para governança)
SELECT e.extname, r.rolname AS dono_do_banco
FROM pg_extension e JOIN pg_database d ON d.datname = current_database()
JOIN pg_roles r ON r.oid = d.datdba
ORDER BY e.extname;

-- Registro esperado (resumo):
--  * Liste extensões aprovadas, a finalidade e o responsável (capítulo 32 do guia).
--  * Confirme no provedor (capítulo 30) antes de depender de uma extensão.
