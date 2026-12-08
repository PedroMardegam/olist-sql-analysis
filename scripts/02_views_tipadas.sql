USE Olist;
GO

CREATE OR ALTER VIEW dbo.vw_orders AS
SELECT order_id,
       customer_id,
       order_status,
       TRY_CAST(order_purchase_timestamp      AS datetime2) AS order_purchase_timestamp,
       TRY_CAST(order_approved_at             AS datetime2) AS order_approved_at,
       TRY_CAST(order_delivered_carrier_date  AS datetime2) AS order_delivered_carrier_date,
       TRY_CAST(order_delivered_customer_date AS datetime2) AS order_delivered_customer_date,
       TRY_CAST(order_estimated_delivery_date AS datetime2) AS order_estimated_delivery_date
FROM dbo.orders;
GO

CREATE OR ALTER VIEW dbo.vw_order_items AS
SELECT order_id,
       order_item_id,
       product_id,
       seller_id,
       TRY_CAST(shipping_limit_date AS datetime2)     AS shipping_limit_date,
       TRY_CAST(price               AS decimal(10,2)) AS price,
       TRY_CAST(freight_value       AS decimal(10,2)) AS freight_value
FROM dbo.order_items;
GO

CREATE OR ALTER VIEW dbo.vw_order_payments AS
SELECT order_id,
       payment_sequential,
       payment_type,
       payment_installments,
       TRY_CAST(payment_value AS decimal(10,2)) AS payment_value
FROM dbo.order_payments;
GO

CREATE OR ALTER VIEW dbo.vw_order_reviews AS
SELECT review_id,
       order_id,
       TRY_CAST(review_score            AS tinyint)   AS review_score,
       TRY_CAST(review_creation_date    AS datetime2) AS review_creation_date,
       TRY_CAST(review_answer_timestamp AS datetime2) AS review_answer_timestamp
FROM dbo.order_reviews;
GO

CREATE OR ALTER VIEW dbo.vw_products AS
SELECT p.product_id,
       p.product_category_name,
       COALESCE(t.product_category_name_english,
                p.product_category_name,
                'sem_categoria') AS categoria
FROM dbo.products p
LEFT JOIN dbo.product_category_name_translation t
       ON t.product_category_name = p.product_category_name;
GO
