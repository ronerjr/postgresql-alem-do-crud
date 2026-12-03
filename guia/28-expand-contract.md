---
titulo: Expand-contract — migrando sem downtime
parte: 7 — Decisões que sobrevivem à produção e ao time
capitulo: 28
status: completo
---

# Capítulo 28 — Expand-contract: migrando sem downtime

1. **Expandir:** adicionar nova coluna, tabela ou índice sem remover a estrutura antiga.
2. **Compatibilizar:** a aplicação passa a escrever nos dois formatos, ou um backfill migra os dados em lotes.
3. **Migrar leitura:** consumidores passam a ler a nova estrutura.
4. **Validar:** comparar resultados e confirmar que o formato antigo não é mais usado.
5. **Contrair:** remover coluna, código ou índice antigo somente depois da transição.

```sql
ALTER TABLE clientes ADD COLUMN email_normalizado TEXT;
-- backfill em lotes via worker idempotente (ver templates/checklist-migration.md)
```

> **Atenção:** não execute o backfill como um `UPDATE` massivo único em tabelas grandes.
