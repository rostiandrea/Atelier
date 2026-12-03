#!/usr/bin/env bash
# Valida la bozza di schema su un cluster PostgreSQL 16 temporaneo ed esegue
# i test delle invarianti (docs/schema/invariants.test.sql).
# Uso: docs/schema/validate.sh   (richiede i binari di PostgreSQL 16 nel sistema)
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
PGBIN="${PGBIN:-/usr/lib/postgresql/16/bin}"
WORK="$(mktemp -d)"
PORT="${PGPORT_TEST:-54329}"
trap '"$PGBIN/pg_ctl" -D "$WORK/data" -m immediate stop >/dev/null 2>&1 || true; rm -rf "$WORK"' EXIT

run() { if [ "$(id -u)" = "0" ]; then su postgres -s /bin/bash -c "$*"; else bash -c "$*"; fi; }

chmod 777 "$WORK"
run "'$PGBIN/initdb' -D '$WORK/data' -U atelier --auth=trust -E UTF8 --locale=C.UTF-8 >/dev/null"
run "'$PGBIN/pg_ctl' -D '$WORK/data' -o '-p $PORT -k $WORK -c listen_addresses=' -l '$WORK/log' start >/dev/null"

PSQL=(psql -h "$WORK" -p "$PORT" -U atelier -v ON_ERROR_STOP=1 -q)
"${PSQL[@]}" -d postgres -c "CREATE DATABASE atelier_schema_check"
"${PSQL[@]}" -d atelier_schema_check -f "$HERE/atelier-schema-draft.sql"
echo "✔ schema applicato"
"${PSQL[@]}" -d atelier_schema_check -f "$HERE/invariants.test.sql"
TABLES=$("${PSQL[@]}" -d atelier_schema_check -tAc "SELECT count(*) FROM information_schema.tables WHERE table_schema='public'")
echo "✔ invarianti verificate · $TABLES tabelle"
