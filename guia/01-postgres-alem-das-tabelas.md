---
titulo: PostgreSQL não é apenas um banco relacional
parte: 1 — Pensar PostgreSQL além das tabelas
capitulo: 1
status: completo
---

# Capítulo 1 — PostgreSQL não é apenas um banco relacional

PostgreSQL pode atuar como banco transacional, mecanismo de busca textual, camada documental, extensão geoespacial e base para IA — tudo no mesmo motor.

## O erro comum

Assumir que Postgres serve só para CRUD e migrar para outra ferramenta assim que aparece uma necessidade um pouco diferente.

## Use quando

Você quer reduzir o número de serviços na arquitetura e o volume/latência exigidos ainda cabem no Postgres.

## Não use quando

A demanda específica já superou o que o Postgres consegue entregar com conforto.

> "O Postgres substitui X? — pergunte isso antes de assinar mais um serviço na sua stack."

**Caso contínuo — Aurora Marketplace:** no MVP, a Aurora roda catálogo, pedidos e busca simples no mesmo Postgres — sem Redis, sem Elasticsearch. Um único serviço para operar.
