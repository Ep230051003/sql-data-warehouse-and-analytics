# End-to-End SQL Data Warehouse & Sales Analytics

An end-to-end **SQL Server** data engineering and business analytics project built on the **Medallion Architecture (Bronze, Silver, Gold)**. Raw CRM and ERP CSV files are ingested via stored procedures, cleansed and standardized into a relational Silver layer, modeled into a Gold Star Schema, and analyzed through exploratory SQL, advanced window-function analytics, and executive reporting views.

---

## High-Level Architecture

```mermaid
flowchart LR
    subgraph SRC["Sources (CSV Files)"]
        CRM["CRM System<br/>3 CSV Files"]
        ERP["ERP System<br/>3 CSV Files"]
    end

    subgraph DWH["SQL Server Data Warehouse (Medallion Architecture)"]
        direction LR
        BR["Bronze Layer<br/>Raw Tables<br/>Batch Full Load (Truncate & Insert)<br/>No Transformations"]
        SL["Silver Layer<br/>Cleaned & Standardized Tables<br/>Batch Full Load (Truncate & Insert)<br/>Cleansing, Normalization, Enrichment"]
        GL["Gold Layer<br/>Business-Ready Views<br/>Virtual (No Load)<br/>Star Schema & Reporting Views"]
        BR --> SL --> GL
    end

    subgraph CON["Analytics & Consumption"]
        EDA["EDA & Ad-Hoc SQL"]
        RPT["Customer & Product Reports"]
        BI["BI & Dashboards"]
    end

    CRM --> BR
    ERP --> BR
    GL --> EDA
    GL --> RPT
    GL --> BI
```

---

## Key Business Insights

Analysis of the Gold Star Schema (`gold.fact_sales`, `gold.dim_customers`, `gold.dim_products`) surfaces several core commercial patterns:

* **Category Revenue Concentration:** **Bikes** dominate overall sales revenue (~96% of total revenue), while Accessories and Clothing drive higher unit volume at much lower average selling prices.
* **Seasonality & Growth Trends:** Monthly time-series and cumulative analyses highlight strong year-end seasonality peaking in **December**, alongside steady cumulative expansion across the multi-year sales window.
* **Customer Value Segmentation:** Segmenting customers by tenure and spend (`gold.report_customers`) separates high-value **VIP** accounts (12+ months lifespan, >5,000 spend) from **Regular** and **New** cohorts, giving clear targets for retention vs. upsell campaigns.
* **Product Catalog Performance:** Benchmarking annual product sales against historical averages and prior-year performance (`09_performance_analysis.sql`) isolates top revenue drivers (`High-Performer`) as well as catalog items with zero recorded sales.

---

## Data Flow & Star Schema

### Data Lineage (Source to Reports)

```mermaid
flowchart LR
    subgraph Sources["Source Systems"]
        CRM["CRM CSVs"]
        ERP["ERP CSVs"]
    end

    subgraph Bronze["Bronze Layer (Tables)"]
        b_sales["crm_sales_details"]
        b_cust["crm_cust_info"]
        b_prd["crm_prd_info"]
        b_az["erp_cust_az12"]
        b_loc["erp_loc_a101"]
        b_cat["erp_px_cat_g1v2"]
    end

    subgraph Silver["Silver Layer (Tables)"]
        s_sales["crm_sales_details"]
        s_cust["crm_cust_info"]
        s_prd["crm_prd_info"]
        s_az["erp_cust_az12"]
        s_loc["erp_loc_a101"]
        s_cat["erp_px_cat_g1v2"]
    end

    subgraph Gold["Gold Layer (Star Schema Views)"]
        g_sales["fact_sales"]
        g_cust["dim_customers"]
        g_prd["dim_products"]
    end

    subgraph Reports["Reporting Views"]
        r_cust["report_customers"]
        r_prd["report_products"]
    end

    CRM --> b_sales
    CRM --> b_cust
    CRM --> b_prd
    ERP --> b_az
    ERP --> b_loc
    ERP --> b_cat

    b_sales --> s_sales
    b_cust --> s_cust
    b_prd --> s_prd
    b_az --> s_az
    b_loc --> s_loc
    b_cat --> s_cat

    s_sales --> g_sales
    s_cust --> g_cust
    s_az --> g_cust
    s_loc --> g_cust
    s_prd --> g_prd
    s_cat --> g_prd

    g_sales --> r_cust
    g_cust --> r_cust
    g_sales --> r_prd
    g_prd --> r_prd
```

### Gold Star Schema (ER Diagram)

```mermaid
erDiagram
    dim_customers ||--o{ fact_sales : "places"
    dim_products  ||--o{ fact_sales : "included in"

    dim_customers {
        INT customer_key PK
        INT customer_id
        NVARCHAR customer_number
        NVARCHAR first_name
        NVARCHAR last_name
        NVARCHAR country
        NVARCHAR marital_status
        NVARCHAR gender
        DATE birthdate
        DATE create_date
    }

    fact_sales {
        NVARCHAR order_number
        INT product_key FK
        INT customer_key FK
        DATE order_date
        DATE shipping_date
        DATE due_date
        INT sales_amount
        INT quantity
        INT price
    }

    dim_products {
        INT product_key PK
        INT product_id
        NVARCHAR product_number
        NVARCHAR product_name
        NVARCHAR category_id
        NVARCHAR category
        NVARCHAR subcategory
        NVARCHAR maintenance
        INT cost
        NVARCHAR product_line
        DATE start_date
    }
```

For full column definitions across all five Gold views (`dim_customers`, `dim_products`, `fact_sales`, `report_customers`, `report_products`), see [`docs/data_catalog.md`](docs/data_catalog.md).

---

## Key Transformations & Data Quality

* **Deduplication:** Removes duplicate customer records in `bronze.crm_cust_info` using `ROW_NUMBER()` partitioned by `cst_id`, retaining the most recent record.
* **Historical Range Repair:** Rebuilds non-overlapping product validity windows (`prd_end_dt`) using `LEAD()` over `prd_start_dt`.
* **Financial & Date Reconciliation:** Converts integer `YYYYMMDD` dates to `DATE`, nulls out invalid/future birthdates, and recalculates inconsistent `sls_sales` and `sls_price` values.
* **Cross-System Integration:** Strips legacy `NAS` prefixes and hyphens from ERP customer IDs so CRM and ERP records join cleanly, prioritizing CRM as the system of record for gender with ERP fallback.
* **Automated Validation:** Dedicated SQL test suites in `tests/` verify primary/surrogate key uniqueness, whitespace trimming, domain standardization, and fact-to-dimension referential integrity.

---

## Repository Structure

```text
sql-data-warehouse-and-analytics/
├── datasets/
│   ├── source_crm/                      # Raw CRM CSVs (cust_info, prd_info, sales_details)
│   └── source_erp/                      # Raw ERP CSVs (cust_az12, loc_a101, px_cat_g1v2)
├── docs/
│   └── data_catalog.md                  # Column-level documentation for all Gold views
├── scripts/
│   ├── 01_warehouse/
│   │   ├── init_database.sql            # Creates DataWarehouse DB & Medallion schemas
│   │   ├── bronze/                      # Raw DDL & BULK INSERT stored procedure
│   │   ├── silver/                      # Cleansed DDL & ETL transformation procedure
│   │   └── gold/                        # Star Schema views (dim_customers, dim_products, fact_sales)
│   └── 02_analytics/
│       ├── eda/                         # 01_database_exploration.sql -> 06_ranking_analysis.sql
│       ├── advanced_analytics/          # 07_change_over_time.sql -> 11_data_segmentation.sql
│       └── reports/                     # 12_report_customers.sql, 13_report_products.sql
├── tests/
│   ├── quality_checks_silver.sql        # Silver layer integrity & standardization checks
│   └── quality_checks_gold.sql          # Gold layer key uniqueness & join checks
└── README.md
```

---

## How to Run (SQL Server / SSMS)

### Prerequisites
* **SQL Server** (Express or Developer Edition)
* **SQL Server Management Studio (SSMS)** or Azure Data Studio

### Execution Order

1. **Initialize Database & Schemas:** Run `scripts/01_warehouse/init_database.sql`.
2. **Build & Load Bronze Layer:**
   * Run `scripts/01_warehouse/bronze/ddl_bronze.sql`.
   * Update the local CSV folder path (`C:\path\to\datasets\`) inside `scripts/01_warehouse/bronze/proc_load_bronze.sql`, run the script, and execute:
     ```sql
     EXEC bronze.load_bronze;
     ```
3. **Build, Load & Validate Silver Layer:**
   * Run `scripts/01_warehouse/silver/ddl_silver.sql`.
   * Run `scripts/01_warehouse/silver/proc_load_silver.sql`, then execute:
     ```sql
     EXEC silver.load_silver;
     ```
   * Run `tests/quality_checks_silver.sql` to verify data quality.
4. **Build & Validate Gold Layer:**
   * Run `scripts/01_warehouse/gold/ddl_gold.sql`.
   * Run `tests/quality_checks_gold.sql` to confirm surrogate key uniqueness and referential integrity.
5. **Run Analytics & Reporting Views:**
   * Execute EDA scripts (`scripts/02_analytics/eda/01`–`06`) and advanced analytics scripts (`scripts/02_analytics/advanced_analytics/07`–`11`).
   * Create the reporting views by running `12_report_customers.sql` and `13_report_products.sql`, then query `gold.report_customers` and `gold.report_products` directly.

---

## License

This project is licensed under the [MIT License](LICENSE).
