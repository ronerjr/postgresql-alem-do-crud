# PostgreSQL Além do CRUD

> Um livro sobre como o PostgreSQL funciona por dentro e como usar esse conhecimento para tomar decisões de arquitetura em produção — não é sobre sintaxe, é sobre trade-offs.

<p align="center">
  <img src="livro/assets/capa-artigo.png" alt="Capa de PostgreSQL Além do CRUD" width="480" />
</p>

<p align="left">
  <a href="https://github.com/ronerjr/postgresql-alem-do-crud/releases/latest"><img src="https://img.shields.io/github/v/release/ronerjr/postgresql-alem-do-crud?style=for-the-badge&logo=github&color=blue" alt="Release v1.0" /></a>
  <img src="https://img.shields.io/badge/PostgreSQL-4169E1?style=for-the-badge&logo=postgresql&logoColor=white" alt="PostgreSQL" />
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-CC_BY--NC--SA_4.0-lightgrey.svg?style=for-the-badge" alt="CC BY-NC-SA 4.0" /></a>
  <a href="https://linkedin.com/in/ronerjr"><img src="https://img.shields.io/badge/LinkedIn-0A66C2?style=for-the-badge&logo=linkedin&logoColor=white" alt="LinkedIn" /></a>
</p>

`#postgresql` `#database-architecture` `#system-design` `#software-architecture` `#technical-guide`

---

## 🎯 Sobre o Livro

28 capítulos em 5 partes sobre confiabilidade, escala, extensões e decisões de arquitetura com PostgreSQL 18. Cada capítulo traz um **laboratório em SQL** reproduzível, com resultado esperado; os laboratórios foram executados para verificar os resultados.

- 📖 **Índice completo e instruções dos laboratórios:** [`livro/README.md`](livro/README.md)
- 📄 **PDF do livro:** [`docs/PostgreSQL_Alem_do_CRUD_Livro.pdf`](docs/PostgreSQL_Alem_do_CRUD_Livro.pdf)
- 🚀 **Download direto na Release:** [v1.0 - PostgreSQL Além do CRUD](https://github.com/ronerjr/postgresql-alem-do-crud/releases/tag/v1.0)
- 📚 **Guia de decisão original (referência rápida):** [`guia/`](guia/README.md)

---

## 📚 Sumário do Livro

<details open>
<summary><strong>Expandir / Recolher Sumário Completo (28 Capítulos)</strong></summary>

### Parte I — Como o PostgreSQL funciona por dentro
- [01 — Processos, memória e armazenamento](livro/parte-1/01-processos-e-armazenamento.md)
- [02 — MVCC, snapshots e níveis de isolamento](livro/parte-1/02-mvcc-isolamento.md)
- [03 — Locks, deadlocks e concorrência](livro/parte-1/03-locks-concorrencia.md)
- [04 — Índices por dentro](livro/parte-1/04-indices.md)
- [05 — Planejador e executor](livro/parte-1/05-planejador.md)

### Parte II — Confiabilidade e operação
- [06 — WAL, checkpoints e durabilidade](livro/parte-2/06-wal-checkpoints.md)
- [07 — Backup, PITR e restauração](livro/parte-2/07-backup-pitr.md)
- [08 — Replicação física, lag e consistência de leitura](livro/parte-2/08-replicacao.md)
- [09 — VACUUM, bloat e wraparound de XID](livro/parte-2/09-vacuum-bloat.md)
- [10 — Conexões, pooling e timeouts](livro/parte-2/10-conexoes-pooling.md)

### Parte III — Escala e distribuição
- [11 — Particionamento](livro/parte-3/11-particionamento.md)
- [12 — Consistência de leitura com réplicas](livro/parte-3/12-consistencia-leitura.md)
- [13 — Sharding e alternativas (Citus)](livro/parte-3/13-sharding.md)
- [14 — Consistência entre serviços: outbox, idempotência e compensação](livro/parte-3/14-consistencia-entre-servicos.md)

### Parte IV — Tipos e extensões especializadas
- [15 — JSONB, arrays e ranges](livro/parte-4/15-jsonb-arrays-ranges.md)
- [16 — Busca textual: Full-Text Search e trigramas](livro/parte-4/16-busca-textual.md)
- [17 — Vetores, geoespacial e séries temporais (pgvector e PostGIS)](livro/parte-4/17-vetor-geo-tempo.md)
- [18 — Extensões: ganhos, riscos e suporte em provedores](livro/parte-4/18-extensoes-provedores.md)

### Parte V — Decisões
- [19 — Modelagem como decisão de produto](livro/parte-5/19-modelagem-decisao.md)
- [20 — Matriz de escolha: Postgres e alternativas](livro/parte-5/20-matriz-escolha.md)
- [21 — Migrações sem downtime: expand-contract](livro/parte-5/21-migracoes-sem-downtime.md)
- [22 — Segurança: roles, privilégios e RLS](livro/parte-5/22-seguranca.md)
- [23 — Custo e capacity planning](livro/parte-5/23-custo-capacidade.md)
- [24 — Gerenciado ou self-hosted](livro/parte-5/24-gerenciado-ou-self-hosted.md)
- [25 — Governança, ADRs e RFCs](livro/parte-5/25-governanca-adrs-rfcs.md)
- [26 — Não faça ainda: o que evitar cedo demais](livro/parte-5/26-nao-faca-ainda.md)
- [27 — Custo de reversibilidade](livro/parte-5/27-custo-reversibilidade.md)
- [28 — Testar antes de confiar: ambientes efêmeros e suíte de RLS](livro/parte-5/28-testar-antes-de-confiar.md)

</details>

---

## 🧪 Laboratórios

Os laboratórios usam Docker com PostgreSQL 18. Para rodar um deles, veja as instruções em [`livro/README.md`](livro/README.md#como-rodar-os-laboratórios). A tabela de status por capítulo está na mesma página.

---

## 📋 Templates Práticos

O repositório inclui templates prontos para uso no dia a dia da sua equipe de engenharia:

- 🏛️ [ADR (Architecture Decision Record)](templates/adr-template.md)
- 📝 [RFC Técnico (Request for Comments)](templates/rfc-template.md)
- 🔄 [Checklist de Migração de Schema/Dados em Produção](templates/checklist-migration.md)
- ⚙️ [Checklist de Infraestrutura e Operação de Banco de Dados](templates/checklist-infra.md)

---

## ⚖️ Licença

Distribuído sob a licença [CC BY-NC-SA 4.0](LICENSE) (Creative Commons Atribuição-NãoComercial-CompartilhaIgual 4.0 Internacional).

---

## 👤 Autor

**Roner Damaso Junior** — Staff-level Software Engineer & Technical Architect. Atua profissionalmente com Tecnologia desde 2012, com experiência em sistemas distribuídos, arquitetura orientada a domínio e engenharia de dados em escala.

- 🌐 GitHub: [@ronerjr](https://github.com/ronerjr)
- 💼 LinkedIn: [linkedin.com/in/ronerjr](https://linkedin.com/in/ronerjr)
