DROP SCHEMA IF EXISTS dw CASCADE;
DROP SCHEMA IF EXISTS stg CASCADE;
CREATE SCHEMA stg;
CREATE SCHEMA dw;

CREATE TABLE stg.stg_cliente (
    id_origem     BIGINT,
    nome          VARCHAR(200),
    cidade        VARCHAR(200),
    estado        VARCHAR(10),
    data_cadastro DATE
);

CREATE TABLE stg.stg_produto (
    id_origem    BIGINT,
    nome         VARCHAR(200),
    marca        VARCHAR(200),
    categoria    VARCHAR(200),
    departamento VARCHAR(200)
);

CREATE TABLE stg.stg_loja (
    id_origem BIGINT,
    nome      VARCHAR(200),
    cidade    VARCHAR(200),
    estado    VARCHAR(10)
);

CREATE TABLE stg.stg_item (
    id_item            BIGINT,
    id_pedido          BIGINT,
    id_cliente         BIGINT,
    id_produto         BIGINT,
    id_loja            BIGINT,
    data_pedido        DATE,
    status             VARCHAR(30),
    forma_pagamento    VARCHAR(30),
    parcelas           INT,
    quantidade         INT,
    preco_unitario     NUMERIC(12,2),
    desconto           NUMERIC(12,2),
    valor_frete        NUMERIC(12,2),
    valor_bruto_pedido NUMERIC(14,2)
);

CREATE TABLE stg.stg_pedido_status (
    id_pedido BIGINT,
    status    VARCHAR(30)
);

CREATE TABLE dw.dim_tempo (
    sk_tempo      INT PRIMARY KEY,
    data          DATE NOT NULL UNIQUE,
    dia           SMALLINT NOT NULL,
    mes           SMALLINT NOT NULL,
    nome_mes      VARCHAR(15) NOT NULL,
    trimestre     SMALLINT NOT NULL,
    semestre      SMALLINT NOT NULL,
    ano           SMALLINT NOT NULL,
    dia_semana    VARCHAR(15) NOT NULL,
    fim_de_semana BOOLEAN NOT NULL
);

CREATE TABLE dw.dim_produto (
    sk_produto   SERIAL PRIMARY KEY,
    id_origem    BIGINT NOT NULL UNIQUE,
    nome         VARCHAR(150) NOT NULL,
    marca        VARCHAR(60) NOT NULL,
    categoria    VARCHAR(60) NOT NULL,
    departamento VARCHAR(60) NOT NULL
);

CREATE TABLE dw.dim_cliente (
    sk_cliente  SERIAL PRIMARY KEY,
    id_origem   BIGINT NOT NULL,
    nome        VARCHAR(120) NOT NULL,
    cidade      VARCHAR(80) NOT NULL,
    estado      CHAR(2) NOT NULL,
    data_inicio DATE NOT NULL,
    data_fim    DATE,
    atual       BOOLEAN NOT NULL
);
CREATE UNIQUE INDEX uq_dim_cliente_atual ON dw.dim_cliente (id_origem) WHERE atual;
CREATE INDEX ix_dim_cliente_origem ON dw.dim_cliente (id_origem, data_inicio);

CREATE TABLE dw.dim_loja (
    sk_loja   SERIAL PRIMARY KEY,
    id_origem BIGINT NOT NULL UNIQUE,
    nome      VARCHAR(100) NOT NULL,
    cidade    VARCHAR(80) NOT NULL,
    estado    CHAR(2) NOT NULL
);

CREATE TABLE dw.dim_pagamento (
    sk_pagamento   SERIAL PRIMARY KEY,
    forma          VARCHAR(20) NOT NULL,
    faixa_parcelas VARCHAR(20) NOT NULL,
    UNIQUE (forma, faixa_parcelas)
);

CREATE TABLE dw.fato_venda (
    id_item             BIGINT PRIMARY KEY,
    id_pedido           BIGINT NOT NULL,
    sk_tempo            INT NOT NULL REFERENCES dw.dim_tempo,
    sk_produto          INT NOT NULL REFERENCES dw.dim_produto,
    sk_cliente          INT NOT NULL REFERENCES dw.dim_cliente,
    sk_loja             INT NOT NULL REFERENCES dw.dim_loja,
    sk_pagamento        INT NOT NULL REFERENCES dw.dim_pagamento,
    status_pedido       VARCHAR(25) NOT NULL,
    quantidade          INT NOT NULL,
    valor_bruto         NUMERIC(12,2) NOT NULL,
    desconto            NUMERIC(12,2) NOT NULL,
    valor_liquido       NUMERIC(12,2) NOT NULL,
    valor_frete_rateado NUMERIC(12,2) NOT NULL
);
CREATE INDEX ix_fato_tempo ON dw.fato_venda (sk_tempo);
CREATE INDEX ix_fato_produto ON dw.fato_venda (sk_produto);
CREATE INDEX ix_fato_cliente ON dw.fato_venda (sk_cliente);
CREATE INDEX ix_fato_loja ON dw.fato_venda (sk_loja);
CREATE INDEX ix_fato_pagamento ON dw.fato_venda (sk_pagamento);

CREATE SEQUENCE dw.seq_execucao;

CREATE TABLE dw.etl_log (
    id            SERIAL PRIMARY KEY,
    execucao_id   BIGINT NOT NULL,
    etapa         VARCHAR(60) NOT NULL,
    tabela        VARCHAR(60) NOT NULL,
    linhas_antes  BIGINT NOT NULL,
    linhas_depois BIGINT NOT NULL,
    executado_em  TIMESTAMP NOT NULL DEFAULT now()
);
