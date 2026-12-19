# Customer & Revenue Analytics (SQL)

## Overview
I built a simulated retail transaction database to practice answering questions about customer activity, revenue, and product performance. The focus is on building reusable SQL queries and interpreting the results, rather than modeling a real retailer.

**Key Skills Demonstrated:**
- SQL schema design & data loading  
- Aggregate analysis (SUM, AVG, GROUP BY)  
- Cohort analysis (new vs returning customers)  
- Window functions (`LAG`, `RANK`)  
- Business storytelling from raw data

---
**Entity-Relationship Diagram (ERD)**

```mermaid
erDiagram
  CUSTOMERS ||--o{ ORDERS : places
  ORDERS ||--o{ ORDER_ITEMS : contains
  PRODUCT_CATALOG ||--o{ ORDER_ITEMS : references

  CUSTOMERS {
    int customer_id
    date signup_date
    string segment
    string region
  }

  ORDERS {
    int order_id
    int customer_id
    date order_date
    string status
  }

  ORDER_ITEMS {
    int order_id
    string product_id
    string category
    int qty
    float unit_price
    float discount
  }

  PRODUCT_CATALOG {
    string product_id
    string category
    float list_price
  }
```

*Entity-Relationship Diagram (ERD) of the retail dataset*

- **Customers:** 400  
- **Orders:** 3,200  
- **Order Items:** 5,693  
- **Products:** 125 SKUs  

Data spans **Jun 2024 – Aug 2025** with order statuses (Completed, Returned, Canceled).

---

## Reproduce the analysis (SQLite)
Use a fresh local database and the SQLite command-line shell (the project originally used SQLite 3.50.4). From the repository root:
```bash
sqlite3 project2.db
```

Import the included CSV files into the new database. The SQLite shell will use the header row when creating new tables:
```sql
.mode csv
.import customers.csv customers
.import orders.csv orders
.import order_items.csv order_items
.import product_catalog.csv product_catalog
```

Create the reusable view and indexes:
```sql
.read 00_setup_sqlite.sql
```

Run the analysis queries:
```sql
.read 02_analysis_queries_sqlite_optimized.sql
```

To regenerate the committed CSV rollups, run `.read 03_exports.sql` from the repository root inside the same SQLite shell. This overwrites the four tracked export files. The `01_build_schema.sql` file is the separate PostgreSQL-oriented schema example and isn't needed for the SQLite workflow.

---

## Results from the simulated data

### Revenue by Month
![Monthly Revenue](SQL_Monthly_Revenue.png)
- Revenue ranged from **$256K (Mar 2025)** to **$341K (May 2025)**.  
- The two highest observed months were **Nov 2024** and **May 2025**; this short sample cannot establish seasonality.

### Average Order Value (AOV) & Items per Order
![AOV and Items per Order](SQL_AOV_ItemsPerOrder_Screenshot.png)
- **Average Order Value:** ~$1,557  
- **Average Items per Order:** ~5.3  

### New vs Returning Customers
![New vs Returning Revenue](SQL_New_vs_Returning_revenue_Screenshot.png)
- **Jun 2024:** New customers drove ~76% of revenue.  
- Returning revenue was about **51% in Jul 2024**, **67% in Aug 2024**, and **80% in Sep 2024**, then about 90% or higher in most later months. The implied pattern depends on the simulated data and the observation window.

### Top 5 Categories by Monthly Revenue
![Top Categories](SQL_Top_Categories_Screenshot.png)
- **Furniture** leads every month (about $98K–$164K).  
- **Technology** and **Appliances** alternate between #2 and #3 spots.  
- Office Supplies and Accessories rank below the three leading categories in the simulated data.

### Repeat Customer Rate
- This query counts customers whose first observed completed order month was earlier than the current month, divided by that month's active customers. The share is 42.9% in July 2024 and reaches 100% in July and August 2025. It is not a retention rate for an actual business.

### Days Between Orders
- Using `LAG()` + `julianday()`, we calculated order frequency at the customer level.  
- **Mean gap between completed orders:** 52.8 days (median: 38 days).

---

##  Representative SQL
Monthly revenue:
```sql
SELECT
  strftime('%Y-%m-01', order_date) AS month,
  ROUND(SUM(line_revenue), 2)      AS revenue
FROM v_line_items
WHERE status = 'Completed'
GROUP BY month
ORDER BY month;
```

Top categories by month:
```sql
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
```

---

## What I would investigate next
- Furniture leads monthly revenue in the simulated data. In a real business, I would compare profit margins and demand across categories before recommending diversification.
- Returning customers account for much of the later observed revenue. I would validate customer identifiers and historical coverage before evaluating loyalty or cross-sell opportunities.
- November 2024 and May 2025 are high-revenue months. More years of data would be needed to assess recurring seasonality.
- These outputs use completed orders only; revenue is quantity × unit price × (1 − discount), not net realized revenue after returns.

The CSVs are simulated project inputs. No real retailer or customer behavior is represented. See the repository license for the code.

---

##  Tech Stack
- **SQLite 3.50.4**
- SQL window functions (`LAG`, `RANK`)  
- Cohort analysis using `MIN(order_date)`

---

##  Repo Structure
```
project2/
├─ customers.csv
├─ orders.csv
├─ order_items.csv
├─ product_catalog.csv
├─ 00_setup_sqlite.sql
├─ 01_build_schema.sql
├─ 02_analysis_queries_sqlite_optimized.sql
├─ 03_exports.sql
├─ exports/
│  ├─ monthly_revenue.csv
│  ├─ top_categories_by_month.csv
│  ├─ new_vs_returning.csv
│  └─ aov_items.csv
├─ SQL_Monthly_Revenue.png
├─ SQL_AOV_ItemsPerOrder_Screenshot.png
├─ SQL_New_vs_Returning_revenue_Screenshot.png
├─ SQL_Top_Categories_Screenshot.png
└─ README.md
```
