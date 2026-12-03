# Laboratório do capítulo 17 — pgvector, PostGIS e séries temporais

pgvector e PostGIS **não** vêm na imagem `postgres:18` padrão. Use a imagem com a extensão.

## pgvector

Imagem: `pgvector/pgvector:pg18`. Troque a imagem no `docker-compose.yml` ou rode:

```bash
docker run --rm -d --name pgvec -e POSTGRES_PASSWORD=postgres -p 5434:5432 pgvector/pgvector:pg18
docker exec -it pgvec psql -U postgres
```

```sql
CREATE EXTENSION vector;

CREATE TABLE docs (id bigserial PRIMARY KEY, conteudo text, embedding vector(3));
INSERT INTO docs (conteudo, embedding) VALUES
  ('gatos', '[1,0,0]'), ('cães', '[0.9,0.1,0]'), ('carros', '[0,0,1]');

-- Vizinhos mais próximos (distância L2)
SELECT conteudo FROM docs ORDER BY embedding <-> '[1,0,0]' LIMIT 2;

-- Índice aproximado HNSW (para volume grande)
CREATE INDEX ON docs USING hnsw (embedding vector_l2_ops);
```

Pontos de decisão (capítulo 17): índice HNSW é aproximado e tem custo de memória e de build; dimensão alta aumenta custo; o filtro com `WHERE` combinado com busca vetorial pode reduzir o recall do índice aproximado. Teste com dados reais.

Status: **roteiro não executado nesta revisão** (exige a imagem com pgvector).

## PostGIS

Imagem: `postgis/postgis:18-3.5` (confira a tag disponível para PostgreSQL 18).

```sql
CREATE EXTENSION postgis;
CREATE TABLE lojas (id int PRIMARY KEY, nome text, geom geography(Point, 4326));
INSERT INTO lojas VALUES
  (1, 'Centro',  ST_GeogFromText('POINT(-46.6333 -23.5505)')),
  (2, 'Paulista', ST_GeogFromText('POINT(-46.6560 -23.5613)'));
CREATE INDEX lojas_geom_idx ON lojas USING gist (geom);

-- Lojas a menos de 3 km de um ponto
SELECT nome FROM lojas
WHERE ST_DWithin(geom, ST_GeogFromText('POINT(-46.65 -23.56)'), 3000);
```

Status: **roteiro não executado nesta revisão**.

## Séries temporais sem extensão

Para volume moderado, particionamento por tempo (capítulo 11) e BRIN em `criado_em` (capítulo 4) já cobrem muitos casos. Extensões como TimescaleDB existem para agregações contínuas e compressão, e exigem avaliação de licença e de suporte no provedor.
