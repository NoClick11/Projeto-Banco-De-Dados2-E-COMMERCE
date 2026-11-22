CREATE OR REPLACE FUNCTION dw.contar(p_tabela TEXT) RETURNS BIGINT
LANGUAGE plpgsql AS $$
DECLARE n BIGINT;
BEGIN
    EXECUTE format('SELECT count(*) FROM %s', p_tabela) INTO n;
    RETURN n;
END $$;

CREATE OR REPLACE FUNCTION dw.registrar_log(p_exec BIGINT, p_etapa TEXT, p_tabela TEXT, p_antes BIGINT)
RETURNS VOID LANGUAGE plpgsql AS $$
BEGIN
    INSERT INTO dw.etl_log (execucao_id, etapa, tabela, linhas_antes, linhas_depois)
    VALUES (p_exec, p_etapa, p_tabela, p_antes, dw.contar(p_tabela));
END $$;

CREATE OR REPLACE PROCEDURE stg.sp_extrair(p_exec BIGINT)
LANGUAGE plpgsql AS $$
DECLARE
    v_marca BIGINT;
BEGIN
    TRUNCATE stg.stg_cliente, stg.stg_produto, stg.stg_loja, stg.stg_item, stg.stg_pedido_status;

    INSERT INTO stg.stg_cliente
    SELECT c.id, p.nome, p.cidade, p.estado, p.data_cadastro
    FROM public.cliente c JOIN public.pessoa p ON p.id = c.id;
    PERFORM dw.registrar_log(p_exec, 'EXTRACAO', 'stg.stg_cliente', 0);

    INSERT INTO stg.stg_produto
    SELECT pr.id, pr.nome, pr.marca, ca.nome, de.nome
    FROM public.produto pr
    JOIN public.categoria ca ON ca.id = pr.categoria_id
    JOIN public.departamento de ON de.id = ca.departamento_id;
    PERFORM dw.registrar_log(p_exec, 'EXTRACAO', 'stg.stg_produto', 0);

    INSERT INTO stg.stg_loja
    SELECT id, nome, cidade, estado FROM public.loja;
    PERFORM dw.registrar_log(p_exec, 'EXTRACAO', 'stg.stg_loja', 0);

    SELECT COALESCE(MAX(id_item), 0) INTO v_marca FROM dw.fato_venda;

    INSERT INTO stg.stg_item
    SELECT i.id, i.pedido_id, pe.cliente_id, i.produto_id, pe.loja_id, pe.data_hora::date, pe.status,
           pg.forma, pg.parcelas, i.quantidade, i.preco_unitario, i.desconto, pe.valor_frete,
           (SELECT SUM(i2.quantidade * i2.preco_unitario) FROM public.item_pedido i2 WHERE i2.pedido_id = i.pedido_id)
    FROM public.item_pedido i
    JOIN public.pedido pe ON pe.id = i.pedido_id
    JOIN public.pagamento pg ON pg.id = pe.pagamento_id
    WHERE i.id > v_marca;
    PERFORM dw.registrar_log(p_exec, 'EXTRACAO', 'stg.stg_item', 0);

    INSERT INTO stg.stg_pedido_status SELECT id, status FROM public.pedido;
    PERFORM dw.registrar_log(p_exec, 'EXTRACAO', 'stg.stg_pedido_status', 0);
END $$;

CREATE OR REPLACE PROCEDURE dw.sp_carga_dim_tempo(p_exec BIGINT)
LANGUAGE plpgsql AS $$
DECLARE
    v_antes BIGINT := dw.contar('dw.dim_tempo');
    v_ini DATE;
    v_fim DATE;
BEGIN
    SELECT date_trunc('year', MIN(data_hora))::date,
           (date_trunc('year', MAX(data_hora)) + INTERVAL '1 year' - INTERVAL '1 day')::date
    INTO v_ini, v_fim
    FROM public.pedido;

    IF v_ini IS NOT NULL THEN
        INSERT INTO dw.dim_tempo (sk_tempo, data, dia, mes, nome_mes, trimestre, semestre, ano, dia_semana, fim_de_semana)
        SELECT to_char(d, 'YYYYMMDD')::int, d,
               extract(day FROM d)::smallint,
               extract(month FROM d)::smallint,
               (ARRAY['Janeiro','Fevereiro','Março','Abril','Maio','Junho','Julho','Agosto','Setembro','Outubro','Novembro','Dezembro'])[extract(month FROM d)::int],
               extract(quarter FROM d)::smallint,
               CASE WHEN extract(month FROM d) <= 6 THEN 1 ELSE 2 END,
               extract(year FROM d)::smallint,
               (ARRAY['Segunda-feira','Terça-feira','Quarta-feira','Quinta-feira','Sexta-feira','Sábado','Domingo'])[extract(isodow FROM d)::int],
               extract(isodow FROM d) >= 6
        FROM (SELECT g::date AS d FROM generate_series(v_ini::timestamp, v_fim::timestamp, INTERVAL '1 day') g) t
        ON CONFLICT (sk_tempo) DO NOTHING;
    END IF;
    PERFORM dw.registrar_log(p_exec, 'CARGA DIMENSAO', 'dw.dim_tempo', v_antes);
END $$;

CREATE OR REPLACE PROCEDURE dw.sp_carga_dim_produto(p_exec BIGINT)
LANGUAGE plpgsql AS $$
DECLARE v_antes BIGINT := dw.contar('dw.dim_produto');
BEGIN
    INSERT INTO dw.dim_produto (id_origem, nome, marca, categoria, departamento)
    SELECT id_origem,
           regexp_replace(trim(COALESCE(nome, 'Não informado')), '\s+', ' ', 'g'),
           COALESCE(NULLIF(trim(marca), ''), 'Não informada'),
           COALESCE(NULLIF(trim(categoria), ''), 'Não informada'),
           COALESCE(NULLIF(trim(departamento), ''), 'Não informado')
    FROM stg.stg_produto
    ON CONFLICT (id_origem) DO UPDATE
    SET nome = EXCLUDED.nome, marca = EXCLUDED.marca,
        categoria = EXCLUDED.categoria, departamento = EXCLUDED.departamento;
    PERFORM dw.registrar_log(p_exec, 'CARGA DIMENSAO', 'dw.dim_produto', v_antes);
END $$;

CREATE OR REPLACE PROCEDURE dw.sp_carga_dim_loja(p_exec BIGINT)
LANGUAGE plpgsql AS $$
DECLARE v_antes BIGINT := dw.contar('dw.dim_loja');
BEGIN
    INSERT INTO dw.dim_loja (id_origem, nome, cidade, estado)
    SELECT id_origem,
           regexp_replace(trim(COALESCE(nome, 'Não informada')), '\s+', ' ', 'g'),
           initcap(trim(COALESCE(cidade, 'Não informada'))),
           upper(trim(COALESCE(estado, 'NI')))
    FROM stg.stg_loja
    ON CONFLICT (id_origem) DO UPDATE
    SET nome = EXCLUDED.nome, cidade = EXCLUDED.cidade, estado = EXCLUDED.estado;
    PERFORM dw.registrar_log(p_exec, 'CARGA DIMENSAO', 'dw.dim_loja', v_antes);
END $$;

CREATE OR REPLACE PROCEDURE dw.sp_carga_dim_pagamento(p_exec BIGINT)
LANGUAGE plpgsql AS $$
DECLARE v_antes BIGINT := dw.contar('dw.dim_pagamento');
BEGIN
    INSERT INTO dw.dim_pagamento (forma, faixa_parcelas)
    SELECT DISTINCT forma_pagamento,
           CASE WHEN parcelas <= 1 THEN 'À vista'
                WHEN parcelas <= 3 THEN '2 a 3x'
                WHEN parcelas <= 6 THEN '4 a 6x'
                ELSE '7 a 12x' END
    FROM stg.stg_item
    ON CONFLICT (forma, faixa_parcelas) DO NOTHING;
    PERFORM dw.registrar_log(p_exec, 'CARGA DIMENSAO', 'dw.dim_pagamento', v_antes);
END $$;

CREATE OR REPLACE PROCEDURE dw.sp_carga_dim_cliente(p_exec BIGINT)
LANGUAGE plpgsql AS $$
DECLARE v_antes BIGINT := dw.contar('dw.dim_cliente');
BEGIN
    CREATE TEMP TABLE tmp_cliente ON COMMIT DROP AS
    SELECT id_origem,
           regexp_replace(trim(COALESCE(nome, 'Não informado')), '\s+', ' ', 'g') AS nome,
           initcap(trim(COALESCE(cidade, 'Não informada'))) AS cidade,
           upper(trim(COALESCE(estado, 'NI'))) AS estado,
           data_cadastro
    FROM stg.stg_cliente;

    UPDATE dw.dim_cliente d SET nome = t.nome
    FROM tmp_cliente t
    WHERE d.id_origem = t.id_origem AND d.atual AND d.nome IS DISTINCT FROM t.nome;

    UPDATE dw.dim_cliente d SET cidade = t.cidade, estado = t.estado
    FROM tmp_cliente t
    WHERE d.id_origem = t.id_origem AND d.atual AND d.data_inicio >= CURRENT_DATE
      AND (d.cidade IS DISTINCT FROM t.cidade OR d.estado IS DISTINCT FROM t.estado);

    UPDATE dw.dim_cliente d SET data_fim = CURRENT_DATE - 1, atual = FALSE
    FROM tmp_cliente t
    WHERE d.id_origem = t.id_origem AND d.atual
      AND (d.cidade IS DISTINCT FROM t.cidade OR d.estado IS DISTINCT FROM t.estado);

    INSERT INTO dw.dim_cliente (id_origem, nome, cidade, estado, data_inicio, data_fim, atual)
    SELECT t.id_origem, t.nome, t.cidade, t.estado,
           CASE WHEN EXISTS (SELECT 1 FROM dw.dim_cliente x WHERE x.id_origem = t.id_origem)
                THEN CURRENT_DATE ELSE t.data_cadastro END,
           NULL, TRUE
    FROM tmp_cliente t
    WHERE NOT EXISTS (SELECT 1 FROM dw.dim_cliente d WHERE d.id_origem = t.id_origem AND d.atual);

    PERFORM dw.registrar_log(p_exec, 'CARGA DIMENSAO (SCD2)', 'dw.dim_cliente', v_antes);
END $$;

CREATE OR REPLACE PROCEDURE dw.sp_carga_fato(p_exec BIGINT)
LANGUAGE plpgsql AS $$
DECLARE v_antes BIGINT := dw.contar('dw.fato_venda');
BEGIN
    INSERT INTO dw.fato_venda (id_item, id_pedido, sk_tempo, sk_produto, sk_cliente, sk_loja, sk_pagamento,
                               status_pedido, quantidade, valor_bruto, desconto, valor_liquido, valor_frete_rateado)
    SELECT s.id_item, s.id_pedido, to_char(s.data_pedido, 'YYYYMMDD')::int,
           dp.sk_produto, dc.sk_cliente, dl.sk_loja, dg.sk_pagamento,
           s.status, s.quantidade,
           round(s.quantidade * s.preco_unitario, 2),
           COALESCE(s.desconto, 0),
           round(s.quantidade * s.preco_unitario, 2) - COALESCE(s.desconto, 0),
           CASE WHEN s.valor_bruto_pedido > 0
                THEN round(s.valor_frete * (s.quantidade * s.preco_unitario) / s.valor_bruto_pedido, 2)
                ELSE 0 END
    FROM stg.stg_item s
    JOIN dw.dim_produto dp ON dp.id_origem = s.id_produto
    JOIN dw.dim_loja dl ON dl.id_origem = s.id_loja
    JOIN dw.dim_pagamento dg ON dg.forma = s.forma_pagamento
         AND dg.faixa_parcelas = CASE WHEN s.parcelas <= 1 THEN 'À vista'
                                      WHEN s.parcelas <= 3 THEN '2 a 3x'
                                      WHEN s.parcelas <= 6 THEN '4 a 6x'
                                      ELSE '7 a 12x' END
    JOIN LATERAL (
        SELECT c.sk_cliente FROM dw.dim_cliente c
        WHERE c.id_origem = s.id_cliente
        ORDER BY (s.data_pedido BETWEEN c.data_inicio AND COALESCE(c.data_fim, DATE '9999-12-31')) DESC, c.data_inicio
        LIMIT 1
    ) dc ON TRUE
    ON CONFLICT (id_item) DO NOTHING;
    PERFORM dw.registrar_log(p_exec, 'CARGA FATO', 'dw.fato_venda', v_antes);

    v_antes := dw.contar('dw.fato_venda');
    UPDATE dw.fato_venda f SET status_pedido = s.status
    FROM stg.stg_pedido_status s
    WHERE f.id_pedido = s.id_pedido AND f.status_pedido IS DISTINCT FROM s.status;
    PERFORM dw.registrar_log(p_exec, 'ATUALIZACAO DE STATUS', 'dw.fato_venda', v_antes);
END $$;

CREATE OR REPLACE PROCEDURE dw.sp_carga_floco(p_exec BIGINT)
LANGUAGE plpgsql AS $$
DECLARE v_antes BIGINT;
BEGIN
    v_antes := dw.contar('dw_snow.dim_tempo');
    INSERT INTO dw_snow.dim_tempo SELECT * FROM dw.dim_tempo ON CONFLICT (sk_tempo) DO NOTHING;
    PERFORM dw.registrar_log(p_exec, 'FLOCO DE NEVE', 'dw_snow.dim_tempo', v_antes);

    v_antes := dw.contar('dw_snow.dim_departamento');
    INSERT INTO dw_snow.dim_departamento (nome)
    SELECT DISTINCT departamento FROM dw.dim_produto
    ON CONFLICT (nome) DO NOTHING;
    PERFORM dw.registrar_log(p_exec, 'FLOCO DE NEVE', 'dw_snow.dim_departamento', v_antes);

    v_antes := dw.contar('dw_snow.dim_categoria');
    INSERT INTO dw_snow.dim_categoria (nome, sk_departamento)
    SELECT DISTINCT p.categoria, d.sk_departamento
    FROM dw.dim_produto p JOIN dw_snow.dim_departamento d ON d.nome = p.departamento
    ON CONFLICT (nome) DO NOTHING;
    PERFORM dw.registrar_log(p_exec, 'FLOCO DE NEVE', 'dw_snow.dim_categoria', v_antes);

    v_antes := dw.contar('dw_snow.dim_produto');
    INSERT INTO dw_snow.dim_produto (sk_produto, id_origem, nome, marca, sk_categoria)
    SELECT p.sk_produto, p.id_origem, p.nome, p.marca, c.sk_categoria
    FROM dw.dim_produto p JOIN dw_snow.dim_categoria c ON c.nome = p.categoria
    ON CONFLICT (sk_produto) DO UPDATE
    SET nome = EXCLUDED.nome, marca = EXCLUDED.marca, sk_categoria = EXCLUDED.sk_categoria;
    PERFORM dw.registrar_log(p_exec, 'FLOCO DE NEVE', 'dw_snow.dim_produto', v_antes);

    v_antes := dw.contar('dw_snow.dim_estado');
    INSERT INTO dw_snow.dim_estado (uf, nome_estado, regiao)
    SELECT u.uf, COALESCE(r.nome_estado, u.uf), COALESCE(r.regiao, 'Não informada')
    FROM (SELECT estado AS uf FROM dw.dim_loja UNION SELECT estado FROM dw.dim_cliente) u
    LEFT JOIN (VALUES
        ('AC','Acre','Norte'),('AL','Alagoas','Nordeste'),('AP','Amapá','Norte'),('AM','Amazonas','Norte'),
        ('BA','Bahia','Nordeste'),('CE','Ceará','Nordeste'),('DF','Distrito Federal','Centro-Oeste'),
        ('ES','Espírito Santo','Sudeste'),('GO','Goiás','Centro-Oeste'),('MA','Maranhão','Nordeste'),
        ('MT','Mato Grosso','Centro-Oeste'),('MS','Mato Grosso do Sul','Centro-Oeste'),('MG','Minas Gerais','Sudeste'),
        ('PA','Pará','Norte'),('PB','Paraíba','Nordeste'),('PR','Paraná','Sul'),('PE','Pernambuco','Nordeste'),
        ('PI','Piauí','Nordeste'),('RJ','Rio de Janeiro','Sudeste'),('RN','Rio Grande do Norte','Nordeste'),
        ('RS','Rio Grande do Sul','Sul'),('RO','Rondônia','Norte'),('RR','Roraima','Norte'),
        ('SC','Santa Catarina','Sul'),('SP','São Paulo','Sudeste'),('SE','Sergipe','Nordeste'),('TO','Tocantins','Norte')
    ) AS r(uf, nome_estado, regiao) ON r.uf = u.uf
    ON CONFLICT (uf) DO NOTHING;
    PERFORM dw.registrar_log(p_exec, 'FLOCO DE NEVE', 'dw_snow.dim_estado', v_antes);

    v_antes := dw.contar('dw_snow.dim_cidade');
    INSERT INTO dw_snow.dim_cidade (nome, sk_estado)
    SELECT DISTINCT u.cidade, e.sk_estado
    FROM (SELECT cidade, estado FROM dw.dim_loja UNION SELECT cidade, estado FROM dw.dim_cliente) u
    JOIN dw_snow.dim_estado e ON e.uf = u.estado
    ON CONFLICT (nome, sk_estado) DO NOTHING;
    PERFORM dw.registrar_log(p_exec, 'FLOCO DE NEVE', 'dw_snow.dim_cidade', v_antes);

    v_antes := dw.contar('dw_snow.dim_loja');
    INSERT INTO dw_snow.dim_loja (sk_loja, id_origem, nome, sk_cidade)
    SELECT l.sk_loja, l.id_origem, l.nome, ci.sk_cidade
    FROM dw.dim_loja l
    JOIN dw_snow.dim_estado e ON e.uf = l.estado
    JOIN dw_snow.dim_cidade ci ON ci.nome = l.cidade AND ci.sk_estado = e.sk_estado
    ON CONFLICT (sk_loja) DO UPDATE SET nome = EXCLUDED.nome, sk_cidade = EXCLUDED.sk_cidade;
    PERFORM dw.registrar_log(p_exec, 'FLOCO DE NEVE', 'dw_snow.dim_loja', v_antes);

    v_antes := dw.contar('dw_snow.dim_cliente');
    INSERT INTO dw_snow.dim_cliente (sk_cliente, id_origem, nome, sk_cidade, data_inicio, data_fim, atual)
    SELECT c.sk_cliente, c.id_origem, c.nome, ci.sk_cidade, c.data_inicio, c.data_fim, c.atual
    FROM dw.dim_cliente c
    JOIN dw_snow.dim_estado e ON e.uf = c.estado
    JOIN dw_snow.dim_cidade ci ON ci.nome = c.cidade AND ci.sk_estado = e.sk_estado
    ON CONFLICT (sk_cliente) DO UPDATE
    SET nome = EXCLUDED.nome, sk_cidade = EXCLUDED.sk_cidade,
        data_inicio = EXCLUDED.data_inicio, data_fim = EXCLUDED.data_fim, atual = EXCLUDED.atual;
    PERFORM dw.registrar_log(p_exec, 'FLOCO DE NEVE (SCD2)', 'dw_snow.dim_cliente', v_antes);

    v_antes := dw.contar('dw_snow.dim_pagamento');
    INSERT INTO dw_snow.dim_pagamento SELECT * FROM dw.dim_pagamento ON CONFLICT (sk_pagamento) DO NOTHING;
    PERFORM dw.registrar_log(p_exec, 'FLOCO DE NEVE', 'dw_snow.dim_pagamento', v_antes);

    v_antes := dw.contar('dw_snow.fato_venda');
    INSERT INTO dw_snow.fato_venda SELECT * FROM dw.fato_venda ON CONFLICT (id_item) DO NOTHING;
    PERFORM dw.registrar_log(p_exec, 'FLOCO DE NEVE', 'dw_snow.fato_venda', v_antes);

    UPDATE dw_snow.fato_venda f SET status_pedido = s.status_pedido
    FROM dw.fato_venda s
    WHERE f.id_item = s.id_item AND f.status_pedido IS DISTINCT FROM s.status_pedido;
END $$;

CREATE OR REPLACE PROCEDURE dw.sp_etl_completo()
LANGUAGE plpgsql AS $$
DECLARE v_exec BIGINT := nextval('dw.seq_execucao');
BEGIN
    CALL stg.sp_extrair(v_exec);
    CALL dw.sp_carga_dim_tempo(v_exec);
    CALL dw.sp_carga_dim_produto(v_exec);
    CALL dw.sp_carga_dim_loja(v_exec);
    CALL dw.sp_carga_dim_pagamento(v_exec);
    CALL dw.sp_carga_dim_cliente(v_exec);
    CALL dw.sp_carga_fato(v_exec);
    CALL dw.sp_carga_floco(v_exec);
END $$;

CREATE OR REPLACE FUNCTION dw.executar_etl() RETURNS TEXT
LANGUAGE plpgsql AS $$
BEGIN
    CALL dw.sp_etl_completo();
    RETURN 'ETL concluido';
END $$;

CREATE OR REPLACE VIEW dw.vw_log_ultima_execucao AS
SELECT etapa, tabela, linhas_antes, linhas_depois, linhas_depois - linhas_antes AS variacao, executado_em
FROM dw.etl_log
WHERE execucao_id = (SELECT MAX(execucao_id) FROM dw.etl_log)
ORDER BY id;
