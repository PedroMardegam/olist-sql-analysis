/*
Pergunta 3: Atraso na entrega derruba a nota que o cliente dá?

Decisões:
- Atrasado = entregue em um dia posterior ao dia estimado (mesma definição
  da pergunta 2, para as respostas serem comparáveis).
- Base: pedidos 'delivered' com as duas datas preenchidas e pelo menos uma
  avaliação: 95.824 pedidos. Ficam de fora 646 pedidos sem avaliação (0,7%
  dos 96.470 da pergunta 2).
- Um pedido pode ter mais de uma avaliação (547 pedidos), então calculo a
  média das notas por pedido antes de comparar, e nenhum pedido pesa em dobro.
- "Nota baixa" = nota média do pedido de até 2.
- Correlação, não causa: a consulta mostra que pedidos atrasados têm nota
  menor, e não prova que o atraso é o motivo.

Técnicas: CTE, JOIN, CASE, AVG, DATEDIFF.
*/

USE Olist;
GO

/* 3a) Atrasado x no prazo */
WITH nota_por_pedido AS (
    SELECT order_id, AVG(CAST(review_score AS float)) AS nota
    FROM dbo.vw_order_reviews
    WHERE review_score IS NOT NULL
    GROUP BY order_id
),
entregas AS (
    SELECT order_id,
           DATEDIFF(day,
                    CAST(order_estimated_delivery_date AS date),
                    CAST(order_delivered_customer_date AS date)) AS dias_de_atraso
    FROM dbo.vw_orders
    WHERE order_status = 'delivered'
      AND order_delivered_customer_date IS NOT NULL
      AND order_estimated_delivery_date IS NOT NULL
)
SELECT CASE WHEN e.dias_de_atraso > 0 THEN 'atrasado' ELSE 'no_prazo' END AS situacao,
       COUNT(*)                                                           AS pedidos,
       ROUND(AVG(n.nota), 2)                                              AS nota_media,
       ROUND(100.0 * SUM(CASE WHEN n.nota <= 2 THEN 1 ELSE 0 END)
                   / COUNT(*), 2)                                         AS pct_nota_baixa
FROM entregas e
JOIN nota_por_pedido n ON n.order_id = e.order_id
GROUP BY CASE WHEN e.dias_de_atraso > 0 THEN 'atrasado' ELSE 'no_prazo' END;
GO

/* 3b) Nota média por faixa de atraso */
WITH nota_por_pedido AS (
    SELECT order_id, AVG(CAST(review_score AS float)) AS nota
    FROM dbo.vw_order_reviews
    WHERE review_score IS NOT NULL
    GROUP BY order_id
),
entregas AS (
    SELECT order_id,
           DATEDIFF(day,
                    CAST(order_estimated_delivery_date AS date),
                    CAST(order_delivered_customer_date AS date)) AS dias_de_atraso
    FROM dbo.vw_orders
    WHERE order_status = 'delivered'
      AND order_delivered_customer_date IS NOT NULL
      AND order_estimated_delivery_date IS NOT NULL
)
SELECT CASE WHEN e.dias_de_atraso <= 0 THEN '1. no prazo'
            WHEN e.dias_de_atraso BETWEEN 1 AND 3 THEN '2. 1 a 3 dias'
            WHEN e.dias_de_atraso BETWEEN 4 AND 7 THEN '3. 4 a 7 dias'
            ELSE '4. mais de 7 dias' END AS faixa,
       COUNT(*)                          AS pedidos,
       ROUND(AVG(n.nota), 2)             AS nota_media
FROM entregas e
JOIN nota_por_pedido n ON n.order_id = e.order_id
GROUP BY CASE WHEN e.dias_de_atraso <= 0 THEN '1. no prazo'
              WHEN e.dias_de_atraso BETWEEN 1 AND 3 THEN '2. 1 a 3 dias'
              WHEN e.dias_de_atraso BETWEEN 4 AND 7 THEN '3. 4 a 7 dias'
              ELSE '4. mais de 7 dias' END
ORDER BY faixa;
GO

/*
Conferência (feita antes de publicar):
- Atrasado + no prazo = 6.381 + 89.443 = 95.824 pedidos.
- As 4 faixas somam 95.824, e as 3 faixas atrasadas somam 6.381.
- Notas só de 1 a 5, sem nulos (99.224 avaliações no total).
*/
