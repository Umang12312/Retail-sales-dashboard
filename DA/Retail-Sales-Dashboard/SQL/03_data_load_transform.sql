-- =====================================================================
-- 03_data_load_transform.sql
-- Retail Sales Analytics Dashboard
-- Purpose: Move CLEANED data from stg_sales_raw into the normalized
--          dimension and fact tables (ETL: staging -> star schema).
--          Run this AFTER 04_data_cleaning.sql has cleaned stg_sales_raw
--          (or after loading the pre-cleaned CSV directly).
-- =====================================================================

USE retail_sales_db;

-- ---------------------------------------------------------------------
-- 1) Load dim_regions (distinct Region/State/City combinations)
-- ---------------------------------------------------------------------
INSERT INTO dim_regions (Region, State, City, Country)
SELECT DISTINCT Region, State, City, Country
FROM stg_sales_raw
WHERE Region IS NOT NULL AND State IS NOT NULL AND City IS NOT NULL
ON DUPLICATE KEY UPDATE Region = VALUES(Region);

-- ---------------------------------------------------------------------
-- 2) Load dim_customers
-- ---------------------------------------------------------------------
INSERT INTO dim_customers (CustomerID, CustomerName, Segment, RegionKey)
SELECT DISTINCT
    s.CustomerID,
    s.CustomerName,
    s.Segment,
    r.RegionKey
FROM stg_sales_raw s
JOIN dim_regions r
    ON r.Region = s.Region AND r.State = s.State AND r.City = s.City
WHERE s.CustomerID IS NOT NULL
ON DUPLICATE KEY UPDATE CustomerName = VALUES(CustomerName);

-- ---------------------------------------------------------------------
-- 3) Load dim_products
--    (UnitCost/UnitPrice are not in the raw sales feed in this project,
--     so we derive an approximate unit price from Sales/Quantity and
--     assume a representative cost margin -- in a real environment this
--     would come from a Products master file instead.)
-- ---------------------------------------------------------------------
INSERT INTO dim_products (ProductID, ProductName, Category, SubCategory, UnitCost, UnitPrice)
SELECT
    ProductID,
    ProductName,
    Category,
    SubCategory,
    ROUND(AVG(Sales / NULLIF(Quantity,0)) * 0.6, 2) AS UnitCost,   -- approx cost
    ROUND(AVG(Sales / NULLIF(Quantity,0)), 2)        AS UnitPrice
FROM stg_sales_raw
WHERE ProductID IS NOT NULL
GROUP BY ProductID, ProductName, Category, SubCategory
ON DUPLICATE KEY UPDATE UnitPrice = VALUES(UnitPrice);

-- ---------------------------------------------------------------------
-- 4) Load fact_orders
-- ---------------------------------------------------------------------
INSERT INTO fact_orders (
    OrderID, OrderDateKey, ShipDateKey, ShipMode,
    CustomerKey, ProductKey, RegionKey,
    Sales, Quantity, Discount, Profit
)
SELECT
    s.OrderID,
    CAST(DATE_FORMAT(STR_TO_DATE(s.OrderDate, '%Y-%m-%d'), '%Y%m%d') AS UNSIGNED) AS OrderDateKey,
    CASE WHEN s.ShipDate IS NULL OR s.ShipDate = '' THEN NULL
         ELSE CAST(DATE_FORMAT(STR_TO_DATE(s.ShipDate, '%Y-%m-%d'), '%Y%m%d') AS UNSIGNED)
    END AS ShipDateKey,
    s.ShipMode,
    c.CustomerKey,
    p.ProductKey,
    r.RegionKey,
    s.Sales,
    s.Quantity,
    s.Discount,
    s.Profit
FROM stg_sales_raw s
JOIN dim_customers c ON c.CustomerID = s.CustomerID
JOIN dim_products  p ON p.ProductID  = s.ProductID
JOIN dim_regions   r ON r.Region = s.Region AND r.State = s.State AND r.City = s.City
WHERE s.Quantity > 0;          -- cleaning rule: drop the negative-quantity error rows

-- ---------------------------------------------------------------------
-- Verification
-- ---------------------------------------------------------------------
SELECT 'dim_regions'   AS table_name, COUNT(*) AS row_count FROM dim_regions
UNION ALL
SELECT 'dim_customers', COUNT(*) FROM dim_customers
UNION ALL
SELECT 'dim_products',  COUNT(*) FROM dim_products
UNION ALL
SELECT 'fact_orders',   COUNT(*) FROM fact_orders;
