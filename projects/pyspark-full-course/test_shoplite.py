"""Tests for shoplite.py on tiny data.  Run:  pytest -q"""
import pytest
from pyspark.sql import SparkSession, functions as F
from pyspark.testing import assertDataFrameEqual
import shoplite

COLS = ["order_id", "customer_id", "product_id", "quantity", "order_ts", "status", "payment_method", "updated_at"]

@pytest.fixture(scope="session")
def spark():
    s = SparkSession.builder.master("local[2]").appName("shoplite-tests").getOrCreate()
    yield s
    s.stop()

def orders(spark, rows):
    return (spark.createDataFrame(rows, COLS)
            .withColumn("order_ts", F.to_timestamp("order_ts"))
            .withColumn("updated_at", F.to_timestamp("updated_at")))

def test_keeps_the_latest_version_and_quarantines_bad_rows(spark):
    rows = [("ORD-1", "C1", "P01", 1, "2026-12-01 10:00:00", "Shipped",   "upi",  "2026-12-01 10:05:00"),
            ("ORD-1", "C1", "P01", 1, "2026-12-01 10:00:00", "delivered", "upi",  "2026-12-02 09:00:00"),
            ("ORD-2", None, "P02", 2, "2026-12-01 11:00:00", "placed",    "card", "2026-12-01 11:01:00")]
    clean, bad = shoplite.clean_orders(orders(spark, rows))
    expected = spark.createDataFrame([("ORD-1", "delivered")], ["order_id", "status"])
    assertDataFrameEqual(clean.select("order_id", "status"), expected)
    assert bad.count() == 1

def test_exact_copies_are_removed(spark):
    row = ("ORD-3", "C2", "P03", 1, "2026-12-01 12:00:00", "placed", "cod", "2026-12-01 12:01:00")
    clean, _ = shoplite.clean_orders(orders(spark, [row, row]))
    assert clean.count() == 1

def test_city_cleaning(spark):
    c = spark.createDataFrame([("C1", "A", "MUMBAI", "2026-01-01"), ("C2", "B", "Bangalore", "2026-01-01"), ("C3", "C", None, "2026-01-01")],
                              "customer_id STRING, full_name STRING, city STRING, signup_date STRING")
    out = shoplite.clean_customers(c).orderBy("customer_id")
    assert [r.city for r in out.collect()] == ["Mumbai", "Bengaluru", "Unknown"]
