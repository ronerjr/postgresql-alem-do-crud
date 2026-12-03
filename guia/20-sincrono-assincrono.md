---
titulo: Transação síncrona vs. processamento assíncrono
parte: 6 — O mapa de decisões de arquitetura
capitulo: 20
status: esboço
---

# Capítulo 20 — Transação síncrona vs. processamento assíncrono

```sql
BEGIN;
INSERT INTO pedidos (...) VALUES (...);
INSERT INTO outbox_eventos (tipo, payload) VALUES ('pedido_criado', '{"pedido_id": 123}');
COMMIT;
```

Consumidores da outbox precisam ser idempotentes; defina retry, dead-letter e retenção.

**Caso contínuo — Aurora Marketplace:** a Aurora usa Transactional Outbox para notificar lojistas de novos pedidos. Se a fila cair, o pedido já está salvo e o evento será reprocessado.

<!-- Esboço: faltam "Use quando / Não use quando" e "Troca de arquitetura". -->
