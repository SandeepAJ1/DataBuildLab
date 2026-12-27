-- Databricks notebook source
-- MAGIC %md
-- MAGIC # 03_delta_lake  (Module 4: Delta Lake)

-- COMMAND ----------
USE CATALOG workspace; USE SCHEMA shoplite;
UPDATE products SET price = 449 WHERE product_id = 'P01';

-- COMMAND ----------
-- the "mistake"
DELETE FROM products WHERE category = 'Stationery';
SELECT COUNT(*) AS products FROM products;   -- 16

-- COMMAND ----------
DESCRIBE HISTORY products;

-- COMMAND ----------
SELECT * FROM products VERSION AS OF 1;

-- COMMAND ----------
RESTORE TABLE products TO VERSION AS OF 1;
SELECT COUNT(*) AS products FROM products;   -- 20

-- COMMAND ----------
CREATE TABLE IF NOT EXISTS products_backup DEEP CLONE products;

-- COMMAND ----------
MERGE INTO customers AS t
USING customers_updates AS s
ON t.customer_id = s.customer_id
WHEN MATCHED THEN UPDATE SET *
WHEN NOT MATCHED THEN INSERT *;   -- 5 affected: 3 updated, 2 inserted

-- COMMAND ----------
OPTIMIZE products;
ALTER TABLE customers CLUSTER BY (customer_id);
OPTIMIZE customers;

-- COMMAND ----------
VACUUM products;   -- default retention: 7 days
