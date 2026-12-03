#!/usr/bin/env bash
# Capítulo 7 — Backup lógico, físico e validação de restauração.
# Rodar a partir de livro/labs com o contêiner no ar (docker compose up -d).
set -euo pipefail

C="alem-do-crud-pg18"
DB=lab
RESTORE_DB=lab_restaurado
DUMP=/tmp/cap07.dump
BASE=/tmp/cap07_base

psql_in() { docker exec -i "$C" psql -U postgres -d "$1" -v ON_ERROR_STOP=1 -qAt; }

echo "== 1. Dados de origem"
psql_in "$DB" <<'SQL'
DROP TABLE IF EXISTS cap07_clientes;
CREATE TABLE cap07_clientes (id int PRIMARY KEY, nome text, criado_em timestamptz DEFAULT now());
INSERT INTO cap07_clientes (id, nome) SELECT g, 'cliente ' || g FROM generate_series(1, 10000) g;
SELECT 'linhas na origem: ' || count(*) FROM cap07_clientes;
SQL

echo "== 2. Backup lógico (pg_dump formato custom, comprimido)"
docker exec "$C" pg_dump -U postgres -Fc -d "$DB" -f "$DUMP"
docker exec "$C" ls -lh "$DUMP"

echo "== 3. Restauração em banco separado"
docker exec "$C" dropdb -U postgres --if-exists "$RESTORE_DB"
docker exec "$C" createdb -U postgres "$RESTORE_DB"
docker exec "$C" pg_restore -U postgres -d "$RESTORE_DB" --no-owner "$DUMP"

echo "== 4. Validação: contagem e soma devem bater com a origem"
ORIG=$(psql_in "$DB" <<'SQL'
SELECT count(*) || ' ' || sum(id) FROM cap07_clientes;
SQL
)
REST=$(psql_in "$RESTORE_DB" <<'SQL'
SELECT count(*) || ' ' || sum(id) FROM cap07_clientes;
SQL
)
echo "origem:     $ORIG"
echo "restaurado: $REST"
if [ "$ORIG" = "$REST" ]; then echo "OK: restauração confere."; else echo "FALHA: divergência."; exit 1; fi

echo "== 5. Backup físico (pg_basebackup com WAL incluído)"
docker exec "$C" rm -rf "$BASE"
docker exec "$C" pg_basebackup -U postgres -D "$BASE" -X stream -c fast -P   # -c fast: não espera o checkpoint agendado (5 min)
docker exec "$C" sh -c "ls $BASE | head -20; echo '...'; cat $BASE/backup_label"

echo "== 6. Limpeza"
docker exec "$C" dropdb -U postgres "$RESTORE_DB"
docker exec "$C" rm -rf "$BASE" "$DUMP"

echo "Concluído. Para PITR, veja o capítulo: exige archive_mode e restore_command."
