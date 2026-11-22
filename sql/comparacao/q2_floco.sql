SELECT e.uf AS estado, t.trimestre, SUM(f.valor_liquido) AS receita_liquida
FROM dw_snow.fato_venda f
JOIN dw_snow.dim_tempo t ON t.sk_tempo = f.sk_tempo
JOIN dw_snow.dim_loja l ON l.sk_loja = f.sk_loja
JOIN dw_snow.dim_cidade c ON c.sk_cidade = l.sk_cidade
JOIN dw_snow.dim_estado e ON e.sk_estado = c.sk_estado
WHERE f.status_pedido <> 'CANCELADO'
GROUP BY 1, 2
ORDER BY 1, 2;
