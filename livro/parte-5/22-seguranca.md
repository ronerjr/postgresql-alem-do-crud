# Capítulo 22 — Segurança: roles, privilégios e RLS

**Laboratório:** [`livro/labs/cap22-seguranca-rls.sql`](../labs/cap22-seguranca-rls.sql) (verificado no PostgreSQL 18)

## Problema

Uma aplicação multi-tenant guarda pedidos de vários clientes na mesma tabela. Um `WHERE` esquecido em um endpoint expõe os dados de todos. Como garantir isolamento mesmo quando o código erra? E quem pode fazer o quê no banco?

## Mecanismo

### Roles e privilégios

No PostgreSQL, usuários e grupos são **roles**. Princípios:

- **Dono de objetos** (`OWNER`) tem todos os privilégios e, por padrão, ignora RLS. Não é a role da aplicação.
- **Role da aplicação** recebe só `SELECT`, `INSERT`, `UPDATE`, `DELETE` nas tabelas que usa.
- **Migrações** rodam com uma role separada, com DDL.
- **Superusuário** e roles com `BYPASSRLS` ignoram RLS. Nunca use nenhuma delas na aplicação.

Os laboratórios criam `cap22_dono` (dono), `cap22_app` (aplicação), e mostram a diferença.

### RLS: isolamento por linha no banco

Com RLS ativa, cada consulta passa pelas políticas. Uma política `USING` filtra leituras e alterações; `WITH CHECK` valida inserções e os novos valores de updates.

```sql
ALTER TABLE pedidos ENABLE ROW LEVEL SECURITY;
ALTER TABLE pedidos FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_isolation ON pedidos
  FOR ALL TO app
  USING      (tenant_id = NULLIF(current_setting('app.tenant_id', true), '')::uuid)
  WITH CHECK (tenant_id = NULLIF(current_setting('app.tenant_id', true), '')::uuid);
```

Pontos importantes:

- `CREATE POLICY` aceita um comando por política (`ALL`, `SELECT`, `INSERT`, `UPDATE` ou `DELETE`).
- `NULLIF(..., '')` evita erro de cast quando o contexto não foi definido. Sem tenant, zero linhas: falha segura.
- `FORCE ROW LEVEL SECURITY` faz o dono da tabela também ser filtrado.
- `set_config('app.tenant_id', valor, true)` é local à transação. Em pool de conexões, isso é essencial: a conexão volta ao pool sem contexto (capítulo 10).

Esta é a versão corrigida da política do guia de decisão (ver [`guia/10-seguranca-rls.md`](../../guia/10-seguranca-rls.md)). A versão anterior usava `FOR INSERT, UPDATE`, que não é sintaxe válida.

### RLS não substitui o filtro na aplicação

RLS é a última linha de defesa. A aplicação ainda deve filtrar por tenant, por clareza e por desempenho (o planejador usa o `WHERE` explícito para índices). A combinação dos dois é o que dá segurança e legibilidade.

### Auditoria

Triggers gravam mudanças em uma tabela de auditoria, com usuário e momento. Funciona, mas não captura leituras nem comandos. Para auditoria completa, a extensão `pgaudit` registra comandos e acessos, com configuração por classe de evento. Confirme disponibilidade no provedor (capítulo 18).

### Criptografia e segredos

- **Em trânsito**: TLS na conexão (`ssl = on`, `hostssl` no `pg_hba.conf`).
- **Em repouso**: criptografia do disco ou do volume, quase sempre tratada pelo provedor.
- **Colunas sensíveis**: `pgcrypto` para cifrar campos específicos, com chave fora do banco. Tenha em mente que a chave precisa ser gerenciada.
- **Senhas**: use `scram-sha-256`, nunca `md5` ou `trust` fora de desenvolvimento.

## Laboratório

Execute [`cap22-seguranca-rls.sql`](../labs/cap22-seguranca-rls.sql), como superusuário. Ele:

1. cria as roles de dono e de aplicação;
2. mostra que, sem RLS, a aplicação vê todos os pedidos;
3. ativa RLS com a política corrigida;
4. confirma que sem tenant a consulta retorna zero linhas;
5. confirma que o tenant 1 vê só os seus (2 pedidos, soma 300);
6. confirma que inserir para outro tenant falha com `violates row-level security policy`;
7. confirma que um `WHERE` explícito para outro tenant retorna zero;
8. confirma que o superusuário continua vendo tudo, e registra uma auditoria com trigger.

**Resultado esperado:** o erro da inserção cruzada é o comportamento correto. Os resultados das partes 4 e 5 batem com o esperado.

## Trade-offs

- **RLS** isola no banco, com custo de políticas mais complexas e de planos que precisam incluir o filtro (em geral, sem custo relevante quando há índice na coluna).
- **Banco por tenant** isola mais, com custo operacional alto (ver capítulo 20 e [`guia/24-rls-tenant.md`](../../guia/24-rls-tenant.md)).
- **Auditoria por trigger** é simples e local; **pgaudit** é completo, com custo de volume de log.
- **Criptografia de coluna** protege contra vazamento de backup, mas complica busca e índices.

## Armadilhas

- Conectar a aplicação como dono da tabela ou como superusuário. RLS deixa de valer.
- Confiar no `WHERE` da aplicação e não ativar RLS.
- `set_config` sem `true` (escopo de sessão) em pool. O contexto vaza para o próximo uso da conexão.
- Política sem `WITH CHECK`: a leitura é filtrada, mas o tenant pode inserir dados em outro tenant.
- Esquecer da política para o papel da migração ou de relatórios (que pode quebrar ou vazar).
- Chave de criptografia guardada no mesmo banco que os dados cifrados.

## Critérios de decisão

- Multi-tenant compartilhado: RLS com a role da aplicação, sem `BYPASSRLS`, com `set_config` local à transação.
- Exigência regulatória de isolamento total: avalie banco por tenant, com o custo registrado.
- Auditoria de acesso a dados sensíveis: pgaudit ou log de auditoria no provedor, com retenção definida.
- Teste as políticas com uma role de aplicação real, em um teste automatizado, a cada mudança de esquema.
