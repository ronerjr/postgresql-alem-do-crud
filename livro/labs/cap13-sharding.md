# Laboratório do capítulo 13 — Sharding

Este capítulo não tem laboratório executável no contêiner padrão. Sharding exige pelo menos dois nós, e a extensão Citus tem imagem própria.

Para reproduzir localmente com Citus, use a imagem oficial de Citus compatível com o PostgreSQL 18 e a documentação do projeto para criar um coordenador e dois workers. Os passos de referência:

```sql
-- No coordenador
CREATE EXTENSION citus;
SELECT citus_add_node('worker1', 5432);
SELECT citus_add_node('worker2', 5432);

CREATE TABLE pedidos (
  tenant_id uuid NOT NULL,
  id        bigint NOT NULL,
  valor     numeric(10,2),
  PRIMARY KEY (tenant_id, id)
);
SELECT create_distributed_table('pedidos', 'tenant_id');

-- Consulta de um tenant vai a um único nó
EXPLAIN SELECT * FROM pedidos WHERE tenant_id = '11111111-1111-1111-1111-111111111111';
```

Status: **não executado nesta revisão**. Os comandos seguem a API do Citus, mas verifique a versão da extensão antes de usar.
