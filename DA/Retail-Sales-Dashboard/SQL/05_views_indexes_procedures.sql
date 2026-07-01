-- =====================================================================
-- 05_views_indexes_procedures.sql
-- Retail Sales Analytics Dashboard
-- Purpose: Performance objects (indexes) + reusable views + stored
--          procedures that mirror real BI-team deliverables, so Power BI
--          (and any other BI tool) can connect to clean, pre-aggregated
--          objects instead of querying the fact table from scratch.
-- =====================================================================

USE retail_sales_db;

-- ---------------------------------------------------------------------
-- INDEXES (speed up the joins/filters the dashboard will run constantly)
-- ---------------------------------------------------------------------
CREATE INDEX idx_fact_orderdate ON fact_orders(OrderDateKey);
CREATE INDEX idx_fact_customer  ON fact_orders(CustomerKey);
CREATE INDEX idx_fact_product   ON fact_orders(ProductKey);
CREATE INDEX idx_fact_region    ON fact_orders(RegionKey);
CREATE INDEX idx_fact_orderid   ON fact_orders(OrderID);

CREATE INDEX idx_products_category ON dim_products(Category, SubCategory);
CREATE INDEX idx_customers_segment ON dim_customers(Segment);
CREATE INDEX idx_calendar_year_month ON dim_calendar(Year, Month);

-- ---------------------------------------------------------------------
-- VIEW 1: vw_sales_full
-- A flattened, denormalized "one big table" view -- this is what most
-- BI tools (Power BI included) actually want to connect to so they
-- don't have to resolve 5-table joins for every visual.
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_sales_full AS
SELECT
    f.OrderLineKey,
    f.OrderID,
    cal_o.FullDate          AS OrderDate,
    cal_s.FullDate           AS ShipDate,
    DATEDIFF(cal_s.FullDate, cal_o.FullDate) AS ShippingDays,
    f.ShipMode,
    c.CustomerID,
    c.CustomerName,
    c.Segment,
    r.Region,
    r.State,
    r.City,
    r.Country,
    p.ProductID,
    p.ProductName,
    p.Category,
    p.SubCategory,
    f.Sales,
    f.Quantity,
    f.Discount,
    f.Profit,
    ROUND(f.Profit / NULLIF(f.Sales,0), 4) AS ProfitMargin,
    cal_o.Year               AS OrderYear,
    cal_o.Month               AS OrderMonth,
    cal_o.MonthName            AS OrderMonthName,
    cal_o.MonthYear             AS OrderMonthYear,
    cal_o.Quarter                AS OrderQuarter
FROM fact_orders f
JOIN dim_customers c ON c.CustomerKey = f.CustomerKey
JOIN dim_products  p ON p.ProductKey  = f.ProductKey
JOIN dim_regions   r ON r.RegionKey   = f.RegionKey
JOIN dim_calendar cal_o ON cal_o.DateKey = f.OrderDateKey
LEFT JOIN dim_calendar cal_s ON cal_s.DateKey = f.ShipDateKey;

-- ---------------------------------------------------------------------
-- VIEW 2: vw_monthly_sales_summary
-- Pre-aggregated monthly KPIs - powers the Executive Summary dashboard.
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_monthly_sales_summary AS
SELECT
    cal.Year,
    cal.Month,
    cal.MonthName,
    cal.MonthYear,
    COUNT(DISTINCT f.OrderID)        AS TotalOrders,
    SUM(f.Sales)                     AS TotalSales,
    SUM(f.Profit)                    AS TotalProfit,
    ROUND(SUM(f.Profit) / NULLIF(SUM(f.Sales),0), 4) AS ProfitMargin,
    COUNT(DISTINCT f.CustomerKey)    AS UniqueCustomers,
    ROUND(SUM(f.Sales) / NULLIF(COUNT(DISTINCT f.OrderID),0), 2) AS AvgOrderValue
FROM fact_orders f
JOIN dim_calendar cal ON cal.DateKey = f.OrderDateKey
GROUP BY cal.Year, cal.Month, cal.MonthName, cal.MonthYear;

-- ---------------------------------------------------------------------
-- VIEW 3: vw_customer_summary
-- Per-customer lifetime metrics - powers the Customer Analysis dashboard.
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_customer_summary AS
SELECT
    c.CustomerID,
    c.CustomerName,
    c.Segment,
    r.Region,
    COUNT(DISTINCT f.OrderID)         AS TotalOrders,
    SUM(f.Sales)                      AS LifetimeSales,
    SUM(f.Profit)                     AS LifetimeProfit,
    ROUND(SUM(f.Sales) / NULLIF(COUNT(DISTINCT f.OrderID),0), 2) AS AvgOrderValue,
    MIN(cal.FullDate)                 AS FirstOrderDate,
    MAX(cal.FullDate)                 AS LastOrderDate,
    CASE WHEN COUNT(DISTINCT f.OrderID) > 1 THEN 'Repeat Customer' ELSE 'One-Time Customer' END AS CustomerType
FROM fact_orders f
JOIN dim_customers c ON c.CustomerKey = f.CustomerKey
JOIN dim_regions r ON r.RegionKey = c.RegionKey
JOIN dim_calendar cal ON cal.DateKey = f.OrderDateKey
GROUP BY c.CustomerID, c.CustomerName, c.Segment, r.Region;

-- ---------------------------------------------------------------------
-- VIEW 4: vw_product_performance
-- Per-product profitability - powers Profit Analysis dashboard.
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_product_performance AS
SELECT
    p.ProductID,
    p.ProductName,
    p.Category,
    p.SubCategory,
    SUM(f.Sales)    AS TotalSales,
    SUM(f.Profit)   AS TotalProfit,
    SUM(f.Quantity) AS TotalUnitsSold,
    ROUND(SUM(f.Profit) / NULLIF(SUM(f.Sales),0), 4) AS ProfitMargin,
    ROUND(AVG(f.Discount), 4) AS AvgDiscount,
    RANK() OVER (ORDER BY SUM(f.Sales) DESC) AS SalesRank,
    RANK() OVER (ORDER BY SUM(f.Profit) DESC) AS ProfitRank
FROM fact_orders f
JOIN dim_products p ON p.ProductKey = f.ProductKey
GROUP BY p.ProductID, p.ProductName, p.Category, p.SubCategory;

-- ---------------------------------------------------------------------
-- STORED PROCEDURE 1: sp_sales_by_date_range
-- Returns sales KPIs for any date range -- useful for drillthrough /
-- ad-hoc reporting requests from stakeholders.
-- ---------------------------------------------------------------------
DELIMITER //
CREATE PROCEDURE sp_sales_by_date_range(
    IN p_start_date DATE,
    IN p_end_date   DATE
)
BEGIN
    SELECT
        COUNT(DISTINCT f.OrderID)  AS TotalOrders,
        SUM(f.Sales)               AS TotalSales,
        SUM(f.Profit)              AS TotalProfit,
        ROUND(SUM(f.Profit)/NULLIF(SUM(f.Sales),0),4) AS ProfitMargin,
        COUNT(DISTINCT f.CustomerKey) AS UniqueCustomers
    FROM fact_orders f
    JOIN dim_calendar cal ON cal.DateKey = f.OrderDateKey
    WHERE cal.FullDate BETWEEN p_start_date AND p_end_date;
END //
DELIMITER ;

-- Example call:
-- CALL sp_sales_by_date_range('2024-01-01', '2024-03-31');

-- ---------------------------------------------------------------------
-- STORED PROCEDURE 2: sp_top_n_customers
-- Returns the top N customers by sales within an optional region filter.
-- ---------------------------------------------------------------------
DELIMITER //
CREATE PROCEDURE sp_top_n_customers(
    IN p_top_n INT,
    IN p_region VARCHAR(30)
)
BEGIN
    SELECT
        c.CustomerName,
        r.Region,
        SUM(f.Sales) AS TotalSales,
        SUM(f.Profit) AS TotalProfit
    FROM fact_orders f
    JOIN dim_customers c ON c.CustomerKey = f.CustomerKey
    JOIN dim_regions r ON r.RegionKey = c.RegionKey
    WHERE p_region IS NULL OR r.Region = p_region
    GROUP BY c.CustomerName, r.Region
    ORDER BY TotalSales DESC
    LIMIT p_top_n;
END //
DELIMITER ;

-- Example call:
-- CALL sp_top_n_customers(10, NULL);          -- top 10 overall
-- CALL sp_top_n_customers(10, 'West');         -- top 10 in West region
