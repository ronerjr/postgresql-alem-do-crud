# Capítulo 14 — Consistência entre serviços: outbox, idempotência e compensação

**Laboratório:** [`livro/labs/cap14-consistencia-servicos.sql`](../labs/cap14-consistencia-servicos.sql)

## Problema

Um pedido precisa ser salvo no banco **e** um evento precisa chegar ao serviço de notificações. Se você salvar primeiro e o envio falhar, o cliente não é avisado. Se enviar primeiro e o banco falhar, o cliente é avisado de um pedido que não existe. Não há transação que cubra o banco e a fila juntos. Como resolver?

## Mecanismo

### O problema do dual write

Escrever em dois sistemas sem coordenação produz inconsistência em uma das três situações: falha depois da primeira escrita, falha entre as duas, ou retry que duplica a segunda. Não há `ROLLBACK` entre um banco e um broker.

### Transactional Outbox

A solução mais simples: **gravar o evento em uma tabela de outbox, na mesma transação do dado de negócio**. Um processo separado (publicador) lê a outbox e publica no broker.

```sql
BEGIN;
INSERT INTO pedidos (...) VALUES (...);
INSERT INTO outbox (tipo, payload) VALUES ('pedido_criado', '{"pedido_id": 123}');
COMMIT;
```

Propriedades:

- Ou o pedido e o evento existem, ou nenhum dos dois existe.
- Se o broker cair, o evento fica na outbox e é publicado depois.
- O publicador pode reenviar: a entrega passa a ser **pelo menos uma vez**.

Por isso o consumidor precisa ser idempotente.

### Publicador

O publicador pega lotes pendentes com `FOR UPDATE SKIP LOCKED` (capítulo 3), publica e marca como publicados. Vários publicadores rodam em paralelo sem processar o mesmo lote. Alternativa: **CDC** (Debezium e similares) lê o WAL com replicação lógica (capítulos 6 e 8), sem polling. Ambos funcionam; CDC é mais eficiente e mais complexo de operar.

### Idempotência no consumidor

Uma mesma mensagem pode chegar duas vezes. O consumidor registra o ID do evento processado, e a checagem e o efeito acontecem em uma transação:

```sql
INSERT INTO consumidos (evento_id) VALUES (42)
ON CONFLICT (evento_id) DO NOTHING
RETURNING evento_id;
-- Se retornou uma linha: aplique o efeito.
-- Se não retornou: já foi processado, ignore.
```

O efeito colateral (enviar e-mail, cobrar) só roda quando o `RETURNING` devolve linha. Se o efeito for externo ao banco, o padrão é aplicar o efeito e registrar no mesmo fluxo, aceitando que uma falha entre os dois possa repetir o efeito. Por isso, sempre que possível, o efeito externo também deve aceitar a mesma chave de idempotência.

### Saga e compensação

Quando a operação atravessa vários serviços sem transação comum, uma **saga** executa passos locais, cada um com uma **ação compensatória**. Se um passo falha, as compensações dos passos anteriores rodam em ordem reversa.

Exemplo: criar pedido → reservar estoque → cobrar. Se a cobrança falha, a reserva é liberada e o pedido é cancelado. Cada compensação deve ser idempotente.

Compensação não é rollback: o estado intermediário existiu e pode ter sido visto por outros sistemas.

### Ordem e duplicidade

Mensagens podem chegar fora de ordem e duplicadas. Para eventos que atualizam um mesmo agregado, inclua uma versão ou um timestamp e ignore eventos antigos. Para a maioria dos casos, a combinação de idempotência e versão basta.

## Laboratório

Execute [`cap14-consistencia-servicos.sql`](../labs/cap14-consistencia-servicos.sql):

1. Cria pedido e evento na mesma transação, e mostra que um `ROLLBACK` não deixa evento órfão.
2. Publicador com `SKIP LOCKED` marca o lote como publicado.
3. Consumidor idempotente: o mesmo evento processado duas vezes gera linha só na primeira.
4. Compensação: o pedido é cancelado sem `ROLLBACK`.

**Resultado esperado:** nas partes 1 e 3, os contadores mostram zero órfãos e uma única linha por evento. O `RETURNING` no segundo processamento volta vazio.

## Trade-offs

- **Outbox** garante consistência entre banco e evento, ao custo de uma tabela extra, um publicador e latência de publicação.
- **Entrega pelo menos uma vez** exige consumidores idempotentes.
- **Saga** evita acoplamento de transação, mas exige desenhar compensações e aceitar estados intermediários.
- **CDC** reduz latência e carga de polling, ao custo de operar o conector e o WAL lógico.

## Armadilhas

- Publicar no broker dentro da transação de negócio. Se o COMMIT falhar, o evento já saiu.
- Consumidor que processa sem registrar o ID. Retry vira duplicata.
- Outbox sem limpeza. A tabela cresce sem parar; é preciso remover ou particionar eventos publicados.
- Compensação que não é idempotente: cancelar duas vezes gera estorno duplo.
- Tratar a ordem de chegada como garantida.
- Usar outbox e ainda assim perder a noção de qual versão do evento é a atual.

## Critérios de decisão

- Se um evento precisa existir se e somente se o dado existir, use outbox.
- Todo consumidor de evento deve ter idempotência por ID de evento, desde o primeiro dia.
- Use saga quando a operação cruza serviços com donos diferentes. Dentro do mesmo banco, prefira transação.
- Defina retenção e limpeza da outbox e alarme para o crescimento de pendentes.
- Se o volume de eventos passar do que o polling sustenta, avalie CDC (Parte II, capítulo 8, replicação lógica).
