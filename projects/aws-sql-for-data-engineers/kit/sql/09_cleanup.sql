-- =====================================================================
-- 09  Clean up (Part 9). Dropping tables is free.
-- Run one statement at a time.
-- =====================================================================

DROP TABLE IF EXISTS customers_iceberg;
DROP TABLE IF EXISTS daily_revenue;
DROP TABLE IF EXISTS orders_silver;
DROP VIEW  IF EXISTS orders_clean;
DROP TABLE IF EXISTS customers_updates;
DROP TABLE IF EXISTS products;
DROP TABLE IF EXISTS customers;
DROP TABLE IF EXISTS orders_raw;
DROP DATABASE IF EXISTS shoplite;

-- Dropping a table does NOT delete its files in S3.
-- Last step, in the S3 console: open your bucket -> Empty -> then Delete.
-- Then open Billing and Cost Management and check your credits.
