---
titulo: Backup que nunca foi restaurado não é backup
parte: 4 — Confiabilidade e segurança desde o início
capitulo: 11
status: esboço
---

# Capítulo 11 — Backup que nunca foi restaurado não é backup

`pg_dump` / `pg_restore` cobrem backup lógico; WAL e PITR cobrem backup físico e recuperação granular.

| Tipo | Ferramenta | Bom para | Limite |
|---|---|---|---|
| Lógico | `pg_dump` / `pg_restore` | Migração, exportar objetos | Pode ser lento em bases grandes |
| Físico + WAL | Base backup + PITR | RPO/RTO baixos, disaster recovery | Exige mais infraestrutura e disciplina de retenção |

```bash
pg_dump -Fc meubanco > backup.dump
pg_restore -d meubanco_teste backup.dump

pg_dumpall --globals-only > globals.sql
```

> "Backup é um processo de recuperação testado, não um arquivo guardado."

<!-- Esboço: faltam "O erro comum", "Use quando / Não use quando", "Troca de arquitetura" e um exemplo de PITR. -->
