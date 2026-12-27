-- =====================================================================
-- 01  Create the database and the raw tables (Part 4 of the video)
-- ---------------------------------------------------------------------
-- Before you run this:
--   1. Upload the files from data/ to your bucket like this:
--        raw/orders/             <- all 14 orders_2026-12-XX.json files
--        raw/customers/          <- customers.csv
--        raw/products/           <- products.csv
--        raw/customers_updates/  <- customers_updates.csv
--   2. Replace YOUR-BUCKET-NAME everywhere with your real bucket name.
--   3. Athena runs one statement at a time: select a statement, then Run.
-- Creating and dropping tables is free in Athena (DDL is not billed).
-- =====================================================================

CREATE DATABASE IF NOT EXISTS shoplite;

-- Now choose "shoplite" in the Database list on the left.

-- Orders: one JSON object per line. Raw is loose: times stay as strings.
CREATE EXTERNAL TABLE IF NOT EXISTS orders_raw (
  order_id       string,
  customer_id    string,
  product_id     string,
  quantity       int,
  order_ts       string,
  status         string,
  payment_method string,
  updated_at     string
)
ROW FORMAT SERDE 'org.openx.data.jsonserde.JsonSerDe'
LOCATION 's3://YOUR-BUCKET-NAME/raw/orders/';

-- Customers: CSV with a header row.
CREATE EXTERNAL TABLE IF NOT EXISTS customers (
  customer_id string,
  full_name   string,
  city        string,
  signup_date string
)
ROW FORMAT DELIMITED FIELDS TERMINATED BY ','
LOCATION 's3://YOUR-BUCKET-NAME/raw/customers/'
TBLPROPERTIES ('skip.header.line.count' = '1');

CREATE EXTERNAL TABLE IF NOT EXISTS products (
  product_id   string,
  product_name string,
  category     string,
  price        int
)
ROW FORMAT DELIMITED FIELDS TERMINATED BY ','
LOCATION 's3://YOUR-BUCKET-NAME/raw/products/'
TBLPROPERTIES ('skip.header.line.count' = '1');

-- 5 rows used later for MERGE (Part 6).
CREATE EXTERNAL TABLE IF NOT EXISTS customers_updates (
  customer_id string,
  full_name   string,
  city        string,
  signup_date string
)
ROW FORMAT DELIMITED FIELDS TERMINATED BY ','
LOCATION 's3://YOUR-BUCKET-NAME/raw/customers_updates/'
TBLPROPERTIES ('skip.header.line.count' = '1');

-- First query. Look at "Data scanned" under the results: that is your bill.
SELECT * FROM orders_raw LIMIT 10;

-- Quick row counts. Expected: orders_raw 6368, customers 800, products 20, customers_updates 5
SELECT 'orders_raw' AS table_name, COUNT(*) AS row_count FROM orders_raw
UNION ALL SELECT 'customers', COUNT(*) FROM customers
UNION ALL SELECT 'products', COUNT(*) FROM products
UNION ALL SELECT 'customers_updates', COUNT(*) FROM customers_updates;
