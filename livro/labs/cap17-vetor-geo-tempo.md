# Laboratório do capítulo 17 — pgvector e PostGIS

**Arquivos:** [`extensoes/docker-compose.yml`](extensoes/docker-compose.yml), [`cap17-pgvector.sql`](cap17-pgvector.sql) e [`cap17-postgis.sql`](cap17-postgis.sql)

Imagens: `pgvector/pgvector:pg18` (porta 5436) e `postgis/postgis:18-3.6` (porta 5437).

```bash
cd livro/labs
docker compose -f extensoes/docker-compose.yml up -d
docker compose -f extensoes/docker-compose.yml exec -T vetor psql -U postgres -d lab < cap17-pgvector.sql
docker compose -f extensoes/docker-compose.yml exec -T geo psql -U postgres -d lab < cap17-postgis.sql
docker compose -f extensoes/docker-compose.yml down
```

Resultados observados nesta revisão:

- pgvector: busca exata com 50 mil vetores de 128 dimensões leva cerca de 15 ms (sequential scan); com HNSW, o plano usa `Index Scan using docs_grande_hnsw`.
- PostGIS: `ST_DWithin` a 3 km retorna Centro e Paulista; o Interior fica fora.
