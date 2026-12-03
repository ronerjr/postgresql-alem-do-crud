# Capítulo 8 — Replicação física, lag e consistência de leitura

**Laboratório:** [`livro/labs/cap08-replicacao.sql`](../labs/cap08-replicacao.sql) com o ambiente de [`livro/labs/replicacao/`](../labs/replicacao/docker-compose.yml)

## Problema

Um primário só é uma boa base de disponibilidade se existir outra cópia pronta para assumir. Mas uma réplica está sempre um pouco atrás. O que a aplicação pode ler dela sem enganar o usuário? E o que acontece com os dados se o primário cair logo depois de confirmar um commit?

## Mecanismo

### Replicação física por streaming

A réplica recebe o WAL do primário (`walsender` no primário, `walreceiver` na réplica) e o reaplica página a página. Ela é uma cópia byte a byte do cluster. Três consequências:

- A réplica é o cluster inteiro: todos os bancos, todas as tabelas, mesma versão principal.
- Ela é somente leitura (`hot_standby = on` permite consultas).
- Não é possível replicar só uma tabela ou um banco por esse mecanismo.

### Lag

O atraso tem três componentes, visíveis em `pg_stat_replication`:

| Campo | O que mede |
|---|---|
| `write_lag` | Tempo até a réplica escrever o WAL recebido em disco |
| `flush_lag` | Tempo até o WAL estar persistido na réplica |
| `replay_lag` | Tempo até a réplica aplicar o WAL nas páginas (o que a leitura vê) |

Lag cresce quando a réplica não acompanha o volume de WAL: disco lento, consulta longa na réplica bloqueando o replay (conflitos com `VACUUM`), ou rede saturada.

### Síncrona e assíncrona

- **Assíncrona** (padrão): o primário confirma o `COMMIT` sem esperar a réplica. Se o primário cair, as últimas transações confirmadas podem não existir na réplica promovida.
- **Síncrona**: `synchronous_standby_names` faz o primário esperar a confirmação de uma ou mais réplicas. O `COMMIT` fica mais lento, e a perda de dados em failover some, mas a disponibilidade cai se a réplica síncrona cair (a menos que existam mais candidatas).

`synchronous_commit` decide o nível da espera: `remote_write` (gravada na réplica), `on` (persistida), `remote_apply` (aplicada, visível para leitura imediata).

### Leitura em réplica e consistência

Uma réplica assíncrona pode estar atrasada. Se o usuário cria um pedido e a página seguinte lê a réplica, o pedido pode não aparecer. Isso é o problema de **read-your-writes**.

Opções:

- Ler do primário logo após escrever (por sessão ou por tempo, por exemplo 2 segundos).
- Usar `synchronous_commit = remote_apply` para as escritas que exigem leitura imediata, aceitando a latência.
- Passar o LSN do commit para a aplicação e esperar a réplica chegar nele (`pg_wal_lsn_diff` ou `pg_last_wal_replay_lsn()`).

O capítulo 12 trata o tema de consistência de leitura com mais detalhe.

### Slots de replicação

Um slot garante que o primário não descarte WAL que um consumidor ainda não leu. Isso protege a réplica de ficar para trás, mas tem um custo: se o consumidor para e o slot fica inativo, o `pg_wal` cresce sem limite. É a causa mais comum de disco cheio em produção.

### Replicação lógica

Existe também replicação **lógica** (publicações e assinaturas), que replica mudanças de tabelas selecionadas e permite versões diferentes e replicação parcial. Exige `wal_level = logical` (capítulo 6). Não cobre DDL nem sequências automaticamente. Não é tema deste capítulo, mas é a base de muitas migrações sem downtime (capítulo 21).

## Laboratório

1. Suba o ambiente:

```bash
docker compose -f livro/labs/replicacao/docker-compose.yml up -d
```

2. A réplica faz `pg_basebackup` do primário na primeira subida e inicia em modo standby.
3. Execute a Parte 1 e a Parte 2 de [`cap08-replicacao.sql`](../labs/cap08-replicacao.sql) no primário.
4. Na réplica, confirme `pg_is_in_recovery() = true` e tente um `INSERT`. Ele falha com `read-only transaction`.

**Resultado esperado:** `pg_stat_replication` mostra o standby em `streaming`. A réplica tem os 100 mil registros após o replay.

## Trade-offs

- **Assíncrona:** baixa latência de escrita, pode perder as últimas transações num failover.
- **Síncrona:** perda zero em failover, latência e risco de indisponibilidade maiores.
- **Mais réplicas:** mais leitura e mais disponibilidade, mais WAL a enviar e mais custo.
- **Réplica para leitura:** descarrega o primário, mas introduz atraso e conflitos.

## Armadilhas

- Assumir que réplica é backup. `DELETE` acidental é replicado em segundos. Use backup com histórico (capítulo 7).
- Escrever na réplica "por enquanto" ao configurar um failover. Ela para de receber WAL e os dados divergem.
- Slot inativo esquecido. Cresce `pg_wal` até encher o disco.
- Consulta longa na réplica cancelada por conflito de replay. Ajuste `max_standby_streaming_delay` conscientemente.
- Não testar failover. Promover uma réplica pela primeira vez durante um incidente é a pior hora.

## Critérios de decisão

- Para disponibilidade, uma réplica assíncrona com failover testado cobre a maioria dos casos. Use síncrona só se a perda de nenhum commit for requisito.
- Para leitura, use réplica para relatórios e consultas tolerantes a atraso. Leitura pós-escrita vai ao primário ou usa LSN.
- Monitore `replay_lag` e o tamanho de `pg_wal` com alertas.
- Documente o procedimento de promoção e teste-o pelo menos uma vez por trimestre.
