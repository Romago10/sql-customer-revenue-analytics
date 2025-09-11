-- === Project 2 · SQLite setup (run once) ===

-- Pretty output
.headers on
.mode column

-- View to avoid repeating joins and revenue math
CREATE VIEW IF NOT EXISTS v_line_items AS
SELECT
  o.order_id,
  o.customer_id,
  o.order_date,
  o.status,
  oi.category,
  (oi.qty * oi.unit_price * (1 - oi.discount)) AS line_revenue
FROM orders o
JOIN order_items oi USING (order_id);

-- Indexes that speed up filters/joins/grouping
CREATE INDEX IF NOT EXISTS ix_orders_status_date
  ON orders(status, order_date);

CREATE INDEX IF NOT EXISTS ix_orders_customer_date
  ON orders(customer_id, order_date);

CREATE INDEX IF NOT EXISTS ix_items_order
  ON order_items(order_id);

-- Month bucket expression index for faster GROUP BY month
CREATE INDEX IF NOT EXISTS ix_orders_month
  ON orders(strftime('%Y-%m-01', order_date));
