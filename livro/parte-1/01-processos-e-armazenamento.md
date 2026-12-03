# Capítulo 1 — Processos, memória e armazenamento

**Laboratório:** [`livro/labs/cap01-processos.sql`](../labs/cap01-processos.sql)

## Problema

Quando uma aplicação faz `INSERT`, o que de fato acontece entre a conexão de rede e o arquivo no disco? E por que um servidor com 2000 conexões ativas costuma ir mal, mesmo com CPU sobrando?

## Mecanismo

### Modelo de processos

O PostgreSQL não usa threads para atender conexões. Ele usa **um processo do sistema operacional por conexão**, chamado *backend*.

Um processo supervisor, o **postmaster**, aceita as conexões e cria um backend para cada uma. Além dos backends, existem processos de segundo plano:

| Processo | Função |
|---|---|
| `checkpointer` | Grava páginas sujas no disco e marca pontos de recuperação (capítulo 6). |
| `background writer` | Antecipa escritas de páginas sujas para liberar buffers. |
| `walwriter` | Descarrega o buffer de WAL no disco. |
| `autovacuum launcher` e workers | Limpam versões antigas de linhas (capítulo 9). |
| `archiver`, `walsender`, `logical replication` | Replicação e arquivamento (Parte II). |

Consequência prática: cada conexão custa memória e um processo. Isso é o motivo de pooling (capítulo 10) e de `max_connections` não ser um número para aumentar sem critério.

### Memória compartilhada

Todos os processos compartilham:

- **`shared_buffers`**: cache de páginas de 8 kB. O padrão é 128 MB, pequeno para servidores de produção.
- **WAL buffers**: buffer de escrita do log de transações.
- Estruturas de lock, de estatísticas e de transações.

O Postgres depende também do **cache do sistema operacional** (page cache). Por isso `effective_cache_size` informa ao planejador quanta memória total espera-se ter para cache, e não aloca nada.

### Páginas e tuplas

Uma tabela é um conjunto de arquivos no disco, divididos em **páginas de 8 kB**. Dentro de cada página, cada linha é uma **tupla** com um cabeçalho que contém, entre outros campos:

- `t_xmin`: ID da transação que criou a tupla;
- `t_xmax`: ID da transação que apagou ou atualizou a tupla (0 se ainda viva);
- `t_ctid`: posição física da tupla (página, item).

`UPDATE` não modifica a tupla no lugar. Ele marca a antiga com `t_xmax` e insere uma nova versão. É por isso que tabelas com muitas atualizações crescem (capítulo 2 e capítulo 9).

### TOAST

Valores que passam de cerca de 2 kB são comprimidos e/ou movidos para uma tabela auxiliar chamada **TOAST**. A tabela principal guarda só um ponteiro. Consequência: `SELECT *` com colunas grandes lê muito mais do disco do que `SELECT id`.

### Em PG18: I/O assíncrono

A partir do PostgreSQL 18, leituras e escritas podem ser feitas de forma assíncrona. O parâmetro `io_method` (padrão `worker`) controla a estratégia. *(PG17: não existe I/O assíncrono nesse modelo.)* Isso melhora scans grandes, mas não muda o modelo de processos.

## Laboratório

Execute [`cap01-processos.sql`](../labs/cap01-processos.sql). O script:

1. cria uma tabela pequena e mostra o arquivo físico;
2. inspeciona as tuplas da página 0 com `pageinspect`;
3. cria uma tabela com valor grande e mostra a tabela TOAST;
4. lista os processos em execução.

**Resultado esperado:** o `heap_page_items` mostra `t_xmax = 0` para todas as linhas, porque nada foi apagado. Depois de um `UPDATE`, você verá tuplas antigas com `t_xmax` preenchido (faça o teste no laboratório do capítulo 2).

## Trade-offs

- **Processo por conexão** isola falhas e simplifica o código, mas custa memória e troca de contexto. Com muitas conexões ociosas, o custo domina.
- **`shared_buffers` grande** reduz I/O de leitura, mas o Postgres depende do page cache do SO. Valores muito altos competem com o cache do SO e podem piorar o desempenho.
- **Tuplas imutáveis** tornam o MVCC simples e seguro para leitores, mas exigem limpeza contínua (capítulo 9).

## Armadilhas

- Aumentar `max_connections` para resolver lentidão. Isso costuma piorar a situação.
- Achar que `SELECT *` é barato quando há colunas TOAST grandes.
- Ignorar que um `UPDATE` em coluna não indexada ainda grava uma tupla nova inteira.

## Critérios de decisão

- Se a aplicação abre muitas conexões curtas, use um pooler (capítulo 10) antes de mexer em `max_connections`.
- Se uma tabela tem colunas grandes lidas com frequência, considere separar essas colunas ou selecionar só o necessário.
- Dimensione `shared_buffers` e `effective_cache_size` com base na memória real da máquina, não no padrão.
