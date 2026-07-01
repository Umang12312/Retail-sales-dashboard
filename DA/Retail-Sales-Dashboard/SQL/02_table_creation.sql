-- =====================================================================
-- 02_table_creation.sql
-- Retail Sales Analytics Dashboard
-- Purpose: Create the normalized, production-style schema:
--          dim_customers, dim_products, dim_regions, dim_calendar
--          and the fact_orders / fact_order_details fact tables.
-- Engine : MySQL 8.0+
-- =====================================================================

USE retail_sales_db;

-- ---------------------------------------------------------------------
-- DIM: REGIONS  (Region -> State -> City hierarchy)
-- ---------------------------------------------------------------------
DROP TABLE IF EXISTS dim_regions;
CREATE TABLE dim_regions (
    RegionKey       INT AUTO_INCREMENT PRIMARY KEY,
    Region          VARCHAR(30)  NOT NULL,
    State           VARCHAR(60)  NOT NULL,
    City            VARCHAR(80)  NOT NULL,
    Country         VARCHAR(60)  NOT NULL DEFAULT 'United States',
    UNIQUE KEY uq_region_state_city (Region, State, City)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- DIM: CUSTOMERS
-- ---------------------------------------------------------------------
DROP TABLE IF EXISTS dim_customers;
CREATE TABLE dim_customers (
    CustomerKey     INT AUTO_INCREMENT PRIMARY KEY,
    CustomerID      VARCHAR(20)  NOT NULL UNIQUE,
    CustomerName    VARCHAR(120) NOT NULL,
    Segment         VARCHAR(30)  NOT NULL,
    RegionKey       INT          NOT NULL,
    CreatedDate     DATETIME     DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_customer_region
        FOREIGN KEY (RegionKey) REFERENCES dim_regions(RegionKey)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- DIM: PRODUCTS
-- ---------------------------------------------------------------------
DROP TABLE IF EXISTS dim_products;
CREATE TABLE dim_products (
    ProductKey      INT AUTO_INCREMENT PRIMARY KEY,
    ProductID       VARCHAR(20)  NOT NULL UNIQUE,
    ProductName     VARCHAR(150) NOT NULL,
    Category        VARCHAR(40)  NOT NULL,
    SubCategory     VARCHAR(40)  NOT NULL,
    UnitCost        DECIMAL(10,2) NOT NULL,
    UnitPrice       DECIMAL(10,2) NOT NULL
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- DIM: CALENDAR  (date dimension - one row per calendar day)
-- ---------------------------------------------------------------------
DROP TABLE IF EXISTS dim_calendar;
CREATE TABLE dim_calendar (
    DateKey         INT PRIMARY KEY,         -- format YYYYMMDD
    FullDate        DATE NOT NULL UNIQUE,
    Day             TINYINT NOT NULL,
    DayName         VARCHAR(10) NOT NULL,
    Month           TINYINT NOT NULL,
    MonthName       VARCHAR(10) NOT NULL,
    MonthYear       VARCHAR(10) NOT NULL,    -- e.g. 'Jan-2024'
    Quarter         TINYINT NOT NULL,
    QuarterName     VARCHAR(2)  NOT NULL,    -- Q1..Q4
    Year            SMALLINT NOT NULL,
    WeekOfYear      TINYINT NOT NULL,
    IsWeekend       TINYINT(1) NOT NULL
) ENGINE=InnoDB;

-- Populate dim_calendar for 2021-01-01 .. 2025-12-31 using a recursive CTE
SET SESSION cte_max_recursion_depth = 10000;  -- range spans ~1,825 days; default 1000 is too low

INSERT INTO dim_calendar
WITH RECURSIVE seq AS (
    SELECT DATE('2021-01-01') AS d
    UNION ALL
    SELECT d + INTERVAL 1 DAY FROM seq WHERE d < '2025-12-31'
)
SELECT
    CAST(DATE_FORMAT(d, '%Y%m%d') AS UNSIGNED)         AS DateKey,
    d                                                   AS FullDate,
    DAY(d)                                              AS Day,
    DATE_FORMAT(d, '%W')                                AS DayName,
    MONTH(d)                                            AS Month,
    DATE_FORMAT(d, '%M')                                AS MonthName,
    DATE_FORMAT(d, '%b-%Y')                             AS MonthYear,
    QUARTER(d)                                          AS Quarter,
    CONCAT('Q', QUARTER(d))                             AS QuarterName,
    YEAR(d)                                             AS Year,
    WEEK(d, 3)                                          AS WeekOfYear,
    IF(DAYOFWEEK(d) IN (1,7), 1, 0)                     AS IsWeekend
FROM seq;

-- NOTE: MySQL's default cte_max_recursion_depth (1000) is enough for this
-- 5-year range (~1,825 days). If you extend the date range further, raise it
-- first with: SET SESSION cte_max_recursion_depth = 10000;

-- ---------------------------------------------------------------------
-- FACT: ORDERS (order-line grain - one row per product sold on an order)
-- ---------------------------------------------------------------------
DROP TABLE IF EXISTS fact_orders;
CREATE TABLE fact_orders (
    OrderLineKey    BIGINT AUTO_INCREMENT PRIMARY KEY,
    OrderID         VARCHAR(20)  NOT NULL,
    OrderDateKey    INT          NOT NULL,
    ShipDateKey     INT          NULL,
    ShipMode        VARCHAR(30)  NOT NULL,
    CustomerKey     INT          NOT NULL,
    ProductKey      INT          NOT NULL,
    RegionKey       INT          NOT NULL,
    Sales           DECIMAL(12,2) NOT NULL,
    Quantity        INT           NOT NULL,
    Discount        DECIMAL(5,2)  NOT NULL DEFAULT 0,
    Profit          DECIMAL(12,2) NOT NULL,

    CONSTRAINT fk_fact_orderdate FOREIGN KEY (OrderDateKey) REFERENCES dim_calendar(DateKey),
    CONSTRAINT fk_fact_shipdate  FOREIGN KEY (ShipDateKey)  REFERENCES dim_calendar(DateKey),
    CONSTRAINT fk_fact_customer  FOREIGN KEY (CustomerKey)  REFERENCES dim_customers(CustomerKey),
    CONSTRAINT fk_fact_product   FOREIGN KEY (ProductKey)   REFERENCES dim_products(ProductKey),
    CONSTRAINT fk_fact_region    FOREIGN KEY (RegionKey)    REFERENCES dim_regions(RegionKey),

    CHECK (Quantity > 0),
    CHECK (Discount BETWEEN 0 AND 1)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- ER DIAGRAM (text format)
-- ---------------------------------------------------------------------
--
--                         +------------------+
--                         |   dim_calendar   |
--                         |------------------|
--                         | DateKey (PK)     |
--                         | FullDate         |
--                         | Day / Month / Yr |
--                         | Quarter, Weekend |
--                         +--------+---------+
--                                  |  (OrderDateKey / ShipDateKey, 1..*)
--                                  |
--   +----------------+      +-----v------------+      +------------------+
--   |  dim_customers |      |   fact_orders    |      |   dim_products   |
--   |----------------|      |------------------|      |------------------|
--   | CustomerKey PK |<-----+ CustomerKey  FK  |      | ProductKey  PK   |
--   | CustomerID     |  1..*| ProductKey   FK  +----->| ProductID        |
--   | CustomerName   |      | RegionKey    FK  |  1..*| ProductName      |
--   | Segment        |      | OrderDateKey FK  |      | Category         |
--   | RegionKey   FK |      | ShipDateKey  FK  |      | SubCategory      |
--   +-------+--------+      | OrderID          |      | UnitCost/Price   |
--           |               | Sales/Qty/Disc   |      +------------------+
--           |1..*           | Profit           |
--           v               +------------------+
--   +----------------+
--   |  dim_regions   |
--   |----------------|
--   | RegionKey PK   |
--   | Region         |
--   | State          |
--   | City           |
--   | Country        |
--   +----------------+
--
-- Grain of fact_orders: one row = one product line item within one order.
-- This is a classic STAR SCHEMA: a single fact table surrounded by
-- conformed dimensions (customer, product, region, calendar).
