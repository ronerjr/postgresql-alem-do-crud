---
titulo: Busca inteligente sem Elasticsearch
parte: 2 — Menos infraestrutura, mais inteligência
capitulo: 4
status: completo
---

# Capítulo 4 — Busca inteligente sem Elasticsearch

O Postgres tem Full-Text Search nativo: tokenização, normalização, dicionários por idioma e ranking, além de `pg_trgm` para similaridade e autocomplete.

## O erro comum

Adicionar Elasticsearch para uma busca simples que o Postgres resolveria nativamente.

```sql
ALTER TABLE artigos ADD COLUMN busca tsvector
GENERATED ALWAYS AS (
  to_tsvector('portuguese',
    coalesce(titulo, '') || ' ' || coalesce(conteudo, ''))
) STORED;

CREATE INDEX idx_artigos_busca ON artigos USING GIN (busca);

SELECT titulo FROM artigos
WHERE busca @@ websearch_to_tsquery('portuguese', 'postgresql performance');
```

Use `coalesce()` para evitar que um campo nulo esvazie o vetor de busca inteiro. Prefira `websearch_to_tsquery` para entradas de texto livre do usuário.

> "Antes de criar uma segunda base de dados para busca, valide a busca nativa do PostgreSQL."

**Caso contínuo — Aurora Marketplace:** a busca de produtos usa FTS + `pg_trgm` até a escala; facetas avançadas só entram na fase de Escala.

<!-- Esboço: falta a seção "Use quando / Não use quando" e "Troca de arquitetura". -->
