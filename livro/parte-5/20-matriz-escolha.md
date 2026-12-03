# Capítulo 20 — Matriz de escolha: Postgres e alternativas

**Laboratório:** não há laboratório. A matriz é um método: aplique-a com os números do seu sistema.

## Problema

Um time quer adicionar Redis, Elasticsearch, Kafka, um banco de documentos ou um vetorial. Cada escolha tem defensores e custo. Como decidir se o Postgres já resolve, e quando a alternativa se justifica?

## Mecanismo

### Pergunta antes da ferramenta

Antes de comparar tecnologias, responda:

1. **Qual problema concreto existe, medido?** Latência p99 de uma consulta, volume de escrita, custo mensal, tempo de busca.
2. **O Postgres resolve com otimização, índice ou extensão?** Se sim, esse é o primeiro passo.
3. **Qual o custo de operar a peça nova?** Backup, monitoramento, upgrade, time, on-call.
4. **Qual o custo de reverter?** (capítulo 27).

Se a pergunta 2 tem resposta sim, a alternativa precisa de justificativa forte.

### Matriz

| Necessidade | Primeira opção no Postgres | Quando considerar alternativa | Alternativa típica |
|---|---|---|---|
| Cache com TTL | Tabela UNLOGGED + índice em `expires_at` (ver [`guia/03-redis.md`](../../guia/03-redis.md)) | throughput alto, latência de microssegundos, pub/sub | Redis |
| Busca por texto | FTS + GIN + trigramas (capítulo 16) | relevância sofisticada, facetas, agregações pesadas | Elasticsearch/OpenSearch |
| Fila de tarefas | `SKIP LOCKED` (capítulo 3) | vazão muito alta, múltiplos consumidores independentes, replay | Kafka, RabbitMQ, SQS |
| Eventos entre serviços | Outbox + publicador (capítulo 14) | fan-out para muitos consumidores, retenção longa de eventos | Kafka, broker gerenciado |
| Busca semântica | pgvector com HNSW (capítulo 17) | volume e recall que o índice aproximado não atende | banco vetorial dedicado |
| Documentos com esquema variável | JSONB + GIN (capítulo 15) | padrões de acesso puramente documentais em grande escala | banco de documentos |
| Dados analíticos | Materialized view, tabela de resumo, particionamento | consultas agregadas pesadas que afetam o transacional | warehouse/OLAP |
| Multi-tenant | Schema compartilhado + RLS (capítulo 22) | exigência regulatória, tenants muito desiguais | banco por tenant |

### Como medir a decisão

Para cada alternativa, escreva um critério que, se atingido, justifica a troca. Exemplos:

- "p95 da busca acima de 300 ms com o índice atual, depois de otimização de consulta."
- "Escrita sustentada acima de 5 mil/s por mais de 30 dias."
- "Custo de disco do cluster acima de X por mês."

Sem critério numérico, a decisão vira opinião. Com ele, vira revisão.

### Custo oculto de cada peça

Cada sistema novo traz:

- um conjunto de métricas e alertas a configurar;
- um procedimento de backup e restauração a testar;
- um upgrade de versão a planejar;
- um dono operacional a designar;
- uma forma de sincronizar dados com o Postgres, se houver duplicação.

Essa última é o custo mais subestimado: manter duas fontes de verdade consistentes.

## Trade-offs

- **Um motor só** reduz operação e pontos de falha, e limita o que é ótimo em cada caso.
- **Motores especializados** entregam mais em uma função, ao custo de integração, consistência e operação.
- **Tempo de decisão**: alternativa tomada cedo custa mais para reverter (capítulo 26).

## Armadilhas

- Adotar uma peça pela moda, sem problema medido.
- Comparar a alternativa no seu melhor cenário com o Postgres no pior.
- Não contar o custo de sincronização entre sistemas.
- Esquecer que o Postgres já tem a ferramenta e ninguém tentou usá-la.
- Trocar uma peça e manter a antiga "por segurança" por anos.

## Critérios de decisão

- Só adicione uma peça com um problema medido e um critério de sucesso e de reavaliação.
- Teste primeiro a solução no Postgres com dados reais.
- Registre a decisão em ADR, com os números que a justificam (capítulo 25).
- Revise a decisão quando o critério mudar, não quando a moda mudar.
