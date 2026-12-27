# Databricks notebook source
# MAGIC %md
# MAGIC # 02_pyspark_basics  (Module 3: Spark and PySpark)

# COMMAND ----------
from pyspark.sql import functions as F
df = spark.read.format("json").load("/Volumes/workspace/shoplite/raw/orders/")
display(df)

# COMMAND ----------
df.printSchema()
print(df.count())   # 6368

# COMMAND ----------
print(df.filter(F.col("quantity") > 0).count())   # 6288
df = df.withColumn("status", F.lower("status"))
display(df.groupBy("status").count().orderBy(F.desc("count")))

# COMMAND ----------
df2 = df.withColumn("order_size",
    F.when(F.col("quantity") >= 3, "large")
     .when(F.col("quantity") >= 1, "normal")
     .otherwise("bad"))
display(df2.groupBy("order_size").count())

# COMMAND ----------
df.filter(F.col("quantity") > 0).groupBy().count().explain()

# COMMAND ----------
products = spark.table("workspace.shoplite.products")
rev = (df.join(products, "product_id")
         .withColumn("revenue", F.col("quantity") * F.col("price"))
         .groupBy("category").agg(F.sum("revenue").alias("revenue"))
         .orderBy(F.desc("revenue")))
display(rev)

# COMMAND ----------
df.createOrReplaceTempView("orders_view")
display(spark.sql("SELECT status, COUNT(*) AS n FROM orders_view GROUP BY status"))

# COMMAND ----------
rev.write.mode("overwrite").saveAsTable("workspace.shoplite.revenue_by_category")
