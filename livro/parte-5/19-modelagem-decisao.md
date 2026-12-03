# Capítulo 19 — Modelagem como decisão de produto

**Laboratório:** [`livro/labs/cap19-constraints.sql`](../labs/cap19-constraints.sql) (verificado no PostgreSQL 18)

## Problema

O modelo de dados define o que a aplicação consegue perguntar, com que custo, e o que será difícil mudar depois. Uma tabela com a forma errada pode funcionar por anos e depois virar a maior dívida do sistema. Como escolher a forma sem adivinhar o futuro?

## Mecanismo

### O modelo responde a perguntas

Um modelo é uma coleção de respostas para perguntas que a aplicação fará. Antes de desenhar tabelas, liste:

- as **três a cinco consultas mais frequentes** e as mais críticas;
- as **escritas** que precisam ser atômicas entre si;
- o **volume** esperado em um e em três anos;
- quais **invariantes** precisam ser garantidas pelo banco.

Esse levantamento decide os índices, o particionamento, a chave e o isolamento de cada operação.

### Normalização como custo e como proteção

A normalização reduz duplicação e protege contra inconsistência: o nome de um cliente está em um lugar só. O custo é joins, que o planejador resolve bem com índices (capítulo 5). Desnormalizar é reduzir joins em troca de duplicação, e a duplicação precisa de um mecanismo para se manter consistente (trigger, atualização na aplicação ou tabela de leitura, capítulo 21).

Regra prática: normalize o que muda e é compartilhado; desnormalize o que é lido em massa e muda pouco, e registre quem mantém a cópia.

### Chave primária: identidade é uma decisão

- **`bigint` identity**: compacto, ordenado, eficiente em base centralizada.
- **UUID**: gerado fora do banco, útil para integrações e distribuição. UUIDv7 (função `uuidv7()` disponível no PostgreSQL 18) mantém ordenação temporal e reduz fragmentação de índice. *(PG17: `uuidv7()` não existe no núcleo; gere em código ou use extensão.)*
- **Chave natural** (CPF, e-mail, código de produto): tenta ser única para sempre, e quase sempre não é. Mudança de chave natural é migração.

A comparação entre UUID e BIGSERIAL está em detalhe no guia de decisão, em [`guia/25-uuid-bigserial.md`](../../guia/25-uuid-bigserial.md).

### Tipos e restrições como documentação

Uma coluna `text` com status livre aceita qualquer coisa. Um `CHECK`, um `ENUM` ou uma tabela de referência com chave estrangeira diz ao futuro engenheiro o que é válido. Restrições são o contrato do dado. Use-as desde o primeiro dia; é muito mais difícil adicioná-las depois, com dados sujos.

```sql
CREATE TABLE pedidos (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  status text NOT NULL CHECK (status IN ('criado','pago','enviado','cancelado')),
  valor numeric(10,2) NOT NULL CHECK (valor >= 0)
);
```

### Mudança de modelo tem custo

Toda decisão de modelo tem um custo de reversão (capítulo 27). Renomear uma coluna usada por dez serviços é uma migração com janela (capítulo 21). Mudar a chave de distribuição é uma migração de dados. Escreva, junto com a decisão, o que custaria voltar atrás.

## Trade-offs

- **Modelo normalizado**: consistência forte, consultas flexíveis, joins mais caros em leitura massiva.
- **Modelo desnormalizado**: leitura rápida e simples, duplicação e risco de divergência.
- **JSONB para parte do modelo**: flexibilidade, com tipos e restrições mais fracos (capítulo 15).
- **Chave artificial**: estável e simples, mas sem significado de negócio; exige índice único na chave natural quando ela importa.

## Armadilhas

- Modelar a partir da tela, e não das consultas e invariantes. A tela muda; o dado permanece.
- Usar `text` para tudo e confiar na aplicação para validar.
- Tratar a chave natural como imutável sem verificar.
- Criar uma coluna JSON para "depois ver" e nunca mais revisar.
- Deixar tabelas sem dono (capítulo 25).

## Critérios de decisão

- Liste as consultas e invariantes antes do DDL.
- Adicione `NOT NULL`, `CHECK` e chaves estrangeiras por padrão, e relaxe com justificativa.
- Para cada desnormalização, registre quem mantém a cópia e como.
- Escreva o custo de reversão junto com a decisão de modelo, em ADR (capítulo 25).

## Laboratório: o que o banco recusa

O [laboratório](../labs/cap19-constraints.sql) cria duas versões da mesma tabela de pedidos. Na primeira, sem restrições, o banco aceita um cliente inexistente, um status digitado errado, um valor negativo e um valor ausente. Na segunda, com `NOT NULL`, `CHECK` e chave estrangeira, cada um desses dados é recusado com uma mensagem específica.

A terceira parte mostra uma regra que uma `CHECK` não alcança, porque ela enxerga só a linha nova: um pedido cancelado não pode voltar a `pago`. Para isso, usa-se um trigger, que tem acesso à linha antiga (`OLD`) e à nova (`NEW`).

Resultado observado: as três primeiras restrições bloqueiam os dados inválidos, o trigger bloqueia a transição indevida, e o pedido continua `cancelado`.

