-- Capítulo 28 — Cenário dos testes de regras do banco (RLS)
-- Cenário e funções de teste. Executado por cap28-testes.sh, antes da suíte.
-- Não rode em produção.

DROP TABLE IF EXISTS cap28_pedidos;
DROP ROLE IF EXISTS cap28_app;
CREATE ROLE cap28_app LOGIN;

CREATE TABLE cap28_pedidos (
  id        bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  tenant_id uuid NOT NULL,
  valor     numeric(10,2) NOT NULL
);
GRANT SELECT, INSERT, UPDATE ON cap28_pedidos TO cap28_app;
GRANT USAGE ON SEQUENCE cap28_pedidos_id_seq TO cap28_app;

INSERT INTO cap28_pedidos (tenant_id, valor) VALUES
  ('11111111-1111-1111-1111-111111111111', 100),
  ('11111111-1111-1111-1111-111111111111', 200),
  ('22222222-2222-2222-2222-222222222222', 999);

ALTER TABLE cap28_pedidos ENABLE ROW LEVEL SECURITY;
ALTER TABLE cap28_pedidos FORCE ROW LEVEL SECURITY;
CREATE POLICY tenant_isolation ON cap28_pedidos
  FOR ALL TO cap28_app
  USING      (tenant_id = NULLIF(current_setting('app.tenant_id', true), '')::uuid)
  WITH CHECK (tenant_id = NULLIF(current_setting('app.tenant_id', true), '')::uuid);

-- Afirmação: lança erro se a condição for falsa.
CREATE OR REPLACE FUNCTION cap28_afirma(cond boolean, descricao text) RETURNS void AS $$
BEGIN
  IF NOT cond THEN
    RAISE EXCEPTION 'FALHOU: %', descricao;
  END IF;
  RAISE NOTICE 'ok: %', descricao;
END $$ LANGUAGE plpgsql;

-- Executa um INSERT como cap28_app, com o tenant de contexto dado.
-- Devolve 'permitido' ou 'bloqueado' (erro de RLS, SQLSTATE 42501).
CREATE OR REPLACE FUNCTION cap28_tenta_inserir(p_contexto uuid, p_tenant uuid) RETURNS text AS $$
BEGIN
  PERFORM set_config('app.tenant_id', COALESCE(p_contexto::text, ''), true);
  EXECUTE 'SET ROLE cap28_app';
  BEGIN
    INSERT INTO cap28_pedidos (tenant_id, valor) VALUES (p_tenant, 1);
    EXECUTE 'RESET ROLE';
    RETURN 'permitido';
  EXCEPTION WHEN insufficient_privilege THEN
    EXECUTE 'RESET ROLE';
    RETURN 'bloqueado';
  END;
END $$ LANGUAGE plpgsql;

-- Conta as linhas visíveis para cap28_app com o contexto dado.
CREATE OR REPLACE FUNCTION cap28_conta_visiveis(p_contexto uuid) RETURNS bigint AS $$
DECLARE n bigint;
BEGIN
  PERFORM set_config('app.tenant_id', COALESCE(p_contexto::text, ''), true);
  EXECUTE 'SET ROLE cap28_app';
  SELECT count(*) INTO n FROM cap28_pedidos;
  EXECUTE 'RESET ROLE';
  RETURN n;
END $$ LANGUAGE plpgsql;

