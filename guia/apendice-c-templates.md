---
titulo: Apêndice C — Templates prontos
parte: Apêndices
capitulo: C
status: completo
---

# Apêndice C — Templates prontos

Copie e adapte estes templates diretamente para o seu time. Versões em arquivo, prontas para uso, estão em [`templates/`](../templates/).

## ADR (Architecture Decision Record)

```markdown
# ADR-XXX — [Título curto da decisão]

Data: AAAA-MM-DD
Status: Proposto / Aceito / Substituído

Contexto:
[Qual problema motivou esta decisão?]

Decisão:
[O que foi decidido, de forma direta e verificável.]

Alternativas consideradas:
- [Opção simples]
- [Opção intermediária]
- [Opção especializada]

Trade-offs aceitos:
[O que se ganha e o que se perde com esta escolha.]

Métricas de sucesso:
[Como saberemos se funcionou?]

Revisão:
[Quando esta decisão será reavaliada?]
```

## RFC técnica (uma página)

```markdown
# RFC-XXX — [Título da proposta]

## Problema e impacto
## Contexto e restrições
## Opções consideradas (simples / intermediária / especializada)
## Decisão proposta
## Trade-offs
## Plano de rollout (feature flag, canário, rollback)
## Métricas de sucesso e ponto de reavaliação
```

## Checklist de migration em produção

```markdown
- [ ] A migration foi testada em cópia representativa do schema e volume?
- [ ] Existe risco de lock prolongado? Qual a duração estimada?
- [ ] O backfill roda em lotes, com pausa e métrica de progresso?
- [ ] Há plano de rollback testado, não apenas teórico?
- [ ] O horário de execução evita pico de tráfego?
- [ ] Quem é o owner responsável por acompanhar a execução?
- [ ] Critério definido para a etapa de "contrair"?
```

## Checklist de decisão de infraestrutura

```markdown
- [ ] Qual problema concreto motiva adicionar esta tecnologia?
- [ ] O Postgres já resolveria isso nativamente?
- [ ] Qual o custo de operação e de reversão?
- [ ] Qual métrica vai indicar que "chegou a hora" desta tecnologia?
- [ ] Quem será o owner operacional desta nova peça?
- [ ] Essa decisão foi registrada em ADR/RFC?
```
