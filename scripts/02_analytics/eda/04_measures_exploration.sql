/*
  Measures Exploration
  Calculates high-level business KPIs and consolidates them into a single summary report.
*/

USE DataWarehouse;
GO

-- Individual headline metrics
SELECT SUM(sales_amount) AS total_sales FROM gold.fact_sales;

SELECT SUM(quantity) AS total_quantity FROM gold.fact_sales;

SELECT AVG(price) AS avg_price FROM gold.fact_sales;

-- Compare total order line items against unique orders
SELECT COUNT(order_number) AS total_order_lines FROM gold.fact_sales;
SELECT COUNT(DISTINCT order_number) AS total_orders FROM gold.fact_sales;

SELECT COUNT(product_name) AS total_products FROM gold.dim_products;

-- Compare total registered customers against customers with at least one order
SELECT COUNT(customer_key) AS total_customers FROM gold.dim_customers;
SELECT COUNT(DISTINCT customer_key) AS active_customers FROM gold.fact_sales;

-- Consolidated KPI summary report
SELECT 'Total Sales'     AS measure_name, SUM(sales_amount)            AS measure_value FROM gold.fact_sales
UNION ALL
SELECT 'Total Quantity',                  SUM(quantity)                                 FROM gold.fact_sales
UNION ALL
SELECT 'Average Price',                   AVG(price)                                    FROM gold.fact_sales
UNION ALL
SELECT 'Total Orders',                    COUNT(DISTINCT order_number)                  FROM gold.fact_sales
UNION ALL
SELECT 'Total Products',                  COUNT(DISTINCT product_name)                  FROM gold.dim_products
UNION ALL
SELECT 'Total Customers',                 COUNT(customer_key)                           FROM gold.dim_customers;