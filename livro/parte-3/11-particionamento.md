# Capítulo 11 — Particionamento

**Laboratório:** [`livro/labs/cap11-particionamento.sql`](../labs/cap11-particionamento.sql)

## Problema

Uma tabela de eventos chega a centenas de milhões de linhas. Consultas por data ficam lentas, o índice não cabe em memória, o VACUUM não acompanha, e apagar dados antigos com `DELETE` gera bloat e WAL. O que dividir, e como?

## Mecanismo

### Particionamento declarativo

Uma tabela particionada não guarda linhas. Ela é um pai que roteia cada inserção para uma **partição** conforme a chave. Tipos:

- **RANGE**: intervalos, o mais comum para datas e IDs crescentes.
- **LIST**: conjuntos de valores (região, tipo).
- **HASH**: distribui por resto de divisão. Útil para espalhar carga, sem ganho de consulta por faixa.

```sql
CREATE TABLE eventos (...) PARTITION BY RANGE (criado_em);
CREATE TABLE eventos_2026_02 PARTITION OF eventos
  FOR VALUES FROM ('2026-02-01') TO ('2026-03-01');
```

Regra estrutural: **toda chave primária e toda constraint única deve incluir a coluna de partição**. Por isso o laboratório usa `PRIMARY KEY (id, criado_em)`.

### Partition pruning

Com filtro na coluna de partição, o planejador descarta partições que não podem ter resultados. O plano mostra só as partições relevantes. Isso acontece em tempo de planejamento (com constantes) e em tempo de execução (com parâmetros de consultas preparadas).

Sem filtro na chave, todas as partições são lidas. Particionamento não acelera consultas que não usam a chave de partição.

### Retenção

O ganho operacional mais forte é a retenção. Apagar um mês:

- com `DELETE`: gera dead tuples, WAL e precisa de VACUUM (capítulos 6 e 9);
- com `DETACH PARTITION` + `DROP`: é uma mudança de catálogo, quase instantânea.

`DETACH PARTITION ... CONCURRENTLY` (PG14+) evita bloquear leituras durante o desligamento.

### Índices

`CREATE INDEX` em uma tabela particionada cria o índice em cada partição, e o pai guarda uma versão lógica. Partições novas herdam os índices do pai. Um índice único exige a coluna de partição.

### Partição default

A partição `DEFAULT` recebe linhas que não caem em nenhuma faixa. Se ela crescer, significa que faltou criar uma partição. Use alarme sobre seu tamanho.

### Criação automática de partições

O Postgres não cria partições sozinho. Usuários criam com `pg_partman`, `pg_cron` com um job, ou um script de migração mensal. Sem isso, a inserção falha ou cai na default.

## Laboratório

Execute [`cap11-particionamento.sql`](../labs/cap11-particionamento.sql):

1. cria uma tabela por intervalo mensal com 200 mil eventos;
2. mostra o **pruning**: só `cap11_eventos_2026_02` aparece no plano de uma consulta de fevereiro;
3. remove janeiro com `DETACH` + `DROP`;
4. mostra os índices criados em cada partição;
5. insere um evento de 2030 e mostra que ele cai na partição `DEFAULT`.

**Resultado esperado:** o `EXPLAIN` com filtro de data lê apenas `cap11_eventos_2026_02` (verificado nesta revisão). Sem filtro, o `Append` percorre todas.

## Trade-offs

- **Ganho de consulta** só existe com filtro pela chave de partição.
- **Complexidade:** mais objetos, criação de partições e planos mais difíceis de ler.
- **Restrições:** PK e unicidade com a coluna de partição; FKs para tabelas particionadas têm regras próprias.
- **Partições muito pequenas** aumentam o custo do planejador (muitas tabelas para considerar). Partições muito grandes perdem o benefício de retenção.

## Armadilhas

- Escolher a chave que não aparece nos filtros da aplicação. O pruning nunca acontece.
- Esquecer de criar a partição do próximo mês. A linha cai na default, ou a inserção falha.
- Particionar cedo demais. Uma tabela de 10 milhões de linhas com índice bom não precisa disso (capítulo 26).
- Achar que particionar substitui índice. Cada partição ainda precisa de índices para as consultas.
- Migrar uma tabela grande para particionada sem plano de janela de manutenção. Exige cópia ou estratégia de expand-contract (capítulo 21).

## Critérios de decisão

- Particione quando houver **chave natural de consulta** (data, tenant) **e** necessidade de retenção em lote ou de manutenção por faixa.
- Para retenção, `DETACH` + `DROP` é a forma correta. Nunca `DELETE` em massa.
- Automatize a criação de partições futuras e monitore a partição default.
- Se o volume exige, mas as consultas não têm chave de partição, avalie índices, sumarização ou banco analítico (capítulo 20).
