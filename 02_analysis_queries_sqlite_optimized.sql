-- === Project 2 · Optimized analysis queries (SQLite) ===

-- 1) Revenue by month (Completed only)
SELECT
  strftime('%Y-%m-01', order_date) AS month,
  ROUND(SUM(line_revenue), 2)      AS revenue
FROM v_line_items
WHERE status = 'Completed'
GROUP BY month
ORDER BY month;

-- 2) Average Order Value (AOV) & Items per Order
WITH per_order AS (
  SELECT o.order_id,
         SUM(oi.qty * oi.unit_price * (1 - oi.discount)) AS order_revenue,
         SUM(oi.qty)                                     AS items
  FROM orders o
  JOIN order_items oi USING (order_id)
  WHERE o.status = 'Completed'
  GROUP BY o.order_id
)
SELECT ROUND(AVG(order_revenue), 2) AS avg_order_value,
       ROUND(AVG(items), 2)         AS avg_items_per_order
FROM per_order;

-- 3) New vs Returning revenue by month
WITH first_purchase AS (
  SELECT customer_id, MIN(order_date) AS first_order_date
  FROM orders
  WHERE status = 'Completed'
  GROUP BY customer_id
)
SELECT
  strftime('%Y-%m-01', v.order_date) AS month,
  CASE WHEN v.order_date = f.first_order_date THEN 'New' ELSE 'Returning' END AS cust_type,
  ROUND(SUM(v.line_revenue), 2) AS revenue
FROM v_line_items v
JOIN first_purchase f USING (customer_id)
WHERE v.status = 'Completed'
GROUP BY month, cust_type
ORDER BY month, cust_type;

-- 4) Repeat customer rate by month
WITH cust_months AS (
  SELECT DISTINCT customer_id, strftime('%Y-%m-01', order_date) AS month
  FROM orders
  WHERE status = 'Completed'
),
first_month AS (
  SELECT customer_id, MIN(month) AS first_month
  FROM cust_months
  GROUP BY customer_id
)
SELECT
  cm.month,
  SUM(CASE WHEN cm.month > fm.first_month THEN 1 ELSE 0 END) AS repeat_customers,
  COUNT(*) AS active_customers,
  ROUND(1.0 * SUM(CASE WHEN cm.month > fm.first_month THEN 1 ELSE 0 END) / NULLIF(COUNT(*),0), 4) AS repeat_rate
FROM cust_months cm
JOIN first_month fm USING (customer_id)
GROUP BY cm.month
ORDER BY cm.month;

-- 5) Days between orders per customer
SELECT
  customer_id,
  order_id,
  order_date,
  (julianday(order_date) - julianday(LAG(order_date) OVER (PARTITION BY customer_id ORDER BY order_date)))
    AS days_since_prior_order
FROM orders
WHERE status = 'Completed'
ORDER BY customer_id, order_date;

-- 6) Top 5 categories by monthly revenue (ranked)
WITH monthly AS (
  SELECT
    strftime('%Y-%m-01', order_date) AS month,
    category,
    SUM(line_revenue) AS revenue
  FROM v_line_items
  WHERE status = 'Completed'
  GROUP BY month, category
)
SELECT month, category, ROUND(revenue, 2) AS revenue, rk
FROM (
  SELECT month, category, revenue,
         RANK() OVER (PARTITION BY month ORDER BY revenue DESC) AS rk
  FROM monthly
)
WHERE rk <= 5
ORDER BY month, rk;
