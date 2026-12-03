# Capítulo 3 — Locks, deadlocks e concorrência

**Laboratório:** [`livro/labs/cap03-locks.sql`](../labs/cap03-locks.sql) (use duas ou três sessões conforme a parte)

## Problema

MVCC resolve a maioria dos conflitos de leitura. Mas escritas ainda precisam de coordenação. Como duas transações que mexem no mesmo estoque se comportam? O que acontece com uma migração que altera uma tabela em produção? E como montar uma fila sem que os workers se atrapalhem?

## Mecanismo

### Dois tipos de lock

- **Locks de linha** são guardados no próprio cabeçalho da tupla (`xmax`). Quando uma transação altera uma linha, ela escreve seu ID em `xmax`. Outra transação que quiser alterar a mesma linha espera a primeira terminar. Esses locks não ocupam memória compartilhada por linha.
- **Locks de tabela** são registrados em memória compartilhada, em `pg_locks`. Existem oito modos, do mais leve ao mais pesado: `ACCESS SHARE` (`SELECT`), `ROW SHARE`, `ROW EXCLUSIVE` (`INSERT`, `UPDATE`, `DELETE`), `SHARE UPDATE EXCLUSIVE` (VACUUM, `CREATE INDEX CONCURRENTLY`), `SHARE`, `SHARE ROW EXCLUSIVE`, `EXCLUSIVE` e `ACCESS EXCLUSIVE` (`ALTER TABLE`, `DROP`, `TRUNCATE`, `VACUUM FULL`).

Dois modos entram em conflito conforme a tabela de compatibilidade. `ACCESS EXCLUSIVE` conflita com tudo, inclusive com `SELECT`.

### Locks de linha mais finos

`SELECT ... FOR UPDATE`, `FOR NO KEY UPDATE`, `FOR SHARE` e `FOR KEY SHARE` travam linhas para leitura seguida de escrita. `FOR NO KEY UPDATE` é mais leve: não bloqueia `FOR KEY SHARE`, que é o que as chaves estrangeiras usam. Isso reduz contenção em tabelas com muitas FKs.

Opções de espera:

- `NOWAIT`: falha imediatamente se a linha está travada;
- `SKIP LOCKED`: ignora linhas travadas e pega a próxima. É a base de filas no banco.

### Deadlock

Duas transações podem travar uma à outra: A tem a linha 1 e espera a 2; B tem a 2 e espera a 1. O Postgres detecta o ciclo após `deadlock_timeout` (padrão 1 s) e aborta uma das transações com `40P01`.

Deadlock não é bug. É consequência de ordens diferentes de bloqueio. A prevenção é travar sempre na mesma ordem.

### Advisory locks

São locks que a aplicação define com um número ou uma chave (`pg_advisory_lock(42)`). O Postgres não sabe o que eles protegem. Útil para exclusão mútua entre processos sem criar uma tabela de controle. Eles podem ser de sessão (liberados na desconexão) ou de transação.

## Laboratório

Execute [`cap03-locks.sql`](../labs/cap03-locks.sql). As partes são:

1. **Espera por linha:** B bloqueia até A commitar. `pg_blocking_pids` mostra quem bloqueia quem.
2. **Deadlock:** após um segundo, o Postgres aborta uma das transações.
3. **Fila com `SKIP LOCKED`:** dois workers pegam tarefas diferentes sem esperar.
4. **Migração perigosa:** um `ALTER TABLE` segura `ACCESS EXCLUSIVE`, e até um `SELECT` espera. Com `lock_timeout`, a migração falha rápido em vez de travar o serviço.
5. **Advisory lock:** exclusão mútua na aplicação.

**Resultado esperado:** a parte 4 é a que mais importa em produção. Veja no laboratório que o `SELECT` simples fica preso atrás de um `ALTER TABLE` ainda não commitado.

## Trade-offs

- **Locks de linha** são baratos e precisos, mas podem criar filas se muitas transações disputam a mesma linha (por exemplo, um contador global).
- **Locks de tabela** são simples de raciocinar, mas `ACCESS EXCLUSIVE` pode derrubar leituras. Mudanças de esquema exigem planejamento (capítulo 21).
- **Advisory locks** são rápidos e flexíveis, mas o banco não conhece a regra. Um processo que morre sem liberar pode deixar o lock preso se for de transação longa.

## Armadilhas

- `ALTER TABLE` sem `lock_timeout`. Ele espera o lock e enfileira todas as leituras atrás dele.
- Transação aberta com `SELECT ... FOR UPDATE` e chamada de rede no meio. A linha fica travada enquanto a API externa responde.
- Ordem de bloqueio inconsistente entre endpoints. Gera deadlock intermitente, difícil de reproduzir.
- `CREATE INDEX` sem `CONCURRENTLY` em tabela ativa. Ele pega `SHARE`, que bloqueia escritas.
- Fila com `SELECT ... FOR UPDATE` sem `SKIP LOCKED`. Os workers viram fila única.

## Critérios de decisão

- Se o problema é "dois processos disputam uma linha", prefira locks de linha com `FOR UPDATE` ou `SKIP LOCKED`.
- Se o problema é "só um processo deve rodar esta tarefa", considere advisory lock, ou uma linha de controle com status.
- Para qualquer DDL em produção, defina `lock_timeout` e um plano de retry.
- Para filas no Postgres, `SKIP LOCKED` é a solução adequada enquanto a vazão for moderada. Acima disso, avalie um broker dedicado (capítulo 20).
