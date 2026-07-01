-- =====================================================================
-- 06_analytical_queries.sql
-- Retail Sales Analytics Dashboard
-- Purpose: Portfolio-grade analytical SQL -- the queries that get asked
--          about in Data Analyst interviews. Each query is documented
--          with its business purpose.
-- =====================================================================

USE retail_sales_db;

-- =====================================================================
-- Q1. MONTHLY REVENUE TREND
-- Business purpose: track top-line revenue trajectory over time.
-- =====================================================================
SELECT
    cal.Year,
    cal.MonthName,
    cal.MonthYear,
    SUM(f.Sales) AS MonthlySales
FROM fact_orders f
JOIN dim_calendar cal ON cal.DateKey = f.OrderDateKey
GROUP BY cal.Year, cal.Month, cal.MonthName, cal.MonthYear
ORDER BY cal.Year, cal.Month;


-- =====================================================================
-- Q2. RUNNING TOTAL OF SALES (cumulative revenue, window function)
-- Business purpose: shows cumulative growth trajectory toward annual
-- targets; powers a running-total line chart.
-- =====================================================================
WITH monthly AS (
    SELECT cal.Year, cal.Month, cal.MonthYear, SUM(f.Sales) AS MonthlySales
    FROM fact_orders f
    JOIN dim_calendar cal ON cal.DateKey = f.OrderDateKey
    GROUP BY cal.Year, cal.Month, cal.MonthYear
)
SELECT
    Year, Month, MonthYear, MonthlySales,
    SUM(MonthlySales) OVER (ORDER BY Year, Month) AS RunningTotalSales
FROM monthly
ORDER BY Year, Month;


-- =====================================================================
-- Q3. ROLLING 3-MONTH AVERAGE SALES (moving average, window function)
-- Business purpose: smooths month-to-month noise to reveal the
-- underlying sales trend for forecasting conversations.
-- =====================================================================
WITH monthly AS (
    SELECT cal.Year, cal.Month, cal.MonthYear, SUM(f.Sales) AS MonthlySales
    FROM fact_orders f
    JOIN dim_calendar cal ON cal.DateKey = f.OrderDateKey
    GROUP BY cal.Year, cal.Month, cal.MonthYear
)
SELECT
    Year, Month, MonthYear, MonthlySales,
    ROUND(AVG(MonthlySales) OVER (
        ORDER BY Year, Month
        ROWS BETWEEN 2 PRECEDING AND CURRENT ROW
    ), 2) AS Rolling3MonthAvg
FROM monthly
ORDER BY Year, Month;


-- =====================================================================
-- Q4. YEAR-OVER-YEAR (YoY) SALES GROWTH %
-- Business purpose: the single most-requested executive metric --
-- "are we growing vs. last year?"
-- =====================================================================
WITH yearly AS (
    SELECT cal.Year, SUM(f.Sales) AS YearlySales
    FROM fact_orders f
    JOIN dim_calendar cal ON cal.DateKey = f.OrderDateKey
    GROUP BY cal.Year
)
SELECT
    Year,
    YearlySales,
    LAG(YearlySales) OVER (ORDER BY Year)              AS PriorYearSales,
    ROUND(
      (YearlySales - LAG(YearlySales) OVER (ORDER BY Year))
      / NULLIF(LAG(YearlySales) OVER (ORDER BY Year),0) * 100, 2
    ) AS YoY_Growth_Pct
FROM yearly
ORDER BY Year;


-- =====================================================================
-- Q5. TOP 10 CUSTOMERS BY SALES (ranking, window function)
-- Business purpose: identify the highest-value accounts for the sales
-- team to prioritize / protect.
-- =====================================================================
SELECT *
FROM (
    SELECT
        c.CustomerName,
        r.Region,
        SUM(f.Sales) AS TotalSales,
        RANK() OVER (ORDER BY SUM(f.Sales) DESC) AS SalesRank
    FROM fact_orders f
    JOIN dim_customers c ON c.CustomerKey = f.CustomerKey
    JOIN dim_regions r ON r.RegionKey = c.RegionKey
    GROUP BY c.CustomerName, r.Region
) ranked
WHERE SalesRank <= 10
ORDER BY SalesRank;


-- =====================================================================
-- Q6. BOTTOM 10 PRODUCTS BY SALES
-- Business purpose: surface underperforming SKUs that may be candidates
-- for discontinuation or repricing.
-- =====================================================================
SELECT
    p.ProductName, p.Category, p.SubCategory,
    SUM(f.Sales) AS TotalSales,
    SUM(f.Profit) AS TotalProfit
FROM fact_orders f
JOIN dim_products p ON p.ProductKey = f.ProductKey
GROUP BY p.ProductName, p.Category, p.SubCategory
ORDER BY TotalSales ASC
LIMIT 10;


-- =====================================================================
-- Q7. MOST PROFITABLE CATEGORIES (GROUP BY + HAVING)
-- Business purpose: which product categories should get more marketing
-- / inventory investment based on margin, not just revenue.
-- =====================================================================
SELECT
    p.Category,
    SUM(f.Sales)  AS TotalSales,
    SUM(f.Profit) AS TotalProfit,
    ROUND(SUM(f.Profit) / NULLIF(SUM(f.Sales),0) * 100, 2) AS ProfitMarginPct
FROM fact_orders f
JOIN dim_products p ON p.ProductKey = f.ProductKey
GROUP BY p.Category
HAVING SUM(f.Sales) > 10000
ORDER BY ProfitMarginPct DESC;


-- =====================================================================
-- Q8. REGIONAL PERFORMANCE (JOIN + GROUP BY + CASE)
-- Business purpose: regional scorecard with a plain-English performance
-- tier for quick executive scanning.
-- =====================================================================
SELECT
    r.Region,
    SUM(f.Sales)  AS TotalSales,
    SUM(f.Profit) AS TotalProfit,
    ROUND(SUM(f.Profit)/NULLIF(SUM(f.Sales),0)*100,2) AS ProfitMarginPct,
    CASE
        WHEN SUM(f.Sales) >= 600000 THEN 'High Performing'
        WHEN SUM(f.Sales) >= 300000 THEN 'Average Performing'
        ELSE 'Needs Attention'
    END AS PerformanceTier
FROM fact_orders f
JOIN dim_regions r ON r.RegionKey = f.RegionKey
GROUP BY r.Region
ORDER BY TotalSales DESC;


-- =====================================================================
-- Q9. CUSTOMER LIFETIME VALUE (CLV)
-- Business purpose: total historical profit generated per customer --
-- foundational metric for retention / loyalty program prioritization.
-- =====================================================================
SELECT
    c.CustomerName,
    c.Segment,
    COUNT(DISTINCT f.OrderID)  AS TotalOrders,
    SUM(f.Sales)                AS LifetimeSales,
    SUM(f.Profit)                AS LifetimeValue,
    ROUND(SUM(f.Sales) / NULLIF(COUNT(DISTINCT f.OrderID),0),2) AS AvgOrderValue
FROM fact_orders f
JOIN dim_customers c ON c.CustomerKey = f.CustomerKey
GROUP BY c.CustomerName, c.Segment
ORDER BY LifetimeValue DESC
LIMIT 20;


-- =====================================================================
-- Q10. AVERAGE ORDER VALUE (AOV) BY SEGMENT
-- Business purpose: compares spending behavior across Consumer,
-- Corporate, Home Office segments.
-- =====================================================================
SELECT
    c.Segment,
    COUNT(DISTINCT f.OrderID) AS TotalOrders,
    SUM(f.Sales)               AS TotalSales,
    ROUND(SUM(f.Sales)/NULLIF(COUNT(DISTINCT f.OrderID),0),2) AS AvgOrderValue
FROM fact_orders f
JOIN dim_customers c ON c.CustomerKey = f.CustomerKey
GROUP BY c.Segment
ORDER BY AvgOrderValue DESC;


-- =====================================================================
-- Q11. REPEAT CUSTOMERS vs ONE-TIME CUSTOMERS
-- Business purpose: customer retention health check; repeat customers
-- are typically far more profitable to retain than acquiring new ones.
-- =====================================================================
WITH customer_orders AS (
    SELECT CustomerKey, COUNT(DISTINCT OrderID) AS OrderCount
    FROM fact_orders
    GROUP BY CustomerKey
)
SELECT
    CASE WHEN OrderCount > 1 THEN 'Repeat Customer' ELSE 'One-Time Customer' END AS CustomerType,
    COUNT(*) AS NumberOfCustomers,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2) AS PctOfCustomers
FROM customer_orders
GROUP BY CustomerType;


-- =====================================================================
-- Q12. PARETO ANALYSIS -- DO 20% OF CUSTOMERS DRIVE 80% OF REVENUE?
-- Business purpose: classic 80/20 concentration-risk analysis using
-- window functions to build a cumulative revenue curve.
-- =====================================================================
WITH customer_sales AS (
    SELECT c.CustomerID, c.CustomerName, SUM(f.Sales) AS TotalSales
    FROM fact_orders f
    JOIN dim_customers c ON c.CustomerKey = f.CustomerKey
    GROUP BY c.CustomerID, c.CustomerName
),
ranked AS (
    SELECT
        CustomerID, CustomerName, TotalSales,
        SUM(TotalSales) OVER (ORDER BY TotalSales DESC) AS RunningSales,
        SUM(TotalSales) OVER ()                          AS GrandTotalSales,
        ROW_NUMBER() OVER (ORDER BY TotalSales DESC)      AS CustomerRank,
        COUNT(*) OVER ()                                   AS TotalCustomers
    FROM customer_sales
)
SELECT
    CustomerRank, CustomerName, TotalSales,
    ROUND(RunningSales / GrandTotalSales * 100, 2)         AS CumulativeRevenuePct,
    ROUND(CustomerRank * 100.0 / TotalCustomers, 2)          AS CumulativeCustomerPct
FROM ranked
ORDER BY CustomerRank;


-- =====================================================================
-- Q13. DISCOUNT vs PROFIT IMPACT
-- Business purpose: quantify whether heavier discounting is eroding
-- margin -- directly supports the "stop over-discounting" insight.
-- =====================================================================
SELECT
    CASE
        WHEN f.Discount = 0          THEN '0% (No Discount)'
        WHEN f.Discount <= 0.10      THEN '1-10%'
        WHEN f.Discount <= 0.20      THEN '11-20%'
        WHEN f.Discount <= 0.30      THEN '21-30%'
        ELSE '30%+'
    END AS DiscountBand,
    COUNT(*)                                 AS NumOrders,
    SUM(f.Sales)                             AS TotalSales,
    SUM(f.Profit)                            AS TotalProfit,
    ROUND(SUM(f.Profit)/NULLIF(SUM(f.Sales),0)*100,2) AS ProfitMarginPct
FROM fact_orders f
GROUP BY DiscountBand
ORDER BY DiscountBand;


-- =====================================================================
-- Q14. INVENTORY-STYLE ANALYSIS -- UNITS SOLD & SELL-THROUGH BY SUBCATEGORY
-- Business purpose: approximates inventory movement analysis even
-- without a true stock table, using quantity sold as a proxy demand
-- signal for replenishment planning.
-- =====================================================================
SELECT
    p.Category,
    p.SubCategory,
    SUM(f.Quantity)                              AS TotalUnitsSold,
    COUNT(DISTINCT f.OrderID)                    AS OrdersContaining,
    ROUND(SUM(f.Quantity) / COUNT(DISTINCT f.OrderID), 2) AS AvgUnitsPerOrder,
    RANK() OVER (ORDER BY SUM(f.Quantity) DESC)  AS DemandRank
FROM fact_orders f
JOIN dim_products p ON p.ProductKey = f.ProductKey
GROUP BY p.Category, p.SubCategory
ORDER BY DemandRank;


-- =====================================================================
-- Q15. NEW vs RETURNING CUSTOMERS PER MONTH (customer cohort signal)
-- Business purpose: tracks acquisition vs. retention mix month to month.
-- =====================================================================
WITH first_purchase AS (
    SELECT CustomerKey, MIN(cal.FullDate) AS FirstOrderDate
    FROM fact_orders f
    JOIN dim_calendar cal ON cal.DateKey = f.OrderDateKey
    GROUP BY CustomerKey
),
orders_with_flag AS (
    SELECT
        f.OrderID, f.CustomerKey, cal.FullDate, cal.MonthYear, cal.Year, cal.Month,
        CASE WHEN cal.FullDate = fp.FirstOrderDate THEN 'New' ELSE 'Returning' END AS CustomerStatus
    FROM fact_orders f
    JOIN dim_calendar cal ON cal.DateKey = f.OrderDateKey
    JOIN first_purchase fp ON fp.CustomerKey = f.CustomerKey
)
SELECT
    Year, Month, MonthYear,
    COUNT(DISTINCT CASE WHEN CustomerStatus = 'New' THEN CustomerKey END)        AS NewCustomers,
    COUNT(DISTINCT CASE WHEN CustomerStatus = 'Returning' THEN CustomerKey END)  AS ReturningCustomers
FROM orders_with_flag
GROUP BY Year, Month, MonthYear
ORDER BY Year, Month;


-- =====================================================================
-- Q16. TOP PRODUCT PER REGION (window function: PARTITION BY)
-- Business purpose: localized merchandising -- what sells best where.
-- =====================================================================
WITH region_product_sales AS (
    SELECT
        r.Region, p.ProductName,
        SUM(f.Sales) AS TotalSales,
        RANK() OVER (PARTITION BY r.Region ORDER BY SUM(f.Sales) DESC) AS RankInRegion
    FROM fact_orders f
    JOIN dim_regions r ON r.RegionKey = f.RegionKey
    JOIN dim_products p ON p.ProductKey = f.ProductKey
    GROUP BY r.Region, p.ProductName
)
SELECT Region, ProductName, TotalSales
FROM region_product_sales
WHERE RankInRegion = 1
ORDER BY Region;


-- =====================================================================
-- Q17. SHIPPING PERFORMANCE BY SHIP MODE
-- Business purpose: operational KPI -- average fulfillment time and its
-- relationship with order value.
-- =====================================================================
SELECT
    f.ShipMode,
    COUNT(DISTINCT f.OrderID)                                  AS TotalOrders,
    ROUND(AVG(DATEDIFF(cal_s.FullDate, cal_o.FullDate)), 2)    AS AvgShippingDays,
    SUM(f.Sales)                                                AS TotalSales
FROM fact_orders f
JOIN dim_calendar cal_o ON cal_o.DateKey = f.OrderDateKey
JOIN dim_calendar cal_s ON cal_s.DateKey = f.ShipDateKey
GROUP BY f.ShipMode
ORDER BY AvgShippingDays;


-- =====================================================================
-- Q18. LOSS-MAKING PRODUCTS (negative profit)
-- Business purpose: immediate action list for pricing/discount review.
-- =====================================================================
SELECT
    p.ProductName, p.Category, p.SubCategory,
    SUM(f.Sales) AS TotalSales,
    SUM(f.Profit) AS TotalProfit,
    ROUND(AVG(f.Discount)*100,1) AS AvgDiscountPct
FROM fact_orders f
JOIN dim_products p ON p.ProductKey = f.ProductKey
GROUP BY p.ProductName, p.Category, p.SubCategory
HAVING SUM(f.Profit) < 0
ORDER BY TotalProfit ASC;
