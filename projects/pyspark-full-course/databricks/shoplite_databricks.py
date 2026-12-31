# Databricks notebook source
# MAGIC %md
# MAGIC # ShopLite on Databricks (Free Edition, serverless)
# MAGIC 1. **Catalog** → `workspace` → create schema `shoplite` → inside it create volume `raw`.
# MAGIC 2. Upload everything from the kit's `data/` folder into the volume (keep the `orders/` folder).
# MAGIC 3. Import `shoplite.py` into the same workspace folder as this notebook (Workspace → Import), or paste its functions into a cell.
# MAGIC
# MAGIC Same code as the laptop. Only the base path changes, and the tables become Delta tables in Unity Catalog.

# COMMAND ----------

dbutils.widgets.text("base", "/Volumes/workspace/shoplite/raw")
base = dbutils.widgets.get("base")

# COMMAND ----------

import shoplite          # shoplite.py, imported as a workspace file
shoplite.main(spark, base)   # prints the checks + city table, saves workspace.shoplite.city_revenue and quarantine_orders

# COMMAND ----------

display(spark.table("workspace.shoplite.city_revenue").orderBy("revenue", ascending=False))

# COMMAND ----------

# MAGIC %sql
# MAGIC SELECT * FROM workspace.shoplite.city_revenue ORDER BY revenue DESC

# COMMAND ----------

# These two fail on serverless (Spark Connect), on purpose: see chapter 20.
# spark.sparkContext
# spark.read.json(f"{base}/orders/").rdd.getNumPartitions()
from pyspark.sql import functions as F
print(spark.read.json(f"{base}/orders/").select(F.spark_partition_id()).distinct().count())
