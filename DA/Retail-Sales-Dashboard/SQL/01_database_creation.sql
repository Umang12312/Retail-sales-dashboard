-- =====================================================================
-- 01_database_creation.sql
-- Retail Sales Analytics Dashboard
-- Purpose: Create the database and a RAW staging table that mirrors the
--          incoming CSV exactly (no constraints) so we can load messy
--          source data first, then clean it with SQL before moving it
--          into the normalized star-schema tables.
-- Engine : MySQL 8.0+
-- =====================================================================

DROP DATABASE IF EXISTS retail_sales_db;
CREATE DATABASE retail_sales_db
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;

USE retail_sales_db;

-- ---------------------------------------------------------------------
-- STAGING TABLE (raw load, 1:1 with the CSV, no FKs, loose types)
-- ---------------------------------------------------------------------
DROP TABLE IF EXISTS stg_sales_raw;
CREATE TABLE stg_sales_raw (
    row_id          INT AUTO_INCREMENT PRIMARY KEY,
    OrderID         VARCHAR(20),
    OrderDate       VARCHAR(20),   -- left as text on purpose: source dates arrive dirty
    ShipDate        VARCHAR(20),
    ShipMode        VARCHAR(30),
    CustomerID      VARCHAR(20),
    CustomerName    VARCHAR(120),
    Segment         VARCHAR(30),
    Country         VARCHAR(60),
    City            VARCHAR(80),
    State           VARCHAR(60),
    Region          VARCHAR(30),
    ProductID       VARCHAR(20),
    Category        VARCHAR(40),
    SubCategory     VARCHAR(40),
    ProductName     VARCHAR(150),
    Sales           DECIMAL(12,2),
    Quantity        INT,
    Discount        DECIMAL(5,2),
    Profit          DECIMAL(12,2)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- LOAD DATA (run from MySQL client with local_infile enabled, adjust
-- the path to wherever Dataset/superstore_sales_raw.csv lives on your
-- machine). This intentionally loads the DIRTY file so the cleaning
-- scripts in 04_data_cleaning.sql have real problems to fix.
-- ---------------------------------------------------------------------
-- SET GLOBAL local_infile = 1;
--
-- LOAD DATA LOCAL INFILE '/path/to/Dataset/superstore_sales_raw.csv'
-- INTO TABLE stg_sales_raw
-- FIELDS TERMINATED BY ','
-- OPTIONALLY ENCLOSED BY '"'
-- LINES TERMINATED BY '\n'
-- IGNORE 1 ROWS
-- (OrderID, OrderDate, ShipDate, ShipMode, CustomerID, CustomerName, Segment,
--  Country, City, State, Region, ProductID, Category, SubCategory, ProductName,
--  Sales, Quantity, Discount, Profit);

SELECT COUNT(*) AS rows_loaded FROM stg_sales_raw;
