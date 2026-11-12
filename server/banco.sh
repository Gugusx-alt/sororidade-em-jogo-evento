#!/usr/bin/env bash
# Sobe um PostgreSQL só desta versão, com os dados em server/.dados-postgres
# (porta 5433, usuária "sororidade", banco "sororidade"). Não precisa de sudo.
#
#   ./banco.sh          inicia (cria na primeira vez)
#   ./banco.sh parar    desliga
set -euo pipefail
cd "$(dirname "$0")"
DADOS="$PWD/.dados-postgres"
PORTA="${PGPORT:-5433}"

if [ "${1:-}" = "parar" ]; then
  pg_ctl -D "$DADOS" stop
  exit 0
fi

if [ ! -d "$DADOS" ]; then
  initdb -D "$DADOS" -U sororidade --auth=trust --encoding=UTF8 >/dev/null
  echo "Banco criado em $DADOS"
fi

if ! pg_ctl -D "$DADOS" status >/dev/null 2>&1; then
  pg_ctl -D "$DADOS" -l "$DADOS/postgres.log" -w \
    -o "-p $PORTA -k $DADOS -c listen_addresses=localhost" start
fi

if ! psql -h localhost -p "$PORTA" -U sororidade -d postgres -tAc \
    "SELECT 1 FROM pg_database WHERE datname='sororidade'" | grep -q 1; then
  createdb -h localhost -p "$PORTA" -U sororidade sororidade
fi
echo "PostgreSQL pronto: postgresql://sororidade@localhost:$PORTA/sororidade"
