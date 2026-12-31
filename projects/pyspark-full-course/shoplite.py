"""ShopLite: messy order files -> clean sales -> revenue by city.
The same file runs on your laptop and on Databricks. Only BASE changes.

Laptop:      spark-submit shoplite.py data      (or: python shoplite.py data)
Databricks:  set BASE = "/Volumes/workspace/shoplite/raw" and run it in a notebook,
             or as a job with the volume path as the first parameter
"""
from pyspark.sql import SparkSession, Window, functions as F

BASE = "data"   # on Databricks: "/Volumes/workspace/shoplite/raw"

ORDER_SCHEMA = """order_id STRING, customer_id STRING, product_id STRING,
                  quantity INT, order_ts TIMESTAMP, status STRING,
                  payment_method STRING, updated_at TIMESTAMP"""


def read_inputs(spark, base=BASE):
    orders = spark.read.schema(ORDER_SCHEMA).json(f"{base}/orders/")
    customers = spark.read.csv(f"{base}/customers.csv", header=True, inferSchema=True)
    products = spark.read.csv(f"{base}/products.csv", header=True, inferSchema=True)
    return orders, customers, products


def clean_orders(orders):
    """Fix status case, drop exact duplicates, keep the latest version of each order."""
    orders = orders.withColumn("status", F.lower(F.trim("status"))).dropDuplicates()
    w = Window.partitionBy("order_id").orderBy(F.col("updated_at").desc())
    latest = orders.withColumn("rn", F.row_number().over(w)).filter(F.col("rn") == 1).drop("rn")
    good = (F.col("quantity") > 0) & F.col("customer_id").isNotNull()
    return latest.filter(good), latest.filter(~good)   # clean, quarantine


def clean_customers(customers):
    return (customers
            .withColumn("city", F.initcap(F.trim("city")))
            .withColumn("city", F.when(F.col("city") == "Bangalore", "Bengaluru").otherwise(F.col("city")))
            .fillna({"city": "Unknown"}))


def build_sales(spark, base=BASE):
    orders, customers, products = read_inputs(spark, base)
    clean, _ = clean_orders(orders)
    return (clean
            .filter(F.col("status") != "cancelled")
            .join(F.broadcast(products), "product_id")
            .join(clean_customers(customers), "customer_id", "left")
            .withColumn("revenue", F.col("quantity") * F.col("price")))


def city_revenue(sales):
    return (sales.groupBy("city")
            .agg(F.countDistinct("order_id").alias("orders"),
                 F.sum("revenue").alias("revenue"),
                 F.round(F.avg("revenue"), 0).alias("avg_order"))
            .orderBy(F.desc("revenue")))


def main(spark, base=BASE):
    schema = "workspace.shoplite" if base.startswith("/Volumes/") else "default"
    orders, customers, products = read_inputs(spark, base)
    clean, quarantine = clean_orders(orders)
    n_ids = orders.select("order_id").distinct().count()
    n_clean, n_bad = clean.count(), quarantine.count()
    print(f"rows read: {orders.count():,}   distinct orders: {n_ids:,}")
    print(f"clean: {n_clean:,}   quarantine: {n_bad:,}")
    assert n_clean + n_bad == n_ids, "some orders went missing"

    sales = build_sales(spark, base)
    assert sales.count() == clean.filter(F.col("status") != "cancelled").count(), "a join changed the row count"
    city = city_revenue(sales)
    city.show()
    print(f"total revenue: {sales.agg(F.sum('revenue')).first()[0]:,}")

    city.write.mode("overwrite").saveAsTable(f"{schema}.city_revenue")
    quarantine.write.mode("overwrite").saveAsTable(f"{schema}.quarantine_orders")
    print("all checks passed")


if __name__ == "__main__":
    import sys
    base = sys.argv[1] if len(sys.argv) > 1 and not sys.argv[1].startswith("-") else BASE
    main(SparkSession.builder.appName("shoplite").getOrCreate(), base)
