/*
  Silver Layer Data Quality Checks
  Run after EXEC silver.load_silver to validate keys, formatting, date integrity,
  and business-rule consistency. Error checks should return 0 rows.
*/

USE DataWarehouse;
GO

-- 1. silver.crm_cust_info
-- Primary key nulls or duplicates (expected: 0 rows)
SELECT
    cst_id,
    COUNT(*) AS duplicate_count
FROM silver.crm_cust_info
GROUP BY cst_id
HAVING COUNT(*) > 1 OR cst_id IS NULL;

-- Leading/trailing whitespace in customer key (expected: 0 rows)
SELECT
    cst_key
FROM silver.crm_cust_info
WHERE cst_key != TRIM(cst_key);

-- Standardized marital status values
SELECT DISTINCT
    cst_marital_status
FROM silver.crm_cust_info;

-- 2. silver.crm_prd_info
-- Primary key nulls or duplicates (expected: 0 rows)
SELECT
    prd_id,
    COUNT(*) AS duplicate_count
FROM silver.crm_prd_info
GROUP BY prd_id
HAVING COUNT(*) > 1 OR prd_id IS NULL;

-- Leading/trailing whitespace in product name (expected: 0 rows)
SELECT
    prd_nm
FROM silver.crm_prd_info
WHERE prd_nm != TRIM(prd_nm);

-- Null or negative product costs (expected: 0 rows)
SELECT
    prd_cost
FROM silver.crm_prd_info
WHERE prd_cost < 0 OR prd_cost IS NULL;

-- Standardized product line values
SELECT DISTINCT
    prd_line
FROM silver.crm_prd_info;

-- Invalid product date ranges where end date precedes start date (expected: 0 rows)
SELECT
    *
FROM silver.crm_prd_info
WHERE prd_end_dt < prd_start_dt;

-- 3. silver.crm_sales_details
-- Raw integer date validation on Bronze (Silver already converts valid values to DATE)
SELECT
    NULLIF(sls_due_dt, 0) AS sls_due_dt
FROM bronze.crm_sales_details
WHERE sls_due_dt <= 0
   OR LEN(sls_due_dt) != 8
   OR sls_due_dt > 20500101
   OR sls_due_dt < 19000101;

-- Invalid date order where order date falls after shipping or due date (expected: 0 rows)
SELECT
    *
FROM silver.crm_sales_details
WHERE sls_order_dt > sls_ship_dt
   OR sls_order_dt > sls_due_dt;

-- Sales arithmetic consistency: sales = quantity * price, all positive (expected: 0 rows)
SELECT DISTINCT
    sls_sales,
    sls_quantity,
    sls_price
FROM silver.crm_sales_details
WHERE sls_sales != sls_quantity * sls_price
   OR sls_sales IS NULL
   OR sls_quantity IS NULL
   OR sls_price IS NULL
   OR sls_sales <= 0
   OR sls_quantity <= 0
   OR sls_price <= 0
ORDER BY sls_sales, sls_quantity, sls_price;

-- 4. silver.erp_cust_az12
-- Out-of-range birthdates (before 1924-01-01 or in the future)
SELECT DISTINCT
    bdate
FROM silver.erp_cust_az12
WHERE bdate < '1924-01-01'
   OR bdate > GETDATE();

-- Standardized gender values
SELECT DISTINCT
    gen
FROM silver.erp_cust_az12;

-- 5. silver.erp_loc_a101
-- Standardized country names
SELECT DISTINCT
    cntry
FROM silver.erp_loc_a101
ORDER BY cntry;

-- 6. silver.erp_px_cat_g1v2
-- Leading/trailing whitespace in category attributes (expected: 0 rows)
SELECT
    *
FROM silver.erp_px_cat_g1v2
WHERE cat != TRIM(cat)
   OR subcat != TRIM(subcat)
   OR maintenance != TRIM(maintenance);

-- Standardized maintenance flags
SELECT DISTINCT
    maintenance
FROM silver.erp_px_cat_g1v2;