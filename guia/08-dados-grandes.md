---
titulo: Dados grandes não exigem banco novo, exigem estratégia
parte: 3 — Performance que não nasce de achismo
capitulo: 8
status: esboço
---

# Capítulo 8 — Dados grandes não exigem banco novo, exigem estratégia

Particionamento, índices BRIN e materialized views resolvem volume sem trocar de tecnologia.

```sql
CREATE TABLE eventos (
  id BIGSERIAL,
  criado_em TIMESTAMPTZ NOT NULL,
  payload JSONB,
  PRIMARY KEY (id, criado_em)
) PARTITION BY RANGE (criado_em);

CREATE TABLE eventos_2026_01 PARTITION OF eventos
FOR VALUES FROM ('2026-01-01') TO ('2026-02-01');
```

Em tabelas particionadas por `RANGE`, a coluna de particionamento precisa fazer parte de qualquer chave primária ou constraint única.

> "Particionamento resolve volume e manutenção — não uma query mal escrita."

**Caso contínuo — Aurora Marketplace:** a Aurora particiona a tabela de eventos de pedidos por mês só na fase de Escala, quando o volume mensal passa a exigir retenção e exclusão em lote.

<!-- Esboço: faltam "O erro comum", "Use quando / Não use quando" e "Troca de arquitetura". -->
