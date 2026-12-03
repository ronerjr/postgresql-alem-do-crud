---
titulo: Ambientes efêmeros e capacity planning
parte: 7 — Decisões que sobrevivem à produção e ao time
capitulo: 33
status: esboço
---

# Capítulo 33 — Ambientes efêmeros e capacity planning

- Use bancos efêmeros com container ou snapshot para testes de integração.
- Teste migrations em uma cópia representativa do schema e do volume.
- Teste RLS com usuários e tenants distintos.
- Rode testes de concorrência para estoque, saldo, reserva e idempotência.
- Faça teste de restore regularmente.
- Faça capacity planning simples: crescimento, writes/s, conexões, IOPS.

**Checklist pré-produção:** qual é o rollback? Há lock esperado? A métrica foi definida? O alerta existe? O dono sabe responder pelo componente?

<!-- Esboço: faltam exemplos de testes automatizados. -->
