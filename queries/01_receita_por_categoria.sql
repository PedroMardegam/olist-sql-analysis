/*
Pergunta 1: Quais categorias de produto geram mais receita?

Decisões:
- Receita = soma de price (sem frete).
- Só pedidos com status 'delivered' entram, para não contar vendas
  canceladas, indisponíveis ou ainda em andamento.
- Categoria vem da view vw_products: nome em inglês quando há tradução,
  nome em português quando não há, e 'sem_categoria' para produtos sem
  categoria.
- A coluna "pedidos" conta pedidos distintos por categoria. Um pedido com
  itens de duas categorias aparece nas duas, então a soma da coluna passa
  do total de pedidos.

Técnicas: JOIN, CTE, GROUP BY, window functions (RANK e SUM OVER).
*/

USE Olist;
GO

WITH receita AS (
    SELECT p.categoria,
           SUM(i.price)               AS receita,
           COUNT(*)                   AS itens_vendidos,
           COUNT(DISTINCT i.order_id) AS pedidos
    FROM dbo.vw_order_items i
    JOIN dbo.vw_orders   o ON o.order_id   = i.order_id
    JOIN dbo.vw_products p ON p.product_id = i.product_id
    WHERE o.order_status = 'delivered'
    GROUP BY p.categoria
)
SELECT RANK() OVER (ORDER BY receita DESC)               AS ranking,
       categoria,
       receita,
       itens_vendidos,
       pedidos,
       ROUND(receita / itens_vendidos, 2)                AS ticket_medio,
       ROUND(100.0 * receita / SUM(receita) OVER (), 2)  AS pct_do_total
FROM receita
ORDER BY ranking;
GO
