# Capítulo 6 — WAL, checkpoints e durabilidade

**Laboratório:** [`livro/labs/cap06-wal.sql`](../labs/cap06-wal.sql)

## Problema

Você recebe `COMMIT` e a aplicação considera o dado salvo. Se o servidor cair um milissegundo depois, o dado sobrevive? Quanto custa essa garantia? E por que o disco de log cresce mesmo quando as tabelas não?

## Mecanismo

### Write-Ahead Log

Toda alteração em uma página de dados é descrita primeiro em um registro de **WAL** (Write-Ahead Log), gravado de forma sequencial em `pg_wal/`. Só depois a página é modificada em memória. A regra é: **o registro de log vai ao disco antes da página que ele descreve**.

Por que isso importa:

- Escrita sequencial no WAL é muito mais barata que escrever páginas espalhadas pela tabela.
- Após um crash, o Postgres reaplica (REDO) os registros desde o último checkpoint. Páginas que não chegaram ao disco são reconstruídas a partir do log.
- Replicação física e backup PITR são, no fundo, transporte e aplicação desse mesmo fluxo (capítulos 7 e 8).

O LSN (Log Sequence Number) é a posição no WAL. `pg_current_wal_lsn()` mostra onde o log está agora, e `pg_wal_lsn_diff()` calcula quantos bytes foram gerados entre dois pontos.

### Durabilidade e `synchronous_commit`

Com `synchronous_commit = on` (padrão), o `COMMIT` só retorna depois que o registro de commit está no disco (`fsync`). Isso dá durabilidade: se a aplicação recebeu sucesso, o dado sobrevive a um crash.

Há níveis intermediários. `remote_write` e `remote_apply` existem para replicação síncrona (capítulo 8). `off` retorna o `COMMIT` antes do fsync. Em crash, as últimas transações confirmadas podem se perder, mas o banco fica consistente. Isso é uma escolha deliberada de desempenho, por transação ou por sessão.

`fsync` e `full_page_writes` são controles mais baixos. **Desligar `fsync` pode corromper o banco.** Não é uma opção de desempenho.

### Checkpoints

Um checkpoint grava no disco todas as páginas sujas que o WAL já descreveu e marca um ponto a partir do qual a recuperação começa. Dois gatilhos:

- **Tempo:** `checkpoint_timeout` (padrão 5 min). É o caso normal (`num_timed`).
- **Volume:** quando o WAL acumulado passa de `max_wal_size` (padrão 1 GB). São os checkpoints `requested` em `pg_stat_checkpointer`.

Checkpoints muito frequentes causam picos de I/O. Muito espaçados aumentam o tempo de recuperação após crash e o volume de WAL retido.

### Full-page writes

Após um checkpoint, a primeira modificação de cada página grava a página inteira no WAL (`full_page_writes = on`). Isso protege contra escritas parciais: uma página de 8 kB pode ser gravada pela metade durante um crash. Por isso, logo após um checkpoint, o WAL cresce mais.

## Laboratório

Execute [`cap06-wal.sql`](../labs/cap06-wal.sql):

1. **Volume de WAL:** a inserção de 50 mil linhas gera WAL proporcional.
2. **`synchronous_commit`:** 500 commits com `on` e 500 com `off`, medidos com `\timing`. O `\gexec` faz cada `INSERT` virar uma transação separada.
3. **Checkpoints:** `CHECKPOINT` manual incrementa `num_requested`.
4. **Recuperação:** como observar REDO nos logs.

**Resultado esperado:** 2b é mais rápido que 2a. A diferença depende do disco. Em uma execução de teste no contêiner local com PostgreSQL 18, a média por commit foi de cerca de 0,34 ms com `synchronous_commit = on` e de cerca de 0,05 ms com `off`. Em SSD com cache de escrita, a diferença tende a ser menor; em disco lento, maior.

## Trade-offs

- **`synchronous_commit = on`:** durabilidade total ao custo de latência por commit.
- **`synchronous_commit = off`:** menor latência, perda possível das últimas transações em crash. Aceitável para dado que pode ser recalculado, inaceitável para pagamento.
- **`max_wal_size` alto:** checkpoints mais espaçados, menos I/O de pico, mais tempo de recuperação e mais disco para `pg_wal`.
- **`wal_level = logical`:** habilita replicação lógica, mas grava mais informação no WAL.

## Armadilhas

- Desligar `fsync` ou `full_page_writes` para "ganhar desempenho" em produção.
- Disco de `pg_wal` pequeno. Se ele enche, o Postgres para de aceitar escritas.
- Confiar em `synchronous_commit = off` para dados financeiros ou de autenticação.
- Não monitorar `num_requested`. Checkpoints forçados por volume são sinal de `max_wal_size` mal dimensionado.
- Esquecer de que replicação ou um slot de replicação inativo retém WAL indefinidamente.

## Critérios de decisão

- Para dado que não pode ser perdido, mantenha `synchronous_commit = on`. Para escritas de baixo valor em alto volume (métricas, logs de cache), considere `off` por transação, não global.
- Dimensione `max_wal_size` para que checkpoints sejam predominantemente `timed`.
- Monitore o tamanho de `pg_wal` e alerte antes de o disco encher.
- Antes de mudar qualquer parâmetro de durabilidade, decida qual perda de dados é aceitável em crash e escreva isso em um ADR.
