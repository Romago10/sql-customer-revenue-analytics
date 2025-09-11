# Project 2 – Customer & Revenue Analytics (SQL)
<p>
  <img alt="SQL" src="https://img.shields.io/badge/SQL-SQLite-blue?logo=sqlite&logoColor=white">
  <img alt="License" src="https://img.shields.io/badge/License-MIT-green">
  <img alt="Last commit" src="https://img.shields.io/github/last-commit/Romago10/sql-customer-revenue-analytics">
  <img alt="Topics" src="https://img.shields.io/badge/Analytics-Cohorts%20%7C%20Window%20Functions-orange">
</p>

##  Overview
This project simulates a **retail transaction database** and demonstrates how SQL can be used to analyze business performance, customer behavior, and product category trends.

**Key Skills Demonstrated:**
- SQL schema design & data loading  
- Aggregate analysis (SUM, AVG, GROUP BY)  
- Cohort analysis (new vs returning customers)  
- Window functions (`LAG`, `RANK`)  
- Business storytelling from raw data

---

##  Dataset
- **Customers:** 400  
- **Orders:** 3,200  
- **Order Items:** 5,693  
- **Products:** 125 SKUs  

Data spans **Jun 2024 – Aug 2025** with order statuses (Completed, Returned, Canceled).

---

## Setup (SQLite)

### 1) Quick run (cross-platform)
```bash
sqlite3 project2.db ".read 00_setup_sqlite.sql" ".read 02_analysis_queries_sqlite_optimized.sql"

```

2) Import CSVs (only once):
```sql
.mode csv
.import customers.csv customers
.import orders.csv orders
.import order_items.csv order_items
```

3) Create the reusable view + indexes and pretty output:
```sql
.read 00_setup_sqlite.sql
```

4) Run all analyses:
```sql
.read 02_analysis_queries_sqlite_optimized.sql
```
## 📥 Downloads (CSV exports)

- **Monthly Revenue**  
  [View](https://github.com/Romago10/sql-customer-revenue-analytics/blob/main/exports/monthly_revenue.csv) ·
  [Download raw](https://raw.githubusercontent.com/Romago10/sql-customer-revenue-analytics/main/exports/monthly_revenue.csv)

- **Top 5 Categories by Month**  
  [View](https://github.com/Romago10/sql-customer-revenue-analytics/blob/main/exports/top_categories_by_month.csv) ·
  [Download raw](https://raw.githubusercontent.com/Romago10/sql-customer-revenue-analytics/main/exports/top_categories_by_month.csv)

- **New vs Returning Revenue**  
  [View](https://github.com/Romago10/sql-customer-revenue-analytics/blob/main/exports/new_vs_returning.csv) ·
  [Download raw](https://raw.githubusercontent.com/Romago10/sql-customer-revenue-analytics/main/exports/new_vs_returning.csv)

- **AOV & Items per Order**  
  [View](https://github.com/Romago10/sql-customer-revenue-analytics/blob/main/exports/aov_items.csv) ·
  [Download raw](https://raw.githubusercontent.com/Romago10/sql-customer-revenue-analytics/main/exports/aov_items.csv)

---

##  Results

### Revenue by Month
![Monthly Revenue](SQL_Monthly_Revenue.png)
- Revenue ranged from **$256K (Mar 2025)** to **$341K (May 2025)**.  
- Seasonal peaks in **Nov 2024** and **May 2025**.

### Average Order Value (AOV) & Items per Order
![AOV and Items per Order](SQL_AOV_ItemsPerOrder_Screenshot.png)
- **Average Order Value:** ~$1,557  
- **Average Items per Order:** ~5.3  

### New vs Returning Customers
![New vs Returning Revenue](SQL_New_vs_Returning_revenue_Screenshot.png)
- **Jun 2024:** New customers drove ~76% of revenue.  
- From **Jul 2024 onward**, returning customers dominate (~90–99% of monthly revenue).  
- Strong retention → customers make repeat purchases quickly.

### Top 5 Categories by Monthly Revenue
![Top Categories](SQL_Top_Categories_Screenshot.png)
- **Furniture** dominates every month ($100K–$164K).  
- **Technology** and **Appliances** alternate between #2 and #3 spots.  
- **Office Supplies & Accessories** are stable but minor (~$10–15K).

### Repeat Customer Rate
- Repeat customer share grows quickly, stabilizing at **60–70% of active customers per month**.  
- Demonstrates strong **customer loyalty and retention**.

### Days Between Orders
- Using `LAG()` + `julianday()`, we calculated order frequency at the customer level.  
- **Average gap between purchases:** ~30–45 days.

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

##  Business Takeaways
- Furniture is the primary driver; diversifying into Technology/Appliances could reduce dependency.  
- Returning customers generate the majority of revenue → loyalty programs and cross-sell campaigns could lift lifetime value.  
- Seasonal peaks (Nov & May) present opportunities for **inventory planning and marketing pushes**.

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
├─ 02_analysis_queries_sqlite_optimized.sql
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
