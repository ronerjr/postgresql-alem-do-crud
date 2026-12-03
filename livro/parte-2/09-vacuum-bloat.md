# Capítulo 9 — VACUUM, bloat e wraparound de XID

**Laboratório:** [`livro/labs/cap09-vacuum.sql`](../labs/cap09-vacuum.sql)

## Problema

Uma tabela que recebe muitas atualizações cresce sem parar, mesmo que o número de linhas não mude. Consultas que antes eram rápidas ficam lentas. Um dia, o Postgres para de aceitar escritas e pede VACUUM manual. Por quê? E como evitar?

## Mecanismo

### Versões mortas

Como vimos no capítulo 2, `UPDATE` e `DELETE` não removem a tupla antiga. Elas ficam no arquivo, marcadas como mortas para as transações novas, até alguma limpeza. Essas tuplas são **dead tuples**. Elas ocupam espaço, são lidas em scans e inflam índices.

Chamamos de **bloat** o espaço ocupado por dead tuples e por espaço livre dentro das páginas.

### VACUUM

`VACUUM` faz três coisas:

1. remove as tuplas mortas que nenhuma transação ativa pode mais enxergar;
2. marca as páginas com espaço reutilizável, para novas inserções;
3. atualiza a **visibility map** (capítulo 4), que permite index-only scans, e o **freeze map**.

Ele **não** devolve espaço ao sistema operacional, exceto no final da tabela quando as últimas páginas estão vazias. Para compactar de verdade, `VACUUM FULL` reescreve a tabela com lock `ACCESS EXCLUSIVE` (capítulo 3). Em produção, use `pg_repack` ou uma janela de manutenção.

### Autovacuum

O autovacuum roda sozinho. Ele dispara uma análise de tabela quando:

```
n_dead_tup > autovacuum_vacuum_threshold + autovacuum_vacuum_scale_factor × n_live_tup
```

Os padrões são 50 e 0.2. Em uma tabela de 100 milhões de linhas, 20% são 20 milhões de tuplas mortas antes da limpeza. Isso é tarde demais para a maioria das cargas. Em tabelas grandes e voláteis, reduza o fator por tabela (`ALTER TABLE ... SET (autovacuum_vacuum_scale_factor = 0.01)`).

Há também `autovacuum_max_workers` (padrão 3) e `autovacuum_vacuum_cost_limit`, que limitam o I/O do autovacuum para não atrapalhar o servidor. Se o autovacuum é muito lento, ele fica para trás e o bloat cresce.

### Wraparound de XID

Transações têm IDs de 32 bits. Uma comparação de visibilidade usa a ordem desses IDs. Depois de cerca de 2 bilhões de transações, um ID antigo parece futuro, e linhas antigas "desaparecem". Para evitar isso, o Postgres **congela** (freeze) linhas antigas, marcando-as como sempre visíveis.

Se a idade do `datfrozenxid` de um banco se aproximar do limite, o Postgres:

- força autovacuum de freeze em todas as tabelas (a partir de `autovacuum_freeze_max_age`, 200 milhões por padrão);
- perto do limite final, **para de aceitar escritas** para se proteger e exige VACUUM manual em modo single-user.

Esse é um dos incidentes mais graves possíveis, e é totalmente evitável com monitoramento.

### O que impede o VACUUM

Uma transação aberta com `backend_xmin` antigo impede a remoção de qualquer tupla que ela pode ter visto. Uma transação `idle in transaction` esquecida por horas bloqueia a limpeza de toda a base. Slots de replicação inativos e réplicas em `hot_standby_feedback` também seguram o `xmin`.

## Laboratório

Execute [`cap09-vacuum.sql`](../labs/cap09-vacuum.sql):

1. Desliga o autovacuum na tabela e faz 50 atualizações em 20 mil linhas. O tamanho cresce e `n_dead_tup` chega perto de 1 milhão.
2. `VACUUM VERBOSE` zera as mortas, mas o arquivo continua grande.
3. Ajusta o autovacuum da tabela.
4. Mostra a idade dos XIDs por banco e tabela.
5. Mostra transações antigas que seguram o VACUUM.

**Resultado esperado:** o ponto central é a diferença entre `n_dead_tup` (cai) e o tamanho do arquivo (não cai). Se você quiser de volta o espaço no disco, o procedimento é outro.

## Trade-offs

- **Autovacuum agressivo** (fator baixo, mais workers, limite de custo maior) mantém o bloat baixo, ao custo de mais I/O constante.
- **Autovacuum conservador** economiza I/O, mas deixa o bloat crescer até um pico de limpeza.
- **`VACUUM FULL`** devolve espaço, mas bloqueia a tabela. **`pg_repack`** faz o mesmo sem bloquear escritas por muito tempo, com requisitos extras.
- **Desligar autovacuum** só faz sentido em cargas em lote bem controladas, com VACUUM agendado.

## Armadilhas

- Achar que VACUUM diminui o arquivo no disco. Ele libera espaço para reuso.
- Rodar `VACUUM FULL` em horário de pico.
- Deixar `idle in transaction` aberto. Ele impede a limpeza de toda a base.
- Monitorar só o tamanho do disco e não a idade dos XIDs.
- Configurar `autovacuum_enabled = false` por tabela e esquecer.

## Critérios de decisão

- Para tabelas com muitas atualizações ou deletes, reduza o `autovacuum_vacuum_scale_factor` por tabela.
- Alerte sobre `age(datfrozenxid)` e sobre transações com idade maior que alguns minutos.
- Use `pg_stat_user_tables.n_dead_tup` e `last_autovacuum` para validar o autovacuum.
- Para desenhar a tabela, lembre que colunas atualizadas com frequência custam mais bloat. Considere separar contadores e status em tabelas próprias (capítulo 2 e capítulo 4 com HOT).
