---
titulo: O índice certo acelera; o errado cobra juros
parte: 3 — Performance que não nasce de achismo
capitulo: 6
status: esboço
---

# Capítulo 6 — O índice certo acelera; o errado cobra juros

Índices (B-tree, GIN, GiST, BRIN) aceleram leitura, mas cada índice adiciona custo de escrita e armazenamento.

## O erro comum

Criar índice em toda coluna usada em `WHERE` sem medir impacto na escrita, ou basear o índice apenas em uma coluna isolada.

```sql
CREATE INDEX CONCURRENTLY idx_pedidos_pendentes_por_cliente
ON pedidos (cliente_id, criado_em DESC)
WHERE status = 'pendente';
```

Prefira `CREATE INDEX CONCURRENTLY` em produção para evitar bloqueio prolongado de escrita durante a criação.

> "Índice não é otimização automática: é uma troca entre leitura, escrita e armazenamento."

<!-- Esboço: faltam "Use quando / Não use quando" e "Troca de arquitetura". -->
