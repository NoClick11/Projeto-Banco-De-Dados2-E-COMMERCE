SELECT extract(year FROM pe.data_hora) AS ano, de.nome AS departamento,
       SUM(i.quantidade * i.preco_unitario - i.desconto) AS receita_liquida
FROM item_pedido i
JOIN pedido pe ON pe.id = i.pedido_id
JOIN produto pr ON pr.id = i.produto_id
JOIN categoria ca ON ca.id = pr.categoria_id
JOIN departamento de ON de.id = ca.departamento_id
WHERE pe.status <> 'CANCELADO'
GROUP BY 1, 2
ORDER BY 1, 2;
