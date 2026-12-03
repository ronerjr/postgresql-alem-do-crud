# Capítulo 18 — Extensões: ganhos, riscos e suporte em provedores

**Laboratório:** [`livro/labs/cap18-verificar-extensoes.sql`](../labs/cap18-verificar-extensoes.sql) (somente leitura, pode rodar em produção)

## Problema

Uma extensão resolve um problema real, e agora ela faz parte da arquitetura. Ela é suportada pelo provedor? Quem é responsável por atualizá-la? O que acontece no próximo upgrade de versão do Postgres? E se o servidor de produção não a tem?

## Mecanismo

### O que é uma extensão

Uma extensão empacota tipos, funções, operadores, índices e, às vezes, bibliotecas em C carregadas pelo servidor. É instalada por banco com `CREATE EXTENSION`, e registrada em `pg_extension`. Ela tem versão própria, e atualizações são feitas com `ALTER EXTENSION ... UPDATE`.

Dois tipos de carregamento:

- **Por banco**: a maioria (pg_trgm, pgcrypto, citext). Basta `CREATE EXTENSION`.
- **Pré-carregada** (`shared_preload_libraries`): exige reinício do servidor. Exemplos: `pg_stat_statements`, `pg_cron`, `pgaudit`. Mudar isso em produção é uma janela de manutenção.

### Três camadas de suporte

1. **O binário existe no servidor?** Confirme em `pg_available_extensions`. Se não existe, nenhum `CREATE EXTENSION` funciona.
2. **O provedor oferece?** Gerenciados (RDS, Cloud SQL, Azure, Supabase e outros) mantêm uma lista. Uma extensão pode existir no PostgreSQL e não existir no provedor.
3. **Qual versão e com quais limitações?** Algumas extensões têm funções desabilitadas no provedor, como acesso ao sistema de arquivos.

### Riscos

- **Bloqueio por provedor**: depender de uma extensão que só existe em um provedor dificulta a migração.
- **Upgrade**: uma nova versão do Postgres pode exigir nova versão da extensão. Planeje junto com o upgrade (capítulo 21).
- **Segurança**: extensões são código executado no servidor. Restrinja quem pode instalar (`CREATE` em schema e `superuser`, dependendo do provedor).
- **Licença**: algumas extensões têm licenças que restringem uso comercial ou exigem edição paga.
- **Abandono**: extensão sem manutenção ativa vira dívida técnica.

### Inventário

Mantenha um registro de extensões aprovadas: nome, versão, finalidade, dono, bancos onde está instalada e provedor que a oferece. O script de laboratório gera a base desse registro.

## Laboratório

Execute [`cap18-verificar-extensoes.sql`](../labs/cap18-verificar-extensoes.sql). Ele lista:

1. extensões disponíveis no servidor, com versão instalada;
2. extensões já instaladas no banco atual;
3. bibliotecas pré-carregadas;
4. o dono do banco, para governança.

**Resultado esperado:** `pg_available_extensions` mostra o que está disponível. Uma extensão listada como disponível, mas com `installed_version` nula, pode ser instalada com `CREATE EXTENSION`.

## Trade-offs

- **Usar extensão** economiza um sistema e simplifica a arquitetura. Custa dependência, upgrade e risco de provedor.
- **Não usar extensão** mantém o sistema portável, ao custo de implementar ou operar outra peça.
- **Pré-carregar** dá acesso a recursos de servidor (monitoramento, agendamento), ao custo de reinício para mudar.

## Armadilhas

- Instalar extensão em produção sem testar no mesmo provedor e versão.
- Descobrir no upgrade que a extensão não tem versão compatível.
- Achar que `shared_preload_libraries` pode ser alterado sem reinício.
- Dar `CREATE` em schema público a qualquer role. Isso permite instalar código arbitrário.
- Não registrar a extensão. Quando ela precisa de upgrade, ninguém sabe onde está.

## Critérios de decisão

- Antes de adotar uma extensão, verifique: o provedor oferece? Está ativa na versão que você usa? Tem manutenção e licença compatível?
- Teste upgrade de versão maior com a extensão instalada, em ambiente de homologação.
- Prefira extensões de larga adoção e manutenção ativa para dados críticos.
- Mantenha o inventário atualizado e revisado junto com as ADRs (capítulo 25).
