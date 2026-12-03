# Capítulo 28 — Testar antes de confiar: ambientes efêmeros e capacity planning

**Laboratório:** [`livro/labs/cap28-testes.sh`](../labs/cap28-testes.sh) (suíte de RLS, verificada no PostgreSQL 18)

## Problema

Uma migração passa no ambiente de desenvolvimento com 1.000 linhas e falha em produção com 200 milhões. Uma política de RLS parece correta até uma role de relatório cruzar tenants. Um backup "existe" e nunca foi restaurado. Testar só no ambiente que nunca se parece com produção não protege contra o que importa.

## Mecanismo

### Ambientes efêmeros

Um ambiente efêmero é criado para um teste e destruído depois. Para banco de dados, isso significa um contêiner ou um snapshot do próprio banco, com esquema e dados representativos. Vantagens:

- o teste começa sempre do mesmo estado;
- não há resíduo de um teste anterior;
- o custo é só o tempo de execução.

Os laboratórios deste livro usam um contêiner `postgres:18` com `docker compose`. O mesmo padrão serve para testes de integração.

### O que testar em banco

- **Migrações** em uma cópia do esquema e de um volume representativo. O tempo e os locks medidos ali são o que se espera em produção (capítulo 21).
- **RLS** com roles e tenants distintos, incluindo tentativas de acesso cruzado (capítulo 22).
- **Concorrência** em operações críticas: estoque, saldo, reserva e idempotência (capítulos 3 e 14).
- **Restauração de backup** em ambiente separado, com comparação de contagens e somas (capítulo 7).
- **Consultas críticas** com `EXPLAIN (ANALYZE, BUFFERS)` e comparação antes e depois de cada mudança (capítulo 5).

### Dados representativos

Um volume pequeno esconde problemas de plano e de tempo. A regra é: o conjunto de teste deve ter o mesmo formato, a mesma distribuição de valores (incluindo valores muito frequentes) e um volume proporcional ao de produção. Sem a distribuição, o planejador escolhe planos diferentes (capítulo 5).

Dados de produção só entram no teste se forem anonimizados. Dados pessoais em ambiente de desenvolvimento são um incidente.

### Capacity planning

Capacity planning é prever recursos com base em crescimento medido. O que medir (capítulo 23):

- crescimento de dados por dia;
- escritas por segundo, no pico;
- conexões no pico (capítulo 10);
- tamanho do working set em memória;
- IOPS sustentado.

Com essas cinco métricas, dá para projetar 12 meses e identificar o recurso que chega a 70% primeiro.

### Checklist pré-produção

Antes de liberar uma mudança de banco, responda:

- Qual é o rollback? Foi testado?
- Há lock esperado? Qual a duração medida no ambiente de teste?
- A métrica de sucesso foi definida?
- O alerta existe?
- O dono do componente sabe responder por ele?

## Laboratório: uma suíte que pega regressão

O [script](../labs/cap28-testes.sh) executa uma suíte de cinco afirmações sobre a política de RLS do capítulo 22. Ele roda duas vezes:

1. **Cenário correto:** as cinco afirmações passam. Tenant 1 vê dois pedidos, tenant 2 vê um, sem contexto não se vê nada, e a inserção para outro tenant é bloqueada.
2. **Regressão simulada:** depois do setup, a RLS é desligada, como se alguém tivesse feito um `ALTER` incorreto. A suíte falha na primeira afirmação de isolamento, com `FALHOU`.

É esse o valor de um teste: ele não depende de alguém lembrar de olhar. Se a regra quebra, o script falha e o erro aparece antes do deploy. O mesmo raciocínio pegaria o erro do capítulo 10 original: uma política com `FOR INSERT, UPDATE` nem chega a ser criada, e o setup falha.

## Trade-offs

- **Ambiente de teste fiel** é caro de manter e de popular. Sem ele, o teste dá falsa segurança.
- **Teste em produção** (com dados reais, em leitura ou com canário) tem o retorno mais verdadeiro, com risco maior. Só faça com controle e rollback.
- **Testes automatizados** pegam regressão cedo, mas não substituem a medição de desempenho com dados reais.

## Armadilhas

- Testar migração com 1.000 linhas e concluir que o tempo em produção será parecido.
- Testar RLS só com o usuário dono da tabela (que ignora a política, se não houver `FORCE`).
- Restauração de backup nunca executada.
- Dados de produção não anonimizados em ambiente de teste.
- Ambiente de teste que diverge de produção em versão, extensões ou parâmetros.
- Métrica de capacidade calculada na média, sem considerar o pico.

## Critérios de decisão

- Toda migração de tabela grande é testada em volume proporcional, com o tempo e os locks registrados.
- Políticas de segurança têm teste automatizado com role de aplicação real.
- A restauração de backup é testada em calendário fixo, com resultado registrado.
- O ambiente de teste usa a mesma versão e as mesmas extensões de produção.
- O checklist pré-produção faz parte do processo de revisão (capítulo 25).

Este capítulo corresponde aos capítulos 31 e 33 do guia de decisão em [`guia/`](../../guia/README.md).
