# Databricks notebook source
# MAGIC %md
# MAGIC # 04_streaming  (Module 9)
# MAGIC Create /Volumes/workspace/shoplite/raw/landing/ and copy the first 7 order files into it. Run the stream. Run it again (0 new rows). Copy the next 7 files and run again.

# COMMAND ----------
VOL = "/Volumes/workspace/shoplite/raw"
df = (spark.readStream
      .format("cloudFiles")
      .option("cloudFiles.format", "json")
      .option("cloudFiles.schemaLocation", f"{VOL}/_schemas/orders")
      .load(f"{VOL}/landing/"))

# COMMAND ----------
(df.writeStream
   .option("checkpointLocation", f"{VOL}/_checkpoints/orders")
   .trigger(availableNow=True)
   .toTable("workspace.shoplite.bronze_orders_stream")
   .awaitTermination())

# COMMAND ----------
spark.table("workspace.shoplite.bronze_orders_stream").count()   # 3147 after 7 files, 6368 after 14
