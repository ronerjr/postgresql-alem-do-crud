# Capítulo 5 — Planejador e executor

**Laboratório:** [`livro/labs/cap05-planejador.sql`](../labs/cap05-planejador.sql)

## Problema

Você escreveu uma consulta SQL declarativa. O Postgres decide como executá-la: qual índice usar, em que ordem fazer joins, se paraleliza, se ordena em memória ou em disco. Essa decisão muda com os dados. Como entender o que ele decidiu, e o que fazer quando ele decide errado?

## Mecanismo

### Pipeline de uma consulta

1. **Parser** verifica a sintaxe e gera uma árvore.
2. **Rewriter** aplica regras, como views e políticas RLS.
3. **Planejador** gera planos candidatos e escolhe o de menor custo estimado.
4. **Executor** roda o plano escolhido, linha por linha ou em lotes.

O planejador não sabe o tempo real. Ele estima, a partir de estatísticas, quantas linhas cada operação vai produzir e quanto custa cada passo.

### Estatísticas

`ANALYZE` (ou o autovacuum que roda `ANALYZE`) coleta amostras da tabela e guarda em `pg_statistic`, visível como `pg_stats`:

- **`n_distinct`**: número estimado de valores distintos;
- **`most_common_vals` e `most_common_freqs`**: os valores mais frequentes e sua fração;
- **`histogram_bounds`**: distribuição dos demais valores;
- **`correlation`**: quanto a ordem física acompanha a ordem lógica (usado para estimar custo de scan por índice).

### Custo e escolha de plano

O custo é uma soma ponderada de páginas lidas sequencialmente, páginas lidas aleatoriamente, linhas processadas e operações de CPU. Os pesos vêm de parâmetros:

- `seq_page_cost` (padrão 1.0) e `random_page_cost` (padrão 4.0);
- `cpu_tuple_cost`, `cpu_index_tuple_cost`, `cpu_operator_cost`;
- `effective_cache_size`: quanto do cache do SO se espera disponível. Não aloca memória, só influencia a estimativa de quanto estará em cache.

`random_page_cost = 4.0` é um valor antigo, pensado para discos mecânicos. Em SSD, valores entre 1.1 e 1.5 costumam refletir melhor o custo real.

### Algoritmos de join

| Algoritmo | Quando o planejador escolhe |
|---|---|
| **Nested Loop** | Uma das entradas é pequena, e a outra tem índice pela chave de join. |
| **Hash Join** | Entradas médias ou grandes, sem ordenação prévia, e a tabela de hash cabe na memória (`work_mem`). |
| **Merge Join** | Ambas as entradas já estão ordenadas (por índice ou sort anterior). |

### Paralelismo

Para consultas grandes, o planejador divide o trabalho entre *workers* com `Gather` e `Parallel Seq Scan`. Controlado por `max_parallel_workers_per_gather` e pelo tamanho estimado da consulta. Paralelismo não é gratuito: os workers disputam CPU, I/O e memória.

### Estatísticas estendidas

O planejador assume independência entre colunas. Para `cidade = 'manaus' AND regiao = 'norte'`, ele multiplica as frações e erra quando as colunas são correlacionadas. `CREATE STATISTICS ... (dependencies)` corrige isso para o caso de dependência funcional. 

## Laboratório

Execute [`cap05-planejador.sql`](../labs/cap05-planejador.sql). O roteiro:

1. **Estatísticas:** `pg_stats` mostra o valor dominante de `regiao`.
2. **Mesmo índice, planos diferentes:** `sudeste` (90%) usa Seq Scan; `norte` (10%) usa Bitmap Index Scan.
3. **Estimativa errada:** compare `rows=` estimado com `actual rows=`. Depois de `CREATE STATISTICS`, a estimativa melhora.
4. **Joins:** hash join para a tabela inteira; nested loop para poucas linhas (quando há índice).
5. **Custo:** `random_page_cost` muda a escolha do plano.
6. **Paralelismo:** `Gather` com workers.

**Resultado esperado:** o ponto central é a diferença entre `rows=` (estimado) e `actual rows=` no `EXPLAIN ANALYZE`. Quando elas divergem muito, o plano é provavelmente o problema, e a correção costuma ser estatística, não índice.

## Trade-offs

- **Estatísticas mais detalhadas** (`ALTER TABLE ... SET STATISTICS`) melhoram estimativas, mas `ANALYZE` fica mais caro e o planejador demora mais para decidir.
- **Paralelismo** reduz latência de uma consulta, mas consome workers que outras consultas precisariam. Em carga alta, pode piorar a vazão geral.
- **Forçar plano** (como desligar `enable_seqscan` para testes) é útil para diagnóstico, mas não deve virar configuração permanente. O plano que o planejador escolhe com dados atuais é, em geral, o melhor.

## Armadilhas

- Otimizar com base no tempo de uma execução fria, sem `ANALYZE` atualizado ou sem o cache aquecido.
- Ler só o custo estimado (`EXPLAIN` sem `ANALYZE`). Ele pode estar muito longe do real.
- Desligar `enable_*` em produção para "consertar" uma consulta. Isso afeta todas as outras.
- Achar que `EXPLAIN ANALYZE` é gratuito em `UPDATE` ou `DELETE`. Ele executa a operação (use transação com `ROLLBACK`, como no capítulo 7 do guia de decisão em [`guia/07-explain.md`](../../guia/07-explain.md)).
- Não rodar `ANALYZE` depois de carga em massa. As estatísticas ficam velhas e o plano erra.

## Critérios de decisão

- Antes de criar índice, confira se a estimativa de linhas está próxima da real. Se não estiver, o problema pode ser estatística.
- Para colunas correlacionadas que aparecem juntas em `WHERE`, considere `CREATE STATISTICS`.
- Ajuste `random_page_cost` para o tipo de disco do servidor, depois meça.
- Trate o `EXPLAIN (ANALYZE, BUFFERS)` como a fonte de verdade para decisões de desempenho. Tempos de uma execução isolada não bastam.
