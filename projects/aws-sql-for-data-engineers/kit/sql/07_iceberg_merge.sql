-- =====================================================================
-- 07  Apache Iceberg: INSERT, MERGE, time travel, DELETE (Part 6)
-- Iceberg adds updates, deletes, merges and time travel on top of S3.
-- =====================================================================

-- 1) Create an Iceberg table (empty folder, its own location).
CREATE TABLE customers_iceberg (
  customer_id string,
  full_name   string,
  city        string,
  signup_date date
)
LOCATION 's3://YOUR-BUCKET-NAME/iceberg/customers/'
TBLPROPERTIES ('table_type' = 'ICEBERG');

-- 2) Load the 800 current customers. Expected: 800
INSERT INTO customers_iceberg
SELECT customer_id, full_name, city, CAST(signup_date AS date)
FROM customers;

SELECT COUNT(*) AS customers FROM customers_iceberg;           -- 800
SELECT * FROM customers_iceberg WHERE customer_id = 'C0002';   -- Delhi

-- Wait a minute or two here, so time travel has a clear "before" point.

-- 3) MERGE the 5 updates: 3 customers moved city, 2 are new.
-- MERGE fails if one target row matches more than one source row,
-- so dedupe the source first (ROW_NUMBER) in real pipelines.
MERGE INTO customers_iceberg t
USING customers_updates s
  ON t.customer_id = s.customer_id
WHEN MATCHED THEN
  UPDATE SET full_name   = s.full_name,
             city        = s.city,
             signup_date = CAST(s.signup_date AS date)
WHEN NOT MATCHED THEN
  INSERT (customer_id, full_name, city, signup_date)
  VALUES (s.customer_id, s.full_name, s.city, CAST(s.signup_date AS date));

-- Expected: 802 customers, and C0002 moved from Delhi to Pune
SELECT COUNT(*) AS customers FROM customers_iceberg;
SELECT * FROM customers_iceberg
WHERE customer_id IN ('C0002', 'C0010', 'C0025', 'C0801', 'C0802')
ORDER BY customer_id;

-- 4) Time travel. Pick a time AFTER the INSERT and BEFORE the MERGE.
-- Change '5' to however many minutes ago that was. Expected: Delhi again.
SELECT customer_id, full_name, city
FROM customers_iceberg FOR TIMESTAMP AS OF (current_timestamp - interval '5' minute)
WHERE customer_id = 'C0002';

-- Or list the snapshots and travel to an exact version:
SELECT * FROM "customers_iceberg$history";
-- SELECT * FROM customers_iceberg FOR VERSION AS OF <snapshot_id> WHERE customer_id = 'C0002';

-- 5) DELETE one customer (for example a "delete my data" request). Expected: 801
DELETE FROM customers_iceberg WHERE customer_id = 'C0802';
SELECT COUNT(*) AS customers FROM customers_iceberg;
