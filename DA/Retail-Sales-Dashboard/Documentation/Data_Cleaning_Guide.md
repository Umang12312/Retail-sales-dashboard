# Data Cleaning Guide — Retail Sales Analytics Dashboard

This project ships with **two versions of the dataset** on purpose:

- `Dataset/superstore_sales_raw.csv` — intentionally dirty (mirrors real-world messy exports)
- `Dataset/superstore_sales_clean.csv` — the cleaned, analysis-ready version

This lets you actually practice and demonstrate the cleaning process end-to-end instead of just
reading about it. The issues injected into the raw file, and how each is resolved, are documented below.

## Issues Present in the Raw File

| Issue | Approx. Volume | Why It Matters |
|---|---|---|
| Missing `CustomerName` | 25 rows | Breaks customer-level grouping/joins |
| Missing `ShipDate` | 15 rows | Breaks shipping-performance KPIs |
| Exact duplicate rows | 20 rows | Inflates Total Sales / Total Orders |
| Negative `Quantity` | 8 rows | Data-entry errors that would corrupt SUM aggregations |
| Extreme outlier `Sales` values | 3 rows | Skews averages and distorts trend charts |
| Inconsistent text casing/whitespace in `City` | 30 rows | Breaks GROUP BY and map visual matching |

## Cleaning in SQL (`SQL/04_data_cleaning.sql`)

1. **Profile first, fix second** — every cleaning script should start with `SELECT` queries that
   *measure* the problem (counts of nulls, duplicates, outliers) before any `UPDATE`/`DELETE` runs.
   This creates an auditable before/after record.
2. **Duplicates**: removed using a self-join on the natural key (`OrderID + ProductID + CustomerID +
   Sales + Quantity`), keeping the lowest `row_id` of each duplicate group.
3. **Missing `CustomerName`**: backfilled by looking up the most frequent name already on file for that
   `CustomerID`, rather than dropping the row — preserves the transaction for revenue totals.
4. **Missing `ShipDate`**: estimated as `OrderDate + 4 days` (the dataset's average shipping delay) — a
   defensible imputation strategy that's clearly documented rather than silently guessed.
5. **Negative `Quantity`**: NOT silently deleted. Flagged into a `stg_data_quality_exceptions` table for
   review, and excluded from the load into `fact_orders` via a `WHERE Quantity > 0` filter — this keeps
   a clean audit trail of *what* was excluded and *why*.
6. **Outliers**: capped (winsorized) at the 99th percentile rather than deleted, to avoid losing
   genuinely high-value orders while preventing one extreme value from distorting averages and charts.
7. **Text standardization**: `TRIM()` removes leading/trailing whitespace; a case-normalization step
   converts all-caps city names to proper case so `GROUP BY City` doesn't treat `"DALLAS"` and
   `"Dallas"` as two different cities.
8. **Type/format validation**: rows where `OrderDate` can't be parsed as a valid date are removed,
   since a fact table cannot have a null/invalid date key.

## Cleaning in Power Query (Power BI side)

The same logic translated into the Power Query M editor, used when cleaning is done inside Power BI
instead of (or in addition to) SQL:

| Step | Power Query Action |
|---|---|
| Remove duplicates | `Home → Remove Rows → Remove Duplicates`, on the OrderID+ProductID+CustomerID+Sales+Quantity columns |
| Fill missing CustomerName | `Transform → Fill Down`, or `Merge Queries` against a Customer lookup table |
| Fill missing ShipDate | Custom Column: `if [ShipDate] = null then Date.AddDays([OrderDate], 4) else [ShipDate]` |
| Fix data types | `Transform → Data Type` → set OrderDate/ShipDate to Date, Sales/Profit to Decimal Number, Quantity to Whole Number |
| Remove negative quantities | `Home → Reduce Rows → Remove Rows → Remove Errors`, or a filter `Quantity > 0` |
| Handle outliers | Add a Conditional Column flag (`Sales > [99th percentile threshold]`), then filter or cap |
| Trim/clean text | `Transform → Format → Trim`, `Transform → Format → Clean`, `Transform → Format → Capitalize Each Word` |
| Standardize casing | `Transform → Format → lowercase` then `Capitalize Each Word` for consistent City names |

## Why Document Cleaning at All

A portfolio project that just shows a polished dashboard looks like a tutorial. A portfolio project that
shows **the messy input, the documented cleaning logic, and the clean output** demonstrates the actual
skill hiring managers are testing for in a Data Analyst interview: judgment about *how* to handle bad
data, not just the ability to build charts on data that was already perfect.
