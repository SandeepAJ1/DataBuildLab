-- =====================================================================
-- 04  Business questions: joins, CTEs, RANK, CASE WHEN, LAG (Part 5)
-- Revenue = quantity * price, cancelled orders excluded.
-- =====================================================================

-- 1) Revenue by city, with the city fixed inside the query (CTE style).
-- Expected top 3: Mumbai 824978, Bengaluru 735190, Delhi 616208
WITH clean_customers AS (
  SELECT
    customer_id,
    CASE
      WHEN city IS NULL OR trim(city) = ''   THEN 'Unknown'
      WHEN lower(trim(city)) = 'bangalore'   THEN 'Bengaluru'
      ELSE upper(substr(trim(city), 1, 1)) || lower(substr(trim(city), 2))
    END AS city
  FROM customers
),
revenue AS (
  SELECT c.city, o.quantity * p.price AS amount
  FROM orders_clean o
  JOIN clean_customers c ON o.customer_id = c.customer_id
  JOIN products p        ON o.product_id  = p.product_id
  WHERE o.status <> 'cancelled'
)
SELECT city, SUM(amount) AS revenue
FROM revenue
GROUP BY city
ORDER BY revenue DESC;

-- 2) Why cleaning matters: Electronics on raw vs clean.
-- Raw (no cleaning at all). Expected Electronics: 1930698
SELECT p.category, SUM(r.quantity * p.price) AS revenue_raw
FROM orders_raw r
JOIN products p ON r.product_id = p.product_id
GROUP BY p.category
ORDER BY revenue_raw DESC;

-- Clean. Expected Electronics: 1670945 (raw is about 15.5% too high)
SELECT p.category, SUM(o.quantity * p.price) AS revenue_clean
FROM orders_clean o
JOIN products p ON o.product_id = p.product_id
WHERE o.status <> 'cancelled'
GROUP BY p.category
ORDER BY revenue_clean DESC;

-- 3) Top product in each category (classic interview question).
-- Expected: Wireless Earbuds 609695 (Electronics), Ceramic Mug (Home), Backpack (Bags),
--           Yoga Mat (Fitness), Planner 2027 (Stationery)
WITH product_revenue AS (
  SELECT p.category, p.product_name, SUM(o.quantity * p.price) AS revenue
  FROM orders_clean o
  JOIN products p ON o.product_id = p.product_id
  WHERE o.status <> 'cancelled'
  GROUP BY p.category, p.product_name
),
ranked AS (
  SELECT category, product_name, revenue,
         RANK() OVER (PARTITION BY category ORDER BY revenue DESC) AS rnk
  FROM product_revenue
)
SELECT category, product_name, revenue
FROM ranked
WHERE rnk = 1
ORDER BY revenue DESC;

-- 4) Is cash on delivery riskier? Cancel rate by payment method.
-- Expected: upi 8.4, card 8.1, cod 7.6
SELECT
  payment_method,
  COUNT(*) AS orders,
  ROUND(100.0 * AVG(CASE WHEN status = 'cancelled' THEN 1 ELSE 0 END), 1) AS cancel_rate_pct
FROM orders_clean
GROUP BY payment_method
ORDER BY cancel_rate_pct DESC;

-- 5) Daily revenue, change vs yesterday (LAG), and running total.
-- Expected: Dec 10 change +53340 (biggest jump), Dec 9 change -50699 (biggest drop),
--           running total on Dec 14 = 4392559
WITH daily AS (
  SELECT o.order_date, SUM(o.quantity * p.price) AS revenue
  FROM orders_clean o
  JOIN products p ON o.product_id = p.product_id
  WHERE o.status <> 'cancelled'
  GROUP BY o.order_date
)
SELECT
  order_date,
  revenue,
  LAG(revenue) OVER (ORDER BY order_date)            AS previous_day,
  revenue - LAG(revenue) OVER (ORDER BY order_date)  AS change_vs_previous_day,
  SUM(revenue) OVER (ORDER BY order_date)            AS running_total
FROM daily
ORDER BY order_date;
