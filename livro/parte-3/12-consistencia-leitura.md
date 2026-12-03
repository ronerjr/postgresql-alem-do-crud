# Capítulo 12 — Consistência de leitura com réplicas

**Laboratório:** [`livro/labs/cap12-leitura-replica.sql`](../labs/cap12-leitura-replica.sql) (usa o ambiente de [`livro/labs/replicacao/`](../labs/replicacao/docker-compose.yml) do capítulo 8)

## Problema

Você escreveu um pedido no primário e redirecionou a leitura para uma réplica, para aliviar o primário. O usuário clica em "Meus pedidos" e o pedido não aparece. Ele tenta de novo, aparece, e a confiança cai. O que aconteceu, e como garantir que o usuário veja o que acabou de escrever sem levar tudo de volta ao primário?

## Mecanismo

### O atraso é uma janela, não um estado

Uma réplica assíncrona está sempre um pouco atrás (capítulo 8). A janela é o `replay_lag`. Dentro dessa janela, uma leitura pode ver o estado anterior. Fora dela, vê o novo estado. Qualquer desenho de leitura em réplica precisa responder: **o que acontece se a leitura cair dentro da janela?**

### Garantias que o usuário percebe

| Garantia | O que significa | Como obter |
|---|---|---|
| **Read-your-writes** | Quem escreveu enxerga a própria escrita | LSN da escrita, ou leitura do primário por um tempo |
| **Monotonic reads** | Leituras sucessivas do mesmo usuário não voltam no tempo | Fixar a réplica da sessão, ou comparar LSN |
| **Consistent prefix** | Ver escritas na ordem em que aconteceram | Mesma réplica para a mesma sequência de leituras |

Réplicas assíncronas, em geral, garantem apenas consistent prefix por sessão, se a sessão ficar na mesma réplica. Read-your-writes exige cuidado extra.

### Técnica 1: LSN como token

Após o `COMMIT`, a aplicação captura `pg_current_wal_lsn()` (ou o LSN do commit) e devolve esse valor ao cliente, em um cookie ou token. Na leitura seguinte, a aplicação envia esse LSN, e a réplica só responde quando `pg_last_wal_replay_lsn()` já o alcançou. Se não alcançou, lê do primário ou aguarda.

```sql
-- Primário, após COMMIT
SELECT pg_current_wal_lsn();          -- ex.: 0/421B640

-- Réplica, antes de responder a leitura
SELECT pg_last_wal_replay_lsn() >= '0/421B640'::pg_lsn AS pronta;
```

Essa técnica é barata e exata. O custo é guardar o LSN por sessão e checar antes de ler.

### Técnica 2: leitura do primário por janela

Depois de uma escrita, a sessão lê do primário por um intervalo curto (por exemplo, dois a cinco segundos). Depois disso, volta à réplica. Simples, e cobre a maioria dos casos. Não é exata: se a réplica atrasar mais que a janela, o problema volta.

### Técnica 3: escrita síncrona

Com `synchronous_commit = remote_apply` e réplica síncrona (capítulo 8), o `COMMIT` só retorna depois que a réplica aplicou o WAL. Leitura imediata na réplica sempre vê a escrita. Custo: latência de commit e risco de indisponibilidade se a réplica síncrona cair. Use só para as escritas que exigem isso.

### Técnica 4: não ler da réplica

Para operações críticas (saldo, estoque, permissões), leia do primário. Réplicas servem para relatórios, listagens não críticas e consultas tolerantes a atraso.

## Laboratório

Com o ambiente de replicação no ar, execute [`cap12-leitura-replica.sql`](../labs/cap12-leitura-replica.sql):

1. No primário, insere um pedido e captura o LSN após o `COMMIT`.
2. Na réplica, verifica se `pg_last_wal_replay_lsn()` já alcançou esse LSN.
3. Com muitas escritas em lote, observe que a réplica pode estar atrás na leitura imediata.
4. Compare `pg_last_wal_receive_lsn()` com `pg_last_wal_replay_lsn()` para ver se o atraso é de rede ou de aplicação.

**Resultado esperado:** a primeira etapa retorna o LSN e o id do pedido. Na réplica, a checagem de LSN retorna `true` depois do replay.

## Trade-offs

- **LSN como token:** exato e barato, mas exige estado por sessão e lógica na aplicação.
- **Janela de leitura no primário:** simples, mas não é garantia.
- **Escrita síncrona:** garantia forte, com custo em latência e disponibilidade.
- **Não ler da réplica:** sem risco de atraso, sem alívio de carga.

## Armadilhas

- Balancear leituras por round-robin entre primário e réplicas sem considerar o pós-escrita. O usuário vê o estado oscilar.
- Usar a janela de tempo como única garantia. Ela cobre o caso médio, não o pior.
- Confiar em `replay_lag` de dashboard como se fosse garantia por requisição.
- Ler da réplica dentro de uma transação que também escreve no primário (duas fontes de verdade).
- Não tratar o caso de a réplica estar muito atrasada: a aplicação deve ter um fallback ao primário.

## Critérios de decisão

- Para leitura pós-escrita em fluxos do usuário, use LSN como token. Se a complexidade não se justifica, use a janela no primário, com o valor medido no `replay_lag` do seu ambiente.
- Para saldo, estoque e permissão, leia do primário.
- Para listagens e relatórios, réplica é adequada.
- Meça o `replay_lag` no pior horário de carga, não na média.
