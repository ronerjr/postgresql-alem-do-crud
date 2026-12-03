---
titulo: SQL, NoSQL e vetor — mas não tudo ao mesmo tempo
parte: 2 — Menos infraestrutura, mais inteligência
capitulo: 5
status: esboço
---

# Capítulo 5 — SQL, NoSQL e vetor — mas não tudo ao mesmo tempo

Com JSONB, Full-Text Search e a extensão `pgvector`, o Postgres pode ser relacional, documental e vetorial no mesmo motor — útil para RAG, busca semântica e recomendação.

## O erro comum

Achar que centralizar tudo é sempre certo, ignorando o ponto em que isso se torna gargalo, e esquecer o índice vetorial.

```sql
CREATE EXTENSION IF NOT EXISTS vector;

CREATE TABLE documentos (
   id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
   conteudo TEXT,
   embedding VECTOR(1536)
);

CREATE INDEX ON documentos USING hnsw (embedding vector_l2_ops);

SELECT conteudo FROM documentos
ORDER BY embedding <-> '[0.12,0.34,0.56]'
LIMIT 5;
```

> "Centralizar é ótimo até se tornar gargalo. O domínio da arquitetura está em reconhecer esse ponto."

<!-- Esboço: faltam "Use quando / Não use quando" e "Troca de arquitetura". -->
