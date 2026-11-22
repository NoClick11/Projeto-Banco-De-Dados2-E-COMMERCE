SELECT t.ano, d.nome AS departamento, SUM(f.valor_liquido) AS receita_liquida
FROM dw_snow.fato_venda f
JOIN dw_snow.dim_tempo t ON t.sk_tempo = f.sk_tempo
JOIN dw_snow.dim_produto p ON p.sk_produto = f.sk_produto
JOIN dw_snow.dim_categoria c ON c.sk_categoria = p.sk_categoria
JOIN dw_snow.dim_departamento d ON d.sk_departamento = c.sk_departamento
WHERE f.status_pedido <> 'CANCELADO'
GROUP BY 1, 2
ORDER BY 1, 2;
