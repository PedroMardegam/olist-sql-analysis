/*
Script 01: modelagem de chaves (Olist, SQL Server)

Pré-requisito: as 9 tabelas já importadas no banco Olist, com estes nomes:
customers, geolocation, orders, order_items, order_payments, order_reviews,
products, sellers, product_category_name_translation.
(O assistente de importação sugere o nome do arquivo, então digite o nome
curto no campo "Novo nome da tabela".)

Execute uma única vez, em um banco recém-importado.

Decisões:
- Cada chave foi escolhida depois de testar COUNT(*) contra COUNT(DISTINCT)
  e de checar nulos.
- Não há chave estrangeira entre products e product_category_name_translation,
  porque 2 categorias (pc_gamer e
  portateis_cozinha_e_preparadores_de_alimentos) não existem na tradução.
- geolocation não recebe chave: há vários registros por prefixo de CEP.
*/

USE Olist;
GO

/* ---------------------------------------------------------------
  Corrigir a tabela de tradução
  O assistente não reconheceu o cabeçalho do CSV: nomeou as colunas
  como column1/column2 e gravou o cabeçalho como uma linha de dados.
   --------------------------------------------------------------- */
IF COL_LENGTH('dbo.product_category_name_translation', 'column1') IS NOT NULL
    EXEC sp_rename 'dbo.product_category_name_translation.column1',
                   'product_category_name', 'COLUMN';
GO
IF COL_LENGTH('dbo.product_category_name_translation', 'column2') IS NOT NULL
    EXEC sp_rename 'dbo.product_category_name_translation.column2',
                   'product_category_name_english', 'COLUMN';
GO
DELETE FROM dbo.product_category_name_translation
WHERE product_category_name = 'product_category_name';
GO

/* ---------------------------------------------------------------
  Colunas-chave deixam de aceitar nulos
  (o assistente de importação criou tudo como "permitir nulos")
   --------------------------------------------------------------- */
ALTER TABLE customers      ALTER COLUMN customer_id        nvarchar(50) NOT NULL;
GO
ALTER TABLE orders         ALTER COLUMN order_id           nvarchar(50) NOT NULL;
GO
ALTER TABLE order_items    ALTER COLUMN order_id           nvarchar(50) NOT NULL;
GO
ALTER TABLE order_items    ALTER COLUMN order_item_id      tinyint      NOT NULL;
GO
ALTER TABLE order_payments ALTER COLUMN order_id           nvarchar(50) NOT NULL;
GO
ALTER TABLE order_payments ALTER COLUMN payment_sequential tinyint      NOT NULL;
GO
ALTER TABLE order_reviews  ALTER COLUMN review_id          nvarchar(50) NOT NULL;
GO
ALTER TABLE order_reviews  ALTER COLUMN order_id           nvarchar(50) NOT NULL;
GO
ALTER TABLE products       ALTER COLUMN product_id         nvarchar(50) NOT NULL;
GO
ALTER TABLE sellers        ALTER COLUMN seller_id          nvarchar(50) NOT NULL;
GO
ALTER TABLE product_category_name_translation
    ALTER COLUMN product_category_name nvarchar(50) NOT NULL;
GO

/* ---------------------------------------------------------------
  Chaves primárias
   --------------------------------------------------------------- */
ALTER TABLE customers      ADD CONSTRAINT pk_customers      PRIMARY KEY (customer_id);
GO
ALTER TABLE orders         ADD CONSTRAINT pk_orders         PRIMARY KEY (order_id);
GO
ALTER TABLE order_items    ADD CONSTRAINT pk_order_items    PRIMARY KEY (order_id, order_item_id);
GO
ALTER TABLE order_payments ADD CONSTRAINT pk_order_payments PRIMARY KEY (order_id, payment_sequential);
GO
ALTER TABLE order_reviews  ADD CONSTRAINT pk_order_reviews  PRIMARY KEY (review_id, order_id);
GO
ALTER TABLE products       ADD CONSTRAINT pk_products       PRIMARY KEY (product_id);
GO
ALTER TABLE sellers        ADD CONSTRAINT pk_sellers        PRIMARY KEY (seller_id);
GO
ALTER TABLE product_category_name_translation
    ADD CONSTRAINT pk_translation PRIMARY KEY (product_category_name);
GO

/* ---------------------------------------------------------------
  Chaves estrangeiras
  Antes de criar, foi verificado que não existem registros órfãos
  em nenhuma das 6 relações.
   --------------------------------------------------------------- */
  
ALTER TABLE orders ADD CONSTRAINT fk_orders_customers
    FOREIGN KEY (customer_id) REFERENCES customers (customer_id);
GO
ALTER TABLE order_items ADD CONSTRAINT fk_items_orders
    FOREIGN KEY (order_id) REFERENCES orders (order_id);
GO
ALTER TABLE order_items ADD CONSTRAINT fk_items_products
    FOREIGN KEY (product_id) REFERENCES products (product_id);
GO
ALTER TABLE order_items ADD CONSTRAINT fk_items_sellers
    FOREIGN KEY (seller_id) REFERENCES sellers (seller_id);
GO
ALTER TABLE order_payments ADD CONSTRAINT fk_payments_orders
    FOREIGN KEY (order_id) REFERENCES orders (order_id);
GO
ALTER TABLE order_reviews ADD CONSTRAINT fk_reviews_orders
    FOREIGN KEY (order_id) REFERENCES orders (order_id);
GO

/* ---------------------------------------------------------------
  Conferência: devem aparecer 8 chaves primárias e 6 estrangeiras
   --------------------------------------------------------------- */
SELECT OBJECT_NAME(parent_object_id) AS tabela, name AS chave, 'PK' AS tipo
FROM sys.key_constraints
WHERE type = 'PK'
UNION ALL
SELECT OBJECT_NAME(parent_object_id), name, 'FK'
FROM sys.foreign_keys
ORDER BY tipo, tabela;
GO
