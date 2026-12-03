---
titulo: Antes de adicionar Redis, veja se você realmente precisa dele
parte: 2 — Menos infraestrutura, mais inteligência
capitulo: 3
status: completo
---

# Capítulo 3 — Antes de adicionar Redis, veja se você realmente precisa dele

Tabelas UNLOGGED não passam pelo WAL, o que acelera escrita — ao custo de poderem perder dados em crash e não serem replicadas em streaming replication.

## O erro comum

Adicionar Redis à arquitetura assim que surge a primeira necessidade de cache, sem avaliar se o Postgres já resolve.

## Use quando

O dado é descartável, a carga é moderada e você quer evitar mais uma peça de infraestrutura.

## Não use quando

Você precisa de TTL nativo, pub/sub, throughput altíssimo ou latência de microssegundos.

```sql
CREATE UNLOGGED TABLE api_cache (
   cache_key TEXT PRIMARY KEY,
   payload JSONB NOT NULL,
   expires_at TIMESTAMPTZ NOT NULL DEFAULT now() + interval '10 minutes'
);
CREATE INDEX api_cache_expires_idx ON api_cache (expires_at);

SELECT payload FROM api_cache
WHERE cache_key = 'produto:123' AND expires_at > now();

DELETE FROM api_cache WHERE expires_at <= now();
```

> "Uma tabela UNLOGGED não é Redis, mas pode evitar Redis prematuro."

**Caso contínuo — Aurora Marketplace:** no MVP a Aurora usa UNLOGGED para cache de catálogo. Só migra para Redis na Tração, quando o cache passa a competir por I/O com pedidos.
