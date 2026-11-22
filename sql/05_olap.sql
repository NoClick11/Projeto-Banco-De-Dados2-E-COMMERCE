\echo '=== ROLL-UP 1: receita liquida por ano > trimestre > mes, com subtotais ==='
SELECT t.ano, t.trimestre, t.mes, SUM(f.valor_liquido) AS receita_liquida
FROM dw.fato_venda f
JOIN dw.dim_tempo t ON t.sk_tempo = f.sk_tempo
WHERE f.status_pedido <> 'CANCELADO'
GROUP BY ROLLUP (t.ano, t.trimestre, t.mes)
ORDER BY t.ano, t.trimestre, t.mes;

\echo '=== ROLL-UP 2: receita liquida por departamento > categoria, com subtotais ==='
SELECT p.departamento, p.categoria, SUM(f.valor_liquido) AS receita_liquida, SUM(f.quantidade) AS unidades
FROM dw.fato_venda f
JOIN dw.dim_produto p ON p.sk_produto = f.sk_produto
WHERE f.status_pedido <> 'CANCELADO'
GROUP BY ROLLUP (p.departamento, p.categoria)
ORDER BY p.departamento, p.categoria;

\echo '=== DRILL-DOWN 1: de ano para trimestres de 2025 ==='
SELECT t.trimestre, SUM(f.valor_liquido) AS receita_liquida
FROM dw.fato_venda f
JOIN dw.dim_tempo t ON t.sk_tempo = f.sk_tempo
WHERE f.status_pedido <> 'CANCELADO' AND t.ano = 2025
GROUP BY t.trimestre
ORDER BY t.trimestre;

\echo '=== DRILL-DOWN 2: do 4o trimestre de 2025 para os meses e dias da semana ==='
SELECT t.mes, t.nome_mes, t.dia_semana, SUM(f.valor_liquido) AS receita_liquida, COUNT(DISTINCT f.id_pedido) AS pedidos
FROM dw.fato_venda f
JOIN dw.dim_tempo t ON t.sk_tempo = f.sk_tempo
WHERE f.status_pedido <> 'CANCELADO' AND t.ano = 2025 AND t.trimestre = 4
GROUP BY t.mes, t.nome_mes, t.dia_semana
ORDER BY t.mes, receita_liquida DESC;

\echo '=== SLICE 1: apenas o ano de 2025, receita por departamento ==='
SELECT p.departamento, SUM(f.valor_liquido) AS receita_liquida
FROM dw.fato_venda f
JOIN dw.dim_produto p ON p.sk_produto = f.sk_produto
JOIN dw.dim_tempo t ON t.sk_tempo = f.sk_tempo
WHERE f.status_pedido <> 'CANCELADO' AND t.ano = 2025
GROUP BY p.departamento
ORDER BY receita_liquida DESC;

\echo '=== SLICE 2: apenas a loja CD Sao Paulo, receita por categoria ==='
SELECT p.categoria, SUM(f.valor_liquido) AS receita_liquida, SUM(f.quantidade) AS unidades
FROM dw.fato_venda f
JOIN dw.dim_produto p ON p.sk_produto = f.sk_produto
JOIN dw.dim_loja l ON l.sk_loja = f.sk_loja
WHERE f.status_pedido <> 'CANCELADO' AND l.nome = 'CD São Paulo'
GROUP BY p.categoria
ORDER BY receita_liquida DESC;

\echo '=== DICE 1: 2025-2026, Celulares e Informatica, lojas de SP e RJ, por trimestre ==='
SELECT t.ano, t.trimestre, p.departamento, l.estado, SUM(f.valor_liquido) AS receita_liquida
FROM dw.fato_venda f
JOIN dw.dim_produto p ON p.sk_produto = f.sk_produto
JOIN dw.dim_tempo t ON t.sk_tempo = f.sk_tempo
JOIN dw.dim_loja l ON l.sk_loja = f.sk_loja
WHERE f.status_pedido <> 'CANCELADO'
  AND t.ano IN (2025, 2026)
  AND p.departamento IN ('Celulares e Telefonia', 'Informática')
  AND l.estado IN ('SP', 'RJ')
GROUP BY t.ano, t.trimestre, p.departamento, l.estado
ORDER BY t.ano, t.trimestre, p.departamento, l.estado;

\echo '=== DICE 2: Smartphones e Notebooks pagos com PIX ou cartao de credito, por semestre ==='
SELECT t.ano, t.semestre, p.categoria, g.forma, SUM(f.valor_liquido) AS receita_liquida, SUM(f.quantidade) AS unidades
FROM dw.fato_venda f
JOIN dw.dim_produto p ON p.sk_produto = f.sk_produto
JOIN dw.dim_tempo t ON t.sk_tempo = f.sk_tempo
JOIN dw.dim_pagamento g ON g.sk_pagamento = f.sk_pagamento
WHERE f.status_pedido <> 'CANCELADO'
  AND p.categoria IN ('Smartphones', 'Notebooks')
  AND g.forma IN ('PIX', 'CARTAO_CREDITO')
GROUP BY t.ano, t.semestre, p.categoria, g.forma
ORDER BY t.ano, t.semestre, p.categoria, g.forma;

\echo '=== PIVOT 1: departamentos nas linhas x trimestres de 2025 nas colunas ==='
SELECT p.departamento,
       SUM(f.valor_liquido) FILTER (WHERE t.trimestre = 1) AS "T1",
       SUM(f.valor_liquido) FILTER (WHERE t.trimestre = 2) AS "T2",
       SUM(f.valor_liquido) FILTER (WHERE t.trimestre = 3) AS "T3",
       SUM(f.valor_liquido) FILTER (WHERE t.trimestre = 4) AS "T4",
       SUM(f.valor_liquido) AS total
FROM dw.fato_venda f
JOIN dw.dim_produto p ON p.sk_produto = f.sk_produto
JOIN dw.dim_tempo t ON t.sk_tempo = f.sk_tempo
WHERE f.status_pedido <> 'CANCELADO' AND t.ano = 2025
GROUP BY p.departamento
ORDER BY total DESC;

\echo '=== PIVOT 2: formas de pagamento nas linhas x anos nas colunas (pedidos distintos) ==='
SELECT g.forma,
       COUNT(DISTINCT f.id_pedido) FILTER (WHERE t.ano = 2024) AS "2024",
       COUNT(DISTINCT f.id_pedido) FILTER (WHERE t.ano = 2025) AS "2025",
       COUNT(DISTINCT f.id_pedido) FILTER (WHERE t.ano = 2026) AS "2026",
       COUNT(DISTINCT f.id_pedido) AS total
FROM dw.fato_venda f
JOIN dw.dim_pagamento g ON g.sk_pagamento = f.sk_pagamento
JOIN dw.dim_tempo t ON t.sk_tempo = f.sk_tempo
WHERE f.status_pedido <> 'CANCELADO'
GROUP BY g.forma
ORDER BY total DESC;

\echo '=== CUBE (extra): departamento x forma de pagamento x semestre ==='
SELECT p.departamento, g.forma, t.semestre, SUM(f.valor_liquido) AS receita_liquida
FROM dw.fato_venda f
JOIN dw.dim_produto p ON p.sk_produto = f.sk_produto
JOIN dw.dim_pagamento g ON g.sk_pagamento = f.sk_pagamento
JOIN dw.dim_tempo t ON t.sk_tempo = f.sk_tempo
WHERE f.status_pedido <> 'CANCELADO' AND t.ano = 2025
GROUP BY CUBE (p.departamento, g.forma, t.semestre)
ORDER BY p.departamento, g.forma, t.semestre;
