-- Capítulo 19 — Modelagem: restrições como contrato do dado
-- Uma sessão. Requer o contêiner de livro/labs.
--   docker compose exec -T postgres psql -U postgres -d lab < cap19-constraints.sql

DROP TABLE IF EXISTS cap19_pedidos_sem_regras;
DROP TABLE IF EXISTS cap19_pedidos;
DROP TABLE IF EXISTS cap19_clientes;

-- ============================================================
-- Parte 1 — Sem restrições: o banco aceita qualquer coisa
-- ============================================================
CREATE TABLE cap19_pedidos_sem_regras (id int, cliente_id int, status text, valor numeric);
INSERT INTO cap19_pedidos_sem_regras VALUES
  (1, 999,  'pago',       -10),     -- cliente inexistente, valor negativo
  (2, NULL, 'pgo',         50),     -- erro de digitação no status, sem cliente
  (3, 1,    'cancelado',  NULL);    -- valor ausente
SELECT count(*) AS linhas_aceitas FROM cap19_pedidos_sem_regras;
-- Esperado: 3. Nada impediu os dados ruins.

-- ============================================================
-- Parte 2 — Com restrições: o contrato fica no banco
-- ============================================================
CREATE TABLE cap19_clientes (id int PRIMARY KEY, nome text NOT NULL);
INSERT INTO cap19_clientes VALUES (1, 'Ana');

CREATE TABLE cap19_pedidos (
  id          int PRIMARY KEY,
  cliente_id  int NOT NULL REFERENCES cap19_clientes(id),
  status      text NOT NULL CHECK (status IN ('criado','pago','enviado','cancelado')),
  valor       numeric(10,2) NOT NULL CHECK (valor >= 0)
);

-- Cada INSERT ruim é recusado com uma mensagem específica:
INSERT INTO cap19_pedidos VALUES (1, 999, 'pago', 10);
-- ERROR: insert or update ... violates foreign key constraint ... (cliente inexistente)
INSERT INTO cap19_pedidos VALUES (2, 1, 'pgo', 50);
-- ERROR: new row ... violates check constraint ... (status fora do domínio)
INSERT INTO cap19_pedidos VALUES (3, 1, 'pago', -10);
-- ERROR: new row ... violates check constraint ... (valor negativo)
INSERT INTO cap19_pedidos VALUES (4, 1, 'pago', NULL);
-- ERROR: null value in column "valor" ... (valor obrigatório)

-- O que é válido passa:
INSERT INTO cap19_pedidos VALUES (5, 1, 'pago', 99.90);
SELECT count(*) AS linhas_validas FROM cap19_pedidos;
-- Esperado: 1.

-- ============================================================
-- Parte 3 — Restrição de regra de negócio: um pedido cancelado não pode voltar a 'pago'
-- ============================================================
-- Uma CHECK não enxerga a linha antiga. Um trigger enxerga (OLD e NEW).
CREATE OR REPLACE FUNCTION cap19_transicao() RETURNS trigger AS $$
BEGIN
  IF OLD.status = 'cancelado' AND NEW.status <> 'cancelado' THEN
    RAISE EXCEPTION 'pedido % cancelado não pode mudar para %', OLD.id, NEW.status;
  END IF;
  RETURN NEW;
END $$ LANGUAGE plpgsql;
CREATE TRIGGER cap19_transicao_trg BEFORE UPDATE ON cap19_pedidos
FOR EACH ROW EXECUTE FUNCTION cap19_transicao();

UPDATE cap19_pedidos SET status = 'cancelado' WHERE id = 5;
UPDATE cap19_pedidos SET status = 'pago'      WHERE id = 5;
-- ERROR: pedido 5 cancelado não pode mudar para pago
SELECT id, status FROM cap19_pedidos WHERE id = 5;
-- Esperado: status = 'cancelado'.

-- Resultado esperado (resumo):
--  * Parte 1: 3 linhas aceitas, com dados inválidos.
--  * Parte 2: cada violação é recusada pelo banco; a linha válida passa.
--  * Parte 3: a transição inválida é recusada pelo trigger.
