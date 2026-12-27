-- Databricks notebook source
-- MAGIC %md
-- MAGIC # 20_silver  (Module 6)

-- COMMAND ----------
USE CATALOG workspace; USE SCHEMA shoplite;
CREATE OR REPLACE TABLE quarantine_orders AS
SELECT *,
  CASE WHEN quantity <= 0 THEN 'bad quantity' ELSE 'missing customer' END AS reject_reason
FROM bronze_orders
WHERE quantity <= 0 OR customer_id IS NULL;
SELECT reject_reason, COUNT(*) AS rows FROM quarantine_orders GROUP BY 1;   -- 80, 55

-- COMMAND ----------
CREATE OR REPLACE TABLE silver_orders AS
SELECT order_id, customer_id, product_id,
       CAST(quantity AS INT) AS quantity,
       CAST(order_ts AS TIMESTAMP) AS order_ts,
       CAST(updated_at AS TIMESTAMP) AS updated_at,
       LOWER(TRIM(status)) AS status,
       payment_method
FROM bronze_orders
WHERE quantity > 0
  AND customer_id IS NOT NULL
QUALIFY ROW_NUMBER() OVER (PARTITION BY order_id ORDER BY updated_at DESC) = 1;

-- COMMAND ----------
SELECT COUNT(*) AS rows, COUNT(DISTINCT order_id) AS orders FROM silver_orders;   -- 5857, 5857
SELECT status, COUNT(*) AS orders FROM silver_orders GROUP BY status ORDER BY orders DESC;

-- COMMAND ----------
CREATE OR REPLACE TABLE silver_customers AS
SELECT customer_id, full_name,
  CASE WHEN city IS NULL THEN 'Unknown'
       WHEN LOWER(TRIM(city)) = 'bangalore' THEN 'Bengaluru'
       ELSE INITCAP(TRIM(city)) END AS city,
  signup_date
FROM customers;
SELECT city, COUNT(*) AS customers FROM silver_customers GROUP BY city ORDER BY customers DESC;

-- COMMAND ----------
-- MAGIC %python
-- MAGIC # PySpark version of silver_orders
-- MAGIC from pyspark.sql import functions as F, Window
-- MAGIC w = Window.partitionBy("order_id").orderBy(F.desc("updated_at"))
-- MAGIC silver = (spark.table("bronze_orders")
-- MAGIC   .withColumn("quantity", F.col("quantity").cast("int"))
-- MAGIC   .withColumn("order_ts", F.col("order_ts").cast("timestamp"))
-- MAGIC   .withColumn("updated_at", F.col("updated_at").cast("timestamp"))
-- MAGIC   .withColumn("status", F.lower(F.trim("status")))
-- MAGIC   .filter((F.col("quantity") > 0) & F.col("customer_id").isNotNull())
-- MAGIC   .withColumn("rn", F.row_number().over(w))
-- MAGIC   .filter("rn = 1").drop("rn", "source_file", "ingested_at"))
-- MAGIC print(silver.count())   # 5857
