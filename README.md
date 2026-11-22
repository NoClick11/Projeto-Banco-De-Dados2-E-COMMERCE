# Loja de Eletrônicos E-commerce – BD II (2ª Unidade), Etapa 1

Sistema OLTP com JPA 2.1 e Hibernate 5.2.10.Final sobre PostgreSQL, com console e API REST (Swagger UI).

## Como executar

Requer Docker (o Hibernate 5.2 exige JDK 8, que já vem na imagem).

```
docker compose up -d db
docker compose run --rm app carga
docker compose run --rm app console
docker compose up app
```

Swagger UI: http://localhost:8080/swagger

## Declaração de uso de IA

O Claude Code (Anthropic) foi utilizado neste projeto para:

- geração dos dados mockados (classe `CargaDados`: catálogo de produtos, clientes, lojas e pedidos);
- correção de bugs.

## Etapa 2: Data Warehouse, ETL, OLAP e mineração

Com o banco no ar e a carga do OLTP feita:

```
./scripts/criar_dw.sh
./scripts/comparar_tempos.sh 30
docker compose exec -T db psql -U postgres -d vendas -f /dev/stdin < sql/05_olap.sql
./mineracao/exportar_cestas.sh
python3 mineracao/apriori.py --item categoria --suporte-minimo 0.01 --confianca-minima 0.2 --saida mineracao/regras_categoria.csv
```

Demonstração: registrar um pedido no console (opção 3) e executar o ETL pelo próprio console (opção 7) ou por `docker compose run --rm app etl`.

Documentação em `docs/`: `modelos_dw.md` (diagramas estrela e floco de neve), `comparacao_tempo.md`, `mineracao.md` e `resultado_olap.txt`.
