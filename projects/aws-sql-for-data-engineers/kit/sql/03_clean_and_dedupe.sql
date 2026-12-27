-- =====================================================================
-- 03  Clean + remove duplicates in one view (Part 5)
-- ---------------------------------------------------------------------
-- The most important pattern in the video:
--   ROW_NUMBER() OVER (PARTITION BY key ORDER BY latest DESC) = 1
-- Athena has no QUALIFY, so we filter on rn in an outer query.
-- A view saves the query, not the data.
-- =====================================================================

CREATE OR REPLACE VIEW orders_clean AS
SELECT order_id, customer_id, product_id, quantity, status,
       payment_method, order_ts, updated_at, order_date
FROM (
  SELECT
    order_id,
    customer_id,
    product_id,
    quantity,
    lower(trim(status))                    AS status,
    payment_method,
    order_ts,
    updated_at,
    CAST(substr(order_ts, 1, 10) AS date)  AS order_date,
    ROW_NUMBER() OVER (
      PARTITION BY order_id
      ORDER BY updated_at DESC
    ) AS rn
  FROM orders_raw
  WHERE quantity > 0
    AND customer_id IS NOT NULL
) t
WHERE rn = 1;

-- Expected: 5857 clean orders
SELECT COUNT(*) AS clean_orders FROM orders_clean;

-- Every row accounted for: 6368 - 135 bad rows - 376 old versions = 5857
SELECT
  (SELECT COUNT(*) FROM orders_raw)                                              AS raw_rows,
  (SELECT count_if(quantity <= 0 OR customer_id IS NULL) FROM orders_raw)        AS bad_rows,
  (SELECT COUNT(*) FROM orders_raw WHERE quantity > 0 AND customer_id IS NOT NULL)
    - (SELECT COUNT(*) FROM orders_clean)                                        AS old_versions,
  (SELECT COUNT(*) FROM orders_clean)                                            AS clean_rows;

-- ORD-100006 now appears once, as delivered
SELECT * FROM orders_clean WHERE order_id = 'ORD-100006';
