-- Databricks notebook source
-- MAGIC %md
-- MAGIC # 12_common_errors  (Module 12: 13 errors every beginner hits)
-- MAGIC Each error has a cell that fails **on purpose**, then the fix. Run the cells one at a time, not with Run all.
-- MAGIC Run the project notebooks (10_bronze, 20_silver, 30_gold) and 05_unity_catalog first.

-- COMMAND ----------
-- MAGIC %md
-- MAGIC ## 1. TABLE_OR_VIEW_NOT_FOUND
-- MAGIC Usually a typo, a missing `USE SCHEMA`, or a table in another catalog. Run this before any USE statement: it fails.

-- COMMAND ----------
SELECT * FROM orders;

-- COMMAND ----------
-- Fix: use the full name
SELECT * FROM workspace.shoplite.silver_orders LIMIT 3;

-- COMMAND ----------
USE CATALOG workspace;
USE SCHEMA shoplite;

-- COMMAND ----------
-- MAGIC %md
-- MAGIC ## 2. UNRESOLVED_COLUMN.WITH_SUGGESTION
-- MAGIC Read the suggestion. No suggestion? Run `DESCRIBE TABLE` and check the real names.

-- COMMAND ----------
SELECT custmer_id, COUNT(*) FROM silver_orders GROUP BY custmer_id;

-- COMMAND ----------
SELECT customer_id, COUNT(*) FROM silver_orders GROUP BY customer_id;

-- COMMAND ----------
-- MAGIC %md
-- MAGIC ## 3. MISSING_AGGREGATION
-- MAGIC One city has many names. Which ONE should it show? Aggregate it, or add it to GROUP BY.

-- COMMAND ----------
SELECT city, full_name, COUNT(*)
FROM customers GROUP BY city;

-- COMMAND ----------
SELECT city, COUNT(*) AS customers, MAX(full_name) AS example_name
FROM customers GROUP BY city;

-- COMMAND ----------
-- MAGIC %md
-- MAGIC ## 4. AMBIGUOUS_REFERENCE
-- MAGIC Give every table in a join a short alias.

-- COMMAND ----------
SELECT customer_id, city
FROM silver_orders JOIN silver_customers
  ON silver_orders.customer_id = silver_customers.customer_id;

-- COMMAND ----------
SELECT o.customer_id, c.city
FROM silver_orders o
JOIN silver_customers c ON o.customer_id = c.customer_id;

-- COMMAND ----------
-- MAGIC %md
-- MAGIC ## 5. CAST_INVALID_INPUT
-- MAGIC Strict SQL is protecting you. TRY_CAST gives NULL, so you can count those rows and quarantine them.

-- COMMAND ----------
SELECT CAST('two pieces' AS INT);

-- COMMAND ----------
SELECT TRY_CAST('two pieces' AS INT) AS quantity;

-- COMMAND ----------
-- MAGIC %md
-- MAGIC ## 6. DIVIDE_BY_ZERO
-- MAGIC Growth from zero isn't infinity. It's not meaningful, so return NULL.

-- COMMAND ----------
CREATE OR REPLACE TEMP VIEW daily_counts AS
SELECT * FROM VALUES (12, 10), (5, 0) AS t(today, yesterday);

-- COMMAND ----------
SELECT (today - yesterday) / yesterday AS growth FROM daily_counts;

-- COMMAND ----------
SELECT TRY_DIVIDE(today - yesterday, yesterday) AS growth,
       (today - yesterday) / NULLIF(yesterday, 0) AS growth2
FROM daily_counts;

-- COMMAND ----------
-- MAGIC %md
-- MAGIC ## 7. DELTA_METADATA_MISMATCH
-- MAGIC The new rows have an extra column. Ask: did I mean to add it? Never switch on mergeSchema just to make an error go away.
-- MAGIC (This uses a copy of silver_orders, so the real table isn't touched.)

-- COMMAND ----------
CREATE OR REPLACE TABLE silver_orders_test SHALLOW CLONE silver_orders;

-- COMMAND ----------
-- MAGIC %python
-- MAGIC from pyspark.sql import functions as F
-- MAGIC new_rows = spark.table("silver_orders").limit(5).withColumn("discount", F.lit(10))   # has an extra column: discount
-- MAGIC new_rows.write.mode("append").saveAsTable("silver_orders_test")

-- COMMAND ----------
-- MAGIC %python
-- MAGIC # Fix if you did NOT mean to add it: write only the expected columns
-- MAGIC expected = spark.table("silver_orders_test").columns
-- MAGIC new_rows.select(*expected).write.mode("append").saveAsTable("silver_orders_test")

-- COMMAND ----------
-- Fix if you DID mean to add it: add the column on purpose first
ALTER TABLE silver_orders_test ADD COLUMNS (discount INT);

-- COMMAND ----------
-- MAGIC %md
-- MAGIC ## 8. DELTA_MULTIPLE_SOURCE_ROW_MATCHING_TARGET_ROW_IN_MERGE
-- MAGIC The updates have the same customer twice. Remove duplicates from the source first, keeping the latest row per key.
-- MAGIC (This uses a copy of customers.)

-- COMMAND ----------
CREATE OR REPLACE TABLE customers_test DEEP CLONE customers;

CREATE OR REPLACE TABLE customers_updates_v2 AS
SELECT *, TIMESTAMP'2026-12-15 09:00:00' AS updated_at FROM customers_updates
UNION ALL
SELECT 'C0002', 'Siddharth Gupta', 'Mumbai', DATE'2026-10-02', TIMESTAMP'2026-12-15 10:00:00';

SELECT * FROM customers_updates_v2 ORDER BY customer_id;

-- COMMAND ----------
MERGE INTO customers_test t
USING (SELECT customer_id, full_name, city, signup_date FROM customers_updates_v2) s
ON t.customer_id = s.customer_id
WHEN MATCHED THEN UPDATE SET * WHEN NOT MATCHED THEN INSERT *;

-- COMMAND ----------
MERGE INTO customers_test t USING (
  SELECT customer_id, full_name, city, signup_date FROM customers_updates_v2
  QUALIFY ROW_NUMBER() OVER (PARTITION BY customer_id ORDER BY updated_at DESC) = 1
) s ON t.customer_id = s.customer_id
WHEN MATCHED THEN UPDATE SET * WHEN NOT MATCHED THEN INSERT *;

-- COMMAND ----------
-- MAGIC %md
-- MAGIC ## 9. PATH_NOT_FOUND
-- MAGIC Missing `/` at the start, and a capital S. Catalog Explorer → the file → Copy path, then paste it.

-- COMMAND ----------
SELECT * FROM read_files('Volumes/workspace/Shoplite/raw/orders/', format => 'json');

-- COMMAND ----------
SELECT * FROM read_files('/Volumes/workspace/shoplite/raw/orders/', format => 'json') LIMIT 5;

-- COMMAND ----------
-- MAGIC %md
-- MAGIC ## 10. NameError: name 'df' is not defined
-- MAGIC Python variables are gone after a restart. Saved tables are still there. A notebook must work top to bottom.

-- COMMAND ----------
-- MAGIC %python
-- MAGIC df.count()   # fails in a fresh session

-- COMMAND ----------
-- MAGIC %python
-- MAGIC df = spark.table("silver_orders")
-- MAGIC df.count()

-- COMMAND ----------
-- MAGIC %md
-- MAGIC ## 11. INSUFFICIENT_PERMISSIONS
-- MAGIC A teammate needs USE CATALOG, USE SCHEMA and SELECT. Grant to their group, not to them personally.
-- MAGIC Change `analysts` to a group that exists in your workspace.

-- COMMAND ----------
SHOW GRANTS ON VIEW customers_public;

-- COMMAND ----------
GRANT SELECT ON VIEW customers_public TO `analysts`;

-- COMMAND ----------
-- MAGIC %md
-- MAGIC ## 12. [NOT_IMPLEMENTED] rdd is not implemented
-- MAGIC Serverless uses Spark Connect: DataFrames yes, the old RDD style no.

-- COMMAND ----------
-- MAGIC %python
-- MAGIC df = spark.table("silver_orders")
-- MAGIC df.rdd.map(lambda r: r.quantity * 2).take(5)

-- COMMAND ----------
-- MAGIC %python
-- MAGIC from pyspark.sql import functions as F
-- MAGIC display(df.select((F.col("quantity") * 2).alias("q2")).limit(5))

-- COMMAND ----------
-- MAGIC %md
-- MAGIC ## 13. Free Edition daily usage limit
-- MAGIC Not really an error. One day your compute stops with a message that you've reached your usage limit for the day.
-- MAGIC Don't panic: your data is safe, and compute just pauses until the limit resets.
-- MAGIC To use less, query small samples with LIMIT while you explore, and don't rerun the whole pipeline every time you change one line.
-- MAGIC
-- MAGIC **Write down every fix you meet. Your own error list is the best study notes.**

-- COMMAND ----------
-- Clean up the test tables
DROP TABLE IF EXISTS silver_orders_test;
DROP TABLE IF EXISTS customers_test;
DROP TABLE IF EXISTS customers_updates_v2;
