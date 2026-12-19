-- ensure view/indexes exist
.read 00_setup_sqlite.sql

-- Setup uses column mode for interactive queries; switch back for CSV exports.
.headers on
.mode csv

-- 1) monthly revenue
.once exports/monthly_revenue.csv
SELECT strftime('%Y-%m-01', order_date) AS month,
       ROUND(SUM(line_revenue),2) AS revenue
FROM v_line_items
WHERE status='Completed'
GROUP BY month
ORDER BY month;

-- 2) top 5 categories by month
.once exports/top_categories_by_month.csv
WITH monthly AS (
  SELECT strftime('%Y-%m-01', order_date) AS month,
         category, SUM(line_revenue) AS revenue
  FROM v_line_items
  WHERE status='Completed'
  GROUP BY month, category
)
SELECT month, category, ROUND(revenue,2) AS revenue, rk
FROM (
  SELECT month, category, revenue,
         RANK() OVER (PARTITION BY month ORDER BY revenue DESC) AS rk
  FROM monthly
)
WHERE rk <= 5
ORDER BY month, rk;

-- 3) new vs returning revenue
.once exports/new_vs_returning.csv
WITH first_purchase AS (
  SELECT customer_id, MIN(order_date) AS first_order_date
  FROM orders
  WHERE status='Completed'
  GROUP BY customer_id
)
SELECT strftime('%Y-%m-01', v.order_date) AS month,
       CASE WHEN v.order_date = f.first_order_date THEN 'New' ELSE 'Returning' END AS cust_type,
       ROUND(SUM(v.line_revenue),2) AS revenue
FROM v_line_items v
JOIN first_purchase f USING (customer_id)
WHERE v.status='Completed'
GROUP BY month, cust_type
ORDER BY month, cust_type;

-- 4) AOV & items/order
.once exports/aov_items.csv
WITH per_order AS (
  SELECT o.order_id,
         SUM(oi.qty * oi.unit_price * (1 - oi.discount)) AS order_revenue,
         SUM(oi.qty) AS items
  FROM orders o JOIN order_items oi USING(order_id)
  WHERE o.status='Completed'
  GROUP BY o.order_id
)
SELECT ROUND(AVG(order_revenue),2) AS avg_order_value,
       ROUND(AVG(items),2)         AS avg_items_per_order
FROM per_order;

