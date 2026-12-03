# Capítulo 23 — Custo e capacity planning

**Laboratório:** [`livro/labs/cap23-capacidade.sql`](../labs/cap23-capacidade.sql) (somente leitura, verificado no PostgreSQL 18)

## Problema

A conta do banco cresce todo mês. Ninguém sabe de onde vem, e a resposta padrão é "aumentar a instância". Ao mesmo tempo, o disco vai encher em algum momento. Como entender o custo, reduzi-lo sem perder performance, e antecipar a próxima necessidade?

## Mecanismo

### Onde o custo aparece

| Categoria | O que cobra | Como se mede |
|---|---|---|
| Compute | CPU e memória da instância | CPU, memória, picos vs. média |
| Storage | Espaço de dados, índices, WAL, backups | `pg_database_size`, `pg_total_relation_size` |
| IOPS e throughput | Leituras e escritas de disco | Métricas do provedor, `pg_stat_io` (PG16+) |
| Backup e réplica | Retenção, PITR, réplicas de leitura | Volume de backup e número de réplicas |
| Transferência | Tráfego entre zonas e regiões | Métricas de rede, replicação entre regiões |
| Operação | Horas de time em incidentes e manutenção | Esforço e incidentes registrados |

### Storage: o que realmente ocupa espaço

Em uma tabela com muitas atualizações, o espaço real é tabela + índices + bloat (capítulo 9). Índices não usados ocupam espaço e custam escrita (capítulo 4). O laboratório lista:

- tabelas e índices por tamanho;
- índices sem uso desde o último reset das estatísticas;
- consultas com maior tempo total (`pg_stat_statements`).

Índice sem uso precisa ser validado em uma janela representativa (um ciclo mensal, por exemplo), porque consultas sazonais parecem não usar índice durante a maior parte do ano.

### Compute: pico, não média

Dimensione pela carga de pico, medida, com folga. A média esconde os momentos em que o sistema falha. Reduza custo de compute primeiro por consulta cara (capítulo 5), depois por pool (capítulo 10) e por réplica de leitura para relatório (capítulo 12).

### Tendência de crescimento

Um número isolado não diz quando o disco enche. Medições diárias de tamanho dizem a taxa de crescimento, e a taxa diz quando agir. O script cria uma tabela de histórico e calcula o crescimento médio por dia.

### Capacity planning simples

1. Taxa de crescimento de dados (bytes por dia), com medição.
2. Taxa de escrita (`writes/s`), com `pg_stat_database` ou métricas do provedor.
3. Conexões no pico (capítulo 10).
4. Tamanho do working set (dados ativos em memória).
5. Número de IOPS sustentado no pico.

Com essas cinco métricas, dá para prever quando cada recurso chega a 70% e planejar com antecedência.

## Laboratório

Execute [`cap23-capacidade.sql`](../labs/cap23-capacidade.sql). Ele:

1. lista bancos e as tabelas maiores, com índices separados;
2. lista índices sem uso;
3. lista consultas mais caras, se `pg_stat_statements` estiver instalado;
4. registra o tamanho atual em um histórico e calcula o crescimento quando houver mais de uma medição.

**Resultado esperado:** o histórico precisa de pelo menos duas medições em dias diferentes para dar uma taxa. Rodar o laboratório duas vezes no mesmo instante mostra crescimento zero.

## Trade-offs

- **Instância maior** resolve rápido e aumenta o custo fixo. Tende a esconder problema de consulta.
- **Réplicas de leitura** descarregam o primário, mas cada réplica é um custo fixo a mais.
- **Retenção longa** dá segurança para auditoria e restauração, com custo de storage crescente.
- **Compressão e particionamento** reduzem o custo de dados antigos, com complexidade operacional.

## Armadilhas

- Aumentar a instância sem medir consultas caras.
- Manter índices que ninguém usa.
- Retenção de backup sem política, guardando anos de dados sem decisão.
- Medir compute na média e dimensionar para ela.
- Não ter alarme para crescimento de disco, e descobrir quando ele enche.
- `pg_stat_statements` sem reset ou sem janela: os números misturam semanas.

## Critérios de decisão

- Antes de escalar a instância, confirme que as consultas mais caras já foram tratadas.
- Revise índices sem uso a cada trimestre, com janela de tempo.
- Defina política de retenção por tipo de dado, aprovada pelo negócio e pelo jurídico quando houver exigência.
- Projete a capacidade para 12 meses com a taxa de crescimento medida, e revise a cada trimestre.
- Registre o custo por decisão (ex.: custo mensal da réplica de leitura) em ADR (capítulo 25).
