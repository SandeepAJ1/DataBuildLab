-- Lakeflow (Spark) Declarative Pipeline source  (Module 7)
CREATE OR REFRESH STREAMING TABLE bronze_orders AS
SELECT *, _metadata.file_name AS source_file
FROM STREAM read_files('/Volumes/workspace/shoplite/raw/orders/', format => 'json');

CREATE OR REFRESH STREAMING TABLE silver_orders_clean (
  CONSTRAINT valid_quantity EXPECT (quantity > 0) ON VIOLATION DROP ROW,
  CONSTRAINT has_customer EXPECT (customer_id IS NOT NULL) ON VIOLATION DROP ROW
) AS
SELECT order_id, customer_id, product_id,
       CAST(quantity AS INT) AS quantity,
       CAST(order_ts AS TIMESTAMP) AS order_ts,
       CAST(updated_at AS TIMESTAMP) AS updated_at,
       LOWER(TRIM(status)) AS status,
       payment_method
FROM STREAM(bronze_orders);

CREATE OR REFRESH MATERIALIZED VIEW silver_orders AS
SELECT * FROM silver_orders_clean
QUALIFY ROW_NUMBER() OVER (PARTITION BY order_id ORDER BY updated_at DESC) = 1;

CREATE OR REFRESH MATERIALIZED VIEW gold_daily_revenue AS
SELECT DATE(o.order_ts) AS order_date, COUNT(*) AS orders, SUM(o.quantity * p.price) AS revenue
FROM silver_orders o JOIN workspace.shoplite.products p USING (product_id)
WHERE o.status <> 'cancelled'
GROUP BY ALL;
