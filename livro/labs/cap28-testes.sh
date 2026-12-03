#!/usr/bin/env bash
# Capítulo 28 — Executa a suíte de RLS e mostra que ela pega uma regressão real.
#   1) cenário correto: a suíte deve passar.
#   2) RLS desligada depois do setup (regressão simulada): a suíte deve falhar.
# Requer o contêiner de livro/labs no ar.
set -u
C=alem-do-crud-pg18
psql_c() { docker exec -i "$C" psql -U postgres -d lab -X -v ON_ERROR_STOP=1 "$@"; }

echo "== 1. Cenário correto"
psql_c -q < cap28-setup.sql > /tmp/cap28-setup.log 2>&1
psql_c < cap28-testes.sql > /tmp/cap28-testes.log 2>&1
if grep -q "FALHOU" /tmp/cap28-testes.log; then
  echo "RESULTADO: FALHOU"; grep "FALHOU" /tmp/cap28-testes.log | head -1
else
  echo "RESULTADO: PASSOU"; grep -o "ok: .*" /tmp/cap28-testes.log | sed 's/^/  /'
fi

echo
echo "== 2. Regressão simulada: RLS desligada após o setup"
psql_c -q -c "ALTER TABLE cap28_pedidos DISABLE ROW LEVEL SECURITY;" > /dev/null 2>&1
psql_c < cap28-testes.sql > /tmp/cap28-regressao.log 2>&1
if grep -q "FALHOU" /tmp/cap28-regressao.log; then
  echo "RESULTADO: a suíte detectou a regressão"
  grep "FALHOU" /tmp/cap28-regressao.log | head -1 | sed 's/^/  /'
else
  echo "RESULTADO: a suíte NÃO detectou a regressão (revisar os testes)"
fi

echo
echo "== Restaurando o cenário correto"
psql_c -q < cap28-setup.sql > /dev/null 2>&1
echo "Concluído."
