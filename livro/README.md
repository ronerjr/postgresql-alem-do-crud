# PostgreSQL Além do CRUD — o livro

Um livro sobre como o PostgreSQL funciona por dentro e como usar esse conhecimento para tomar decisões de arquitetura. Versão de referência: **PostgreSQL 18**. Diferenças relevantes para a 17 aparecem marcadas como *(PG17: …)*.

Cada capítulo tem a mesma estrutura:

1. **Problema** — a pergunta que o capítulo responde.
2. **Mecanismo** — como o Postgres faz isso por dentro.
3. **Laboratório** — um script SQL reproduzível, com resultado esperado.
4. **Trade-offs** — o que se ganha e o que se perde.
5. **Armadilhas** — erros recorrentes.
6. **Critérios de decisão** — quando usar, quando não usar.

## Como rodar os laboratórios

A maioria usa o contêiner de `livro/labs` (uma instância). O capítulo 8 usa um ambiente próprio com primário e réplica, em `livro/labs/replicacao/`.

Requisitos: Docker com Compose.

```bash
cd livro/labs
docker compose up -d
docker compose exec postgres psql -U postgres -d lab
```

Para rodar um laboratório, copie o conteúdo do arquivo indicado no capítulo (por exemplo `livro/labs/cap01-processos.sql`) para o `psql`. Cada laboratório é independente e pode ser refeito: ele se limpa no início.

## Status de verificação

Os laboratórios foram executados contra PostgreSQL 18.6 (imagem `postgres:18`) quando indicado abaixo. Os capítulos 2 e 3 precisam de duas sessões; os passos foram verificados com sessões scriptadas.

| Capítulo | Laboratório | Status |
|---|---|---|
| 1 | cap01-processos.sql | executado |
| 2 | cap02-mvcc.sql | executado com duas sessões (visibilidade, snapshot e write skew) |
| 3 | cap03-locks.sql | executado com duas sessões (espera, deadlock, SKIP LOCKED, DDL bloqueando SELECT) |
| 4 | cap04-indices.sql | executado (1 milhão de linhas) |
| 5 | cap05-planejador.sql | executado |
| 6 | cap06-wal.sql | executado |
| 7 | cap07-backup.sh | executado |
| 8 | cap08-replicacao.sql | executado com primário e réplica |
| 9 | cap09-vacuum.sql | executado |
| 10 | cap10-conexoes.sql | executado (timeouts disparam) |
| 11 | cap11-particionamento.sql | executado |
| 12 | cap12-leitura-replica.sql | executado com primário e réplica |
| 13 | cap13-citus.sql | executado (Citus 14.0 sobre PG 18.1, 1 coordenador e 2 workers) |
| 14 | cap14-consistencia-servicos.sql | executado |
| 15 | cap15-jsonb-arrays-ranges.sql | executado |
| 16 | cap16-busca-textual.sql | executado |
| 17 | cap17-pgvector.sql e cap17-postgis.sql | executado (imagens pgvector:pg18 e postgis:18-3.6) |
| 18 | cap18-verificar-extensoes.sql | executado |
| 21 | cap21-expand-contract.sql | executado |
| 22 | cap22-seguranca-rls.sql | executado |
| 23 | cap23-capacidade.sql | executado |
| 19 | cap19-constraints.sql | executado |
| 28 | cap28-testes.sh | executado (suíte de RLS, com regressão simulada) |

Os capítulos 20, 24, 25, 26 e 27 são de texto e método, sem laboratório.

## Sumário

### Parte I — Como o PostgreSQL funciona por dentro
- [01 — Processos, memória e armazenamento](parte-1/01-processos-e-armazenamento.md)
- [02 — MVCC, snapshots e níveis de isolamento](parte-1/02-mvcc-isolamento.md)
- [03 — Locks, deadlocks e concorrência](parte-1/03-locks-concorrencia.md)
- [04 — Índices por dentro](parte-1/04-indices.md)
- [05 — Planejador e executor](parte-1/05-planejador.md)

### Parte II — Confiabilidade e operação
- [06 — WAL, checkpoints e durabilidade](parte-2/06-wal-checkpoints.md)
- [07 — Backup, PITR e restauração](parte-2/07-backup-pitr.md)
- [08 — Replicação física, lag e consistência de leitura](parte-2/08-replicacao.md)
- [09 — VACUUM, bloat e wraparound de XID](parte-2/09-vacuum-bloat.md)
- [10 — Conexões, pooling e timeouts](parte-2/10-conexoes-pooling.md)

### Parte III — Escala e distribuição
- [11 — Particionamento](parte-3/11-particionamento.md)
- [12 — Consistência de leitura com réplicas](parte-3/12-consistencia-leitura.md)
- [13 — Sharding e alternativas](parte-3/13-sharding.md) (Citus, verificado)
- [14 — Consistência entre serviços: outbox, idempotência e compensação](parte-3/14-consistencia-entre-servicos.md)

### Parte IV — Tipos e extensões especializadas
- [15 — JSONB, arrays e ranges](parte-4/15-jsonb-arrays-ranges.md)
- [16 — Busca textual: Full-Text Search e trigramas](parte-4/16-busca-textual.md)
- [17 — Vetores, geoespacial e séries temporais](parte-4/17-vetor-geo-tempo.md) (pgvector e PostGIS, verificados)
- [18 — Extensões: ganhos, riscos e suporte em provedores](parte-4/18-extensoes-provedores.md)

### Parte V — Decisões
- [19 — Modelagem como decisão de produto](parte-5/19-modelagem-decisao.md) (com laboratório de restrições)
- [20 — Matriz de escolha: Postgres e alternativas](parte-5/20-matriz-escolha.md)
- [21 — Migrações sem downtime: expand-contract](parte-5/21-migracoes-sem-downtime.md)
- [22 — Segurança: roles, privilégios e RLS](parte-5/22-seguranca.md)
- [23 — Custo e capacity planning](parte-5/23-custo-capacidade.md)
- [24 — Gerenciado ou self-hosted](parte-5/24-gerenciado-ou-self-hosted.md)
- [25 — Governança, ADRs e RFCs](parte-5/25-governanca-adrs-rfcs.md)
- [26 — Não faça ainda: o que evitar cedo demais](parte-5/26-nao-faca-ainda.md)
- [27 — Custo de reversibilidade](parte-5/27-custo-reversibilidade.md)
- [28 — Testar antes de confiar: ambientes efêmeros e capacity planning](parte-5/28-testar-antes-de-confiar.md) (com suíte de RLS)

O guia de decisão original em [`../guia/`](../guia/README.md) continua como referência rápida. Os capítulos 26 a 28 foram reescritos a partir dele; os demais capítulos o citam onde há correspondência.
