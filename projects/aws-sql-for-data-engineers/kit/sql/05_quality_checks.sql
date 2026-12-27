-- =====================================================================
-- 05  Data quality checks (Part 5). Each check should return ZERO.
-- If any check returns rows, stop and fix it before a dashboard uses it.
-- (dbt tests run the same kind of SQL for you.)
-- =====================================================================

-- Check 1: is the key unique?  Expected: 0 rows
SELECT order_id, COUNT(*) AS copies
FROM orders_clean
GROUP BY order_id
HAVING COUNT(*) > 1;

-- Check 2: no nulls where there shouldn't be.  Expected: 0
SELECT COUNT(*) AS null_customer_ids
FROM orders_clean
WHERE customer_id IS NULL;

-- Check 3: does every order have a real customer?  (anti join)  Expected: 0 rows
SELECT o.order_id, o.customer_id
FROM orders_clean o
LEFT JOIN customers c ON o.customer_id = c.customer_id
WHERE c.customer_id IS NULL;

-- Bonus: every order has a real product.  Expected: 0 rows
SELECT o.order_id, o.product_id
FROM orders_clean o
LEFT JOIN products p ON o.product_id = p.product_id
WHERE p.product_id IS NULL;

-- Bonus: only the 4 known statuses.  Expected: 0 rows
SELECT status, COUNT(*) AS row_count
FROM orders_clean
WHERE status NOT IN ('delivered', 'shipped', 'placed', 'cancelled')
GROUP BY status;
