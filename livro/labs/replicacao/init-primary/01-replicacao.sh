#!/bin/bash
# Cria o papel de replicação e permite conexões de replicação na rede do compose.
set -e
psql -v ON_ERROR_STOP=1 -U postgres -d lab -c "CREATE ROLE repl WITH REPLICATION LOGIN PASSWORD 'repl';"
echo "host replication repl all scram-sha-256" >> "$PGDATA/pg_hba.conf"
