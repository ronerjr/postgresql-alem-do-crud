# Capítulo 21 — Migrações sem downtime: expand-contract

**Laboratório:** [`livro/labs/cap21-expand-contract.sql`](../labs/cap21-expand-contract.sql) (verificado no PostgreSQL 18)

## Problema

Você precisa dividir `nome_completo` em `primeiro_nome` e `sobrenome`, em uma tabela de 200 milhões de linhas, sem parar o serviço. A aplicação antiga e a nova vão rodar juntas por um tempo. Como mudar o esquema sem quebrar nenhuma das duas?

## Mecanismo

### Por que `ALTER TABLE` pode parar tudo

A maioria dos `ALTER TABLE` pede lock `ACCESS EXCLUSIVE` (capítulo 3). Enquanto a alteração espera o lock, toda leitura atrás dela também espera. Se a migração demora, o serviço inteiro para.

Alguns casos são baratos no Postgres moderno:

- `ADD COLUMN` sem `DEFAULT`, ou com `DEFAULT` constante, é só metadado (PG11+ para `DEFAULT` constante).
- `ADD CONSTRAINT ... NOT VALID` seguido de `VALIDATE CONSTRAINT` não bloqueia escrita durante a validação.
- `CREATE INDEX CONCURRENTLY` não bloqueia escrita, mas não pode rodar dentro de transação.

Outros são caros: `ADD COLUMN` com `DEFAULT` volátil reescreve a tabela; `ALTER COLUMN TYPE` reescreve; `SET NOT NULL` faz varredura completa.

### O padrão

**Expand-contract** separa a mudança em fases compatíveis entre si:

1. **Expandir**: adicione o novo, sem remover o antigo. As duas formas existem.
2. **Compatibilizar**: a aplicação escreve nas duas (ou um trigger faz isso).
3. **Backfill**: migre o dado antigo em lotes pequenos, com pausa e métrica de progresso.
4. **Migrar leitura**: consumidores passam a ler o novo, com comparação entre as formas.
5. **Contrair**: só quando nenhum código lê o antigo, remova-o.

Cada fase é deployável por si. Se algo der errado, a fase anterior continua funcionando.

### Backfill

Um `UPDATE` sem limite numa tabela grande segura locks de linha por muito tempo, gera WAL e dead tuples em massa (capítulos 6 e 9), e atrasa réplicas (capítulo 8). O backfill certo:

- processa lotes por faixa de chave (`id > ultimo AND id <= ultimo + 10000`);
- commita por lote, para liberar locks e permitir vacuum;
- pausa entre lotes conforme a carga;
- é idempotente (`WHERE coluna IS NULL`), para retomar após falha;
- registra progresso para acompanhar.

### Constraints sem bloqueio

```sql
ALTER TABLE pedidos ADD CONSTRAINT valor_positivo CHECK (valor >= 0) NOT VALID;
-- novas linhas são validadas; as antigas não
ALTER TABLE pedidos VALIDATE CONSTRAINT valor_positivo;   -- lock mais leve
```

Para `NOT NULL` em tabela grande, a alternativa é o `CHECK (coluna IS NOT NULL) NOT VALID` seguido de validação, e só depois `SET NOT NULL`, que em PG12+ aproveita a validação já feita.

### Índices e lock

`CREATE INDEX CONCURRENTLY` e `DROP INDEX CONCURRENTLY` evitam bloquear escritas. Use `lock_timeout` antes de qualquer DDL, para falhar rápido em vez de enfileirar.

## Laboratório

Execute [`cap21-expand-contract.sql`](../labs/cap21-expand-contract.sql). Ele percorre as fases em uma tabela de 200 mil clientes:

1. **Expandir**: `ADD COLUMN` das duas colunas novas, com `lock_timeout`.
2. **Compatibilizar**: trigger preenche as duas formas em toda escrita nova.
3. **Backfill**: 200 mil linhas preenchidas em lotes de 10 mil.
4. **Validar**: divergências entre formas = 0.
5. **Contrair**: não executado no laboratório. O script mostra o comando e explica por que é o ponto de não retorno.

**Resultado esperado:** antes do backfill, 200 mil linhas com `primeiro_nome` nulo. Depois, zero nulos e zero divergências.

## Trade-offs

- **Expand-contract** é seguro e lento: exige várias releases e disciplina.
- **Migração direta com janela** é rápida e simples, mas para o serviço. Aceitável em alguns casos, com comunicação e teste.
- **Trigger de compatibilização** cobre aplicações antigas, ao custo de lógica no banco e de manutenção. Remova-o na fase de contração.
- **Replicação lógica** permite migrar para outro esquema ou versão com pouco downtime, ao custo de operação mais complexa.

## Armadilhas

- `UPDATE` massivo em uma transação, em tabela grande.
- Contrair antes de confirmar que nenhuma versão da aplicação lê o formato antigo.
- Esquecer que deploys não são instantâneos: versões antiga e nova convivem.
- `ALTER TABLE` sem `lock_timeout`.
- Trigger de compatibilização que esquece `UPDATE`, não só `INSERT`.
- Backfill que não é idempotente: falha no meio e repete efeitos.

## Critérios de decisão

- Para tabela pequena e janela de manutenção aceita, migração direta pode bastar.
- Para tabela grande ou serviço que não pode parar, expand-contract com backfill em lotes.
- Antes de cada fase, defina o critério para avançar (divergências zero, métrica de leitura, tempo de backfill).
- Registre cada migração com plano de rollback testado (checklist em `templates/checklist-migration.md`).
