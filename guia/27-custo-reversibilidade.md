---
titulo: Custo de reversibilidade
parte: 7 — Decisões que sobrevivem à produção e ao time
capitulo: 27
status: completo
---

# Capítulo 27 — Custo de reversibilidade

Antes de perguntar "qual opção é melhor?", pergunte: "se estivermos errados, quanto custa voltar atrás?"

| Decisão | Custo de reversão |
|---|---|
| Cache local → Redis | Baixo |
| JSONB → normalização | Médio |
| Monólito → microserviços | Alto |
| Modelo multi-tenant (schema/banco por tenant) | Alto |

> "A melhor arquitetura não é a mais sofisticada. É a que permite aprender sem pagar caro pelo erro."
