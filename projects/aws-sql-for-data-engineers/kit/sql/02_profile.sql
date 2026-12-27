-- =====================================================================
-- 02  Profile the raw data first (Part 5). Never trust new data.
-- =====================================================================

-- Rows vs real orders. Expected: 6368 rows, 5983 orders
SELECT COUNT(*)                 AS total_rows,
       COUNT(DISTINCT order_id) AS orders
FROM orders_raw;

-- Which order IDs appear more than once? Expected: 379 order IDs
SELECT order_id, COUNT(*) AS copies
FROM orders_raw
GROUP BY order_id
HAVING COUNT(*) > 1
ORDER BY copies DESC, order_id;

-- Look at one: the same order sent again the next day with a newer status.
-- Expected: shipped (Dec 1 file), then delivered (Dec 2 file)
SELECT order_id, order_ts, status, updated_at, "$path" AS source_file
FROM orders_raw
WHERE order_id = 'ORD-100006'
ORDER BY updated_at;

-- Status spellings. Expected: 8 values raw ...
SELECT status, COUNT(*) AS row_count
FROM orders_raw
GROUP BY status
ORDER BY row_count DESC;

-- ... and 4 after lower + trim (delivered, shipped, placed, cancelled)
SELECT lower(trim(status)) AS status, COUNT(*) AS row_count
FROM orders_raw
GROUP BY lower(trim(status))
ORDER BY row_count DESC;

-- Bad rows. Expected: 80 with quantity 0 or -1, 55 with no customer
SELECT count_if(quantity <= 0)        AS bad_quantity,
       count_if(customer_id IS NULL)  AS no_customer
FROM orders_raw;

-- Cities. Expected: 28 different spellings plus 12 empty values.
-- In a CSV table an empty value is an empty string '', not NULL.
SELECT city, COUNT(*) AS customers
FROM customers
GROUP BY city
ORDER BY customers DESC;

SELECT count_if(city = '')      AS empty_string,
       count_if(city IS NULL)   AS null_city
FROM customers;
