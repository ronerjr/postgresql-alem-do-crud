---
titulo: Trigger vs. lógica na aplicação vs. fila assíncrona
parte: 6 — O mapa de decisões de arquitetura
capitulo: 19
status: esboço
---

# Capítulo 19 — Trigger vs. lógica na aplicação vs. fila assíncrona

- **Trigger:** protege invariantes no banco; útil para auditoria, integridade e históricos essenciais.
- **Aplicação:** melhor para regras de negócio visíveis, testáveis e que mudam com frequência.
- **Fila assíncrona:** ideal para efeitos colaterais não críticos, como e-mail, notificações e integrações.

> "Se a operação precisa ocorrer junto da gravação, considere banco/transação. Se pode falhar e ser repetida depois, use processamento assíncrono."

<!-- Esboço: faltam exemplos de trigger e "Use quando / Não use quando". -->
