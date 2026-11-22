#!/bin/sh
set -e
cd "$(dirname "$0")/.."
PSQL="docker compose exec -T db psql -U postgres -d vendas -v ON_ERROR_STOP=1 -q"
$PSQL < sql/02_dw_estrela_ddl.sql
$PSQL < sql/03_dw_floco_ddl.sql
$PSQL < sql/04_etl.sql
$PSQL -c "SELECT dw.executar_etl();"
$PSQL -c "SELECT * FROM dw.vw_log_ultima_execucao;"
