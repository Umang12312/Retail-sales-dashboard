-- =====================================================================
-- 04_data_cleaning.sql
-- Retail Sales Analytics Dashboard
-- Purpose: Profile and clean the raw staging data BEFORE it is loaded
--          into the star schema. This is the kind of script a Data
--          Analyst runs to document exactly what was wrong with a
--          source file and how it was fixed.
-- =====================================================================

USE retail_sales_db;

-- ---------------------------------------------------------------------
-- STEP 1: DATA PROFILING - understand what's wrong before touching data
-- ---------------------------------------------------------------------

-- 1a) Null / blank check across key columns
SELECT
    SUM(CustomerName IS NULL OR CustomerName = '')  AS missing_customer_name,
    SUM(ShipDate IS NULL OR ShipDate = '')           AS missing_ship_date,
    SUM(OrderDate IS NULL OR OrderDate = '')         AS missing_order_date,
    SUM(Quantity IS NULL)                            AS missing_quantity,
    SUM(Sales IS NULL)                               AS missing_sales
FROM stg_sales_raw;

-- 1b) Duplicate detection (exact duplicate rows on the natural key)
SELECT OrderID, ProductID, CustomerID, Sales, Quantity, COUNT(*) AS dup_count
FROM stg_sales_raw
GROUP BY OrderID, ProductID, CustomerID, Sales, Quantity
HAVING COUNT(*) > 1;

-- 1c) Invalid / negative quantities (data entry errors)
SELECT * FROM stg_sales_raw WHERE Quantity <= 0;

-- 1d) Outlier sales values using IQR method
WITH stats AS (
    SELECT
        Sales,
        NTILE(4) OVER (ORDER BY Sales) AS quartile
    FROM stg_sales_raw
),
bounds AS (
    SELECT
        MAX(CASE WHEN quartile = 1 THEN Sales END) AS q1_max,
        MIN(CASE WHEN quartile = 4 THEN Sales END) AS q4_min
    FROM stats
)
SELECT s.*
FROM stg_sales_raw s, bounds b
WHERE s.Sales > (b.q4_min - b.q1_max) * 1.5 + b.q4_min;   -- simplified IQR upper fence

-- 1e) Inconsistent text formatting (extra spaces / inconsistent casing)
SELECT DISTINCT City FROM stg_sales_raw WHERE City <> TRIM(City) OR City <> LOWER(City) AND City = UPPER(City);

-- ---------------------------------------------------------------------
-- STEP 2: CLEANING ACTIONS
-- ---------------------------------------------------------------------

-- 2a) Remove exact duplicate rows, keep the lowest row_id of each group
DELETE r1 FROM stg_sales_raw r1
JOIN stg_sales_raw r2
  ON r1.OrderID = r2.OrderID
 AND r1.ProductID = r2.ProductID
 AND r1.CustomerID = r2.CustomerID
 AND r1.Sales = r2.Sales
 AND r1.Quantity = r2.Quantity
 AND r1.row_id > r2.row_id;

-- 2b) Trim and standardize text fields (City, State casing/whitespace)
UPDATE stg_sales_raw
SET City  = TRIM(City),
    State = TRIM(State),
    Region = TRIM(Region);

-- Title-case City names that were forced to ALL CAPS (simple normalize)
UPDATE stg_sales_raw
SET City = CONCAT(UPPER(LEFT(LOWER(City),1)), SUBSTRING(LOWER(City),2))
WHERE City = UPPER(City);

-- 2c) Fill missing CustomerName using the most common name on that CustomerID
UPDATE stg_sales_raw s
JOIN (
    SELECT CustomerID, CustomerName, COUNT(*) AS freq
    FROM stg_sales_raw
    WHERE CustomerName IS NOT NULL AND CustomerName <> ''
    GROUP BY CustomerID, CustomerName
) ref ON ref.CustomerID = s.CustomerID
SET s.CustomerName = ref.CustomerName
WHERE (s.CustomerName IS NULL OR s.CustomerName = '');

-- 2d) Fix missing ShipDate: estimate as OrderDate + average ship delay (4 days)
UPDATE stg_sales_raw
SET ShipDate = DATE_ADD(STR_TO_DATE(OrderDate, '%Y-%m-%d'), INTERVAL 4 DAY)
WHERE ShipDate IS NULL OR ShipDate = '';

-- 2e) Flag (do not silently delete) negative-quantity rows for review;
--     the load script in 03_data_load_transform.sql excludes them.
--     In production you'd route these to a data-quality exceptions table.
CREATE TABLE IF NOT EXISTS stg_data_quality_exceptions AS
SELECT *, 'Negative Quantity' AS exception_reason
FROM stg_sales_raw
WHERE Quantity <= 0;

-- 2f) Cap extreme outlier Sales values at the 99th percentile (winsorize)
--     instead of deleting them, to avoid losing real high-value orders.
SET @p99 = (
    SELECT Sales FROM (
        SELECT Sales, PERCENT_RANK() OVER (ORDER BY Sales) AS pct
        FROM stg_sales_raw
    ) t WHERE pct >= 0.99 ORDER BY pct LIMIT 1
);

UPDATE stg_sales_raw
SET Sales = @p99
WHERE Sales > @p99;

-- 2g) Standardize data types: ensure OrderDate/ShipDate are valid dates
DELETE FROM stg_sales_raw
WHERE STR_TO_DATE(OrderDate, '%Y-%m-%d') IS NULL;

-- ---------------------------------------------------------------------
-- STEP 3: POST-CLEAN VALIDATION
-- ---------------------------------------------------------------------
SELECT
    SUM(CustomerName IS NULL OR CustomerName = '')  AS missing_customer_name,
    SUM(ShipDate IS NULL OR ShipDate = '')           AS missing_ship_date,
    SUM(Quantity <= 0)                               AS bad_quantity
FROM stg_sales_raw;

-- =====================================================================
-- NOTE ON POWER QUERY EQUIVALENT CLEANING (for the Power BI side):
--   - Remove Duplicates: Home > Remove Rows > Remove Duplicates (by
--     OrderID + ProductID + CustomerID + Sales + Quantity)
--   - Missing CustomerName: Transform > Fill Down or merge with a
--     CustomerID lookup table
--   - Missing ShipDate: Add Column > Custom Column =
--     if [ShipDate] = null then Date.AddDays([OrderDate], 4) else [ShipDate]
--   - Wrong data types: Transform > Data Type > Date / Decimal Number
--   - Outliers: Add a conditional column flag, or filter using
--     Table.Sort + percentile cutoff calculated in DAX/M
--   - Trim/Clean text: Transform > Format > Trim / Clean / Capitalize Each Word
-- =====================================================================
