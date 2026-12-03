# PostgreSQL Além do CRUD — versão em Markdown

Versão em Markdown do guia, um arquivo por capítulo, para leitura no GitHub e importação em agentes e ferramentas de RAG. O conteúdo é o mesmo do PDF em [`docs/`](../docs/PostgreSQL_Alem_do_CRUD.pdf), com as correções listadas em [`docs/ERRATA.md`](../docs/ERRATA.md).

Cada arquivo começa com um front matter (`titulo`, `parte`, `capitulo`, `status`). `status: completo` indica capítulo finalizado. `status: esboço` indica capítulo com conteúdo a expandir, marcado por um comentário HTML no fim do arquivo.

| Arquivo | Conteúdo | Status |
|---|---|---|
| [00-introducao.md](00-introducao.md) | Sobre o autor, o guia, rotas de leitura e estudo de caso | completo |
| [01-postgres-alem-das-tabelas.md](01-postgres-alem-das-tabelas.md) | Cap. 1 — PostgreSQL não é apenas um banco relacional | completo |
| [02-modelo-de-dados.md](02-modelo-de-dados.md) | Cap. 2 — O modelo de dados é uma decisão de produto | completo |
| [03-redis.md](03-redis.md) | Cap. 3 — Antes de adicionar Redis | completo |
| [04-busca.md](04-busca.md) | Cap. 4 — Busca inteligente sem Elasticsearch | esboço |
| [05-sql-nosql-vetor.md](05-sql-nosql-vetor.md) | Cap. 5 — SQL, NoSQL e vetor | esboço |
| [06-indice.md](06-indice.md) | Cap. 6 — O índice certo acelera | esboço |
| [07-explain.md](07-explain.md) | Cap. 7 — Pare de adivinhar: EXPLAIN | esboço |
| [08-dados-grandes.md](08-dados-grandes.md) | Cap. 8 — Dados grandes exigem estratégia | esboço |
| [09-concorrencia.md](09-concorrencia.md) | Cap. 9 — Concorrência | esboço |
| [10-seguranca-rls.md](10-seguranca-rls.md) | Cap. 10 — Segurança e RLS | completo |
| [11-backup.md](11-backup.md) | Cap. 11 — Backup que nunca foi restaurado | esboço |
| [12-manutencao.md](12-manutencao.md) | Cap. 12 — Manutenção contínua | esboço |
| [13-extensoes.md](13-extensoes.md) | Cap. 13 — Extensões | esboço |
| [14-monolito-modular.md](14-monolito-modular.md) | Cap. 14 — Monólito modular vs. microserviços | esboço |
| [15-banco-compartilhado.md](15-banco-compartilhado.md) | Cap. 15 — Banco compartilhado vs. banco por serviço | esboço |
| [16-normalizacao-jsonb.md](16-normalizacao-jsonb.md) | Cap. 16 — Normalização vs. JSONB | esboço |
| [17-cache.md](17-cache.md) | Cap. 17 — Cache local vs. UNLOGGED vs. Redis | esboço |
| [18-view-materialized.md](18-view-materialized.md) | Cap. 18 — View vs. materialized view | esboço |
| [19-trigger-fila.md](19-trigger-fila.md) | Cap. 19 — Trigger vs. aplicação vs. fila | esboço |
| [20-sincrono-assincrono.md](20-sincrono-assincrono.md) | Cap. 20 — Transação síncrona vs. assíncrona | esboço |
| [21-consistencia.md](21-consistencia.md) | Cap. 21 — Consistência forte vs. eventual | esboço |
| [22-particionamento-arquivamento.md](22-particionamento-arquivamento.md) | Cap. 22 — Particionamento vs. arquivamento vs. analítico | esboço |
| [23-fts-elasticsearch.md](23-fts-elasticsearch.md) | Cap. 23 — Full-Text Search vs. Elasticsearch | esboço |
| [24-rls-tenant.md](24-rls-tenant.md) | Cap. 24 — RLS vs. filtro vs. banco por tenant | esboço |
| [25-uuid-bigserial.md](25-uuid-bigserial.md) | Cap. 25 — UUID vs. BIGSERIAL | esboço |
| [26-nao-faca-ainda.md](26-nao-faca-ainda.md) | Cap. 26 — Não faça ainda | completo |
| [27-custo-reversibilidade.md](27-custo-reversibilidade.md) | Cap. 27 — Custo de reversibilidade | completo |
| [28-expand-contract.md](28-expand-contract.md) | Cap. 28 — Expand-contract | completo |
| [29-metricas.md](29-metricas.md) | Cap. 29 — De sinal qualitativo a métrica | esboço |
| [30-gerenciado.md](30-gerenciado.md) | Cap. 30 — Ambiente gerenciado | esboço |
| [31-finops.md](31-finops.md) | Cap. 31 — FinOps para decisões de banco | esboço |
| [32-governanca-adrs.md](32-governanca-adrs.md) | Cap. 32 — Governança e ADRs | esboço |
| [33-ambientes-efemeros.md](33-ambientes-efemeros.md) | Cap. 33 — Ambientes efêmeros e capacity planning | esboço |
| [34-rfc.md](34-rfc.md) | Cap. 34 — Da decisão à RFC | esboço |
| [checklist-final.md](checklist-final.md) | Checklist final | completo |
| [apendice-a-certificacoes.md](apendice-a-certificacoes.md) | Apêndice A — Certificações | completo |
| [apendice-b-recursos.md](apendice-b-recursos.md) | Apêndice B — Recursos complementares | completo |
| [apendice-c-templates.md](apendice-c-templates.md) | Apêndice C — Templates prontos | completo |
