SELECT t.ano, p.departamento, SUM(f.valor_liquido) AS receita_liquida
FROM dw.fato_venda f
JOIN dw.dim_tempo t ON t.sk_tempo = f.sk_tempo
JOIN dw.dim_produto p ON p.sk_produto = f.sk_produto
WHERE f.status_pedido <> 'CANCELADO'
GROUP BY 1, 2
ORDER BY 1, 2;
