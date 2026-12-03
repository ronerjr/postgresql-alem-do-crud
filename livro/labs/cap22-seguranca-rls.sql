-- Capítulo 22 — Segurança: roles, privilégios e Row-Level Security
-- Uma sessão, como superusuário (postgres). Requer o contêiner de livro/labs.
--   docker compose exec postgres psql -U postgres -d lab

-- ============================================================
-- Parte 1 — Papéis: dono da tabela vs. aplicação
-- ============================================================
DROP TABLE IF EXISTS cap22_pedidos;
DROP ROLE IF EXISTS cap22_app;
DROP ROLE IF EXISTS cap22_dono;
CREATE ROLE cap22_dono NOLOGIN;
CREATE ROLE cap22_app LOGIN PASSWORD 'app-lab';   -- papel da aplicação: sem privilégio de dono

CREATE TABLE cap22_pedidos (
  id        bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  tenant_id uuid NOT NULL,
  valor     numeric(10,2) NOT NULL
);
ALTER TABLE cap22_pedidos OWNER TO cap22_dono;

GRANT SELECT, INSERT, UPDATE ON cap22_pedidos TO cap22_app;
GRANT USAGE ON SEQUENCE cap22_pedidos_id_seq TO cap22_app;

-- ============================================================
-- Parte 2 — Dados de dois tenants
-- ============================================================
INSERT INTO cap22_pedidos (tenant_id, valor) VALUES
  ('11111111-1111-1111-1111-111111111111', 100),
  ('11111111-1111-1111-1111-111111111111', 200),
  ('22222222-2222-2222-2222-222222222222', 999);

-- Sem RLS, a aplicação enxerga tudo se esquecer o WHERE:
SET ROLE cap22_app;
SELECT count(*) AS sem_rls_todos_os_pedidos FROM cap22_pedidos;
RESET ROLE;

-- ============================================================
-- Parte 3 — Ativar RLS (versão corrigida do capítulo 10)
-- ============================================================
ALTER TABLE cap22_pedidos ENABLE ROW LEVEL SECURITY;
ALTER TABLE cap22_pedidos FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_isolation ON cap22_pedidos
  FOR ALL
  TO cap22_app
  USING      (tenant_id = NULLIF(current_setting('app.tenant_id', true), '')::uuid)
  WITH CHECK (tenant_id = NULLIF(current_setting('app.tenant_id', true), '')::uuid);

-- ============================================================
-- Parte 4 — Testar como a aplicação
-- ============================================================
-- Sem tenant definido: nada aparece (falha segura)
SET ROLE cap22_app;
SELECT count(*) AS sem_tenant FROM cap22_pedidos;
RESET ROLE;

-- Tenant 1 na transação: vê só os seus
BEGIN;
SELECT set_config('app.tenant_id', '11111111-1111-1111-1111-111111111111', true);
SET LOCAL ROLE cap22_app;
SELECT count(*) AS tenant1, sum(valor) AS soma FROM cap22_pedidos;
COMMIT;

-- Tentativa de inserir para outro tenant: recusada pelo WITH CHECK
BEGIN;
SELECT set_config('app.tenant_id', '11111111-1111-1111-1111-111111111111', true);
SET LOCAL ROLE cap22_app;
INSERT INTO cap22_pedidos (tenant_id, valor)
VALUES ('22222222-2222-2222-2222-222222222222', 1);
-- ERROR: new row violates row-level security policy for table "cap22_pedidos"
ROLLBACK;

-- Tentativa de ler outro tenant pelo WHERE explícito: continua invisível
BEGIN;
SELECT set_config('app.tenant_id', '11111111-1111-1111-1111-111111111111', true);
SET LOCAL ROLE cap22_app;
SELECT count(*) AS tenant2_visto_pelo_tenant1
FROM cap22_pedidos WHERE tenant_id = '22222222-2222-2222-2222-222222222222';
COMMIT;
-- Esperado: 0.

-- ============================================================
-- Parte 5 — Dono e BYPASSRLS: quem ignora a política
-- ============================================================
-- Com FORCE, o dono também é filtrado. Superusuário e BYPASSRLS continuam ignorando.
SELECT count(*) AS como_superusuario FROM cap22_pedidos;   -- vê tudo

-- ============================================================
-- Parte 6 — Auditoria mínima: quem mudou o quê
-- ============================================================
CREATE TABLE IF NOT EXISTS cap22_auditoria (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  quando timestamptz NOT NULL DEFAULT now(),
  usuario text NOT NULL DEFAULT current_user,
  operacao text NOT NULL,
  dados jsonb
);

CREATE OR REPLACE FUNCTION cap22_audita() RETURNS trigger AS $$
BEGIN
  INSERT INTO cap22_auditoria (operacao, dados)
  VALUES (TG_OP, to_jsonb(NEW));
  RETURN NEW;
END $$ LANGUAGE plpgsql;

CREATE TRIGGER cap22_audita_trg AFTER INSERT OR UPDATE ON cap22_pedidos
FOR EACH ROW EXECUTE FUNCTION cap22_audita();

INSERT INTO cap22_pedidos (tenant_id, valor) VALUES ('11111111-1111-1111-1111-111111111111', 5);
SELECT count(*) AS eventos_auditados FROM cap22_auditoria;
-- Para auditoria de produção, prefira a extensão pgaudit (capítulo 18), que registra
-- comandos e acessos fora de triggers.

-- Resultado esperado (resumo):
--  * Parte 2: sem RLS, a aplicação lê tudo.
--  * Parte 4: sem tenant, zero linhas; com tenant 1, só os seus; inserção
--    de outro tenant recusada; leitura cruzada retorna 0.
--  * Parte 5: superusuário continua vendo tudo.
