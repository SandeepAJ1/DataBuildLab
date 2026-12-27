-- Databricks notebook source
-- MAGIC %md
-- MAGIC # 08_job_ready  (Module 8: Job-ready notebooks)
-- MAGIC Parameters, safe reruns, and a tested function.
-- MAGIC Run 10_bronze, 20_silver and 30_gold first. Keep `utils.py` in the same folder as this notebook.

-- COMMAND ----------
USE CATALOG workspace;
USE SCHEMA shoplite;

-- COMMAND ----------
-- MAGIC %md
-- MAGIC ## 1. A parameter in Python: a widget
-- MAGIC A job can pass a different `run_date` each day.

-- COMMAND ----------
-- MAGIC %python
-- MAGIC dbutils.widgets.text("run_date", "2026-12-14", "Run date")
-- MAGIC run_date = dbutils.widgets.get("run_date")
-- MAGIC print(run_date)

-- COMMAND ----------
-- MAGIC %md
-- MAGIC ## 2. A parameter in SQL: a colon and the name
-- MAGIC Set `run_date` to 2026-12-09 in the box at the top: you should get 419 rows, from one file.

-- COMMAND ----------
SELECT COUNT(*) AS rows FROM bronze_orders
WHERE contains(source_file, :run_date);

-- COMMAND ----------
-- MAGIC %md
-- MAGIC ## 3. A safe rerun: replace just one day
-- MAGIC Delta deletes that day's old rows and inserts the new ones in one transaction. Run it once or ten times: same table.

-- COMMAND ----------
INSERT INTO gold_daily_revenue
REPLACE WHERE order_date = :run_date
SELECT DATE(o.order_ts) AS order_date, COUNT(*) AS orders,
       SUM(o.quantity * p.price) AS revenue
FROM silver_orders o JOIN products p USING (product_id)
WHERE o.status <> 'cancelled' AND DATE(o.order_ts) = :run_date
GROUP BY 1;

-- COMMAND ----------
SELECT * FROM gold_daily_revenue ORDER BY order_date;

-- COMMAND ----------
-- MAGIC %md
-- MAGIC ## 4. Logic in one place: clean_city from utils.py

-- COMMAND ----------
-- MAGIC %python
-- MAGIC from utils import clean_city
-- MAGIC silver_customers = spark.table("customers").withColumn("city", clean_city("city"))
-- MAGIC display(silver_customers.groupBy("city").count().orderBy("count", ascending=False))

-- COMMAND ----------
-- MAGIC %md
-- MAGIC ## 5. A unit test
-- MAGIC If someone breaks clean_city later, this cell fails, and so does the job.

-- COMMAND ----------
-- MAGIC %python
-- MAGIC test = spark.createDataFrame([(" bangalore",), ("MUMBAI",), ("delhi",)], ["city"])
-- MAGIC got = [r.city for r in test.select(clean_city("city").alias("city")).collect()]
-- MAGIC assert got == ["Bengaluru", "Mumbai", "Delhi"], got
-- MAGIC print("clean_city OK")
