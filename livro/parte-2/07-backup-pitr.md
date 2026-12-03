# Capítulo 7 — Backup, PITR e restauração

**Laboratório:** [`livro/labs/cap07-backup.sh`](../labs/cap07-backup.sh) (backup lógico, restauração e validação; backup físico)

## Problema

"Temos backup" não responde à pergunta que importa: **quanto dado perdemos e quanto tempo leva para voltar?** Um arquivo de backup que nunca foi restaurado é uma suposição. Este capítulo trata das duas famílias de backup do Postgres e de como definir RPO e RTO.

## Mecanismo

### Backup lógico: `pg_dump`

`pg_dump` lê o banco pelo protocolo SQL e gera comandos (ou um formato binário, `-Fc`) para recriar schema e dados. Características:

- Portável entre versões maiores e entre arquiteturas.
- Permite restaurar um único schema ou tabela (`pg_restore -t`).
- Gera um snapshot consistente da data em que começou, dentro de uma transação de leitura.
- Lento para bancos grandes: o tempo cresce com o volume de dados, e o índice é recriado na restauração.

### Backup físico: `pg_basebackup` e WAL

`pg_basebackup` copia os arquivos de dados do cluster enquanto o servidor está em uso. Com `-X stream`, ele também copia o WAL gerado durante a cópia, para que o backup seja consistente ao ser restaurado.

Um backup físico sozinho restaura até o momento em que foi tirado. Para ir a um ponto específico, é preciso o **WAL arquivado** depois dele. Essa combinação é o **PITR** (Point-In-Time Recovery).

### PITR

Pré-requisitos no servidor de produção:

```conf
wal_level = replica
archive_mode = on
archive_command = 'test ! -f /archive/%f && cp %p /archive/%f'
```

Procedimento de restauração (resumo):

1. Restaure o último backup físico em um diretório novo.
2. Crie `recovery.signal` no diretório de dados.
3. Configure o ponto de parada e o caminho do WAL arquivado:

```conf
restore_command = 'cp /archive/%f %p'
recovery_target_time = '2026-06-10 14:32:00+00'
recovery_target_action = 'promote'
```

4. Inicie o servidor. Ele reaplica o WAL até o alvo e promove-se a primário.

`recovery_target_time` pode ser substituído por `recovery_target_lsn`, `recovery_target_xid` ou `recovery_target_name` (ponto criado com `pg_create_restore_point()`).

### RPO e RTO

- **RPO** (Recovery Point Objective): quanto dado, em tempo, pode ser perdido. Com backup diário, RPO é até 24 horas. Com WAL arquivado continuamente, RPO é de alguns segundos a minutos (o intervalo de `archive_timeout`).
- **RTO** (Recovery Time Objective): quanto tempo leva para voltar. Depende do tamanho do backup, da velocidade de I/O e da quantidade de WAL a reaplicar.

Você não escolhe RPO e RTO arbitrariamente: escolhe a combinação de ferramentas que atende ao que o negócio aceita, e mede se ela atende.

## Laboratório

Execute [`cap07-backup.sh`](../labs/cap07-backup.sh) com o contêiner no ar. O script:

1. cria 10 mil clientes;
2. gera um dump `-Fc` e mede o tamanho;
3. restaura em um banco separado;
4. compara contagem e soma das duas bases;
5. tira um backup físico com `pg_basebackup -X stream`;
6. limpa o ambiente.

**Resultado esperado:** `OK: restauração confere.` e `backup_label` com o LSN inicial do backup.

O PITR completo exige reiniciar o servidor com `archive_mode` ligado e mais um diretório de arquivamento. Ele não cabe em um script de laboratório simples. O procedimento está descrito acima para ser executado em um ambiente de teste dedicado.

## Trade-offs

| Estratégia | RPO | RTO | Custo operacional |
|---|---|---|---|
| `pg_dump` diário | até 24 h | proporcional ao tamanho | baixo |
| Backup físico diário sem WAL | até 24 h | menor que dump em bases grandes | médio |
| Backup físico + WAL arquivado (PITR) | segundos a minutos | menor, mas exige procedimento | alto |
| Réplica quente (capítulo 8) | quase zero | minutos (promoção) | alto |

Réplica não é backup: um `DELETE` acidental é replicado. Backup precisa de histórico.

## Armadilhas

- Backup que nunca foi restaurado. A restauração é a única prova de que o backup funciona.
- Guardar o backup no mesmo disco e na mesma região do banco.
- Restaurar sem validar: contagem, somas de controle e uma consulta de negócio conhecida.
- Arquivar WAL com `archive_command` que falha em silêncio. Sem WAL arquivado, o PITR para de funcionar, e ninguém percebe até precisar.
- Achar que `pg_dump` garante consistência entre bancos diferentes. Ele é consistente por banco.
- Usar `pg_dump` como estratégia principal em bases de centenas de GB, com RTO de horas.

## Critérios de decisão

- Defina RPO e RTO por sistema, com o negócio, antes de escolher a ferramenta.
- Para bases pequenas e RPO de um dia, `pg_dump` pode bastar.
- Para RPO de minutos, backup físico com WAL arquivado é o mínimo.
- Para RTO de minutos, combine PITR com réplica (capítulo 8).
- Agende e registre um teste de restauração. Sem teste, o backup não conta para o RTO.
