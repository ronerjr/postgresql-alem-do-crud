# Capítulo 2 — MVCC, snapshots e níveis de isolamento

**Laboratório:** [`livro/labs/cap02-mvcc.sql`](../labs/cap02-mvcc.sql) (exige duas sessões `psql`)

## Problema

Duas transações lendo e escrevendo a mesma tabela ao mesmo tempo. Qual valor cada uma vê? O que acontece quando as duas tentam aplicar uma regra de negócio ao mesmo tempo?

## Mecanismo

### MVCC: várias versões da mesma linha

O PostgreSQL usa **MVCC** (Multi-Version Concurrency Control). Em vez de bloquear leitores enquanto um escritor altera uma linha, ele mantém versões. Cada `UPDATE` cria uma tupla nova e marca a antiga como apagada pela transação atual.

Cada tupla tem:

- `xmin`: transação que a criou;
- `xmax`: transação que a apagou (0 se viva).

Um leitor decide se uma tupla é visível com base em **snapshot**: o conjunto de transações que já estavam confirmadas no momento em que a leitura começou (ou começou a transação, dependendo do nível de isolamento).

Resultado: **leitores não bloqueiam escritores e escritores não bloqueiam leitores**. O custo é que as versões antigas ocupam espaço até o VACUUM removê-las (capítulo 9).

### Snapshot e nível de isolamento

| Nível | Snapshot | Anomalias possíveis |
|---|---|---|
| `READ COMMITTED` (padrão) | Novo snapshot a cada comando | Leitura não repetível, leitura fantasma, write skew |
| `REPEATABLE READ` | Snapshot fixo no primeiro comando da transação | Write skew |
| `SERIALIZABLE` | Snapshot fixo, com detecção de dependências | Nenhuma; transações conflitantes são abortadas |

**Leitura não repetível:** a mesma consulta retorna valores diferentes dentro da mesma transação. Acontece em `READ COMMITTED`.

**Write skew:** duas transações leem um conjunto de linhas, decidem com base nele e escrevem em linhas *diferentes*. Nenhuma escreve o que a outra leu, então o conflito de escrita não aparece. Mas a regra global é violada. `REPEATABLE READ` não detecta isso.

### SERIALIZABLE: SSI

O PostgreSQL implementa `SERIALIZABLE` com **Serializable Snapshot Isolation (SSI)**. Ele registra as leituras das transações em *predicate locks* leves (`SIReadLock`), monta o grafo de dependências entre transações e aborta uma delas quando detecta um ciclo perigoso. A aplicação recebe o erro `40001` e deve repetir a transação.

Isso tem custo: transações abortadas e mais memória para rastrear leituras. Não é gratuito.

## Laboratório

Execute [`cap02-mvcc.sql`](../labs/cap02-mvcc.sql) em duas sessões, seguindo os marcadores `[A]` e `[B]`. O roteiro:

1. **Visibilidade:** A atualiza o saldo sem commitar. B continua vendo o valor antigo. Depois do commit de A, B vê o novo valor.
2. **Snapshot fixo:** em `REPEATABLE READ`, a transação A continua vendo o valor do início, mesmo depois do commit de B.
3. **Write skew:** dois médicos saem de plantão ao mesmo tempo. Em `REPEATABLE READ`, a regra "pelo menos um de plantão" é violada. Em `SERIALIZABLE`, uma transação falha com `40001`.

**Resultado esperado:** o caso 3 com `REPEATABLE READ` termina com zero médicos de plantão. Com `SERIALIZABLE`, termina com um.

## Trade-offs

- **`READ COMMITTED`** é o padrão e serve para a maioria das operações. Ele é barato, mas não protege regras que dependem de vários registros.
- **`REPEATABLE READ`** dá leituras consistentes dentro da transação, útil para relatórios. Não protege write skew.
- **`SERIALIZABLE`** garante a regra, ao custo de abortos e retries. Só vale se a aplicação tem uma estratégia de retry idempotente.

Alternativas à transação serializável para o caso de write skew:

- Bloquear explicitamente as linhas lidas com `SELECT ... FOR UPDATE` (capítulo 3);
- Usar uma restrição no banco, como um *trigger* ou uma constraint de exclusão, quando a regra for expressável assim;
- Modelar a regra como um contador ou uma linha de controle que todas as transações atualizam.

## Armadilhas

- Assumir que `READ COMMITTED` protege uma regra que envolve mais de uma linha.
- Usar `SERIALIZABLE` sem retry na aplicação. O erro `40001` vira falha para o usuário.
- Manter transações abertas por muito tempo. Elas impedem o VACUUM de limpar versões antigas, porque ainda podem precisar delas.
- Confundir "a transação commitou" com "a regra de negócio está garantida". Sem o isolamento certo, o commit pode ser bem-sucedido e a regra ainda assim violada.

## Critérios de decisão

- Operação simples por chave (atualizar um campo de um registro): `READ COMMITTED` basta.
- Relatório que precisa de um retrato consistente: `REPEATABLE READ` e transação de leitura.
- Regra que depende de vários registros (saldo global, limite por grupo, cota): use `SERIALIZABLE` com retry, ou bloqueio explícito, ou restrição no banco.
- Sempre defina um critério de retry e um tempo máximo de transação (`idle_in_transaction_session_timeout`).
