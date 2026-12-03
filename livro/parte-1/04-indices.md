# Capítulo 4 — Índices por dentro

**Laboratório:** [`livro/labs/cap04-indices.sql`](../labs/cap04-indices.sql) (1 milhão de linhas)

## Problema

Um índice acelera leitura. Mas cada índice é uma estrutura extra que precisa ser atualizada em toda escrita. Quando vale a pena? Qual tipo usar? E por que às vezes o Postgres ignora o índice que você criou?

## Mecanismo

### Estrutura de um índice

Um índice é uma estrutura separada da tabela. Ele guarda pares *(chave, TID)*, em que TID é a posição física da tupla (página e item). Para buscar uma linha, o Postgres percorre o índice, obtém o TID e lê a página da tabela (*heap fetch*), a menos que o index-only scan evite isso.

### Tipos de índice

| Tipo | Serve para | Quando usar |
|---|---|---|
| **B-tree** (padrão) | `=`, `<`, `>`, `BETWEEN`, `ORDER BY`, `LIKE 'abc%'` | Quase tudo que é escalar e ordenável |
| **Hash** | `=` apenas | Raramente compensa; o B-tree é quase sempre igual ou melhor |
| **GIN** | Arrays, `jsonb` (`@>`, `?`), `tsvector`, trigramas | Colunas com muitos elementos por linha |
| **GiST** | Intervalos, geometria, exclusion constraints, trigramas | Operadores customizados e sobreposição |
| **SP-GiST** | Partições espaciais e prefixos | Dados com estrutura de árvore não balanceada |
| **BRIN** | Faixas de valores em blocos | Dados fisicamente correlacionados com a chave (datas de inserção) |

O BRIN guarda só o mínimo e o máximo de cada bloco de páginas. Ele é minúsculo, mas só funciona quando a ordem física acompanha a coluna.

### Index-only scan e visibility map

Se todas as colunas pedidas estão no índice, o Postgres pode responder sem ler a tabela. Mas ele ainda precisa saber se as tuplas são visíveis. A **visibility map** marca páginas em que todas as tuplas são visíveis para todos. Sem `VACUUM` recente, a visibility map não tem essa marca e o planejador volta a ler a tabela.

### HOT updates

Quando uma atualização não altera nenhuma coluna indexada e a nova versão cabe na mesma página, o Postgres faz um **HOT update** (Heap-Only Tuple). A nova versão fica encadeada na mesma página, e nenhum índice é alterado. É uma das razões mais fortes para usar `fillfactor` abaixo de 100 em tabelas com muitas atualizações.

### Índice composto e a regra de prefixo

Um índice `(cliente_id, criado_em)` atende buscas por `cliente_id` sozinho e por `cliente_id` + `criado_em`. Não atende buscas só por `criado_em`. A ordem das colunas define o que o índice serve.

### Quando o planejador ignora o índice

O planejador escolhe o índice se achar que é mais barato. Isso depende de estatísticas (capítulo 5). Se a consulta lê uma fração grande da tabela, um seq scan pode ser mais barato. Isso é o comportamento certo, não um defeito.

## Laboratório

Execute [`cap04-indices.sql`](../labs/cap04-indices.sql). Ele cria 1 milhão de pedidos e percorre:

1. **Seq Scan** sem índice;
2. **B-tree** por igualdade, e **Index Only Scan** depois do VACUUM;
3. **Composto** com `ORDER BY` sem `Sort`, e a consulta que ele não atende;
4. **Parcial**, com tamanho comparado ao índice completo;
5. **BRIN** em `criado_em`, com tamanho comparado ao B-tree;
6. **GIN com `pg_trgm`** para `LIKE '%...%'`;
7. **HOT updates** medidos em `pg_stat_user_tables`.

**Resultado esperado:** as partes 2, 5 e 7 são as que mais ensinam. O BRIN fica de poucos kB enquanto o B-tree chega a dezenas de MB. Os HOT updates aparecem em `n_tup_hot_upd`.

## Trade-offs

- **Mais índices** aceleram leituras específicas e custam escrita, armazenamento e VACUUM. Cada índice a mais é uma tarefa a mais em todo `INSERT` e em todo `UPDATE` de coluna indexada.
- **Índice parcial** é menor e mais rápido, mas só serve para a condição definida. Consultas fora dela não o usam.
- **BRIN** é quase de graça em espaço, mas perde eficiência se a ordem física embaralhar (muitos `UPDATE` ou `DELETE` seguidos de inserts).
- **GIN** é rápido para leitura, mas escritas são mais lentas que em B-tree. O parâmetro `fastupdate` guarda entradas em uma lista pendente para amortizar esse custo.

## Armadilhas

- Criar um índice em toda coluna de `WHERE` sem medir. O custo de escrita aparece depois, em produção.
- Índice composto com a coluna de igualdade no fim. `(criado_em, cliente_id)` não atende `WHERE cliente_id = ?` de forma eficiente.
- Achar que o índice não está sendo usado por bug. Confira estatísticas (`ANALYZE`) e a fração de linhas que a consulta lê.
- Criar índice em tabela grande sem `CONCURRENTLY`. Ele bloqueia escritas durante a criação (capítulo 3).
- Usar `LIKE '%termo%'` sem trigram. Vira seq scan em qualquer tamanho razoável.

## Critérios de decisão

- Comece pelo B-tree. Só saia dele com uma razão medida.
- Para colunas de data que crescem com o tempo em tabelas grandes, avalie BRIN antes de B-tree.
- Para consultas com um filtro fixo e frequente (status, tenant ativo), considere índice parcial.
- Para busca de substring, trigram. Para busca textual com relevância, `tsvector` (Parte IV).
- Antes de criar um índice, meça com `EXPLAIN (ANALYZE, BUFFERS)` e registre o ganho e o custo de escrita.
