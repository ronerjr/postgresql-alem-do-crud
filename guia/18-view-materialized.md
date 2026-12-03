---
titulo: View vs. materialized view vs. tabela de leitura
parte: 6 — O mapa de decisões de arquitetura
capitulo: 18
status: esboço
---

# Capítulo 18 — View vs. materialized view vs. tabela de leitura

- **View:** sempre lê dados atuais; ótima para simplificar consultas.
- **Materialized view:** persiste o resultado; excelente para relatórios caros com defasagem aceitável.
- **Tabela de leitura / projeção:** adequada quando você precisa controlar atualização, histórico, índices e alto volume de leitura.

```sql
CREATE UNIQUE INDEX idx_relatorio_vendas_pk ON relatorio_vendas (id);
REFRESH MATERIALIZED VIEW CONCURRENTLY relatorio_vendas;
```

<!-- Esboço: faltam "Use quando / Não use quando" e "Troca de arquitetura". -->
