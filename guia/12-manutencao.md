---
titulo: Manutenção contínua — autovacuum, estatísticas e conexões
parte: 4 — Confiabilidade e segurança desde o início
capitulo: 12
status: esboço
---

# Capítulo 12 — Manutenção contínua: autovacuum, estatísticas e conexões

PostgreSQL usa MVCC: `UPDATE` e `DELETE` não removem a versão antiga da linha imediatamente. Sem limpeza contínua, isso gera bloat e degradação silenciosa de performance.

```sql
SELECT relname, last_autovacuum, n_dead_tup
FROM pg_stat_user_tables
ORDER BY n_dead_tup DESC
LIMIT 10;
```

Use um pool (PgBouncer ou equivalente) entre a aplicação e o banco. Atenção ao combinar pool com RLS: em session pooling, uma conexão pode ser reutilizada entre tenants se o contexto não for redefinido a cada transação.

> "Escrever dados não é só inserir e atualizar; é garantir que vacuum, estatísticas e conexões acompanhem o ritmo do sistema."

<!-- Esboço: faltam "Use quando / Não use quando" e "Troca de arquitetura". -->
