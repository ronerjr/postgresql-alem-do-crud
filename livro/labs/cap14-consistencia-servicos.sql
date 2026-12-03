-- Capítulo 14 — Consistência entre serviços: outbox, idempotência e compensação
-- Uma sessão. Requer o contêiner de livro/labs.
--   docker compose exec postgres psql -U postgres -d lab

-- ============================================================
-- Parte 1 — Transactional Outbox: pedido e evento na MESMA transação
-- ============================================================
DROP TABLE IF EXISTS cap14_pedidos CASCADE;
DROP TABLE IF EXISTS cap14_outbox CASCADE;
CREATE TABLE cap14_pedidos (id bigint PRIMARY KEY, valor numeric(10,2), status text NOT NULL);
CREATE TABLE cap14_outbox (
  id          bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  tipo        text NOT NULL,
  payload     jsonb NOT NULL,
  criado_em   timestamptz NOT NULL DEFAULT now(),
  publicado_em timestamptz
);
CREATE INDEX cap14_outbox_pendentes ON cap14_outbox (id) WHERE publicado_em IS NULL;

BEGIN;
INSERT INTO cap14_pedidos (id, valor, status) VALUES (123, 99.90, 'criado');
INSERT INTO cap14_outbox (tipo, payload)
VALUES ('pedido_criado', '{"pedido_id": 123, "valor": 99.90}');
COMMIT;
-- Ou ambos existem, ou nenhum. A fila pode cair: o evento fica na outbox.

-- Simulação de falha: a transação aborta, nenhum evento fica órfão.
BEGIN;
INSERT INTO cap14_pedidos (id, valor, status) VALUES (124, 10, 'criado');
INSERT INTO cap14_outbox (tipo, payload) VALUES ('pedido_criado', '{"pedido_id": 124}');
ROLLBACK;

SELECT (SELECT count(*) FROM cap14_pedidos WHERE id = 124) AS pedido_124,
       (SELECT count(*) FROM cap14_outbox WHERE payload->>'pedido_id' = '124') AS evento_124;
-- Esperado: 0 e 0.

-- ============================================================
-- Parte 2 — Publicador: lê pendentes com SKIP LOCKED e marca como publicados
-- ============================================================
-- Um worker pega um lote. Vários workers podem rodar sem publicar em duplicidade.
BEGIN;
-- Pega até 10 pendentes que nenhum outro worker está segurando, e marca como publicados.
-- Em produção, a publicação no broker acontece entre o SELECT e o UPDATE.
WITH lote AS (
  SELECT id FROM cap14_outbox
  WHERE publicado_em IS NULL
  ORDER BY id
  LIMIT 10
  FOR UPDATE SKIP LOCKED
)
UPDATE cap14_outbox o
SET publicado_em = now()
FROM lote
WHERE o.id = lote.id
RETURNING o.id, o.tipo;
COMMIT;

SELECT count(*) FILTER (WHERE publicado_em IS NULL) AS pendentes,
       count(*) FILTER (WHERE publicado_em IS NOT NULL) AS publicados
FROM cap14_outbox;
-- Observação: entre publicar no broker e marcar publicado_em, uma falha causa
-- reenvio. Por isso o consumidor DEVE ser idempotente (Parte 3).

-- ============================================================
-- Parte 3 — Idempotência no consumidor: a mesma mensagem duas vezes não duplica
-- ============================================================
DROP TABLE IF EXISTS cap14_consumidos;
CREATE TABLE cap14_consumidos (
  evento_id   bigint PRIMARY KEY,
  processado_em timestamptz NOT NULL DEFAULT now()
);

-- Processa o evento 1 da outbox uma vez; a segunda tentativa é ignorada.
BEGIN;
INSERT INTO cap14_consumidos (evento_id) VALUES (1) ON CONFLICT (evento_id) DO NOTHING;
-- Só aplique o efeito se a linha foi inserida (xmax-trick: RETURNING indica inserção)
-- Em código de aplicação: se o INSERT afetou 0 linhas, a mensagem já foi processada.
COMMIT;

BEGIN;
INSERT INTO cap14_consumidos (evento_id) VALUES (1) ON CONFLICT (evento_id) DO NOTHING;
COMMIT;

SELECT count(*) AS registros_para_evento_1 FROM cap14_consumidos WHERE evento_id = 1;
-- Esperado: 1. O efeito colateral (ex.: enviar e-mail) só deve rodar quando o
-- INSERT retornar uma linha. Ver a versão em RETURNING abaixo.

BEGIN;
INSERT INTO cap14_consumidos (evento_id) VALUES (2)
ON CONFLICT (evento_id) DO NOTHING
RETURNING evento_id AS processar_agora;   -- retorna linha só na primeira vez
COMMIT;

BEGIN;
INSERT INTO cap14_consumidos (evento_id) VALUES (2)
ON CONFLICT (evento_id) DO NOTHING
RETURNING evento_id AS processar_agora;   -- vazio: já foi processado
COMMIT;

-- ============================================================
-- Parte 4 — Compensação (saga): desfazer em vez de reverter
-- ============================================================
-- Não há ROLLBACK entre serviços. Se o pagamento falha depois do pedido ter sido
-- criado, o pedido é marcado como cancelado por uma ação compensatória.
UPDATE cap14_pedidos SET status = 'cancelado' WHERE id = 123 AND status = 'criado';
SELECT id, status FROM cap14_pedidos WHERE id = 123;
-- A compensação precisa ser idempotente: rodar duas vezes não pode mudar nada além.

-- Resultado esperado (resumo):
--  * Parte 1: falha da transação não deixa evento órfão.
--  * Parte 2: SKIP LOCKED permite vários publicadores sem duplicar o lote.
--  * Parte 3: o segundo processamento do mesmo evento não retorna linha.
--  * Parte 4: a compensação altera o estado sem ROLLBACK.
