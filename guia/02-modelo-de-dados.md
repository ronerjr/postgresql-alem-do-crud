---
titulo: O modelo de dados é uma decisão de produto
parte: 1 — Pensar PostgreSQL além das tabelas
capitulo: 2
status: completo
---

# Capítulo 2 — O modelo de dados é uma decisão de produto

A escolha entre normalizar em tabelas ou flexibilizar com JSONB, arrays e ENUM afeta velocidade de desenvolvimento, custo de manutenção e capacidade de evolução do sistema.

## O erro comum

Usar JSONB para tudo porque é rápido no início, sem pensar na consulta e indexação futura.

## Use quando

Os atributos variam muito entre registros ou vêm de fontes externas.

## Não use quando

O dado tem estrutura estável e você vai precisar de filtros, joins e relatórios recorrentes.

```sql
CREATE TABLE produtos (
   id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
   nome TEXT NOT NULL,
   atributos JSONB
);

CREATE INDEX idx_produtos_atributos ON produtos USING GIN (atributos);
```

> "JSONB é liberdade no início; sem critérios, vira legado estruturado no futuro."

**Caso contínuo — Aurora Marketplace:** atributos de produto (cor, tamanho, especificações) ficam em JSONB; preço, estoque e status ficam em colunas próprias porque entram em filtro e relatório todos os dias.
