---
titulo: Apêndice B — Recursos complementares
parte: Apêndices
capitulo: B
status: completo
---

# Apêndice B — Recursos complementares

Referências rápidas para consulta no dia a dia.

## Tipos de JOIN

| Tipo | Retorna |
|---|---|
| `INNER JOIN` | Apenas linhas com correspondência em ambas as tabelas. |
| `LEFT JOIN` | Todas as linhas da tabela da esquerda, com ou sem correspondência. |
| `RIGHT JOIN` | Todas as linhas da tabela da direita, com ou sem correspondência. |
| `FULL JOIN` | Todas as linhas de ambas as tabelas, combinadas quando possível. |
| `CROSS JOIN` | Produto cartesiano entre as duas tabelas. |

## Comandos psql essenciais

| Comando | Função |
|---|---|
| `\dt` | Lista as tabelas do schema atual. |
| `\d nome_tabela` | Mostra a estrutura de uma tabela. |
| `\l` | Lista os bancos de dados. |
| `\c nome_banco` | Conecta a outro banco de dados. |
| `\timing` | Mostra o tempo de execução de cada comando. |
| `\x` | Alterna exibição de resultados para formato expandido. |
| `\copy` | Importa ou exporta dados via CSV. |
