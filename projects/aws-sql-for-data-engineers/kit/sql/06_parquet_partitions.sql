-- =====================================================================
-- 06  Fast and cheap: Parquet + partitions + incremental load (Part 6)
-- ---------------------------------------------------------------------
-- CTAS rules:
--   * the partition column must be the LAST column in the SELECT
--   * external_location must be an EMPTY folder
--   * one CTAS or INSERT can write at most 100 partitions
-- =====================================================================

-- 1) Silver table, Parquet + Snappy, one folder per day. Up to Dec 13 only.
-- Expected: 5419 rows, 13 folders in s3://YOUR-BUCKET-NAME/silver/orders/
CREATE TABLE orders_silver
WITH (
  format             = 'PARQUET',
  write_compression  = 'SNAPPY',
  external_location  = 's3://YOUR-BUCKET-NAME/silver/orders/',
  partitioned_by     = ARRAY['order_date']
) AS
SELECT order_id, customer_id, product_id, quantity, status,
       payment_method, order_ts, updated_at,
       order_date                      -- partition column goes last
FROM orders_clean
WHERE order_date < DATE '2026-12-14';

SELECT COUNT(*) AS silver_rows FROM orders_silver;   -- 5419

-- 2) Next morning: Dec 14 arrives. Incremental load = add only the new day.
-- Expected: 438 new rows, 14 folders, 5857 in total
INSERT INTO orders_silver
SELECT order_id, customer_id, product_id, quantity, status,
       payment_method, order_ts, updated_at,
       order_date
FROM orders_clean
WHERE order_date = DATE '2026-12-14';

SELECT COUNT(*) AS silver_rows FROM orders_silver;   -- 5857

-- See the partitions Athena knows about
SHOW PARTITIONS orders_silver;

-- 3) The proof. Same answer, compare "Data scanned" under each result.
-- Expected answer for both: 580
-- On the view (reads every raw JSON file underneath, about 1.25 MB):
SELECT SUM(quantity) AS total_quantity
FROM orders_clean
WHERE order_date = DATE '2026-12-09';

-- On the partitioned Parquet table (reads one small file, a few KB):
SELECT SUM(quantity) AS total_quantity
FROM orders_silver
WHERE order_date = DATE '2026-12-09';
-- Note: with data this small, both are billed at the 10 MB minimum.
-- At terabyte scale, partition pruning is the difference between a big bill and a tiny one.

-- 4) Gold table for dashboards: 14 small rows instead of thousands of orders.
-- Expected: 14 rows, total revenue 4392559, 5379 orders
CREATE TABLE daily_revenue
WITH (
  format            = 'PARQUET',
  external_location = 's3://YOUR-BUCKET-NAME/gold/daily_revenue/'
) AS
SELECT
  o.order_date,
  COUNT(*)                    AS orders,
  SUM(o.quantity * p.price)   AS revenue
FROM orders_silver o
JOIN products p ON o.product_id = p.product_id
WHERE o.status <> 'cancelled'
GROUP BY o.order_date;

SELECT * FROM daily_revenue ORDER BY order_date;   -- ORDER BY inside CTAS is ignored, so sort here
SELECT SUM(orders) AS orders, SUM(revenue) AS revenue FROM daily_revenue;
