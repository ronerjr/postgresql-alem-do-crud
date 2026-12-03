# Capítulo 13 — Sharding e alternativas

**Laboratório:** [`livro/labs/cap13-citus.sql`](../labs/cap13-citus.sql) com o ambiente [`livro/labs/citus/`](../labs/citus/docker-compose.yml) (coordenador e dois workers, PostgreSQL 18, verificado)

## Problema

O volume de escritas excede o que um primário consegue aceitar, ou o conjunto de dados não cabe em uma máquina. Réplicas ajudam em leitura, mas não distribuem escrita. Quando faz sentido dividir os dados entre vários nós, e o que isso custa?

## Mecanismo

### Sharding: dividir linhas entre nós

Sharding distribui linhas de uma mesma tabela entre vários servidores, cada um com um subconjunto. Uma **chave de distribuição** decide o nó de cada linha, normalmente por hash ou por faixa.

Consequências:

- Consultas com a chave de distribuição vão a **um** nó.
- Consultas sem ela vão a **todos** os nós e agregam o resultado.
- Joins entre tabelas distribuídas por chaves diferentes exigem movimentação de dados entre nós.
- Transações que tocam vários nós exigem protocolo distribuído (2PC ou similar) ou aceitam consistência eventual.

### Citus

Citus é uma extensão que transforma o PostgreSQL em um banco distribuído. Um nó **coordenador** recebe consultas, planeja e distribui para **workers**. Tabelas são distribuídas com `create_distributed_table` e uma coluna de distribuição. Tabelas de referência podem ser copiadas para todos os nós.

Para multi-tenant, a coluna natural é o `tenant_id`: cada tenant fica em um nó, e a maior parte das consultas é local.

### Escolher a chave

A chave de distribuição define tudo:

- **Alta cardinalidade** e distribuição uniforme: evita nós quentes.
- **Presente em quase todas as consultas**: evita fan-out.
- **Estável**: mudar a chave de uma linha é mover dados entre nós.

Chave ruim: `status` (poucos valores, nós desbalanceados) ou `criado_em` (todas as escritas caem no último nó).

### Alternativas antes do sharding

Antes de distribuir, considere, nesta ordem:

1. **Otimizar consultas e índices** (capítulos 4 e 5).
2. **Particionar** no mesmo nó (capítulo 11).
3. **Réplicas de leitura** (capítulos 8 e 12).
4. **Separar cargas**: mover relatórios para um banco analítico (capítulo 20, matriz de escolha).
5. **Separar domínios por banco ou schema** (ver [`guia/15-banco-compartilhado.md`](../../guia/15-banco-compartilhado.md)).
6. **Sharding**, quando as anteriores não bastam.

Cada passo custa menos do que o próximo, e o sharding é o mais caro de reverter (capítulo 27).

### Sharding manual

Alguns times fazem sharding na aplicação: um mapa de tenant para banco. Não há coordenador, e as consultas entre shards ficam com o código. Funciona, mas o custo de operação e de migração cresce com o número de shards.

## Laboratório

O laboratório usa Citus 14.0 sobre PostgreSQL 18.1. A API de Citus muda entre versões: confirme a versão antes de usar em produção.

**Resultado esperado:** `EXPLAIN` de uma consulta filtrada pela chave de distribuição mostra um único nó (*Task Count: 1*). Sem a chave, aparecem todos os nós.

## Trade-offs

- **Escala de escrita e de armazenamento** ganham com o número de nós.
- **Joins e transações distribuídas** ficam mais caros e mais limitados.
- **Operação**: backup, upgrade e monitoramento viram multi-nó.
- **Reversibilidade**: redistribuir uma tabela depois é uma migração grande.

## Armadilhas

- Distribuir cedo, antes de esgotar índices e particionamento.
- Escolher chave que não aparece nas consultas. Todo `SELECT` vira fan-out.
- Chave monotônica (timestamp, sequência) que concentra escritas em um nó.
- Transações entre shards tratadas como se fossem locais.
- Esquecer tabelas de referência (dados pequenos e compartilhados) e replicá-las manualmente.

## Critérios de decisão

- Só distribua quando medir que um nó não atende escrita ou armazenamento, depois de esgotar as alternativas.
- Escolha a chave pelas consultas mais frequentes, não pela tabela mais importante.
- Para multi-tenant com muitos tenants pequenos e alguns grandes, avalie `tenant_id` como chave e tenants grandes em nó dedicado.
- Registre a decisão em ADR (capítulo 25), com a chave escolhida e o critério de reavaliação.
