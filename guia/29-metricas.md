---
titulo: De sinal qualitativo a métrica
parte: 7 — Decisões que sobrevivem à produção e ao time
capitulo: 29
status: esboço
---

# Capítulo 29 — De sinal qualitativo a métrica

```sql
CREATE EXTENSION IF NOT EXISTS pg_stat_statements;
SELECT query, calls, total_exec_time, mean_exec_time
FROM pg_stat_statements ORDER BY total_exec_time DESC LIMIT 10;
```

Acompanhe também sinais de banco: conexões aguardando, lock waits, deadlocks, replication lag e autovacuum em atraso.

<!-- Esboço: faltam "O erro comum", "Use quando / Não use quando" e "Troca de arquitetura". -->
