---
titulo: RLS vs. filtro na aplicação vs. banco por tenant
parte: 6 — O mapa de decisões de arquitetura
capitulo: 24
status: esboço
---

# Capítulo 24 — RLS vs. filtro na aplicação vs. banco por tenant

- **Filtro na aplicação:** rápido de implementar, mas vulnerável a erro humano.
- **RLS:** segurança adicional no banco; ótimo para SaaS multi-tenant compartilhado.
- **Banco por tenant:** isolamento máximo, porém migrations e custos operacionais mais complexos.

<!-- Esboço: a implementação de RLS está no Capítulo 10. Faltam "Use quando / Não use quando" e "Troca de arquitetura" deste capítulo. -->
