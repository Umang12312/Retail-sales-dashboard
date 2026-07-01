# 🛍️ Retail Sales Analytics Dashboard

A full end-to-end Business Intelligence project: a normalized SQL data warehouse, a Power BI star-schema
data model with 30+ DAX measures, and a 4-page interactive dashboard — built to demonstrate
production-style data analyst / BI developer skills, not a beginner tutorial.

![Executive Summary Dashboard](Dashboard%20Images/01_executive_summary_mockup.png)

---

## 📌 Project Overview

This project simulates a real retail company's sales analytics function: raw transactional data is
loaded into a staging table, profiled and cleaned, modeled into a star schema, and surfaced through a
4-page Power BI dashboard covering executive KPIs, sales performance, customer behavior, and
profitability. The goal: take messy, realistic data and turn it into decisions a leadership team can
actually act on.

**Dataset**: 10,596 order-line transactions across 5,000 orders, 655 customers, 54 products, and 4
US regions, spanning 2021–2024 (synthetically generated in the style of the classic Superstore dataset,
including deliberately injected data-quality issues for the cleaning workflow to solve).

---

## ✨ Features

- Normalized **star-schema** SQL database (1 fact table + 4 dimension tables) with PKs, FKs, and a
  documented ER diagram
- A **dirty-data / clean-data pair** of CSVs so the full data cleaning workflow is demonstrable, not
  just described
- 20+ **advanced SQL queries**: CTEs, window functions (RANK, LAG, NTILE, PERCENT_RANK), JOINs,
  GROUP BY/HAVING, CASE logic, running totals, rolling averages, Pareto analysis
- Reusable **SQL views** and **stored procedures** that mirror what a real BI team would hand off to
  analysts
- **30+ DAX measures** covering core KPIs, time intelligence (YTD/MTD/QTD/YoY), ranking, customer
  retention, and dynamic titles
- A documented **Power BI star-schema data model** with relationship logic and modeling best practices
- **4-page dashboard design** (Executive Summary, Sales Analysis, Customer Analysis, Profit Analysis)
  with layout sketches and a corporate blue/white/dark-gray visual theme
- **25+ data-driven business insights** with concrete numbers and recommended actions
- Full documentation: data cleaning guide, resume bullet points, and a 30-question interview prep guide

---

## 🧰 Tech Stack

| Layer | Tools |
|---|---|
| Database | MySQL 8.0+ |
| Data Modeling | Star Schema (Kimball-style fact/dimension design) |
| Transformation | SQL, Power Query (M) |
| Visualization | Power BI Desktop |
| Calculations | DAX |
| Source Data | CSV (Excel-compatible) |

---

## 🏗️ Architecture

```
Raw CSV (dirty)
      │
      ▼
stg_sales_raw  (staging table, SQL)
      │  04_data_cleaning.sql  → profile + clean
      ▼
dim_customers / dim_products / dim_regions / dim_calendar / fact_orders
      │  (normalized star schema)
      ▼
SQL Views (vw_sales_full, vw_monthly_sales_summary, vw_customer_summary, vw_product_performance)
      │
      ▼
Power BI Data Model (star schema, relationships, Date Table)
      │
      ▼
30+ DAX Measures
      │
      ▼
4-Page Interactive Dashboard
```

---

## 📁 Repository Structure

```
Retail-Sales-Dashboard
│
├── Dataset/
│   ├── superstore_sales_raw.csv      ← intentionally dirty source data
│   ├── superstore_sales_clean.csv    ← cleaned, analysis-ready data
│   ├── dim_customers.csv
│   └── dim_products.csv
│
├── SQL/
│   ├── 01_database_creation.sql
│   ├── 02_table_creation.sql          ← star schema + ER diagram (text)
│   ├── 03_data_load_transform.sql
│   ├── 04_data_cleaning.sql
│   ├── 05_views_indexes_procedures.sql
│   └── 06_analytical_queries.sql      ← 18 portfolio-grade analytical queries
│
├── PowerBI/
│   └── DAX_Measures.md                ← 30+ documented DAX measures
│
├── Dashboard Images/
│   ├── 01_executive_summary_mockup.png
│   ├── 02_sales_analysis_mockup.png
│   ├── 03_customer_analysis_mockup.png
│   └── 04_profit_analysis_mockup.png
│
├── Documentation/
│   ├── Data_Model_Star_Schema.md
│   ├── Data_Cleaning_Guide.md
│   ├── Dashboard_Design.md
│   ├── Business_Insights.md
│   ├── Resume_Bullets.md
│   └── Interview_Questions.md
│
└── README.md
```

---

## 📊 Dashboard Pages

| Page | Focus |
|---|---|
| **Executive Summary** | Total Sales, Profit, Orders, Customers, Margin %, trend lines, regional map |
| **Sales Analysis** | Region/category/sub-category breakdowns, top & bottom products, discount impact |
| **Customer Analysis** | Segment mix, repeat vs. one-time customers, top customers by CLV, Pareto curve |
| **Profit Analysis** | Profit by region, sales-vs-profit scatter, discount-band margin, category×month heatmap |

> The PNGs above are static mockups built directly from this project's dataset to preview the intended
> layout and findings. Open `PowerBI/DAX_Measures.md` and `Documentation/Dashboard_Design.md` to
> reconstruct the live, interactive version in Power BI Desktop.

---

## 📈 Key KPIs Tracked

Total Sales · Total Profit · Profit Margin % · Total Orders · Average Order Value · Customer Count ·
Repeat Customer Rate · YoY Sales Growth · YTD/MTD/QTD Sales · Customer Lifetime Value · Sales Target
Achievement %

---

## 💡 Top Business Insights

- The **West region** contributes ~27% of revenue, the strongest of four regions; all regions are
  profitable.
- **Furniture has the highest category margin (30.6%)**, ahead of Office Supplies and Technology.
- **Discounts above 30% produce a -15.4% profit margin in aggregate** — these deals lose money.
- **89.6% of customers are repeat buyers**, a strong retention signal.
- The **top 20% of customers drive 47% of revenue** — a healthy, non-extreme concentration.

See [`Documentation/Business_Insights.md`](Documentation/Business_Insights.md) for the full list of 25+
insights with supporting numbers and recommended actions.

---

## 🗄️ SQL Skills Demonstrated

CTEs · Window Functions (RANK, DENSE_RANK, LAG, NTILE, PERCENT_RANK) · JOINs · GROUP BY / HAVING ·
CASE expressions · Running totals & rolling averages · Views · Indexes · Stored Procedures · Data
profiling & cleaning · Star-schema (Kimball) design

## 📐 Power BI Skills Demonstrated

Star-schema data modeling · DAX time intelligence (YTD/MTD/QTD/YoY) · RANKX-based leaderboards · Dynamic
titles · Power Query (M) data cleaning · Drillthrough pages · Bookmarks & navigation · Dashboard theming
& layout design · Performance optimization

---

## ⚙️ Installation / How to Reproduce

1. **Clone this repository.**
2. **Set up the database**: in MySQL Workbench (or CLI), run the scripts in `/SQL` in order:
   `01_database_creation.sql` → `02_table_creation.sql` → load the raw CSV into `stg_sales_raw`
   (`LOAD DATA INFILE`, path commented at the bottom of script 01) → `04_data_cleaning.sql` →
   `03_data_load_transform.sql` → `05_views_indexes_procedures.sql`.
3. **Explore the analytics**: run the queries in `06_analytical_queries.sql` directly, or connect Power
   BI to the database (or to `vw_sales_full` for a single denormalized table).
4. **Build the Power BI model**: import the star-schema tables (or the CSVs in `/Dataset` directly if
   not using MySQL), follow `Documentation/Data_Model_Star_Schema.md` for relationships, mark
   `dim_calendar` as the Date Table, and paste in the measures from `PowerBI/DAX_Measures.md`.
5. **Build the dashboard pages**: follow the layout sketches in `Documentation/Dashboard_Design.md` for
   each of the 4 pages.

---

## 🔭 Future Improvements

- Connect a real Targets table to replace the placeholder Sales Target measure
- Add a forecasting page using Power BI's built-in forecasting or an external Python/R visual
- Build a cohort retention analysis (acquisition-quarter cohorts tracked over time)
- Source actual product cost data instead of an estimated cost margin
- Automate the ETL with a scheduled refresh (Power BI Gateway / Power Automate)
- Add row-level security (RLS) by Region for a multi-manager deployment scenario

---

## 📄 License

This project is released under the [MIT License](https://opensource.org/licenses/MIT) — free to use,
modify, and showcase in your own portfolio.

---

## 🙋 About This Project

Built as a portfolio-grade demonstration of SQL, Power BI, DAX, and data analysis skills for Data
Analyst, Business Intelligence Analyst, and Power BI Developer roles. See
[`Documentation/Resume_Bullets.md`](Documentation/Resume_Bullets.md) for resume-ready descriptions and
[`Documentation/Interview_Questions.md`](Documentation/Interview_Questions.md) for 30 interview Q&A
covering this exact project.
