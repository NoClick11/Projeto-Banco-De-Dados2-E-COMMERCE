DROP SCHEMA IF EXISTS dw_snow CASCADE;
CREATE SCHEMA dw_snow;

CREATE TABLE dw_snow.dim_tempo (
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

CREATE TABLE dw_snow.dim_departamento (
    sk_departamento SERIAL PRIMARY KEY,
    nome            VARCHAR(60) NOT NULL UNIQUE
);

CREATE TABLE dw_snow.dim_categoria (
    sk_categoria    SERIAL PRIMARY KEY,
    nome            VARCHAR(60) NOT NULL UNIQUE,
    sk_departamento INT NOT NULL REFERENCES dw_snow.dim_departamento
);

CREATE TABLE dw_snow.dim_produto (
    sk_produto   INT PRIMARY KEY,
    id_origem    BIGINT NOT NULL UNIQUE,
    nome         VARCHAR(150) NOT NULL,
    marca        VARCHAR(60) NOT NULL,
    sk_categoria INT NOT NULL REFERENCES dw_snow.dim_categoria
);

CREATE TABLE dw_snow.dim_estado (
    sk_estado   SERIAL PRIMARY KEY,
    uf          CHAR(2) NOT NULL UNIQUE,
    nome_estado VARCHAR(40) NOT NULL,
    regiao      VARCHAR(20) NOT NULL
);

CREATE TABLE dw_snow.dim_cidade (
    sk_cidade SERIAL PRIMARY KEY,
    nome      VARCHAR(80) NOT NULL,
    sk_estado INT NOT NULL REFERENCES dw_snow.dim_estado,
    UNIQUE (nome, sk_estado)
);

CREATE TABLE dw_snow.dim_loja (
    sk_loja   INT PRIMARY KEY,
    id_origem BIGINT NOT NULL UNIQUE,
    nome      VARCHAR(100) NOT NULL,
    sk_cidade INT NOT NULL REFERENCES dw_snow.dim_cidade
);

CREATE TABLE dw_snow.dim_cliente (
    sk_cliente  INT PRIMARY KEY,
    id_origem   BIGINT NOT NULL,
    nome        VARCHAR(120) NOT NULL,
    sk_cidade   INT NOT NULL REFERENCES dw_snow.dim_cidade,
    data_inicio DATE NOT NULL,
    data_fim    DATE,
    atual       BOOLEAN NOT NULL
);

CREATE TABLE dw_snow.dim_pagamento (
    sk_pagamento   INT PRIMARY KEY,
    forma          VARCHAR(20) NOT NULL,
    faixa_parcelas VARCHAR(20) NOT NULL,
    UNIQUE (forma, faixa_parcelas)
);

CREATE TABLE dw_snow.fato_venda (
    id_item             BIGINT PRIMARY KEY,
    id_pedido           BIGINT NOT NULL,
    sk_tempo            INT NOT NULL REFERENCES dw_snow.dim_tempo,
    sk_produto          INT NOT NULL REFERENCES dw_snow.dim_produto,
    sk_cliente          INT NOT NULL REFERENCES dw_snow.dim_cliente,
    sk_loja             INT NOT NULL REFERENCES dw_snow.dim_loja,
    sk_pagamento        INT NOT NULL REFERENCES dw_snow.dim_pagamento,
    status_pedido       VARCHAR(25) NOT NULL,
    quantidade          INT NOT NULL,
    valor_bruto         NUMERIC(12,2) NOT NULL,
    desconto            NUMERIC(12,2) NOT NULL,
    valor_liquido       NUMERIC(12,2) NOT NULL,
    valor_frete_rateado NUMERIC(12,2) NOT NULL
);
CREATE INDEX ix_snow_fato_tempo ON dw_snow.fato_venda (sk_tempo);
CREATE INDEX ix_snow_fato_produto ON dw_snow.fato_venda (sk_produto);
CREATE INDEX ix_snow_fato_cliente ON dw_snow.fato_venda (sk_cliente);
CREATE INDEX ix_snow_fato_loja ON dw_snow.fato_venda (sk_loja);
CREATE INDEX ix_snow_fato_pagamento ON dw_snow.fato_venda (sk_pagamento);
