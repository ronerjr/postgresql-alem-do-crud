---
titulo: Segurança não é apenas colocar senha no banco
parte: 4 — Confiabilidade e segurança desde o início
capitulo: 10
status: completo
---

# Capítulo 10 — Segurança não é apenas colocar senha no banco

Roles, privilégios granulares e Row-Level Security (RLS) protegem dados por linha, essencial em SaaS multi-tenant.

## O erro comum

Confiar apenas na aplicação para filtrar dados de cada cliente, ou ativar RLS sem cobrir escrita e sem considerar quem pode contorná-lo.

```sql
ALTER TABLE pedidos ENABLE ROW LEVEL SECURITY;
ALTER TABLE pedidos FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_isolation ON pedidos
  FOR ALL
  USING      (tenant_id = NULLIF(current_setting('app.tenant_id', true), '')::uuid)
  WITH CHECK (tenant_id = NULLIF(current_setting('app.tenant_id', true), '')::uuid);

BEGIN;
SELECT set_config('app.tenant_id', 'uuid-do-tenant', true);
SELECT * FROM pedidos;
COMMIT;
```

- `CREATE POLICY` aceita um único comando por política (`ALL`, `SELECT`, `INSERT`, `UPDATE` ou `DELETE`). Por isso a política acima usa `FOR ALL`, com `USING` para leitura e alteração e `WITH CHECK` para inserção e novos valores.
- `NULLIF(..., '')` evita o erro de cast quando a variável está vazia. Sem tenant definido, a política não retorna linhas.
- `FORCE ROW LEVEL SECURITY` faz o owner da tabela também ficar sujeito à política. Superusuários e roles com `BYPASSRLS` continuam ignorando RLS — por isso a aplicação nunca deve conectar com essas roles.
- Em pool de conexões, redefina o contexto do tenant a cada transação (o `set_config(..., true)` acima é local à transação).

> "Se a aplicação errar uma condição no WHERE, o RLS ainda pode impedir vazamento entre clientes."

**Caso contínuo — Aurora Marketplace:** a Aurora ativa RLS por `tenant_id` assim que assina o primeiro cliente enterprise, na Tração.
