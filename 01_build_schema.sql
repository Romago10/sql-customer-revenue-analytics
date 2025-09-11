-- Project 2: Customer Orders Mini-Warehouse
-- Compatible with Postgres (preferred). For SQLite, remove data types like NUMERIC(10,2) precision if needed.

-- Drop existing (safe re-run)
DROP TABLE IF EXISTS order_items;
DROP TABLE IF EXISTS orders;
DROP TABLE IF EXISTS customers;

CREATE TABLE customers (
  customer_id   INTEGER PRIMARY KEY,
  signup_date   DATE NOT NULL,
  segment       TEXT NOT NULL,
  region        TEXT NOT NULL
);

CREATE TABLE orders (
  order_id     INTEGER PRIMARY KEY,
  customer_id  INTEGER NOT NULL REFERENCES customers(customer_id),
  order_date   DATE NOT NULL,
  status       TEXT NOT NULL CHECK (status IN ('Completed','Returned','Canceled'))
);

CREATE TABLE order_items (
  order_id     INTEGER NOT NULL REFERENCES orders(order_id),
  product_id   TEXT NOT NULL,
  category     TEXT NOT NULL,
  qty          INTEGER NOT NULL CHECK (qty > 0),
  unit_price   NUMERIC(10,2) NOT NULL CHECK (unit_price >= 0),
  discount     NUMERIC(4,2) NOT NULL CHECK (discount >= 0 AND discount <= 0.9),
  PRIMARY KEY (order_id, product_id)
);

-- Optional: a view for revenue math
-- revenue = qty * unit_price * (1 - discount)
CREATE OR REPLACE VIEW v_line_items AS
SELECT
  oi.order_id,
  oi.product_id,
  oi.category,
  oi.qty,
  oi.unit_price,
  oi.discount,
  (oi.qty * oi.unit_price * (1 - oi.discount))::NUMERIC(12,2) AS line_revenue
FROM order_items oi;

-- Loading guidance (Postgres):
-- COPY customers FROM '/absolute/path/to/customers.csv' CSV HEADER;
-- COPY orders    FROM '/absolute/path/to/orders.csv'    CSV HEADER;
-- COPY order_items FROM '/absolute/path/to/order_items.csv' CSV HEADER;