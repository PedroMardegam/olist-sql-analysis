/*
Pergunta 2: Em quais estados as entregas mais atrasam?

Decisões:
- Atrasado = entregue em um dia posterior ao dia estimado. Comparo só a data
  (CAST AS date), porque a data estimada vem às 00:00 e uma entrega no próprio
  dia estimado não é atraso.
- Base: pedidos 'delivered' com as duas datas preenchidas (96.470 pedidos).
  Ficam de fora 8 pedidos 'delivered' sem data de entrega.
- Estado = estado do cliente (customers.customer_state).
- Estados com poucos pedidos têm percentuais instáveis: ler a taxa junto com
  pedidos_entregues.

Técnicas: CTE, JOIN, CASE, agregação condicional.
*/

USE Olist;
GO

/* 2a) Atraso por estado */
WITH entregas AS (
    SELECT c.customer_state AS estado,
           CASE WHEN CAST(o.order_delivered_customer_date AS date)
                     > CAST(o.order_estimated_delivery_date AS date)
                THEN 1 ELSE 0 END AS atrasado
    FROM dbo.vw_orders o
    JOIN dbo.customers c ON c.customer_id = o.customer_id
    WHERE o.order_status = 'delivered'
      AND o.order_delivered_customer_date IS NOT NULL
      AND o.order_estimated_delivery_date IS NOT NULL
)
SELECT estado,
       COUNT(*)                                   AS pedidos_entregues,
       SUM(atrasado)                              AS pedidos_atrasados,
       ROUND(100.0 * SUM(atrasado) / COUNT(*), 2) AS pct_atraso
FROM entregas
GROUP BY estado
ORDER BY pct_atraso DESC;
GO

/* 2b) Taxa nacional, para comparar
   Resultado conferido: 96.470 pedidos, 6.534 atrasados, 6,77%.
   As somas dos 27 estados batem com esses totais. */
WITH entregas AS (
    SELECT CASE WHEN CAST(order_delivered_customer_date AS date)
                     > CAST(order_estimated_delivery_date AS date)
                THEN 1 ELSE 0 END AS atrasado
    FROM dbo.vw_orders
    WHERE order_status = 'delivered'
      AND order_delivered_customer_date IS NOT NULL
      AND order_estimated_delivery_date IS NOT NULL
)
SELECT COUNT(*)                                   AS pedidos_entregues,
       SUM(atrasado)                              AS pedidos_atrasados,
       ROUND(100.0 * SUM(atrasado) / COUNT(*), 2) AS pct_atraso_nacional
FROM entregas;
GO
