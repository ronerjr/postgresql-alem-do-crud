# Capítulo 10 — Conexões, pooling e timeouts

**Laboratório:** [`livro/labs/cap10-conexoes.sql`](../labs/cap10-conexoes.sql)

## Problema

A aplicação sobe mais instâncias, o tráfego aumenta, e de repente o banco recusa conexões com `too many clients already`. Ou o banco está ocioso e as requisições ficam lentas. Ou uma transação esquecida trava uma tabela inteira. Como dimensionar conexões e o que fazer com elas?

## Mecanismo

### Por que conexões custam caro

Cada conexão é um processo do sistema operacional com:

- memória própria (`work_mem` por operação, buffers de sessão, catálogo em cache);
- um slot dentro de `max_connections`;
- estado de transação, locks e snapshot, se estiver em transação.

Abrir uma conexão também custa: autenticação, criação do processo e carga de caches. Por isso, aplicações que abrem uma conexão por requisição são lentas e frágeis.

Mais conexões **não** são mais capacidade. Quando há mais conexões ativas do que núcleos de CPU, elas disputam tempo de processador e aumentam a troca de contexto. A vazão cai. Um número típico que funciona bem para muitas cargas é algo como duas a quatro vezes o número de núcleos, mas o valor certo se mede, não se chuta.

### Estados de uma conexão

| Estado | Significado | Risco |
|---|---|---|
| `active` | executando consulta | nenhum, se for curto |
| `idle` | conectada e sem trabalho | ocupa slot e memória |
| `idle in transaction` | dentro de transação, sem comando | **segura locks e impede VACUUM** |

`idle in transaction` é o estado mais perigoso. Geralmente vem de código que abre transação, faz uma chamada de rede externa e só depois commita.

### Timeouts

Três parâmetros protegem o banco de conexões e consultas descontroladas:

- `idle_in_transaction_session_timeout`: encerra a conexão que ficou ociosa dentro de transação além do limite;
- `statement_timeout`: cancela consultas que passam do limite;
- `lock_timeout`: desiste de esperar um lock (capítulo 3).

Eles devem ser configurados por papel da aplicação, para não afetar jobs longos administrativos.

### Pooling

Um **pool** mantém um conjunto pequeno de conexões reais com o banco e as empresta para as requisições. Há duas camadas possíveis:

- **Pool na aplicação** (HikariCP, pgxpool, SQLAlchemy pool): reduz o custo de abrir conexões dentro de cada instância.
- **Pooler externo** (PgBouncer, pgcat): agrega conexões de todas as instâncias em um número fixo de conexões reais.

Modos do PgBouncer:

| Modo | Conexão devolvida ao pool | Limitações |
|---|---|---|
| `session` | ao desconectar o cliente | pouco ganho de agregação |
| `transaction` | ao fim de cada transação | estado de sessão não sobrevive entre transações |
| `statement` | ao fim de cada comando | sem transações multi-comando |

O modo `transaction` é o mais usado. Ele dá o maior ganho, mas quebra qualquer coisa que dependa de estado de sessão: `SET` sem `LOCAL`, prepared statements nomeados (dependendo da versão e configuração), advisory locks de sessão e variáveis de contexto como as usadas por RLS (capítulo 22). Para RLS, use `set_config(..., true)` dentro de cada transação.

## Laboratório

Execute [`cap10-conexoes.sql`](../labs/cap10-conexoes.sql):

1. Mostra o estado das conexões em `pg_stat_activity`.
2. Demonstra `idle_in_transaction_session_timeout`: a transação ociosa é encerrada.
3. Demonstra `statement_timeout`: `pg_sleep(5)` é cancelado em 2 segundos.
4. Mostra o contador de conexões ativas e ociosas em transação.
5. Descreve a configuração do PgBouncer em modo `transaction`.

**Resultado esperado:** os erros de timeout aparecem nas partes 2 e 3, com as mensagens indicadas no script. Essa é a proteção funcionando.

## Trade-offs

- **Pool grande** aceita mais concorrência, mas consome memória e CPU, e piora a vazão quando satura.
- **Pool pequeno** protege o banco, mas enfileira requisições na aplicação. Isso aumenta a latência percebida.
- **Pooler em modo `transaction`** agrega muitas conexões de clientes com pouco custo, mas limita o uso de estado de sessão.
- **Timeouts agressivos** protegem o banco, mas podem cancelar trabalho legítimo. Defina por papel e por tipo de operação.

## Armadilhas

- Aumentar `max_connections` para resolver "too many clients". Isso costuma piorar a situação.
- Abrir conexão por requisição sem pool.
- Transação aberta esperando uma API externa (`idle in transaction`).
- Usar PgBouncer em modo `transaction` com código que depende de `SET` ou de advisory lock de sessão, e só descobrir em produção.
- Achar que o gargalo é o banco quando a fila está no pool da própria aplicação.
- Não ter `statement_timeout` em nenhum papel de aplicação.

## Critérios de decisão

- Dimensione o pool pelo número de núcleos e pela carga medida, não pelo número de instâncias da aplicação.
- Se muitas instâncias abrem conexões, adicione um pooler externo antes de aumentar `max_connections`.
- Configure `idle_in_transaction_session_timeout`, `statement_timeout` e `lock_timeout` para o papel da aplicação.
- Antes de adotar PgBouncer em `transaction`, audite o código por dependências de estado de sessão.
