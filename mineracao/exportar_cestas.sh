#!/bin/sh
set -e
cd "$(dirname "$0")/.."
docker compose exec -T db psql -U postgres -d vendas -c "\copy (
    SELECT f.id_pedido, p.categoria, p.nome AS produto
    FROM dw.fato_venda f
    JOIN dw.dim_produto p ON p.sk_produto = f.sk_produto
    WHERE f.status_pedido <> 'CANCELADO'
    ORDER BY f.id_pedido, p.nome
) TO STDOUT WITH CSV HEADER" > mineracao/cestas.csv
wc -l mineracao/cestas.csv
