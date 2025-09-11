-- Project 2 Analysis Queries
-- Notes:
--  - Postgres month bucket: date_trunc('month', order_date)::date
--  - SQLite month bucket:  date(order_date, 'start of month')

-- 1) Basic revenue by month (Completed only)
-- Postgres
WITH li AS (
  SELECT o.order_id, o.order_date, (oi.qty * oi.unit_price * (1 - oi.discount))::NUMERIC(12,2) AS line_revenue
  FROM orders o
  JOIN order_items oi USING (order_id)
  WHERE o.status = 'Completed'
)
SELECT date_trunc('month', order_date)::date AS month,
       ROUND(SUM(line_revenue), 2) AS revenue
FROM li
GROUP BY 1
ORDER BY 1;

-- SQLite equivalent:
-- WITH li AS (
--   SELECT o.order_id, o.order_date, (oi.qty * oi.unit_price * (1 - oi.discount)) AS line_revenue
--   FROM orders o
--   JOIN order_items oi USING (order_id)
--   WHERE o.status = 'Completed'
-- )
-- SELECT date(order_date, 'start of month') AS month,
--        ROUND(SUM(line_revenue), 2) AS revenue
-- FROM li
-- GROUP BY 1
-- ORDER BY 1;

-- 2) Average Order Value (AOV) & Items per Order
-- AOV = revenue per order; Items/Order = sum(qty) per order
WITH order_rollup AS (
  SELECT o.order_id,
         SUM(oi.qty * oi.unit_price * (1 - oi.discount)) AS order_revenue,
         SUM(oi.qty) AS items
  FROM orders o
  JOIN order_items oi USING (order_id)
  WHERE o.status = 'Completed'
  GROUP BY o.order_id
)
SELECT
  ROUND(AVG(order_revenue), 2) AS avg_order_value,
  ROUND(AVG(items), 2)        AS avg_items_per_order
FROM order_rollup;

-- 3) New vs Returning revenue by month
WITH first_orders AS (
  SELECT
    o.customer_id,
    MIN(o.order_date) AS first_order_date
  FROM orders o
  WHERE o.status = 'Completed'
  GROUP BY o.customer_id
),
line_items AS (
  SELECT o.order_id, o.customer_id, o.order_date,
         (oi.qty * oi.unit_price * (1 - oi.discount)) AS line_revenue
  FROM orders o
  JOIN order_items oi USING (order_id)
  WHERE o.status = 'Completed'
)
SELECT
  date_trunc('month', li.order_date)::date AS month,  -- SQLite: date(li.order_date, 'start of month')
  CASE WHEN li.order_date = fo.first_order_date THEN 'New' ELSE 'Returning' END AS cust_type,
  ROUND(SUM(line_revenue), 2) AS revenue
FROM line_items li
JOIN first_orders fo USING (customer_id)
GROUP BY 1, 2
ORDER BY 1, 2;

-- 4) Repeat customer rate by month
WITH cust_months AS (
  SELECT DISTINCT customer_id,
                  date_trunc('month', order_date)::date AS month  -- SQLite: date(order_date, 'start of month')
  FROM orders
  WHERE status = 'Completed'
),
first_month AS (
  SELECT customer_id, MIN(month) AS first_month
  FROM cust_months
  GROUP BY 1
),
repeaters AS (
  SELECT cm.month,
         COUNT(*) FILTER (WHERE cm.month > fm.first_month) AS repeat_customers,
         COUNT(*) AS active_customers
  FROM cust_months cm
  JOIN first_month fm USING (customer_id)
  GROUP BY cm.month
)
SELECT month,
       repeat_customers,
       active_customers,
       ROUND( repeat_customers::numeric / NULLIF(active_customers,0), 4) AS repeat_rate
FROM repeaters
ORDER BY month;

-- SQLite note for COUNT FILTER:
-- Replace COUNT(*) FILTER (WHERE ...) with SUM(CASE WHEN ... THEN 1 ELSE 0 END)

-- 5) Days between orders per customer (window function)
SELECT customer_id,
       order_id,
       order_date,
       EXTRACT(EPOCH FROM (order_date - LAG(order_date) OVER (PARTITION BY customer_id ORDER BY order_date))) / 86400 AS days_since_prior_order
FROM orders
WHERE status = 'Completed'
ORDER BY customer_id, order_date;

-- SQLite: use julianday(order_date) - julianday(LAG(order_date) OVER (...))

-- 6) Top 5 categories by monthly revenue with rank
WITH li AS (
  SELECT o.order_date, oi.category, (oi.qty * oi.unit_price * (1 - oi.discount)) AS line_revenue
  FROM orders o
  JOIN order_items oi USING (order_id)
  WHERE o.status = 'Completed'
),
monthly AS (
  SELECT date_trunc('month', order_date)::date AS month, category, SUM(line_revenue) AS revenue
  FROM li
  GROUP BY 1, 2
)
SELECT *
FROM (
  SELECT month, category, ROUND(revenue,2) AS revenue,
         RANK() OVER (PARTITION BY month ORDER BY revenue DESC) AS rk
  FROM monthly
) t
WHERE rk <= 5
ORDER BY month, rk;