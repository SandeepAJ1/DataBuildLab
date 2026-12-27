-- Databricks notebook source
-- MAGIC %md
-- MAGIC # 01_explore  (Module 2: Notebooks and SQL)
-- MAGIC Upload the data files to the volume /Volumes/workspace/shoplite/raw first (customers.csv, products.csv, customers_updates.csv, orders/).

-- COMMAND ----------
CREATE SCHEMA IF NOT EXISTS workspace.shoplite;
CREATE VOLUME IF NOT EXISTS workspace.shoplite.raw;

-- COMMAND ----------
SELECT * FROM read_files('/Volumes/workspace/shoplite/raw/customers.csv', format => 'csv', header => true);

-- COMMAND ----------
CREATE OR REPLACE TABLE workspace.shoplite.customers AS
SELECT * FROM read_files('/Volumes/workspace/shoplite/raw/customers.csv', format => 'csv', header => true);
CREATE OR REPLACE TABLE workspace.shoplite.products AS
SELECT * FROM read_files('/Volumes/workspace/shoplite/raw/products.csv', format => 'csv', header => true);
CREATE OR REPLACE TABLE workspace.shoplite.customers_updates AS
SELECT * FROM read_files('/Volumes/workspace/shoplite/raw/customers_updates.csv', format => 'csv', header => true);

-- COMMAND ----------
USE CATALOG workspace;
USE SCHEMA shoplite;
DESCRIBE TABLE customers;

-- COMMAND ----------
SELECT full_name, city FROM customers WHERE city = 'Mumbai' ORDER BY full_name LIMIT 10;

-- COMMAND ----------
-- 10 cities, 28 spellings
SELECT city, COUNT(*) AS customers FROM customers GROUP BY city ORDER BY customers DESC;

-- COMMAND ----------
SELECT category, COUNT(*) AS products, ROUND(AVG(price)) AS avg_price FROM products GROUP BY category ORDER BY products DESC;

-- COMMAND ----------
CREATE OR REPLACE TEMP VIEW orders AS
SELECT * FROM read_files('/Volumes/workspace/shoplite/raw/orders/', format => 'json');
SELECT COUNT(*) AS rows, COUNT(DISTINCT order_id) AS orders FROM orders;   -- 6368 rows, 5983 orders

-- COMMAND ----------
SELECT status, COUNT(*) AS rows FROM orders GROUP BY status ORDER BY rows DESC;

-- COMMAND ----------
SELECT DATE(TIMESTAMP(order_ts)) AS order_date, COUNT(*) AS rows FROM orders GROUP BY order_date ORDER BY order_date;

-- COMMAND ----------
SELECT CASE WHEN quantity <= 0 THEN 'bad' ELSE 'good' END AS quantity_check, COUNT(*) AS rows FROM orders GROUP BY quantity_check;

-- COMMAND ----------
SELECT COUNT(*) AS all_rows, COUNT(city) AS with_city FROM customers;
SELECT customer_id, full_name FROM customers WHERE city IS NULL;

-- COMMAND ----------
SELECT DATE_TRUNC('MONTH', signup_date) AS month, COUNT(*) AS signups FROM customers GROUP BY month ORDER BY month;

-- COMMAND ----------
SELECT order_id, COUNT(*) AS n FROM orders GROUP BY order_id HAVING COUNT(*) > 1;   -- 379 order IDs

-- COMMAND ----------
-- quick (and wrong!) revenue: compare it with the gold table in module 7
SELECT p.category, SUM(o.quantity * p.price) AS revenue
FROM orders o JOIN products p ON o.product_id = p.product_id
GROUP BY p.category ORDER BY revenue DESC;
