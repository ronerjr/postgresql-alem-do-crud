# Laboratório do capítulo 13 — Sharding com Citus

**Arquivos:** [`citus/docker-compose.yml`](citus/docker-compose.yml) e [`cap13-citus.sql`](cap13-citus.sql)

Ambiente: um coordenador e dois workers, com `citusdata/citus:14.0` (PostgreSQL 18.1).

```bash
cd livro/labs
docker compose -f citus/docker-compose.yml up -d
docker compose -f citus/docker-compose.yml exec -T coordinator psql -U postgres -d postgres < cap13-citus.sql
docker compose -f citus/docker-compose.yml down
```

Resultados observados nesta revisão:

- consulta com `tenant_id` fixo: `Task Count: 1`, indo a um único worker;
- consulta sem a chave de distribuição: `Task Count: 32`;
- shards distribuídos em 16 para cada worker.
