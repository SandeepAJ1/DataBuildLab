-- Databricks notebook source
-- MAGIC %md
-- MAGIC # 40_advanced_sql  (Module 10: window functions)

-- COMMAND ----------
USE CATALOG workspace; USE SCHEMA shoplite;
WITH customer_spend AS (
  SELECT o.customer_id, SUM(o.quantity * p.price) AS spend, COUNT(*) AS orders
  FROM silver_orders o JOIN products p USING (product_id)
  WHERE o.status <> 'cancelled'
  GROUP BY o.customer_id
)
SELECT c.full_name, c.city, s.spend, s.orders
FROM customer_spend s JOIN silver_customers c USING (customer_id)
ORDER BY s.spend DESC LIMIT 3;

-- COMMAND ----------
SELECT category, revenue, ROUND(100 * revenue / SUM(revenue) OVER (), 1) AS pct
FROM gold_category_revenue ORDER BY revenue DESC;

-- COMMAND ----------
WITH pr AS (
  SELECT p.category, p.product_name, SUM(o.quantity * p.price) AS revenue
  FROM silver_orders o JOIN products p USING (product_id)
  WHERE o.status <> 'cancelled' GROUP BY ALL
)
SELECT *, RANK() OVER (PARTITION BY category ORDER BY revenue DESC) AS rnk
FROM pr QUALIFY rnk = 1;

-- COMMAND ----------
SELECT product_name, price,
  ROW_NUMBER() OVER (ORDER BY price DESC, product_id) AS row_num,
  RANK()       OVER (ORDER BY price DESC) AS rnk,
  DENSE_RANK() OVER (ORDER BY price DESC) AS dense_rnk
FROM products;

-- COMMAND ----------
SELECT order_date, revenue,
  revenue - LAG(revenue) OVER (ORDER BY order_date) AS change,
  SUM(revenue) OVER (ORDER BY order_date) AS running_total,
  AVG(revenue) OVER (ORDER BY order_date ROWS BETWEEN 6 PRECEDING AND CURRENT ROW) AS avg_7d
FROM gold_daily_revenue ORDER BY order_date;

-- COMMAND ----------
SELECT payment_method, COUNT(*) AS orders,
  SUM(CASE WHEN status = 'cancelled' THEN 1 ELSE 0 END) AS cancelled,
  ROUND(100 * SUM(CASE WHEN status = 'cancelled' THEN 1 ELSE 0 END) / COUNT(*), 1) AS cancel_pct
FROM silver_orders GROUP BY payment_method;

-- COMMAND ----------
SELECT * FROM (
  SELECT p.category, o.payment_method, o.quantity * p.price AS revenue
  FROM silver_orders o JOIN products p USING (product_id) WHERE o.status <> 'cancelled'
) PIVOT (SUM(revenue) FOR payment_method IN ('card', 'cod', 'upi'));
