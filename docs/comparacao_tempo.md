# Comparação de tempo: OLTP x estrela x floco de neve

Cada consulta foi executada 100 vezes (após 3 execuções de aquecimento) com `EXPLAIN (ANALYZE, TIMING OFF)`, sem paralelismo, sobre 4.964 itens vendidos. Para repetir: `scripts/comparar_tempos.sh 30`. As consultas estão em `sql/comparacao/`.

- **q1:** receita líquida por ano e departamento (hierarquia de produto).
- **q2:** receita líquida por estado da loja e trimestre (hierarquia geográfica).

| Consulta | Modelo | Junções | Média (ms) | Mínimo (ms) | Máximo (ms) |
|---|---|---|---|---|---|
| q1 | oltp | 4 | 7.60 | 7.38 | 9.18 |
| q1 | estrela | 2 | 4.80 | 4.38 | 6.74 |
| q1 | floco | 4 | 5.62 | 5.35 | 7.12 |
| q2 | oltp | 2 | 7.07 | 6.87 | 10.29 |
| q2 | estrela | 2 | 4.69 | 4.24 | 6.76 |
| q2 | floco | 4 | 5.54 | 5.22 | 7.21 |

## Leitura

- A estrela foi a mais rápida nas duas consultas: a hierarquia já está desnormalizada na dimensão, então ela precisa de menos junções (2 contra 4 do floco na mesma consulta).
- O floco de neve ficou entre a estrela e o OLTP: paga junções extras (categoria, departamento, cidade, estado) em troca de dimensões sem repetição de texto.
- O OLTP foi o mais lento, porque além das junções calcula ano e trimestre a partir de `data_hora` a cada consulta; no DW esses valores vêm prontos da `dim_tempo`.
- O volume é pequeno (milissegundos), então a diferença absoluta é pequena. A proporção tende a crescer com o volume de dados.
