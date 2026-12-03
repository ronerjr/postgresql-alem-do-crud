---
titulo: UUID vs. BIGSERIAL
parte: 6 — O mapa de decisões de arquitetura
capitulo: 25
status: esboço
---

# Capítulo 25 — UUID vs. BIGSERIAL

- **BIGSERIAL / identity:** simples, compacto, geralmente mais eficiente em base centralizada.
- **UUID:** ideal para IDs gerados fora do banco, integrações e distribuição.
- **UUIDv7 (quando disponível):** melhora ordenação temporal e reduz fragmentação de índice.

<!-- Esboço: faltam exemplos de DDL e "Use quando / Não use quando". -->
