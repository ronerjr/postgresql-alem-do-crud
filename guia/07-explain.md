---
titulo: Pare de adivinhar: use EXPLAIN (ANALYZE, BUFFERS)
parte: 3 — Performance que não nasce de achismo
capitulo: 7
status: esboço
---

# Capítulo 7 — Pare de adivinhar: use EXPLAIN (ANALYZE, BUFFERS)

O plano de execução mostra exatamente onde o tempo é gasto — sequential scans, joins ineficientes, estimativas erradas.

```sql
EXPLAIN (ANALYZE, BUFFERS)
SELECT * FROM pedidos WHERE cliente_id = 42;
```

> **Atenção:** `EXPLAIN ANALYZE` executa a instrução de fato. Para `UPDATE`, `DELETE` e `INSERT`, envolva em uma transação com `ROLLBACK`.

```sql
BEGIN;
EXPLAIN (ANALYZE, BUFFERS)
UPDATE pedidos SET status = 'cancelado' WHERE id = 42;
ROLLBACK;
```

> "Otimização sem EXPLAIN (ANALYZE, BUFFERS) é achismo caro."

<!-- Esboço: faltam "Use quando / Não use quando" e "Troca de arquitetura". -->
