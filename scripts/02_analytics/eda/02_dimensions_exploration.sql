/*
  Dimensions Exploration
  Identifies unique geographic markets and the full product category hierarchy.
*/

USE DataWarehouse;
GO

-- Distinct customer countries
SELECT DISTINCT
    country
FROM gold.dim_customers
ORDER BY country;

-- Distinct product hierarchy (category -> subcategory -> product)
SELECT DISTINCT
    category,
    subcategory,
    product_name
FROM gold.dim_products
ORDER BY category, subcategory, product_name;