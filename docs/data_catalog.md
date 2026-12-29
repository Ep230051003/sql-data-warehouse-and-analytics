# Data Catalog — Gold Layer

## Overview

The **Gold Layer** in `DataWarehouse` represents the business-ready semantic layer built as SQL views on top of the cleansed Silver tables. It consists of:

1. **Core Star Schema Views:** `gold.dim_customers`, `gold.dim_products`, and `gold.fact_sales`.
2. **Analytical Reporting Views:** `gold.report_customers` and `gold.report_products`.

---

## Source Data Integration

```mermaid
flowchart LR
    subgraph CRM["CRM Source System"]
        sales["crm_sales_details<br/>(Sales Transactions)"]
        prd["crm_prd_info<br/>(Product Info & History)"]
        cust["crm_cust_info<br/>(Customer Master)"]
    end

    subgraph ERP["ERP Source System"]
        cat["erp_px_cat_g1v2<br/>(Product Categories)"]
        az["erp_cust_az12<br/>(Birthdate & Gender)"]
        loc["erp_loc_a101<br/>(Customer Country)"]
    end

    sales ---|"sls_prd_key = prd_key"| prd
    sales ---|"sls_cust_id = cst_id"| cust
    prd ---|"cat_id = id"| cat
    cust ---|"cst_key = cid"| az
    cust ---|"cst_key = cid"| loc
```

---

## 1. `gold.dim_customers`

* **Type:** Dimension View
* **Purpose:** Stores customer master attributes enriched with demographic (birthdate, gender fallback) and geographic (country) data from ERP.

| Column Name | Data Type | Description |
|---|---|---|
| `customer_key` | `INT` | Surrogate key uniquely identifying each customer record in the dimension. |
| `customer_id` | `INT` | Unique numerical identifier assigned to each customer in the CRM system. |
| `customer_number` | `NVARCHAR(50)` | Alphanumeric business key representing the customer across CRM and ERP. |
| `first_name` | `NVARCHAR(50)` | Trimmed first name of the customer. |
| `last_name` | `NVARCHAR(50)` | Trimmed last name of the customer. |
| `country` | `NVARCHAR(50)` | Standardized country of residence (e.g., `'United States'`, `'Germany'`, `'n/a'`). |
| `marital_status` | `NVARCHAR(50)` | Standardized marital status (`'Married'`, `'Single'`, `'n/a'`). |
| `gender` | `NVARCHAR(50)` | Standardized gender (`'Male'`, `'Female'`, `'n/a'`), prioritizing CRM with ERP fallback. |
| `birthdate` | `DATE` | Customer date of birth (`YYYY-MM-DD`); future dates scrubbed to `NULL`. |
| `create_date` | `DATE` | Date when the customer record was created in the CRM system (`YYYY-MM-DD`). |

---

## 2. `gold.dim_products`

* **Type:** Dimension View
* **Purpose:** Provides active product catalog attributes enriched with category, subcategory, and maintenance metadata from ERP (historical product records with a non-null `prd_end_dt` are excluded).

| Column Name | Data Type | Description |
|---|---|---|
| `product_key` | `INT` | Surrogate key uniquely identifying each active product record. |
| `product_id` | `INT` | Unique numerical identifier assigned to the product in CRM. |
| `product_number` | `NVARCHAR(50)` | Structured alphanumeric product code used to join with sales transactions. |
| `product_name` | `NVARCHAR(50)` | Descriptive name of the product, including model, color, and size details. |
| `category_id` | `NVARCHAR(50)` | Category identifier extracted from the CRM product key to join with ERP categories. |
| `category` | `NVARCHAR(50)` | High-level product category (e.g., `'Bikes'`, `'Components'`, `'Accessories'`). |
| `subcategory` | `NVARCHAR(50)` | Detailed product subcategory within the parent category. |
| `maintenance` | `NVARCHAR(50)` | Indicates whether the product requires maintenance (`'Yes'`, `'No'`). |
| `cost` | `INT` | Standard unit cost of the product in whole currency units. |
| `product_line` | `NVARCHAR(50)` | Standardized product line (`'Mountain'`, `'Road'`, `'Touring'`, `'Other Sales'`, `'n/a'`). |
| `start_date` | `DATE` | Effective start date when the current product record became active (`YYYY-MM-DD`). |

---

## 3. `gold.fact_sales`

* **Type:** Fact View
* **Purpose:** Stores line-level sales transactions linked to `gold.dim_customers` and `gold.dim_products` via surrogate keys.

| Column Name | Data Type | Description |
|---|---|---|
| `order_number` | `NVARCHAR(50)` | Alphanumeric sales order identifier (e.g., `'SO54496'`). |
| `product_key` | `INT` | Foreign key linking the transaction line to `gold.dim_products`. |
| `customer_key` | `INT` | Foreign key linking the transaction line to `gold.dim_customers`. |
| `order_date` | `DATE` | Date when the sales order was placed. |
| `shipping_date` | `DATE` | Date when the order was shipped to the customer. |
| `due_date` | `DATE` | Date when payment for the order was due. |
| `sales_amount` | `INT` | Total monetary value of the line item (`quantity * price`), reconciled in Silver. |
| `quantity` | `INT` | Number of product units purchased on the order line. |
| `price` | `INT` | Unit selling price of the product on the order line. |

---

## 4. `gold.report_customers`

* **Type:** Analytical Reporting View
* **Purpose:** Consolidates customer demographics, behavioral segments, lifetime order aggregations, and commercial KPIs for BI and ad-hoc reporting.

| Column Name | Data Type | Description |
|---|---|---|
| `customer_key` | `INT` | Surrogate key from `gold.dim_customers`. |
| `customer_number` | `NVARCHAR(50)` | Business customer identifier. |
| `customer_name` | `NVARCHAR(101)` | Concatenated customer full name (`first_name + ' ' + last_name`). |
| `age` | `INT` | Customer age in years calculated from `birthdate`. |
| `age_group` | `VARCHAR(15)` | Age bracket (`'Under 20'`, `'20-29'`, `'30-39'`, `'40-49'`, `'50 and above'`, `'n/a'`). |
| `customer_segment` | `VARCHAR(10)` | Behavioral tier: `'VIP'` ($\ge 12$ months lifespan & $> 5,000$ spend), `'Regular'` ($\ge 12$ months & $\le 5,000$), or `'New'` ($< 12$ months). |
| `last_order_date` | `DATE` | Most recent order date for the customer. |
| `recency` | `INT` | Months elapsed since the customer's last order. |
| `total_orders` | `INT` | Count of distinct orders placed by the customer. |
| `total_sales` | `INT` | Cumulative sales revenue generated by the customer. |
| `total_quantity` | `INT` | Total units purchased across all orders. |
| `total_products` | `INT` | Count of distinct products purchased by the customer. |
| `lifespan` | `INT` | Months between the customer's first and last order. |
| `avg_order_value` | `INT` | Average revenue per order (`total_sales / total_orders`). |
| `avg_monthly_spend` | `INT` | Average monthly spend across the customer's active lifespan. |

---

## 5. `gold.report_products`

* **Type:** Analytical Reporting View
* **Purpose:** Consolidates product catalog attributes, revenue performance tiers, and sales KPIs for merchandising and inventory analysis.

| Column Name | Data Type | Description |
|---|---|---|
| `product_key` | `INT` | Surrogate key from `gold.dim_products`. |
| `product_name` | `NVARCHAR(50)` | Descriptive product name. |
| `category` | `NVARCHAR(50)` | High-level product category. |
| `subcategory` | `NVARCHAR(50)` | Product subcategory. |
| `cost` | `INT` | Standard unit cost of the product. |
| `last_sale_date` | `DATE` | Most recent date on which the product was sold. |
| `recency_in_months` | `INT` | Months elapsed since the product's last recorded sale. |
| `product_segment` | `VARCHAR(15)` | Revenue tier: `'High-Performer'` ($> 50,000$), `'Mid-Range'` ($10,000$–$50,000$), or `'Low-Performer'` ($< 10,000$). |
| `lifespan` | `INT` | Months between the product's first and last recorded sale. |
| `total_orders` | `INT` | Count of distinct orders containing the product. |
| `total_sales` | `INT` | Cumulative sales revenue generated by the product. |
| `total_quantity` | `INT` | Total units sold. |
| `total_customers` | `INT` | Count of distinct customers who purchased the product. |
| `avg_selling_price` | `FLOAT` | Average realized selling price per unit, rounded to 1 decimal place. |
| `avg_order_revenue` | `INT` | Average revenue per order containing the product (`total_sales / total_orders`). |
| `avg_monthly_revenue` | `INT` | Average monthly revenue across the product's active sales lifespan. |