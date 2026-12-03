---
titulo: Introdução
parte: Introdução
capitulo: 0
status: completo
---

# PostgreSQL Além do CRUD — Introdução

Em 2004, a curiosidade de Roner Dâmaso Junior por desenvolvimento web começou com FrontPage e Dreamweaver. Em 2012, isso virou carreira profissional em Tecnologia. Desde então, a jornada passou da construção de software para arquitetura de sistemas distribuídos, dados e plataformas em escala. Hoje ele atua como Staff-level Software Engineer e Arquiteto Técnico.

## Experiências que orientam o conteúdo

- **Arquitetura de plataforma e modernização de monólitos:** decomposição de sistemas legados em microsserviços orientados a domínio, definição de fronteiras de serviço, fluxos de eventos e padrões como Transactional Outbox.
- **Dados e segurança de acesso:** modelagem relacional e NoSQL, estratégias de leitura/escrita e modelos híbridos de autorização (ABAC/RBAC).
- **Confiabilidade e eficiência de custos (FinOps):** observabilidade, alertas, análise de CPU/memória e redução de gastos em nuvem sem abrir mão de performance.
- **Produtos digitais e experimentação:** redesenho de aplicações, testes A/B, descoberta com clientes e automação de processos.
- **Liderança técnica e mentoria:** condução de squads multidisciplinares, evolução de fluxo de entrega (Kanban, WIP, forecasting) e mentoria de engenheiros.

## O objetivo deste guia

Ajudar desenvolvedores, Tech Leads, DBAs, SREs e arquitetos a tomar decisões de dados e plataforma com mais clareza: quando manter a solução simples, quando medir antes de otimizar e quando adicionar complexidade de forma deliberada.

> "Arquitetura madura é a capacidade de evoluir com evidência, sem pagar caro pelo erro."

## Sobre este guia

A maioria dos materiais sobre PostgreSQL ensina sintaxe. Este guia parte de outro lugar: PostgreSQL como ferramenta de decisão de arquitetura. Você não vai decorar comandos. Vai aprender a reconhecer quando o PostgreSQL já resolve um problema que você estava prestes a resolver adicionando mais uma peça de infraestrutura — e, igualmente importante, quando ferramentas especializadas ainda são a escolha certa.

Cada capítulo das Partes 1 a 5 deveria seguir o formato:

- **O erro comum** — a armadilha recorrente
- **Use quando / Não use quando** — critérios objetivos
- **Troca de arquitetura** — o que se ganha e o que se perde
- **Exemplo em código** — mínimo viável e seguro para produção
- **Para salvar** — frase compartilhável

A Parte 6 amplia a lente: sai do recurso específico do Postgres e entra em decisões de arquitetura de sistema como um todo. A Parte 7 transforma esses conceitos em práticas de engenharia para times reais — rollout, custo, governança e RFCs.

Os exemplos foram escritos para PostgreSQL 15 ou superior. Recursos que dependem de extensões (pgvector, PostGIS, pg_cron) ou de configuração de servidor podem exigir habilitação prévia e variam conforme o provedor gerenciado — o Capítulo 30 trata desse ponto em detalhe.

## Como usar este guia por perfil e estágio

Este guia foi escrito para ser consultado, não lido de capa a capa. Escolha a rota que corresponde ao seu papel ou ao momento atual da empresa.

**Rota 1 — Backend / MVP.** Equipe pequena, validando produto. Cap. 1–2, Cap. 3, Cap. 9, Cap. 26 e o checklist final.

**Rota 2 — Tech Lead de SaaS em tração.** Multi-tenant, primeiros clientes grandes. Cap. 2, Cap. 10 e 24, Cap. 15, Cap. 20–21 e a Parte 7 completa.

**Rota 3 — DBA / SRE.** Responsável por confiabilidade e operação. Cap. 6–8, Cap. 11, Cap. 12, Cap. 28, Cap. 29 e Cap. 33.

**Rota 4 — Arquiteto / Staff Engineer.** Decisões que atravessam times. Parte 6 completa, Cap. 27, Cap. 31, Cap. 32, Cap. 34 e Apêndice C.

**Rota 5 — Empresa em escala.** Múltiplos times e domínios. Cap. 14–15, Cap. 22, Cap. 30, Cap. 31–32 e Cap. 26 revisitado com escala real.

## Estudo de caso contínuo — Aurora Marketplace

Para conectar os capítulos, o guia acompanha uma empresa fictícia: a Aurora Marketplace, um SaaS B2B multi-tenant que conecta lojistas a compradores corporativos. Caixas "Caso contínuo" mostram como a mesma equipe evolui suas decisões conforme a empresa cresce.

| Estágio | Contexto da Aurora | Prioridade de arquitetura |
|---|---|---|
| MVP (mês 1–6) | 1 time, poucos clientes, tudo em um único schema | Velocidade e reversibilidade |
| Tração (mês 6–18) | Primeiros clientes grandes, multi-tenant real, picos de catálogo | Segurança por tenant e performance de busca |
| Escala (ano 2+) | Múltiplos times, milhões de pedidos/mês, exigências de SLA | Governança, custo e particionamento |
