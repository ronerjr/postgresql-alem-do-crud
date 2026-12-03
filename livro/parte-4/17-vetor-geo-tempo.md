# Capítulo 17 — Vetores, geoespacial e séries temporais

**Laboratório:** [`cap17-pgvector.sql`](../labs/cap17-pgvector.sql) e [`cap17-postgis.sql`](../labs/cap17-postgis.sql), com o ambiente [`livro/labs/extensoes/`](../labs/extensoes/docker-compose.yml) (verificado)

## Problema

A aplicação precisa de busca semântica (encontrar documentos parecidos por significado), de consultas geográficas (lojas a 3 km) ou de séries temporais (métricas por minuto, com retenção). O Postgres pode fazer isso com extensões. Quando vale a pena, e quando é melhor um sistema dedicado?

## Mecanismo

### pgvector: busca por similaridade

`pgvector` adiciona o tipo `vector(n)` e operadores de distância: `<->` (L2), `<=>` (cosseno), `<#>` (produto interno). Uma consulta de vizinhos mais próximos ordena por distância com `ORDER BY embedding <-> ... LIMIT k`.

Sem índice, a busca é exata e varre todas as linhas. Com índice **HNSW** ou **IVFFlat**, a busca é aproximada: mais rápida, com perda de recall. Três pontos de decisão:

- **Recall versus latência**: parâmetros de construção e de busca controlam o trade-off.
- **Memória**: o índice HNSW fica em memória para ser rápido, e cresce com o número de vetores e a dimensão.
- **Filtro combinado**: `WHERE tenant_id = ... ORDER BY embedding <-> ...` pode retornar menos resultados que o esperado com índice aproximado, porque o índice encontra vizinhos antes do filtro.

Dimensões típicas de embeddings são 384, 768, 1536 ou 3072. Quanto maior, mais memória e mais custo de distância.

### PostGIS: geometria e geografia

PostGIS adiciona tipos espaciais (`geometry`, `geography`) e funções como `ST_DWithin` (dentro de uma distância), `ST_Distance` e `ST_Intersects`. Índice GiST acelera essas consultas.

`geography` calcula distância na superfície da Terra, em metros. `geometry` calcula em um plano, com unidade da projeção. Para distâncias reais em coordenadas de longitude e latitude, use `geography`, ou uma projeção métrica adequada.

### Séries temporais

Séries temporais são inserções contínuas, consultas por intervalo e retenção. Para volumes moderados, os mecanismos do próprio Postgres bastam:

- particionamento por tempo (capítulo 11), com `DETACH` e `DROP` para retenção;
- BRIN em `criado_em` (capítulo 4), pequeno para dado correlacionado com o tempo;
- agregações em materialized views ou tabelas de resumo (ver [`guia/18-view-materialized.md`](../../guia/18-view-materialized.md)).

Extensões como TimescaleDB adicionam compressão, agregações contínuas e políticas de retenção. Elas exigem avaliar licença e disponibilidade no provedor (capítulo 18).

## Laboratório

O ambiente usa a imagem oficial `pgvector/pgvector:pg18` para vetores e `postgis/postgis:18-3.6` para geografia. Os dois foram executados nesta revisão.

**Resultado esperado:** a busca vetorial com índice retorna os vizinhos mais próximos; `ST_DWithin` retorna só as lojas dentro do raio.

## Trade-offs

- **pgvector no Postgres**: um sistema a menos e transações junto com o dado de negócio. Limite de escala e de recall em volumes muito grandes.
- **Banco vetorial dedicado**: escala e recursos de busca maiores, ao custo de sincronizar dados e operar outro sistema (capítulo 20).
- **PostGIS**: padrão da indústria para dados espaciais, com custo de aprendizado e de extensão no provedor.
- **Séries temporais nativas**: simples e previsível, com menos recursos de compressão que extensões específicas.

## Armadilhas

- Assumir que o índice vetorial é exato. Ele é aproximado; meça o recall com um conjunto de teste.
- Filtrar por tenant depois do índice vetorial e esperar `k` resultados.
- Usar `geometry` com longitude e latitude e interpretar a distância como metros.
- Índice HNSW que não cabe na memória do servidor. A latência cai de forma abrupta.
- Usar extensão de séries temporais sem confirmar suporte no provedor gerenciado.

## Critérios de decisão

- Busca semântica pequena ou média, com dados que já estão no Postgres: pgvector é um bom primeiro passo.
- Busca semântica de grande escala com exigências de latência e recall: avalie banco vetorial dedicado, com medição.
- Dados geográficos: PostGIS.
- Séries temporais de volume moderado: particionamento e BRIN primeiro. Extensão específica só com necessidade medida.
