# Capítulo 15 — JSONB, arrays e ranges

**Laboratório:** [`livro/labs/cap15-jsonb-arrays-ranges.sql`](../labs/cap15-jsonb-arrays-ranges.sql)

## Problema

Produtos têm atributos que variam por categoria. Tags de artigos são listas. Reservas de sala são intervalos de tempo que não podem se sobrepor. O Postgres oferece tipos para cada um. Quando usar, e quando o tipo vira um problema?

## Mecanismo

### JSONB

`jsonb` guarda o documento em formato binário, já decomposto. A leitura de uma chave não precisa reanalisar o texto. Operadores principais:

- `->` e `->>`: acessa chave (o segundo devolve texto);
- `#>` e `#>>`: acessa caminho;
- `@>`: contém (o documento tem este subconjunto);
- `?`: existe a chave.

`@>` e `?` são indexáveis com GIN. Expressões como `atributos->>'cor'` são indexáveis com B-tree sobre a própria expressão.

Um índice GIN padrão sobre `jsonb` indexa todas as chaves e valores. Ele é grande e atende consultas de contenção. Para uma chave fixa e frequente, um índice de expressão é menor e mais rápido.

### Arrays

Arrays de tipos básicos são uma forma simples de listas pequenas e fixas por linha. Operadores: `@>` (contém todos), `&&` (interseção), `=` (igualdade). GIN atende `@>` e `&&`.

Arrays não são normalizados: não há chave estrangeira por elemento, e consultar "todas as linhas com a tag X" é fácil, mas atualizar uma tag em milhões de linhas é uma reescrita de cada linha.

### Ranges

`tstzrange`, `int4range`, `daterange` representam intervalos. Operadores: `&&` (sobrepõe), `@>` (contém), `<@` (está contido). Uma **exclusion constraint** com `GIST` impede sobreposição no próprio banco:

```sql
EXCLUDE USING gist (sala WITH =, periodo WITH &&)
```

Sem isso, a regra "uma sala, uma reserva por vez" depende de uma verificação na aplicação, que falha sob concorrência (capítulo 2).

### Colunas geradas

Uma coluna `GENERATED ALWAYS AS (...) STORED` extrai um valor de JSON para coluna própria, mantida pelo banco. Ela tem estatísticas do planejador (capítulo 5) e índice comum. É a forma de "promover" um atributo quando ele passa a ser usado em filtro e agregação.

## Laboratório

Execute [`cap15-jsonb-arrays-ranges.sql`](../labs/cap15-jsonb-arrays-ranges.sql):

1. Índice GIN sobre `atributos` muda `@>` de Seq Scan para Bitmap Index Scan.
2. Índice de expressão para `atributos->>'cor'`.
3. Arrays com GIN e `@>`.
4. Coluna gerada `cor` com índice comum.
5. Exclusion constraint: a segunda reserva sobreposta é recusada pelo banco.

**Resultado esperado:** a inserção sobreposta falha com `conflicting key value violates exclusion constraint`. Esse erro é o comportamento desejado.

## Trade-offs

- **JSONB** dá flexibilidade de esquema, ao custo de tipos fracos, validação mais difícil e planos menos previsíveis.
- **Arrays** são simples e rápidos para listas pequenas, mas não têm integridade referencial por elemento.
- **Ranges com exclusion constraint** são a forma mais segura de garantir não-sobreposição, mas o índice GIST é mais pesado que B-tree.
- **Coluna gerada** custa espaço e tempo de escrita, e ganha desempenho previsível em filtros.

## Armadilhas

- Guardar em JSONB um campo que aparece em `WHERE`, `JOIN` ou `GROUP BY` em toda consulta (capítulo 19). Promova a coluna.
- Índice GIN completo em `jsonb` quando só uma chave é consultada.
- Array de tags que cresce sem limite. Uma linha com mil elementos fica pesada para atualizar.
- Verificar sobreposição de reservas com `SELECT` antes do `INSERT`. Duas transações passam pela verificação ao mesmo tempo.
- Conversão de tipo em `->>` (`::numeric`) dentro de `WHERE` sem índice de expressão correspondente.

## Critérios de decisão

- Atributos variáveis e lidos como documento: JSONB. Atributos usados em filtro, ordenação ou relatório: coluna.
- Listas pequenas, fixas e consultadas por contenção: array. Listas que crescem ou têm dados próprios: tabela filha.
- Qualquer regra de "não sobrepor" ou "sem conflito de período": exclusion constraint.
- Antes de adotar JSONB, escreva as três consultas mais frequentes. Se elas dependem de uma chave específica, modele essa chave.
