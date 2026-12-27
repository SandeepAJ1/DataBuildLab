-- Databricks notebook source
-- MAGIC %md
-- MAGIC # Episode 1: The AI answer is wrong
-- MAGIC DataBuildLab. Find and fix duplicate rows before an AI assistant reads them.
-- MAGIC
-- MAGIC Run each cell from top to bottom. Works in Databricks Free Edition.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 1. Make the sample bakery table
-- MAGIC One row is one sale. 2,400 sales, 8 products.

-- COMMAND ----------

CREATE OR REPLACE TABLE bakery_sales AS
SELECT
  1001 + id AS transaction_id,
  CASE
         WHEN id < 400 THEN 'Chocolate cake'
         WHEN id < 730 THEN 'Red velvet'
         WHEN id < 1050 THEN 'Black forest'
         WHEN id < 1350 THEN 'Butterscotch'
         WHEN id < 1620 THEN 'Pineapple cake'
         WHEN id < 1850 THEN 'Blueberry cheesecake'
         WHEN id < 2100 THEN 'Vanilla cake'
         WHEN id < 2400 THEN 'Lemon cake'
  END AS product,
  CAST(1 + id % 3 AS INT) AS quantity,
  CAST((1 + id % 3) * CASE
         WHEN id < 400 THEN 650
         WHEN id < 730 THEN 600
         WHEN id < 1050 THEN 550
         WHEN id < 1350 THEN 500
         WHEN id < 1620 THEN 480
         WHEN id < 1850 THEN 560
         WHEN id < 2100 THEN 450
         WHEN id < 2400 THEN 350
  END AS INT) AS total_price,
  TIMESTAMP'2026-12-01 06:00:00' AS loaded_at
FROM range(2400);

-- COMMAND ----------

SELECT * FROM bakery_sales LIMIT 5;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 2. Ask Genie
-- MAGIC Create a Genie on the `bakery_sales` table and ask: **What are the total sales by product, highest first?**
-- MAGIC
-- MAGIC The SQL it writes looks like this:

-- COMMAND ----------

SELECT product, SUM(total_price) AS total_sales
FROM bakery_sales
GROUP BY product
ORDER BY total_sales DESC;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 3. Break it: a load runs twice
-- MAGIC Lemon cake rows are loaded 3 more times (exact copies).

-- COMMAND ----------

INSERT INTO bakery_sales
SELECT s.*
FROM bakery_sales s CROSS JOIN range(3)
WHERE s.product = 'Lemon cake';

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 4. Two numbers that should be equal

-- COMMAND ----------

SELECT COUNT(*) AS total_rows,
       COUNT(DISTINCT transaction_id) AS unique_sales
FROM bakery_sales;

-- COMMAND ----------

SELECT product,
       COUNT(*) AS total_rows,
       COUNT(DISTINCT transaction_id) AS unique_sales
FROM bakery_sales
GROUP BY product
ORDER BY total_rows DESC;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 5. Fix 1: SELECT DISTINCT (removes exact copies only)

-- COMMAND ----------

INSERT OVERWRITE bakery_sales
SELECT DISTINCT * FROM bakery_sales;

-- COMMAND ----------

SELECT COUNT(*) AS total_rows, COUNT(DISTINCT transaction_id) AS unique_sales FROM bakery_sales;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 6. Break it again: every copy gets its own load time

-- COMMAND ----------

INSERT INTO bakery_sales
SELECT s.transaction_id, s.product, s.quantity, s.total_price,
       timestampadd(HOUR, r.id + 1, s.loaded_at) AS loaded_at
FROM bakery_sales s CROSS JOIN range(3) AS r
WHERE s.product = 'Lemon cake';

-- COMMAND ----------

SELECT * FROM bakery_sales WHERE transaction_id = 3201 ORDER BY loaded_at;

-- COMMAND ----------

-- DISTINCT does not help now: loaded_at is different on every copy
INSERT OVERWRITE bakery_sales
SELECT DISTINCT * FROM bakery_sales;

-- COMMAND ----------

SELECT COUNT(*) AS total_rows, COUNT(DISTINCT transaction_id) AS unique_sales FROM bakery_sales;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 7. Fix 2: one row per sale, keep the latest version

-- COMMAND ----------

INSERT OVERWRITE bakery_sales
SELECT *
FROM bakery_sales
QUALIFY ROW_NUMBER() OVER (
  PARTITION BY transaction_id
  ORDER BY loaded_at DESC
) = 1;

-- COMMAND ----------

SELECT COUNT(*) AS total_rows, COUNT(DISTINCT transaction_id) AS unique_sales FROM bakery_sales;

-- COMMAND ----------

SELECT * FROM bakery_sales WHERE transaction_id = 3201;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 8. The same total in PySpark

-- COMMAND ----------

-- MAGIC %python
-- MAGIC from pyspark.sql import functions as F
-- MAGIC
-- MAGIC (spark.table("bakery_sales")
-- MAGIC   .groupBy("product")
-- MAGIC   .agg(F.sum("total_price").alias("total_sales"))
-- MAGIC   .orderBy(F.desc("total_sales"))
-- MAGIC   .display())

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 9. The guard: stop if duplicates come back

-- COMMAND ----------

SELECT assert_true(
  COUNT(*) = COUNT(DISTINCT transaction_id),
  'Duplicate sales found in bakery_sales'
) AS guard
FROM bakery_sales;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ### Homework
-- MAGIC Break the table in your own way, ask Genie, and tell me in the comments what it said.
-- MAGIC
-- MAGIC Episode 2: we build the pipeline, so nobody has to press run.
