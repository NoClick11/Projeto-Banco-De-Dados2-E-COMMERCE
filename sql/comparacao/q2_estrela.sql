SELECT l.estado, t.trimestre, SUM(f.valor_liquido) AS receita_liquida
FROM dw.fato_venda f
JOIN dw.dim_tempo t ON t.sk_tempo = f.sk_tempo
JOIN dw.dim_loja l ON l.sk_loja = f.sk_loja
WHERE f.status_pedido <> 'CANCELADO'
GROUP BY 1, 2
ORDER BY 1, 2;
