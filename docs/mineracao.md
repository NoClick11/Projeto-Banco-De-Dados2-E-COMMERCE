# Mineração de dados: regras de associação (Apriori)

## Objetivo
Descobrir quais categorias de produtos são compradas juntas no mesmo pedido, para apoiar venda cruzada (kits e recomendações no carrinho).

## Preparação dos dados
- Fonte: tabela `dw.fato_venda` com `dw.dim_produto`, exportada por `mineracao/exportar_cestas.sh` para `mineracao/cestas.csv` (id do pedido, categoria e produto, uma linha por item).
- Pedidos cancelados foram excluídos (`status_pedido <> 'CANCELADO'`).
- Cada pedido é uma cesta; os itens da cesta são as categorias distintas do pedido (se um pedido leva dois produtos da mesma categoria, conta uma vez).
- Resultado: 2.424 cestas, sendo 1.127 com uma categoria só e 1.297 com duas ou mais.
- O nível de produto individual foi testado e não gerou regras com suporte mínimo de 0,4%: os 108 produtos dividem pouco as vendas. Por isso a análise usa categoria.

## Parâmetros
Rodar: `python3 mineracao/apriori.py --item categoria --suporte-minimo 0.01 --confianca-minima 0.2 --saida mineracao/regras_categoria.csv`

| Parâmetro | Valor |
|---|---|
| Suporte mínimo | 1% das cestas |
| Confiança mínima | 20% |
| Tamanho máximo do conjunto | 3 itens |
| Implementação | Apriori próprio em Python (biblioteca padrão), em `mineracao/apriori.py` |

## Resultado
Foram encontrados 52 conjuntos frequentes e 22 regras (arquivo completo em `mineracao/regras_categoria.csv`, saída em `mineracao/saida_apriori.txt`). As principais, ordenadas por lift:

| Antecedente | Consequente | Suporte | Confiança | Lift |
|---|---|---|---|---|
| Smart TVs | Caixas de som | 2,27% | 24,3% | 2,40 |
| Consoles e Games | Fones de ouvido | 1,94% | 21,3% | 2,05 |
| Smartphones | Acessórios para celular | 3,71% | 28,2% | 1,97 |
| Smartwatches | Acessórios para celular | 2,27% | 23,0% | 1,60 |
| Monitores | Periféricos | 5,73% | 31,2% | 1,20 |
| Notebooks | Periféricos | 11,79% | 31,1% | 1,20 |
| Smartwatches | Notebooks | 2,85% | 28,9% | 0,76 |

Como ler: suporte é a fração de todos os pedidos que contém os dois lados da regra; confiança é a fração dos pedidos com o antecedente que também têm o consequente; lift compara a confiança com a frequência do consequente (acima de 1, os itens aparecem juntos mais do que o acaso).

## Interpretação de negócio
1. **Smartphones puxam acessórios.** Quase 3 em cada 10 pedidos com smartphone levam um acessório (confiança de 28%, lift de 1,97, quase o dobro do esperado ao acaso). Vale oferecer capa, película e carregador na página do smartphone e no carrinho, e montar kits.
2. **Smart TVs e caixas de som, e consoles e fones, são pares fortes.** Têm os maiores lifts (2,40 e 2,05). São bons candidatos a combos promocionais, por exemplo soundbar com desconto na compra de TV.
3. **Notebooks são companhia comum, não motivo de compra casada.** Notebooks aparecem em muitos pedidos (a categoria é a mais vendida), então regras com notebook como consequente têm lift abaixo de 1 (0,68 a 0,76): comprar smartwatch, armazenamento ou caixa de som não aumenta a chance de levar notebook. A associação real de notebooks é com periféricos (lift de 1,20), mais fraca que as anteriores.
4. **Mais da metade dos pedidos (53,5%) tem duas ou mais categorias.** Existe espaço para aumentar o ticket médio com recomendações no carrinho.

Observação: os dados são mockados (gerados pela classe `CargaDados`), então as associações refletem as afinidades programadas na geração, não comportamento de clientes reais.
