SELECT 'OLTP' AS origem, count(*) AS itens, sum(quantidade * preco_unitario - desconto) AS valor_liquido FROM public.item_pedido
UNION ALL
SELECT 'DW estrela', count(*), sum(valor_liquido) FROM dw.fato_venda
UNION ALL
SELECT 'DW floco de neve', count(*), sum(valor_liquido) FROM dw_snow.fato_venda;

SELECT id_origem, nome, cidade, estado, data_inicio, data_fim, atual
FROM dw.dim_cliente WHERE id_origem = 16 ORDER BY data_inicio;

UPDATE public.pessoa SET cidade = 'Curitiba', estado = 'PR' WHERE id = 16;

SELECT dw.executar_etl();

SELECT id_origem, nome, cidade, estado, data_inicio, data_fim, atual
FROM dw.dim_cliente WHERE id_origem = 16 ORDER BY data_inicio;

SELECT f.id_pedido, t.data, c.cidade, c.estado, c.atual
FROM dw.fato_venda f
JOIN dw.dim_cliente c ON c.sk_cliente = f.sk_cliente
JOIN dw.dim_tempo t ON t.sk_tempo = f.sk_tempo
WHERE c.id_origem = 16 ORDER BY t.data DESC LIMIT 3;

SELECT * FROM dw.vw_log_ultima_execucao WHERE tabela IN ('dw.fato_venda', 'dw.dim_cliente', 'stg.stg_item', 'dw_snow.dim_cliente');
