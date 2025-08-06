
use advworks;

-- append or union of factinternet sales--
CREATE TABLE fact_internet_sales (
    ProductKey INT,
    OrderDateKey INT,
    DueDateKey INT,
    ShipDateKey INT,
    CustomerKey INT,
    PromotionKey INT,
    CurrencyKey INT,
    SalesTerritoryKey INT,
    SalesOrderNumber VARCHAR(50),
    SalesOrderLineNumber INT,
    RevisionNumber INT,
    OrderQuantity INT,
    UnitPrice DECIMAL(10,2),
    ExtendedAmount DECIMAL(10,2),
    UnitPriceDiscountPct DECIMAL(10,2),
    DiscountAmount DECIMAL(10,2),
    ProductStandardCost DECIMAL(10,4),
    TaxAmt DECIMAL(10,4),
    Freight DECIMAL(10,4),
    CarrierTrackingNumber VARCHAR(100),
    CustomerPONumber VARCHAR(100),
    OrderDate DATE,
    DueDate DATE,
    ShipDate DATE
);

select * from fact_internet_sales;

CREATE TABLE DimProductSubCategory (
    ProductSubcategoryKey INT PRIMARY KEY,
    ProductSubcategoryAlternateKey INT,
    EnglishProductSubcategoryName VARCHAR(100),
    SpanishProductSubcategoryName VARCHAR(100),
    FrenchProductSubcategoryName VARCHAR(100),
    ProductCategoryKey INT
);

CREATE TABLE DimProductCategory (
    ProductCategoryKey INT PRIMARY KEY,
    ProductCategoryAlternateKey INT,
    EnglishProductCategoryName VARCHAR(100),
    SpanishProductCategoryName VARCHAR(100),
    FrenchProductCategoryName VARCHAR(100)
);
select * from DimProduct;

-- Merging of DimProduct, DimProductCategory, DimProductSubCategory--
 	
    CREATE TABLE MergedDimProduct AS
SELECT 
    -- All columns from DimProduct
    p.*,

    -- All columns from DimProductSubcategory (except keys already included)
    sub.EnglishProductSubcategoryName,
    sub.SpanishProductSubcategoryName,
    sub.FrenchProductSubcategoryName,
    sub.ProductSubcategoryKey AS SubcategoryKeyCheck,  -- avoid duplicate column name

    -- All columns from DimProductCategory
    cat.ProductCategoryKey AS CategoryKeyCheck,        -- avoid duplicate column name
    cat.EnglishProductCategoryName,
    cat.SpanishProductCategoryName,
    cat.FrenchProductCategoryName

FROM DimProduct AS p
LEFT JOIN DimProductSubcategory AS sub
    ON p.ProductSubcategoryKey = sub.ProductSubcategoryKey
LEFT JOIN DimProductCategory AS cat
    ON sub.ProductCategoryKey = cat.ProductCategoryKey;
    
    select * from MergedDimProduct;
    
    -- Question 0--
    
 -- STEP 1: Set Primary Keys on Dimension Tables
ALTER TABLE MergedDimProduct ADD PRIMARY KEY (ProductKey);
ALTER TABLE DimDate ADD PRIMARY KEY (DateKey);
ALTER TABLE DimSalesterritory ADD PRIMARY KEY (SalesTerritoryKey);
ALTER TABLE Dimcustomer ADD PRIMARY KEY (CustomerKey);

-- STEP 2: Create Indexes on Foreign Key Columns in Fact Table
CREATE INDEX idx_fact_product ON Fact_Internet_Sales(ProductKey);
CREATE INDEX idx_fact_date ON Fact_Internet_Sales(OrderDateKey);
CREATE INDEX idx_fact_territory ON Fact_Internet_Sales(SalesTerritoryKey);
CREATE INDEX idx_fact_customer ON Fact_Internet_Sales(CustomerKey);

-- STEP 3: Add Foreign Key Constraints to Fact Table
ALTER TABLE Fact_Internet_Sales
  ADD CONSTRAINT fk_fact_product
  FOREIGN KEY (ProductKey)
  REFERENCES MergedDimProduct(ProductKey);

ALTER TABLE Fact_Internet_Sales
  ADD CONSTRAINT fk_fact_date
  FOREIGN KEY (OrderDateKey)
  REFERENCES DimDate(DateKey);

ALTER TABLE Fact_Internet_Sales
  ADD CONSTRAINT fk_fact_territory
  FOREIGN KEY (SalesTerritoryKey)
  REFERENCES DimSalesterritory(SalesTerritoryKey);



ALTER TABLE Fact_Internet_Sales
  ADD CONSTRAINT fk_fact_customer
  FOREIGN KEY (CustomerKey)
  REFERENCES Dimcustomer(CustomerKey);
  
  
  -- Question 1 --
  SELECT
    f.*,
    d.EnglishProductName
FROM
    Fact_Internet_Sales f
JOIN
    MergedDimProduct d
ON
    f.ProductKey = d.ProductKey;
    
    -- Question 2--
    
    SELECT
    f.*,
    CONCAT(c.FirstName, ' ', c.LastName) AS CustomerFullName,
    p.`Unit Price` AS UnitPrice
FROM
    Fact_Internet_Sales f
JOIN
    DimCustomer c ON f.CustomerKey = c.CustomerKey
JOIN
    MergedDimProduct p ON f.ProductKey = p.ProductKey
LIMIT 1000;
-- Question 3--
SELECT
    f.*,
    STR_TO_DATE(f.OrderDateKey, '%Y%m%d') AS OrderDate,
    YEAR(STR_TO_DATE(f.OrderDateKey, '%Y%m%d')) AS OrderYear,
    MONTH(STR_TO_DATE(f.OrderDateKey, '%Y%m%d')) AS MonthNo,
    MONTHNAME(STR_TO_DATE(f.OrderDateKey, '%Y%m%d')) AS MonthFullName,
    CONCAT('Q', QUARTER(STR_TO_DATE(f.OrderDateKey, '%Y%m%d'))) AS Quarter,
    DATE_FORMAT(STR_TO_DATE(f.OrderDateKey, '%Y%m%d'), '%Y-%b') AS YearMonth,
    DAYOFWEEK(STR_TO_DATE(f.OrderDateKey, '%Y%m%d')) AS WeekdayNumber,
    DAYNAME(STR_TO_DATE(f.OrderDateKey, '%Y%m%d')) AS WeekdayName,
    
    -- Financial Month Number (April = 1, ..., March = 12)
    CASE 
        WHEN MONTH(STR_TO_DATE(f.OrderDateKey, '%Y%m%d')) >= 4 THEN MONTH(STR_TO_DATE(f.OrderDateKey, '%Y%m%d')) - 3
        ELSE MONTH(STR_TO_DATE(f.OrderDateKey, '%Y%m%d')) + 9
    END AS FinancialMonth,

    -- Financial Quarter
    CASE 
        WHEN MONTH(STR_TO_DATE(f.OrderDateKey, '%Y%m%d')) BETWEEN 4 AND 6 THEN 'Q1'
        WHEN MONTH(STR_TO_DATE(f.OrderDateKey, '%Y%m%d')) BETWEEN 7 AND 9 THEN 'Q2'
        WHEN MONTH(STR_TO_DATE(f.OrderDateKey, '%Y%m%d')) BETWEEN 10 AND 12 THEN 'Q3'
        ELSE 'Q4'
    END AS FinancialQuarter

FROM
    Fact_Internet_Sales f
LIMIT 100;

-- Question 4--

SELECT 
    *,
    (UnitPrice * OrderQuantity) * (1 - DiscountAmount) AS SalesAmount
FROM 
    Fact_Internet_Sales
LIMIT 100;

-- Question 5 --

SELECT 
    *,
    UnitPrice * OrderQuantity AS ProductionCost
FROM 
    Fact_Internet_Sales
LIMIT 100;

-- Question 6 --

SELECT 
    *,
    ((UnitPrice * OrderQuantity) * (1 - DiscountAmount)) - (ProductStandardCost * OrderQuantity) AS Profit

FROM 
    Fact_Internet_Sales
LIMIT 100;



-- Question 7 --
-- Create a Pivot table for month and sales (provide the Year as filter to select a particular Year) --

CREATE TABLE sales_all AS
SELECT * FROM Fact_Internet_Sales
UNION ALL
SELECT * FROM Fact_Internet_Sales;

SELECT 
    d.CalendarYear,
	ROUND(SUM(CASE WHEN d.MonthNumberOfYear = 1 THEN s.unitprice * s.orderquantity ELSE 0 END), 2) AS Jan,
    ROUND(SUM(CASE WHEN d.MonthNumberOfYear = 2 THEN s.unitprice * s.orderquantity ELSE 0 END), 2) AS Feb,
    ROUND(SUM(CASE WHEN d.MonthNumberOfYear = 3 THEN s.unitprice * s.orderquantity ELSE 0 END), 2) AS Mar,
    ROUND(SUM(CASE WHEN d.MonthNumberOfYear = 4 THEN s.unitprice * s.orderquantity ELSE 0 END), 2) AS Apr,
    ROUND(SUM(CASE WHEN d.MonthNumberOfYear = 5 THEN s.unitprice * s.orderquantity ELSE 0 END), 2) AS May,
    ROUND(SUM(CASE WHEN d.MonthNumberOfYear = 6 THEN s.unitprice * s.orderquantity ELSE 0 END), 2) AS Jun,
    ROUND(SUM(CASE WHEN d.MonthNumberOfYear = 7 THEN s.unitprice * s.orderquantity ELSE 0 END), 2) AS Jul,
    ROUND(SUM(CASE WHEN d.MonthNumberOfYear = 8 THEN s.unitprice * s.orderquantity ELSE 0 END), 2) AS Aug,
    ROUND(SUM(CASE WHEN d.MonthNumberOfYear = 9 THEN s.unitprice * s.orderquantity ELSE 0 END), 2) AS Sep,
    ROUND(SUM(CASE WHEN d.MonthNumberOfYear = 10 THEN s.unitprice * s.orderquantity ELSE 0 END), 2) AS Oct,
    ROUND(SUM(CASE WHEN d.MonthNumberOfYear = 11 THEN s.unitprice * s.orderquantity ELSE 0 END), 2) AS Nov,
    ROUND(SUM(CASE WHEN d.MonthNumberOfYear = 12 THEN s.unitprice * s.orderquantity ELSE 0 END), 2) AS `Dec`

FROM sales_all s
JOIN dimdate d ON s.orderdatekey = d.datekey
GROUP BY d.CalendarYear
ORDER BY d.CalendarYear;

-- Question 8 --
-- Create a Bar chart to show Yearwise Sales --

SELECT 
    d.CalendarYear AS Year,
    ROUND(SUM(s.unitprice * s.orderquantity), 2) AS TotalSales
FROM sales_all AS s
JOIN dimdate AS d ON s.orderdatekey = d.datekey
GROUP BY d.CalendarYear
ORDER BY d.CalendarYear;


-- Question 9 --
-- Create a Line Chart to show Monthwise sales --

SELECT 
    d.CalendarYear AS Year,
    d.MonthNumberOfYear AS Month,
    ROUND(SUM(s.unitprice * s.orderquantity), 2) AS TotalSales
FROM sales_all AS s
JOIN dimdate AS d ON s.orderdatekey = d.datekey
GROUP BY d.CalendarYear, d.MonthNumberOfYear
ORDER BY d.CalendarYear, d.MonthNumberOfYear;    
    


-- Question 10 --
-- Create a Pie chart to show Quarterwise sales --

SELECT 
    d.CalendarYear AS Year,
    d.CalendarQuarter AS Quarter,
    ROUND(SUM(s.unitprice * s.orderquantity), 2) AS TotalSales
FROM sales_all AS s
JOIN dimdate AS d ON s.orderdatekey = d.datekey
GROUP BY d.CalendarYear, d.CalendarQuarter
ORDER BY d.CalendarYear, d.CalendarQuarter;

  
-- Question 11 --
-- Create a Combo chart (bar and Line) to show Salesamount and Productioncost together --  
  
SELECT 
    d.CalendarYear AS Year,
    ROUND(SUM(s.UnitPrice * s.OrderQuantity), 2) AS SalesAmount,
    ROUND(SUM(s.ProductStandardCost * s.OrderQuantity), 2) AS ProductionCost
FROM sales_all AS s
JOIN dimdate AS d ON s.orderdatekey = d.datekey
GROUP BY d.CalendarYear
ORDER BY d.CalendarYear;  




    
    
















