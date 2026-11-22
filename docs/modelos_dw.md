# Modelos dimensionais do Data Warehouse

Assunto: venda de produtos do e-commerce de eletrônicos.

**Granularidade da tabela fato:** um item vendido por pedido (uma linha de `item_pedido`). Cada linha do OLTP vira exatamente uma linha em `fato_venda`, o que permite conferir a carga pela contagem e pela soma dos valores.

**Medidas:** `quantidade`, `valor_bruto`, `desconto`, `valor_liquido` (bruto menos desconto) e `valor_frete_rateado` (frete do pedido dividido entre os itens na proporção do valor bruto). `id_pedido` e `status_pedido` ficam na fato como dimensão degenerada e atributo de filtro.

**Esquemas no PostgreSQL:** `stg` (staging), `dw` (modelo estrela), `dw_snow` (modelo floco de neve). O OLTP continua no esquema `public`.

## Modelo estrela (`dw`)

```mermaid
erDiagram
    DIM_TEMPO ||--o{ FATO_VENDA : sk_tempo
    DIM_PRODUTO ||--o{ FATO_VENDA : sk_produto
    DIM_CLIENTE ||--o{ FATO_VENDA : sk_cliente
    DIM_LOJA ||--o{ FATO_VENDA : sk_loja
    DIM_PAGAMENTO ||--o{ FATO_VENDA : sk_pagamento

    FATO_VENDA {
        bigint id_item PK
        bigint id_pedido
        int sk_tempo FK
        int sk_produto FK
        int sk_cliente FK
        int sk_loja FK
        int sk_pagamento FK
        varchar status_pedido
        int quantidade
        numeric valor_bruto
        numeric desconto
        numeric valor_liquido
        numeric valor_frete_rateado
    }
    DIM_TEMPO {
        int sk_tempo PK
        date data
        smallint dia
        smallint mes
        varchar nome_mes
        smallint trimestre
        smallint semestre
        smallint ano
        varchar dia_semana
        boolean fim_de_semana
    }
    DIM_PRODUTO {
        int sk_produto PK
        bigint id_origem
        varchar nome
        varchar marca
        varchar categoria
        varchar departamento
    }
    DIM_CLIENTE {
        int sk_cliente PK
        bigint id_origem
        varchar nome
        varchar cidade
        char estado
        date data_inicio
        date data_fim
        boolean atual
    }
    DIM_LOJA {
        int sk_loja PK
        bigint id_origem
        varchar nome
        varchar cidade
        char estado
    }
    DIM_PAGAMENTO {
        int sk_pagamento PK
        varchar forma
        varchar faixa_parcelas
    }
```

`dim_cliente` é uma dimensão de mudança lenta tipo 2: cada mudança de cidade ou estado fecha a versão anterior (`data_fim`, `atual = false`) e abre uma nova.

## Modelo floco de neve (`dw_snow`)

Mesmo fato e mesmas medidas. Três dimensões foram normalizadas: Produto → Categoria → Departamento, Loja → Cidade → Estado e Cliente → Cidade → Estado.

```mermaid
erDiagram
    DIM_TEMPO ||--o{ FATO_VENDA : sk_tempo
    DIM_PRODUTO ||--o{ FATO_VENDA : sk_produto
    DIM_CLIENTE ||--o{ FATO_VENDA : sk_cliente
    DIM_LOJA ||--o{ FATO_VENDA : sk_loja
    DIM_PAGAMENTO ||--o{ FATO_VENDA : sk_pagamento
    DIM_DEPARTAMENTO ||--o{ DIM_CATEGORIA : sk_departamento
    DIM_CATEGORIA ||--o{ DIM_PRODUTO : sk_categoria
    DIM_ESTADO ||--o{ DIM_CIDADE : sk_estado
    DIM_CIDADE ||--o{ DIM_LOJA : sk_cidade
    DIM_CIDADE ||--o{ DIM_CLIENTE : sk_cidade

    FATO_VENDA {
        bigint id_item PK
        bigint id_pedido
        int sk_tempo FK
        int sk_produto FK
        int sk_cliente FK
        int sk_loja FK
        int sk_pagamento FK
        varchar status_pedido
        int quantidade
        numeric valor_bruto
        numeric desconto
        numeric valor_liquido
        numeric valor_frete_rateado
    }
    DIM_DEPARTAMENTO {
        int sk_departamento PK
        varchar nome
    }
    DIM_CATEGORIA {
        int sk_categoria PK
        varchar nome
        int sk_departamento FK
    }
    DIM_PRODUTO {
        int sk_produto PK
        bigint id_origem
        varchar nome
        varchar marca
        int sk_categoria FK
    }
    DIM_ESTADO {
        int sk_estado PK
        char uf
        varchar nome_estado
        varchar regiao
    }
    DIM_CIDADE {
        int sk_cidade PK
        varchar nome
        int sk_estado FK
    }
    DIM_LOJA {
        int sk_loja PK
        bigint id_origem
        varchar nome
        int sk_cidade FK
    }
    DIM_CLIENTE {
        int sk_cliente PK
        bigint id_origem
        varchar nome
        int sk_cidade FK
        date data_inicio
        date data_fim
        boolean atual
    }
    DIM_TEMPO {
        int sk_tempo PK
        date data
        smallint ano
        smallint trimestre
        smallint mes
    }
    DIM_PAGAMENTO {
        int sk_pagamento PK
        varchar forma
        varchar faixa_parcelas
    }
```

## Scripts

| Arquivo | Conteúdo |
|---|---|
| `sql/02_dw_estrela_ddl.sql` | Staging, modelo estrela e tabela de log do ETL |
| `sql/03_dw_floco_ddl.sql` | Modelo floco de neve |
| `sql/04_etl.sql` | Procedures do ETL (extração, dimensões, SCD2, fato, floco de neve) |
| `sql/05_olap.sql` | Consultas OLAP |
| `sql/07_validacao_e_demo.sql` | Conferência OLTP x DW e demonstração do SCD tipo 2 |
| `scripts/criar_dw.sh` | Cria o DW e roda a primeira carga |
