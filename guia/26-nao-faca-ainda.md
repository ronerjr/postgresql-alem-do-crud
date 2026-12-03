---
titulo: Não faça ainda — o checklist do que evitar cedo demais
parte: 6 — O mapa de decisões de arquitetura
capitulo: 26
status: completo
---

# Capítulo 26 — Não faça ainda: o checklist do que evitar cedo demais

Boa parte do custo de arquitetura em startups não vem de decisões erradas, vem de decisões corretas tomadas cedo demais, antes de haver evidência real de necessidade.

| Tecnologia/decisão | Não adote ainda se... | Adote quando... |
|---|---|---|
| Redis | o cache atual ainda não compete com o banco por recursos. | precisar de TTL nativo, pub/sub ou throughput muito alto. |
| Elasticsearch | a busca atual do Postgres atende volume e relevância. | precisar de facetas complexas ou escala massiva. |
| Microserviços | a equipe é pequena e o domínio ainda muda com frequência. | houver times autônomos e gargalo comprovado. |
| Particionamento | o volume ainda é administrável com índice e VACUUM regular. | houver crescimento previsível e necessidade de retenção em lote. |
| Banco por tenant | RLS com schema compartilhado ainda atende segurança e escala. | houver exigência regulatória forte ou tenants muito desiguais. |
| Banco vetorial dedicado | pgvector com índice HNSW ainda atende latência e volume. | o volume de busca semântica justificar infraestrutura própria. |

> "A pergunta certa não é 'essa tecnologia resolve o problema?'. É 'eu já tenho o problema que ela resolve?'"

**Caso contínuo — Aurora Marketplace:** a Aurora só adota Elasticsearch e banco vetorial dedicado na fase de Escala — nos dois primeiros anos, Postgres resolveu ambos os casos sozinho.
