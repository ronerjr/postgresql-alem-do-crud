# Capítulo 27 — Custo de reversibilidade

**Laboratório:** não há laboratório. Use a tabela abaixo como checklist ao propor uma decisão.

## Problema

Duas opções parecem igualmente boas. Uma é fácil de desfazer; a outra é quase irreversível. O time escolhe a mais sofisticada, e seis meses depois descobre que errou. A pergunta que economiza esse erro não é "qual é melhor?", mas "se estivermos errados, quanto custa voltar atrás?"

## Mecanismo

### Reversibilidade como critério

Toda decisão tem dois custos: o de implantar e o de reverter. A implantação é visível e entra no planejamento. A reversão é invisível até o dia em que é necessária, e costuma ser a maior parte do custo real.

Decisões com baixa reversibilidade merecem mais análise, mais evidência e mais revisão. Decisões reversíveis podem ser tomadas rápido e revistas depois.

### Exemplos de reversão por tipo de decisão

| Decisão | Custo de reversão | Por quê |
|---|---|---|
| Cache local → Redis | Baixo | O cache é descartável; a aplicação volta ao banco |
| JSONB → colunas normalizadas | Médio | Exige migração de dados e de consultas (capítulo 21) |
| Monólito → microserviços | Alto | Fronteiras, dados e contratos ficam distribuídos |
| Modelo multi-tenant (schema ou banco por tenant) | Alto | Migrar tenants entre modelos é operação de dados em escala |
| Escolha de chave de distribuição (sharding) | Alto | Mudar a chave é mover dados entre nós (capítulo 13) |
| Adoção de uma extensão | Médio | Depende de uso nas consultas, índices e no provedor (capítulo 18) |

### Como reduzir o custo de reversão

- **Isole a decisão atrás de uma interface.** Quem consome o dado não deve saber onde ele está.
- **Use expand-contract** para mudanças de esquema (capítulo 21). Cada fase é reversível.
- **Mantenha um caminho de volta testado.** Um rollback que nunca foi executado é uma suposição.
- **Escolha a opção menos irreversível que resolve o problema medido.**
- **Adie o que pode ser adiado** (capítulo 26). Decisão adiada com informação é mais barata que decisão antecipada.

## Trade-offs

- **Decisão reversível** dá agilidade, com risco de trocar muitas vezes sem ganho de longo prazo.
- **Decisão irreversível** exige análise e disciplina, em troca de uma base estável.
- Nem toda irreversibilidade é ruim. O objetivo é reconhecê-la, não evitá-la.

## Armadilhas

- Tratar toda decisão com o mesmo rigor. Gasta tempo onde não importa e relaxa onde importa.
- Ignorar o custo de reversão porque ele só aparece no futuro.
- Chamar de "reversível" algo que só é reversível em teoria, sem caminho testado.
- Esquecer que dados gravados em um formato novo também precisam voltar ao antigo.

## Critérios de decisão

- Antes de cada decisão de arquitetura de dados, escreva o custo de reversão em uma linha.
- Decisões de custo alto exigem RFC (capítulo 25) e evidência medida.
- Decisões de custo baixo podem ser ADR curto, com revisão marcada.
- Para cada decisão de custo médio ou alto, defina o sinal que indicaria que vale reverter.

Este capítulo corresponde ao capítulo 27 do guia de decisão em [`guia/`](../../guia/README.md).
