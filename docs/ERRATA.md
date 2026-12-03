# Errata — PostgreSQL Além do CRUD

Correções para o PDF em [`PostgreSQL_Alem_do_CRUD.pdf`](PostgreSQL_Alem_do_CRUD.pdf), enquanto o fonte do guia não está no repositório.

## Capítulo 10 — Segurança e RLS (página 24)

O exemplo da página 24 tem dois problemas:

1. `CREATE POLICY` aceita um único comando por política (`ALL`, `SELECT`, `INSERT`, `UPDATE` ou `DELETE`). `FOR INSERT, UPDATE` é erro de sintaxe.
2. A política de escrita não tem `USING`, então não restringe quais linhas existentes podem ser alteradas.

Versão corrigida:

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

- `NULLIF(..., '')` evita o erro de cast quando a variável é vazia. Sem tenant definido, a política não retorna linhas.
- A frase "o owner da tabela ignora RLS por padrão" só vale sem `FORCE ROW LEVEL SECURITY`. Com `FORCE`, o owner também fica sujeito à política. Superusuários e roles com `BYPASSRLS` continuam ignorando RLS.

## Capítulo 13 — Extensões (página 29)

`pgcrypto` não é necessário para gerar UUID. `gen_random_uuid()` está no núcleo do PostgreSQL desde a versão 13. Use `pgcrypto` apenas para criptografia.
