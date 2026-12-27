-- =====================================================================
-- 08  Five Athena errors you will hit, and the fix (Part 7)
-- Run the BROKEN one to see the error, then the FIXED one.
-- Failed queries are not billed.
-- =====================================================================

-- ---------------------------------------------------------------------
-- Error 1: COLUMN_NOT_FOUND: Column 'cancelled' cannot be resolved
-- Double quotes = a column name. Single quotes = text.
-- ---------------------------------------------------------------------
-- BROKEN
SELECT COUNT(*) FROM orders_clean WHERE status = "cancelled";
-- FIXED  (expected: 478)
SELECT COUNT(*) FROM orders_clean WHERE status = 'cancelled';

-- ---------------------------------------------------------------------
-- Error 2: no error, but ZERO rows. The LOCATION is wrong.
-- It must be the FOLDER (prefix), end with '/', and have no typo.
-- ---------------------------------------------------------------------
-- BROKEN (typo: order/ instead of orders/)
CREATE EXTERNAL TABLE orders_raw_typo (
  order_id string, customer_id string, product_id string, quantity int,
  order_ts string, status string, payment_method string, updated_at string
)
ROW FORMAT SERDE 'org.openx.data.jsonserde.JsonSerDe'
LOCATION 's3://YOUR-BUCKET-NAME/raw/order/';

SELECT COUNT(*) FROM orders_raw_typo;   -- 0
-- FIXED: drop it and copy the folder path from the S3 console (Copy S3 URI)
DROP TABLE orders_raw_typo;

-- ---------------------------------------------------------------------
-- Error 3: HIVE_PATH_ALREADY_EXISTS: Target directory for table ... already exists
-- CTAS never overwrites. Dropping a table does NOT delete its files.
-- ---------------------------------------------------------------------
-- BROKEN (runs into the folder that orders_silver already wrote)
CREATE TABLE orders_silver_again
WITH (format = 'PARQUET',
      external_location = 's3://YOUR-BUCKET-NAME/silver/orders/',
      partitioned_by = ARRAY['order_date']) AS
SELECT order_id, quantity, status, order_date FROM orders_clean;
-- FIXED: use a new empty folder (or drop the table AND empty the folder in S3 first)
CREATE TABLE orders_silver_again
WITH (format = 'PARQUET',
      external_location = 's3://YOUR-BUCKET-NAME/silver/orders_again/',
      partitioned_by = ARRAY['order_date']) AS
SELECT order_id, quantity, status, order_date FROM orders_clean;

-- ---------------------------------------------------------------------
-- Error 4: HIVE_COLUMN_ORDER_MISMATCH: Partition keys must be the last columns ...
-- ---------------------------------------------------------------------
-- BROKEN (order_date is first)
CREATE TABLE orders_by_day
WITH (format = 'PARQUET',
      external_location = 's3://YOUR-BUCKET-NAME/silver/orders_by_day/',
      partitioned_by = ARRAY['order_date']) AS
SELECT order_date, order_id, quantity FROM orders_clean;
-- FIXED (order_date moved to the end)
CREATE TABLE orders_by_day
WITH (format = 'PARQUET',
      external_location = 's3://YOUR-BUCKET-NAME/silver/orders_by_day/',
      partitioned_by = ARRAY['order_date']) AS
SELECT order_id, quantity, order_date FROM orders_clean;

-- ---------------------------------------------------------------------
-- Error 5: HIVE_TOO_MANY_OPEN_PARTITIONS
-- One CTAS/INSERT can write at most 100 partitions. 800 customers = too many.
-- ---------------------------------------------------------------------
-- BROKEN
CREATE TABLE orders_by_customer
WITH (format = 'PARQUET',
      external_location = 's3://YOUR-BUCKET-NAME/silver/orders_by_customer/',
      partitioned_by = ARRAY['customer_id']) AS
SELECT order_id, quantity, customer_id FROM orders_clean;
-- FIXED: partition by something you filter on with few values, like a date.
-- (orders_silver from file 06 already does this.)

-- Clean up the practice tables from this file
DROP TABLE IF EXISTS orders_silver_again;
DROP TABLE IF EXISTS orders_by_day;
DROP TABLE IF EXISTS orders_by_customer;
-- Then delete these folders in S3: silver/orders_again/, silver/orders_by_day/, silver/orders_by_customer/
