/*
Script 00: validação da importação (Olist, SQL Server)

Rode depois de importar os 9 CSVs. Cada bloco responde a uma pergunta:
os dados chegaram completos e fazem sentido?
*/

USE Olist;
GO

/*Contagem de linhas por tabela
   Esperado: customers 99441, orders 99441, order_items 112650,
   order_payments 103886, order_reviews 99224, products 32951,
   sellers 3095, translation 71. geolocation fica acima de 1 milhão. */
SELECT 'customers' AS tabela, COUNT(*) AS linhas FROM customers
UNION ALL SELECT 'geolocation', COUNT(*) FROM geolocation
UNION ALL SELECT 'orders', COUNT(*) FROM orders
UNION ALL SELECT 'order_items', COUNT(*) FROM order_items
UNION ALL SELECT 'order_payments', COUNT(*) FROM order_payments
UNION ALL SELECT 'order_reviews', COUNT(*) FROM order_reviews
UNION ALL SELECT 'products', COUNT(*) FROM products
UNION ALL SELECT 'sellers', COUNT(*) FROM sellers
UNION ALL SELECT 'product_category_name_translation', COUNT(*)
FROM product_category_name_translation;
GO

/*Os valores monetários fazem sentido?
   O assistente de importação já multiplicou preços por 100 (58.90 virou
   5890), e a contagem de linhas não mostra isso.
   Esperado: preço médio perto de 120 e máximo perto de 6.735. */
SELECT COUNT(*) AS linhas,
       AVG(TRY_CAST(price AS decimal(10,2))) AS preco_medio,
       MAX(TRY_CAST(price AS decimal(10,2))) AS preco_max
FROM order_items;

SELECT TOP 5 payment_value FROM order_payments;  -- esperado: 99.33, 24.39...
GO

/*Unicidade das chaves candidatas (linhas = distintos e nulos = 0) */
SELECT 'customers: customer_id' AS candidata,
       COUNT(*) AS linhas,
       COUNT(DISTINCT customer_id) AS distintos,
       SUM(CASE WHEN customer_id IS NULL THEN 1 ELSE 0 END) AS nulos
FROM customers
UNION ALL
SELECT 'customers: customer_unique_id', COUNT(*),
       COUNT(DISTINCT customer_unique_id),
       SUM(CASE WHEN customer_unique_id IS NULL THEN 1 ELSE 0 END)
FROM customers
UNION ALL
SELECT 'orders: order_id', COUNT(*), COUNT(DISTINCT order_id),
       SUM(CASE WHEN order_id IS NULL THEN 1 ELSE 0 END)
FROM orders
UNION ALL
SELECT 'order_items: order_id', COUNT(*), COUNT(DISTINCT order_id),
       SUM(CASE WHEN order_id IS NULL THEN 1 ELSE 0 END)
FROM order_items
UNION ALL
SELECT 'order_items: order_id + order_item_id', COUNT(*),
       COUNT(DISTINCT CONCAT(order_id, '|', order_item_id)),
       SUM(CASE WHEN order_id IS NULL OR order_item_id IS NULL THEN 1 ELSE 0 END)
FROM order_items
UNION ALL
SELECT 'order_payments: order_id + payment_sequential', COUNT(*),
       COUNT(DISTINCT CONCAT(order_id, '|', payment_sequential)),
       SUM(CASE WHEN order_id IS NULL OR payment_sequential IS NULL THEN 1 ELSE 0 END)
FROM order_payments
UNION ALL
SELECT 'order_reviews: review_id', COUNT(*), COUNT(DISTINCT review_id),
       SUM(CASE WHEN review_id IS NULL THEN 1 ELSE 0 END)
FROM order_reviews
UNION ALL
SELECT 'order_reviews: review_id + order_id', COUNT(*),
       COUNT(DISTINCT CONCAT(review_id, '|', order_id)),
       SUM(CASE WHEN review_id IS NULL OR order_id IS NULL THEN 1 ELSE 0 END)
FROM order_reviews
UNION ALL
SELECT 'products: product_id', COUNT(*), COUNT(DISTINCT product_id),
       SUM(CASE WHEN product_id IS NULL THEN 1 ELSE 0 END)
FROM products
UNION ALL
SELECT 'sellers: seller_id', COUNT(*), COUNT(DISTINCT seller_id),
       SUM(CASE WHEN seller_id IS NULL THEN 1 ELSE 0 END)
FROM sellers
UNION ALL
SELECT 'translation: product_category_name', COUNT(*),
       COUNT(DISTINCT product_category_name),
       SUM(CASE WHEN product_category_name IS NULL THEN 1 ELSE 0 END)
FROM product_category_name_translation;
GO

/*Registros órfãos nas 6 relações (esperado: tudo zero) */
SELECT 'orders → customers' AS relacao, COUNT(*) AS orfaos
FROM orders o LEFT JOIN customers c ON c.customer_id = o.customer_id
WHERE c.customer_id IS NULL
UNION ALL
SELECT 'order_items → orders', COUNT(*)
FROM order_items i LEFT JOIN orders o ON o.order_id = i.order_id
WHERE o.order_id IS NULL
UNION ALL
SELECT 'order_items → products', COUNT(*)
FROM order_items i LEFT JOIN products p ON p.product_id = i.product_id
WHERE p.product_id IS NULL
UNION ALL
SELECT 'order_items → sellers', COUNT(*)
FROM order_items i LEFT JOIN sellers s ON s.seller_id = i.seller_id
WHERE s.seller_id IS NULL
UNION ALL
SELECT 'order_payments → orders', COUNT(*)
FROM order_payments p LEFT JOIN orders o ON o.order_id = p.order_id
WHERE o.order_id IS NULL
UNION ALL
SELECT 'order_reviews → orders', COUNT(*)
FROM order_reviews r LEFT JOIN orders o ON o.order_id = r.order_id
WHERE o.order_id IS NULL;
GO

/*Pedidos sem itens: 775 no total (603 unavailable, 164 canceled,
      5 created, 2 invoiced, 1 shipped). */
SELECT o.order_status, COUNT(*) AS pedidos
FROM orders o
LEFT JOIN order_items i ON i.order_id = o.order_id
WHERE i.order_id IS NULL
GROUP BY o.order_status
ORDER BY pedidos DESC;
GO

/*Categorias de produto sem tradução
      (esperado: pc_gamer e portateis_cozinha_e_preparadores_de_alimentos) */
SELECT DISTINCT p.product_category_name
FROM products p
LEFT JOIN product_category_name_translation t
       ON t.product_category_name = p.product_category_name
WHERE t.product_category_name IS NULL
  AND p.product_category_name IS NOT NULL;
GO


/* 9) Textos vazios nas colunas de data
      TRY_CAST('' AS datetime2) devolve 1900-01-01 em vez de NULL, então um
      campo vazio gravado como texto passaria despercebido nos blocos
      anteriores. Esperado: 0 nas três. */
SELECT
    SUM(CASE WHEN LTRIM(RTRIM(order_approved_at)) = '' THEN 1 ELSE 0 END) AS aprovado_vazio,
    SUM(CASE WHEN LTRIM(RTRIM(order_delivered_carrier_date)) = '' THEN 1 ELSE 0 END) AS postagem_vazia,
    SUM(CASE WHEN LTRIM(RTRIM(order_delivered_customer_date)) = '' THEN 1 ELSE 0 END) AS entrega_vazia
FROM orders;
GO

   
/* 10) Datas de entrega ausentes por status
       Os nulos devem concentrar-se em pedidos que não chegaram ao fim do fluxo.
       Anomalias encontradas: 8 'delivered' sem data de entrega e
       6 'canceled' com data de entrega. */
SELECT order_status,
       COUNT(*) AS pedidos,
       SUM(CASE WHEN order_delivered_customer_date IS NULL THEN 1 ELSE 0 END) AS sem_data_entrega
FROM orders
GROUP BY order_status
ORDER BY pedidos DESC;
GO
