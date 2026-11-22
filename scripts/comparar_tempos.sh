#!/bin/sh
set -e
cd "$(dirname "$0")/.."
RODADAS=${1:-30}
PSQL="docker compose exec -T db psql -U postgres -d vendas -At"

medir() {
    arquivo=$1
    consulta=$(sed 's/;[[:space:]]*$//' "$arquivo")
    {
        echo "SET max_parallel_workers_per_gather = 0;"
        i=0
        while [ "$i" -lt $((RODADAS + 3)) ]; do
            echo "EXPLAIN (ANALYZE, TIMING OFF) $consulta;"
            i=$((i + 1))
        done
    } | $PSQL | grep 'Execution Time' | sed 's/Execution Time: //; s/ ms//' | tail -n "$RODADAS" |
        awk '{ s += $1; if (min == "" || $1 < min) min = $1; if ($1 > max) max = $1 } END { printf "%.2f | %.2f | %.2f", s / NR, min, max }'
}

echo "| Consulta | Modelo | Junções | Média (ms) | Mínimo (ms) | Máximo (ms) |"
echo "|---|---|---|---|---|---|"
for q in q1 q2; do
    for m in oltp estrela floco; do
        arq="sql/comparacao/${q}_${m}.sql"
        juncoes=$(grep -c '^JOIN' "$arq")
        echo "| $q | $m | $juncoes | $(medir "$arq") |"
    done
done
