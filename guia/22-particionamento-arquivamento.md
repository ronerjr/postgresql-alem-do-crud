---
titulo: Particionamento vs. arquivamento vs. banco analítico
parte: 6 — O mapa de decisões de arquitetura
capitulo: 22
status: esboço
---

# Capítulo 22 — Particionamento vs. arquivamento vs. banco analítico

- **Particionamento:** dados grandes, crescimento previsível, filtros naturais por data ou tenant.
- **Arquivamento:** dados antigos raramente consultados, mas que precisam ser preservados.
- **Banco analítico:** consultas agregadas complexas que afetam o banco transacional.

<!-- Esboço: este capítulo precisa de exemplos, "Use quando / Não use quando" e "Troca de arquitetura". Ver também o Capítulo 8. -->
