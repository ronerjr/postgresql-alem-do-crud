# Capítulo 16 — Busca textual: Full-Text Search e trigramas

**Laboratório:** [`livro/labs/cap16-busca-textual.sql`](../labs/cap16-busca-textual.sql)

## Problema

A aplicação precisa de uma caixa de busca. O usuário digita "índices gin" ou "redis" ou erra uma palavra. A consulta `LIKE '%termo%'` varre a tabela inteira e não ordena por relevância. Como oferecer busca decente sem levar os dados para outro sistema?

## Mecanismo

### Full-Text Search

O FTS transforma texto em um **tsvector**: lexemas normalizados (minúsculas, sem acentos quando a configuração permite, raiz da palavra, sem *stop words*), com posições. A consulta vira um **tsquery**. O operador `@@` verifica se o documento casa com a consulta.

```sql
to_tsvector('portuguese', 'Índices B-tree e GIN') -- 'b-tre' 'gin' 'índic'
```

A configuração de idioma (`portuguese`, `english`, `simple`) define o dicionário. `simple` não remove stop words nem faz stemming. É útil para nomes próprios e códigos.

### Índice e coluna gerada

Calcular `to_tsvector` em cada consulta é caro (laboratório, Parte 1). A forma correta é uma coluna `tsvector` gerada com `STORED` e um índice GIN sobre ela (capítulo 15). O banco mantém a coluna em toda escrita.

Pesos (`setweight`) diferenciam título (A) de conteúdo (B) para o ranking.

### Consulta de usuário

`websearch_to_tsquery` aceita a sintaxe de busca comum: palavras, aspas para frase, `-` para excluir, `OR`. Prefira essa função a `to_tsquery`, que exige sintaxe de operadores e quebra com entrada livre.

### Ranking e destaque

`ts_rank` ordena por relevância, com pesos e frequência. `ts_headline` devolve um trecho com as palavras encontradas destacadas, sem precisar de segunda consulta.

### Trigramas

`pg_trgm` divide textos em trigramas (grupos de três caracteres). Ele serve para:

- `LIKE` e `ILIKE` com `%` no meio (o GIN com `gin_trgm_ops` atende);
- similaridade para erros de digitação (`similarity()`, `%` como operador).

FTS entende palavras; trigramas entendem caracteres. São complementares.

## Laboratório

Execute [`cap16-busca-textual.sql`](../labs/cap16-busca-textual.sql) com 200 mil artigos:

1. Busca sem índice: `to_tsvector` por linha, cerca de 1,5 s no ambiente de teste.
2. Com coluna `busca` e GIN: cerca de 34 ms para a mesma consulta, em termos de execução.
3. Ranking e destaque com `ts_rank` e `ts_headline`.
4. Trigrama atende `ILIKE '%redis%'`.
5. Comparação de *stop words* entre `portuguese` e `simple`.

**Resultado esperado:** a mudança de Seq Scan para Bitmap Index Scan é o ponto principal. Os tempos variam com a máquina; a proporção é o que importa.

## Trade-offs

- **FTS nativo** é suficiente para catálogos e buscas de conteúdo com escala moderada, sem outra infraestrutura.
- **Relevância sofisticada, facetas e agregações pesadas** pedem um motor dedicado (capítulo 23, Elasticsearch/OpenSearch).
- **Trigramas** atendem substring e erros de digitação, mas o índice é grande para textos longos.
- **Coluna gerada** duplica o conteúdo indexado em `tsvector`, com custo de espaço e de escrita.

## Armadilhas

- `to_tsvector` no `WHERE` sem índice de expressão. Cada linha é processada a cada consulta.
- Usar `to_tsquery` com entrada do usuário. Um caractere de sintaxe quebra a consulta.
- Configuração de idioma errada. Textos em português com `english` perdem acentos e stemming corretos.
- Esquecer `coalesce`. Um campo nulo zera o vetor inteiro.
- `LIKE '%termo%'` sem trigrama. Vira varredura completa.
- Achar que FTS faz busca por substring. Ele busca palavras. Use trigrama para substring.

## Critérios de decisão

- Busca por palavras em texto de catálogo ou conteúdo: FTS com coluna gerada e GIN.
- Busca por substring, nomes e códigos com erro de digitação: trigrama.
- Relevância avançada, facetas e agregações sobre grandes volumes: avalie motor dedicado, depois de medir o FTS com dados reais.
- Sempre valide a configuração de idioma com textos reais do domínio.
