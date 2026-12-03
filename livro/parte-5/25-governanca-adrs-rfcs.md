# Capítulo 25 — Governança, ADRs e RFCs

**Laboratório:** não há laboratório. Use os templates em [`templates/`](../../templates/) e o inventário do capítulo 18.

## Problema

Seis meses depois, ninguém lembra por que a tabela de pedidos é particionada por mês, quem é dono dela, qual extensão foi aprovada e por que a réplica não é síncrona. As decisões existem só na cabeça de quem as tomou, e o próximo engenheiro refaz tudo do zero, ou pior, troca sem saber do custo. Como tornar a decisão durável?

## Mecanismo

### Decisão durável

Uma decisão de arquitetura de dados precisa de três coisas registradas:

1. **O contexto**: qual problema, medido, e quais restrições.
2. **A decisão**: o que foi escolhido e o que ficou de fora.
3. **Os critérios de reavaliação**: o que, se mudar, reabre a decisão.

Sem o terceiro item, a decisão vira dogma.

### ADR: decisão registrada

Um ADR (Architecture Decision Record) é um documento curto, versionado junto ao código, que registra uma decisão. Estrutura do template do repositório ([`templates/adr-template.md`](../../templates/adr-template.md)):

- status (proposto, aceito, substituído);
- contexto e forças;
- decisão;
- alternativas consideradas, com prós e contras;
- consequências, com custo, performance, observabilidade e manutenção;
- métricas de sucesso e data de revisão.

ADRs não são apagados. Quando uma decisão muda, o novo ADR marca o antigo como substituído.

### RFC: proposta antes da decisão

Uma RFC é uma proposta que pede opinião antes de decidir. Ela é o instrumento para mudanças grandes ou que afetam vários times. O template ([`templates/rfc-template.md`](../../templates/rfc-template.md)) inclui opções em três níveis (simples, intermediária, especializada), decisão proposta, trade-offs e plano de rollout com rollback.

Regra prática: decisão local e reversível vira ADR. Decisão que atravessa times ou é cara de reverter vira RFC, e a RFC aprovada gera um ADR.

### Owner

Cada schema, domínio de dados, extensão e serviço de banco tem um **owner**: a pessoa ou o time que responde por ele. Sem owner, ninguém atualiza, e ninguém responde no incidente.

Registre owner, finalidade e prazo de revisão. O inventário de extensões (capítulo 18) e o de schemas seguem a mesma lógica.

### Revisão de migrações e mudanças de risco

Estabeleça critério claro para revisão obrigatória: migração com lock prolongado, backfill em tabela grande, mudança de chave de distribuição, nova extensão, mudança de política de retenção. Revisão não é burocracia quando o critério é objetivo e curto.

### Convenções

Documente o que o time decidiu uma vez e não quer rediscutir: nomes de tabelas e colunas, timezone (armazene em `timestamptz`, em UTC), tipo de ID, soft delete ou não, auditoria, retenção. Convenção escrita evita a mesma discussão a cada projeto.

## Trade-offs

- **Documentar tudo** dá rastreabilidade, com custo de manutenção e de leitura. Documente decisões que você revisaria em um ano.
- **ADR curto** é lido. ADR longo vira arquivo morto.
- **Revisão obrigatória** protege contra erro caro, com custo de tempo. Limite-a a mudanças de risco.

## Armadilhas

- Decisão tomada em reunião e nunca escrita.
- ADR sem critério de revisão: vira dogma.
- Owner que saiu do time e ninguém atualizou.
- Substituir um ADR sem remover a referência ao antigo.
- Burocracia para toda mudança, até as pequenas, que leva o time a contornar o processo.
- RFC sem alternativas. Sem alternativa, não há decisão, só anúncio.

## Critérios de decisão

- Toda decisão com custo de reversão médio ou alto tem ADR com critério de reavaliação.
- Toda decisão que atravessa times tem RFC antes da implementação.
- Todo schema, extensão e serviço de banco tem owner registrado, revisado trimestralmente.
- Convenções ficam em um documento versionado, referenciado pelos ADRs.
- O processo de revisão cabe em uma página, e cada critério é objetivo.
