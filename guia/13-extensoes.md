---
titulo: Extensões que desbloqueiam novos produtos
parte: 5 — PostgreSQL preparado para o futuro
capitulo: 13
status: esboço
---

# Capítulo 13 — Extensões que desbloqueiam novos produtos

O Postgres é extensível: novos tipos, funções, linguagens e métodos de acesso podem ser adicionados sem trocar de banco.

- **pg_stat_statements** — encontra queries mais custosas
- **pg_trgm** — similaridade e autocomplete
- **citext** — texto case-insensitive
- **pgcrypto** — funções criptográficas (não é necessário para gerar UUID: `gen_random_uuid()` está no núcleo desde a versão 13)
- **PostGIS** — geolocalização e análises espaciais
- **pgvector** — embeddings e busca semântica para IA
- **pg_cron** — tarefas agendadas dentro do banco

Valide disponibilidade no provedor antes de basear uma decisão de arquitetura em uma extensão específica.

> "O PostgreSQL não precisa fazer tudo sozinho; ele pode ser ampliado de forma consciente."

<!-- Esboço: faltam "O erro comum", "Use quando / Não use quando" e "Troca de arquitetura". -->
