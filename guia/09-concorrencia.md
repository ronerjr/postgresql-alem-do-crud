---
titulo: Concorrência é um problema invisível até quebrar produção
parte: 4 — Confiabilidade e segurança desde o início
capitulo: 9
status: esboço
---

# Capítulo 9 — Concorrência é um problema invisível até quebrar produção

O MVCC permite leituras e escritas concorrentes, mas condições de corrida em estoque, saldo e reservas exigem cuidado explícito.

## O erro comum

Confiar que "o banco resolve" concorrência sem uma operação atômica, ou validar estoque na aplicação antes de decrementar no banco.

```sql
UPDATE estoque
SET quantidade = quantidade - 1
WHERE produto_id = 10
  AND quantidade >= 1
RETURNING quantidade;
```

Trate deadlocks com retries idempotentes — especialmente em pagamentos e pedidos, onde uma chave de idempotência evita duplicação.

> "Concorrência não avisa antes de quebrar; ela quebra em produção, sob carga."

**Caso contínuo — Aurora Marketplace:** na Tração, um lojista grande gera picos de reserva simultâneos. A Aurora resolve com UPDATE atômico + `RETURNING`. O `UPDATE` já adquire lock na linha, então a operação fica atômica sem lock explícito adicional.

<!-- Esboço: faltam "Use quando / Não use quando" e "Troca de arquitetura". -->
