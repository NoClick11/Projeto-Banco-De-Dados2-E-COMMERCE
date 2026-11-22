SELECT l.estado, extract(quarter FROM pe.data_hora) AS trimestre,
       SUM(i.quantidade * i.preco_unitario - i.desconto) AS receita_liquida
FROM item_pedido i
JOIN pedido pe ON pe.id = i.pedido_id
JOIN loja l ON l.id = pe.loja_id
WHERE pe.status <> 'CANCELADO'
GROUP BY 1, 2
ORDER BY 1, 2;
