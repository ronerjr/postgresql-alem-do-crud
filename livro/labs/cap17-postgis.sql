-- Capítulo 17 — PostGIS: consultas geográficas
-- Rodar no contêiner 'geo' (imagem postgis/postgis:18-3.6).

CREATE EXTENSION IF NOT EXISTS postgis;
DROP TABLE IF EXISTS lojas;
CREATE TABLE lojas (id int PRIMARY KEY, nome text, geom geography(Point, 4326));
INSERT INTO lojas VALUES
  (1, 'Centro',   ST_GeogFromText('POINT(-46.6333 -23.5505)')),
  (2, 'Paulista', ST_GeogFromText('POINT(-46.6560 -23.5613)')),
  (3, 'Interior', ST_GeogFromText('POINT(-47.0600 -22.9000)'));
CREATE INDEX lojas_geom_idx ON lojas USING gist (geom);

-- Lojas a menos de 3 km de um ponto
SELECT nome, round(ST_Distance(geom, ST_GeogFromText('POINT(-46.65 -23.56)'))) AS metros
FROM lojas
WHERE ST_DWithin(geom, ST_GeogFromText('POINT(-46.65 -23.56)'), 3000)
ORDER BY metros;
-- Esperado: Centro e Paulista; Interior fica fora.

-- Distância real em metros (geography usa a superfície da Terra)
SELECT ST_Distance(ST_GeogFromText('POINT(-46.6333 -23.5505)'),
                   ST_GeogFromText('POINT(-46.6560 -23.5613)')) AS metros_centro_paulista;
