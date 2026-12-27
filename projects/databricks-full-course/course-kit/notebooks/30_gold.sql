-- Databricks notebook source
-- MAGIC %md
-- MAGIC # 30_gold  (Module 7)
-- MAGIC Revenue rule: every order that was not cancelled.

-- COMMAND ----------
USE CATALOG workspace; USE SCHEMA shoplite;
CREATE OR REPLACE TABLE gold_daily_revenue AS
SELECT DATE(o.order_ts) AS order_date, COUNT(*) AS orders, SUM(o.quantity * p.price) AS revenue
FROM silver_orders o JOIN products p USING (product_id)
WHERE o.status <> 'cancelled'
GROUP BY order_date;

-- COMMAND ----------
CREATE OR REPLACE TABLE gold_category_revenue AS
SELECT p.category, SUM(o.quantity * p.price) AS revenue
FROM silver_orders o JOIN products p USING (product_id)
WHERE o.status <> 'cancelled' GROUP BY p.category;

-- COMMAND ----------
CREATE OR REPLACE TABLE gold_city_revenue AS
SELECT c.city, COUNT(*) AS orders, SUM(o.quantity * p.price) AS revenue
FROM silver_orders o
JOIN silver_customers c USING (customer_id)
JOIN products p USING (product_id)
WHERE o.status <> 'cancelled' GROUP BY c.city;

-- COMMAND ----------
CREATE OR REPLACE TABLE gold_top_products AS
SELECT p.product_name, SUM(o.quantity) AS units, SUM(o.quantity * p.price) AS revenue
FROM silver_orders o JOIN products p USING (product_id)
WHERE o.status <> 'cancelled'
GROUP BY p.product_name ORDER BY revenue DESC LIMIT 5;

-- COMMAND ----------
CREATE OR REPLACE TABLE gold_kpis AS
SELECT COUNT(*) AS orders, SUM(o.quantity * p.price) AS revenue,
       ROUND(SUM(o.quantity * p.price) / COUNT(*)) AS avg_order_value
FROM silver_orders o JOIN products p USING (product_id)
WHERE o.status <> 'cancelled';
SELECT * FROM gold_kpis;   -- 5379 orders, 4434909 revenue, 824 AOV
