# DAX Measures Library — Retail Sales Analytics Dashboard

All measures assume a **star schema** with:
- Fact table: `fact_orders` (or the flattened `vw_sales_full` if importing the SQL view directly)
- Dimensions: `dim_customers`, `dim_products`, `dim_regions`, `dim_calendar`
- An active relationship from `dim_calendar[FullDate]` → `fact_orders[OrderDate]`, marked as the
  **Date Table** in Power BI (Modeling → Mark as Date Table)

Create a dedicated `_Measures` table (a blank query / disconnected table) to hold all of these for
a clean, organized Fields list — this is the #1 thing reviewers look for in a portfolio file.

---

## 1. Core Sales & Profit Measures

```dax
Total Sales = SUM(fact_orders[Sales])

Total Profit = SUM(fact_orders[Profit])

Total Orders = DISTINCTCOUNT(fact_orders[OrderID])

Total Quantity Sold = SUM(fact_orders[Quantity])

Total Customers = DISTINCTCOUNT(fact_orders[CustomerKey])

Profit Margin % =
DIVIDE([Total Profit], [Total Sales], 0)

Gross Margin % =
DIVIDE([Total Sales] - SUM(fact_orders[Quantity] * RELATED(dim_products[UnitCost])),
       [Total Sales], 0)

Average Order Value (AOV) =
DIVIDE([Total Sales], [Total Orders], 0)

Average Discount % =
AVERAGE(fact_orders[Discount])

Average Selling Price =
DIVIDE([Total Sales], [Total Quantity Sold], 0)
```

---

## 2. Time Intelligence Measures

```dax
Sales LY (Same Period Last Year) =
CALCULATE([Total Sales], SAMEPERIODLASTYEAR(dim_calendar[FullDate]))

Sales Growth % YoY =
DIVIDE([Total Sales] - [Sales LY (Same Period Last Year)],
       [Sales LY (Same Period Last Year)], 0)

Previous Month Sales =
CALCULATE([Total Sales], DATEADD(dim_calendar[FullDate], -1, MONTH))

Sales Growth % MoM =
DIVIDE([Total Sales] - [Previous Month Sales], [Previous Month Sales], 0)

Previous Year Sales =
CALCULATE([Total Sales], DATEADD(dim_calendar[FullDate], -1, YEAR))

YTD Sales =
TOTALYTD([Total Sales], dim_calendar[FullDate])

MTD Sales =
TOTALMTD([Total Sales], dim_calendar[FullDate])

QTD Sales =
TOTALQTD([Total Sales], dim_calendar[FullDate])

YTD Profit =
TOTALYTD([Total Profit], dim_calendar[FullDate])

Running Total Sales =
CALCULATE(
    [Total Sales],
    FILTER(ALLSELECTED(dim_calendar), dim_calendar[FullDate] <= MAX(dim_calendar[FullDate]))
)

Rolling 3-Month Average Sales =
AVERAGEX(
    DATESINPERIOD(dim_calendar[FullDate], MAX(dim_calendar[FullDate]), -3, MONTH),
    [Total Sales]
)
```

---

## 3. Ranking & Top-N Measures

```dax
Customer Sales Rank =
RANKX(ALLSELECTED(dim_customers[CustomerName]), [Total Sales], , DESC, DENSE)

Product Sales Rank =
RANKX(ALLSELECTED(dim_products[ProductName]), [Total Sales], , DESC, DENSE)

Top Customer Sales =
CALCULATE([Total Sales], TOPN(1, ALLSELECTED(dim_customers[CustomerName]), [Total Sales]))

Top 10 Customers Sales =
CALCULATE([Total Sales], TOPN(10, ALLSELECTED(dim_customers[CustomerName]), [Total Sales], DESC))

Is Top 10 Customer (flag for visuals) =
IF([Customer Sales Rank] <= 10, "Top 10", "Other")
```

---

## 4. Customer Analysis Measures

```dax
Repeat Customers =
CALCULATE(
    DISTINCTCOUNT(fact_orders[CustomerKey]),
    FILTER(
        VALUES(fact_orders[CustomerKey]),
        CALCULATE(DISTINCTCOUNT(fact_orders[OrderID])) > 1
    )
)

Repeat Customer Rate % =
DIVIDE([Repeat Customers], [Total Customers], 0)

Customer Lifetime Value (CLV) =
DIVIDE([Total Profit], [Total Customers], 0)

New Customers (current period) =
CALCULATE(
    DISTINCTCOUNT(fact_orders[CustomerKey]),
    FILTER(
        VALUES(fact_orders[CustomerKey]),
        CALCULATE(MIN(dim_calendar[FullDate])) >= MIN(dim_calendar[FullDate]) &&
        CALCULATE(MIN(dim_calendar[FullDate])) <= MAX(dim_calendar[FullDate])
    )
)

Customer Concentration % (Top 20%) =
VAR TotalCust = [Total Customers]
VAR Top20Count = ROUNDUP(TotalCust * 0.2, 0)
VAR Top20Sales =
    CALCULATE([Total Sales], TOPN(Top20Count, ALLSELECTED(dim_customers[CustomerName]), [Total Sales]))
RETURN
    DIVIDE(Top20Sales, [Total Sales], 0)
```

---

## 5. Target / Achievement Measures

```dax
Sales Target =
[Total Sales] * 1.1     -- placeholder: replace with an actual Targets table in production

Target Achievement % =
DIVIDE([Total Sales], [Sales Target], 0)

Sales vs Target Variance =
[Total Sales] - [Sales Target]

KPI Status Icon =
SWITCH(
    TRUE(),
    [Target Achievement %] >= 1,    "🟢",
    [Target Achievement %] >= 0.85, "🟡",
    "🔴"
)
```

---

## 6. Dynamic Titles & KPI Cards

```dax
Dynamic Title - Sales Trend =
"Sales Trend: " &
    SELECTEDVALUE(dim_calendar[Year], "All Years") &
    " | Total: " & FORMAT([Total Sales], "$#,##0,K")

Dynamic Title - Selected Region =
IF(
    ISFILTERED(dim_regions[Region]),
    "Performance — " & SELECTEDVALUE(dim_regions[Region]),
    "Performance — All Regions"
)

KPI Card Label - Sales =
"Total Sales: " & FORMAT([Total Sales], "$#,##0")

KPI Card Subtext - YoY =
VAR Growth = [Sales Growth % YoY]
RETURN
    IF(Growth >= 0, "▲ " & FORMAT(Growth, "0.0%") & " YoY", "▼ " & FORMAT(ABS(Growth), "0.0%") & " YoY")
```

---

## 7. Profitability & Discount Impact Measures

```dax
Loss Making Orders =
CALCULATE([Total Orders], fact_orders[Profit] < 0)

Profit per Unit =
DIVIDE([Total Profit], [Total Quantity Sold], 0)

High Discount Sales (>20%) =
CALCULATE([Total Sales], fact_orders[Discount] > 0.2)

Discount Impact on Profit =
[Total Profit] - CALCULATE([Total Profit], fact_orders[Discount] = 0)

Sales without Discount =
CALCULATE([Total Sales], fact_orders[Discount] = 0)
```

---

## 8. Shipping / Operational Measures

```dax
Average Shipping Days =
AVERAGEX(fact_orders, DATEDIFF(RELATED(dim_calendar[FullDate]), fact_orders[ShipDate], DAY))

On-Time Shipping Rate % =
DIVIDE(
    CALCULATE([Total Orders], fact_orders[ShipMode] <> "Standard Class"),
    [Total Orders], 0
)
```

---

## Implementation Notes

- **DIVIDE() not "/"**: every ratio above uses `DIVIDE()` with a zero-fallback to avoid divide-by-zero
  errors when a slicer selection returns an empty result — a common beginner mistake reviewers look for.
- **ALLSELECTED vs ALL**: ranking measures use `ALLSELECTED` so rankings respect slicers (e.g. ranking
  within a selected Region) rather than resetting to the entire dataset.
- **Mark as Date Table**: `TOTALYTD`, `SAMEPERIODLASTYEAR`, and `DATEADD` will not work correctly unless
  `dim_calendar` is marked as the official Date Table with a continuous, gap-free date range.
- **Variables (VAR/RETURN)**: used in the more complex measures to avoid repeating expensive
  calculations and to make logic readable — this is considered DAX best practice in production models.
