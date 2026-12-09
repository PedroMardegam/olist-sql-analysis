/*
Pergunta 4: Quais vendedores concentram a maior parte das vendas?

Decisões:
- Receita = soma de price (sem frete), só pedidos 'delivered' (mesma base
  da pergunta 1: R$ 13.221.498,11 e 110.197 itens).
- Vendedor = seller_id. O dataset é anonimizado, então não há nomes.
- Mostro o top 20 em vez dos 2.970 vendedores, com % do total e % acumulado.
- Concentração: menor número de vendedores que, juntos, passam de 50%, 80%
  e 90% da receita. Um vendedor entra na contagem se a receita acumulada
  ANTES dele ainda não chegou ao limite.

Técnicas: CTE, JOIN, GROUP BY, window functions (RANK, SUM OVER com soma
acumulada).
*/

USE Olist;
GO

/* 4a) Top 20 vendedores, com % do total e % acumulado */
WITH vendas AS (
    SELECT i.seller_id,
           SUM(i.price)               AS receita,
           COUNT(*)                   AS itens,
           COUNT(DISTINCT i.order_id) AS pedidos
    FROM dbo.vw_order_items i
    JOIN dbo.vw_orders o ON o.order_id = i.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY i.seller_id
)
SELECT TOP 20
       RANK() OVER (ORDER BY receita DESC)                AS ranking,
       seller_id,
       receita,
       itens,
       pedidos,
       ROUND(100.0 * receita / SUM(receita) OVER (), 2)   AS pct_do_total,
       ROUND(100.0 * SUM(receita) OVER (ORDER BY receita DESC
                                        ROWS UNBOUNDED PRECEDING)
                   / SUM(receita) OVER (), 2)             AS pct_acumulado
FROM vendas
ORDER BY ranking;
GO

/* 4b) Quantos vendedores respondem por 50%, 80% e 90% da receita? */
WITH vendas AS (
    SELECT i.seller_id, SUM(i.price) AS receita
    FROM dbo.vw_order_items i
    JOIN dbo.vw_orders o ON o.order_id = i.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY i.seller_id
),
acumulado AS (
    SELECT seller_id,
           SUM(receita) OVER (ORDER BY receita DESC ROWS UNBOUNDED PRECEDING)
             - receita            AS receita_anterior,
           SUM(receita) OVER ()   AS receita_total
    FROM vendas
)
SELECT COUNT(*)                                                                 AS vendedores_com_vendas,
       SUM(CASE WHEN receita_anterior < 0.5 * receita_total THEN 1 ELSE 0 END)  AS ate_50pct,
       SUM(CASE WHEN receita_anterior < 0.8 * receita_total THEN 1 ELSE 0 END)  AS ate_80pct,
       SUM(CASE WHEN receita_anterior < 0.9 * receita_total THEN 1 ELSE 0 END)  AS ate_90pct,
       ROUND(100.0 * SUM(CASE WHEN receita_anterior < 0.8 * receita_total
                              THEN 1 ELSE 0 END) / COUNT(*), 1)                 AS pct_vendedores_para_80pct
FROM acumulado;
GO

/*
Conferência (feita antes de publicar):
- Itens e receita total iguais aos da pergunta 1: 110.197 itens e
  R$ 13.221.498,11.
- 2.970 vendedores com vendas, de 3.095 cadastrados.
- Resultado: 127 vendedores (4,3%) respondem por 50% da receita, 533 (17,9%)
  por 80% e 889 (29,9%) por 90%.
*/
