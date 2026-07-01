# Dashboard Design Guide — Retail Sales Analytics

## Visual Theme

- **Palette**: Corporate Blue & Dark-Gray
  - Primary: `#1F4E79` (deep corporate blue)
  - Secondary: `#2E75B6` (mid blue, used for trend lines/bars)
  - Accent (positive): `#2CA58D` (teal-green for growth/profit)
  - Accent (negative): `#C0392B` (muted red for losses, used sparingly)
  - Background: `#F4F6F8` (off-white canvas)
  - Text/Headers: `#2D2D2D` (dark gray, not pure black)
  - Card backgrounds: `#FFFFFF` with a 1px `#E0E3E8` border, subtle drop shadow
- **Typography**: Segoe UI (Power BI default) — Title 20pt Bold, KPI numbers 28–32pt Bold,
  axis/labels 9–10pt Regular
- **Spacing**: 8px grid; consistent 16px gutters between visuals; KPI cards aligned to a top strip
- **Icons**: simple line icons (16–20px) next to KPI card titles for quick scanning

## Global Navigation

A persistent left-rail or top navigation bar with 4 buttons (Executive Summary, Sales Analysis,
Customer Analysis, Profit Analysis), built with Power BI **Buttons + Bookmarks**, plus a consistent
top-right filter panel for Date Range, Region, Category, Segment.

---

## Page 1 — Executive Summary

**Purpose**: 5-second answer to "how is the business doing right now?" for leadership.

```
┌─────────────────────────────────────────────────────────────────────┐
│  [Logo]  RETAIL SALES ANALYTICS          [Date][Region][Category ▾]  │
├─────────────────────────────────────────────────────────────────────┤
│ ┌──────────┐ ┌──────────┐ ┌──────────┐ ┌──────────┐ ┌──────────┐   │
│ │TotalSales│ │TotalProfit│ │  Orders  │ │ Customers│ │ Margin % │   │
│ │  $2.4M   │ │  $480K   │ │  5,000   │ │   800    │ │  19.8%   │   │
│ │ ▲ 12% YoY│ │ ▲ 8% YoY │ │ ▲ 5% YoY │ │ ▲ 3% YoY │ │ ▼ 1.2pt  │   │
│ └──────────┘ └──────────┘ └──────────┘ └──────────┘ └──────────┘   │
├───────────────────────────────┬───────────────────────────────────┤
│  Sales & Profit Trend (Line)  │   Monthly Growth % (Area/Column)   │
│  [line chart, 2021-2024]      │   [waterfall or column chart]      │
├───────────────────────────────┼───────────────────────────────────┤
│  Sales by Region (Map)        │   Sales by Category (Donut)        │
└───────────────────────────────┴───────────────────────────────────┘
```

**Visuals**: 5 KPI Cards (Total Sales, Total Profit, Orders, Customers, Profit Margin %) with
dynamic YoY subtext; combo Line+Column chart for Sales & Profit trend; Filled Map for regional sales;
Donut chart for category split; Waterfall for monthly growth contribution.

---

## Page 2 — Sales Analysis

**Purpose**: where is revenue coming from, and what's driving/dragging it.

```
┌─────────────────────────────────────────────────────────────────────┐
│ Sales by Region (Bar) │ Sales by Category/Sub-Category (Treemap)    │
├────────────────────────┼──────────────────────────────────────────┤
│ Top 10 Products (Bar)  │ Bottom 10 Products (Bar, red accent)       │
├────────────────────────┴──────────────────────────────────────────┤
│           Discount Band vs Profit Margin (Clustered Column)         │
└─────────────────────────────────────────────────────────────────────┘
```

**Visuals**: Clustered bar (Region), Treemap (Category → Sub-Category drill), two ranked bar charts
(Top/Bottom products with conditional color formatting), clustered column for discount-band impact.
Drillthrough enabled from any Category bar → Page 2 filtered to that category's sub-categories.

---

## Page 3 — Customer Analysis

**Purpose**: who buys, how often, and how much they're worth.

```
┌─────────────────────────────────────────────────────────────────────┐
│ Customers by Segment (Donut) │ Repeat vs One-Time (Donut)           │
├───────────────────────────────┼─────────────────────────────────────┤
│ Top 10 Customers by CLV (Bar) │ Customer Distribution by Region (Map)│
├────────────────────────────────────────────────────────────────────┤
│        Pareto Curve — Cumulative Revenue % by Customer Rank          │
│        (Line + Column combo, secondary axis at 80%)                  │
└─────────────────────────────────────────────────────────────────────┘
```

**Visuals**: Donut (Segment mix), Donut (Repeat vs One-Time using the DAX repeat-customer measure),
ranked bar (Top 10 CLV), Map (customer density by region/city), combo chart for Pareto/80-20 analysis
with a reference line at the 80% mark.

---

## Page 4 — Profit Analysis

**Purpose**: where the company makes (and loses) money.

```
┌─────────────────────────────────────────────────────────────────────┐
│ Profit by Region (Bar)        │ Profit by Product (Scatter:          │
│                                │ Sales x Profit, bubble = Quantity)   │
├────────────────────────────────┼─────────────────────────────────────┤
│ Loss-Making Products (Table,   │ Discount % vs Profit Margin          │
│ conditional red formatting)    │ (Scatter or Ribbon chart)            │
├────────────────────────────────┴─────────────────────────────────────┤
│         Profit Heatmap — Category (rows) x Month (columns)            │
│         (Matrix visual with conditional formatting / color scale)     │
└─────────────────────────────────────────────────────────────────────┘
```

**Visuals**: Bar (Profit by Region), Scatter plot (Sales vs Profit, bubble size = Quantity, color =
Category) to spot high-sales-low-profit products at a glance, Table with conditional formatting for
loss-making SKUs, Matrix heatmap (Category × Month, color scale red→green) for seasonal profitability.

---

## Visual Type Reference

| Visual | Used For |
|---|---|
| Card / Multi-row Card | KPIs: Sales, Profit, Orders, Customers, Margin % |
| Line Chart | Sales/Profit trend over time |
| Area Chart | Cumulative running total |
| Clustered Bar/Column | Regional, category, top/bottom N comparisons |
| Treemap | Category → Sub-Category hierarchy + size by sales |
| Filled Map | Geographic sales/customer distribution |
| Scatter Plot | Sales vs Profit relationship, outlier detection |
| Matrix | Category × Month profit heatmap, drill-down tables |
| Waterfall | Monthly growth contribution |
| Ribbon Chart | Rank changes over time (e.g. category leadership by month) |
| Donut Chart | Composition: segment mix, category mix |
| Gauge | Target Achievement % |
| Tooltips (report-page) | Rich hover detail (mini trend + KPIs) on hover |
| Bookmarks | Navigation buttons, reset-filters button, view toggles |
| Drillthrough | Category bar → Sub-Category detail page; Customer bar → Customer detail page |

## Power BI Optimization Best Practices Applied

1. Import mode over DirectQuery for this dataset size (~10K rows) — far faster visuals.
2. Star schema instead of one flat table — smaller model, faster DAX.
3. Disabled auto date/time (File → Options → Data Load) since a custom `dim_calendar` is used instead.
4. Aggregations pre-computed in SQL views (`vw_monthly_sales_summary`) where possible to reduce
   on-the-fly DAX computation for heavy visuals.
5. Limited use of high-cardinality slicers (CustomerName) — used a search-enabled slicer instead of a
   default list to avoid rendering 800 checkboxes.
6. Used `ALLSELECTED` instead of `ALL` in ranking measures to respect report-level filters.
7. Turned off interactions between KPI cards and other visuals (Format → Edit Interactions) so clicking
   a card doesn't cross-filter itself.
8. Reduced visual count per page (max 6) to keep render time low and the page readable.
