# Capítulo 26 — Não faça ainda: o que evitar cedo demais

**Laboratório:** não há laboratório. O critério é a medição que você faz no próprio sistema.

## Problema

Boa parte do custo de arquitetura em times novos não vem de decisões erradas. Vem de decisões corretas tomadas cedo demais: Redis antes de haver cache que pressione o banco, microserviços antes de haver times separados, particionamento antes de haver volume previsível. Cada peça adiantada custa operação, complexidade e reversão, sem ter trazido benefício ainda.

## Mecanismo

### Evidência antes da peça

Uma peça de infraestrutura se justifica por um sintoma medido, não por um futuro imaginado. Antes de adotar, confirme:

- o sintoma existe hoje, com número;
- a solução mais simples (índice, consulta, parâmetro, cache local) foi testada;
- há um dono operacional para a nova peça;
- há um critério para saber quando é hora de adotar.

### Quando adotar, por peça

| Peça | Não adote ainda se... | Adote quando... |
|---|---|---|
| Redis | o cache atual ainda não compete com o banco por recursos | precisar de TTL nativo, pub/sub ou throughput muito alto |
| Elasticsearch | a busca do Postgres atende volume e relevância | precisar de facetas complexas ou escala massiva |
| Microserviços | a equipe é pequena e o domínio ainda muda com frequência | houver times autônomos e gargalo comprovado |
| Particionamento | o volume ainda é administrável com índice e VACUUM regular | houver crescimento previsível e necessidade de retenção em lote |
| Banco por tenant | RLS com schema compartilhado ainda atende segurança e escala | houver exigência regulatória forte ou tenants muito desiguais |
| Banco vetorial dedicado | pgvector com HNSW ainda atende latência e volume | o volume de busca semântica justificar infraestrutura própria |

A tabela é um ponto de partida. O critério verdadeiro é o número do seu sistema.

### A pergunta certa

> "Essa tecnologia resolve o problema?" é a pergunta errada.
>
> "Eu já tenho o problema que ela resolve?" é a certa.

## Trade-offs

- **Adotar cedo** dá espaço para crescer, ao custo de complexidade e de operação antecipadas.
- **Adotar tarde** exige migração sob pressão. Isso só é pior se o sinal já estava lá e ninguém agiu.
- O equilíbrio está em definir o sinal que dispara a adoção, e acompanhá-lo.

## Armadilhas

- Adotar porque "o padrão da indústria é isso", sem sintoma medido.
- Não definir o sinal de adoção: a peça nunca é adotada, ou é adotada sem motivo.
- Confundir "vai precisar" com "precisa agora".
- Achar que retirar uma peça é fácil. Ela costuma deixar dados e dependências.

## Critérios de decisão

- Para cada peça proposta, escreva o sinal que a justifica, com número, e onde ele é medido.
- Se o sinal não existe, registre a decisão como "não agora" em ADR, com a data de revisão (capítulo 25).
- Revise a lista de "não agora" a cada trimestre. Itens que ficaram sem sinal por um ano saem da lista.

Este capítulo corresponde ao capítulo 26 do guia de decisão em [`guia/`](../../guia/README.md).
