/*
  Bronze Layer Load Procedure (Source CSVs -> Bronze)
  Performs a full refresh (truncate + bulk insert) for all CRM and ERP raw tables.

  Usage:
      EXEC bronze.load_bronze;

  Before running:
      Update 'C:\path\to\datasets\' to match your local datasets folder path.
*/

USE DataWarehouse;
GO

CREATE OR ALTER PROCEDURE bronze.load_bronze AS
BEGIN
    DECLARE @start_time DATETIME, @end_time DATETIME, @batch_start_time DATETIME, @batch_end_time DATETIME;

    BEGIN TRY
        SET @batch_start_time = GETDATE();
        PRINT '[BRONZE] Starting full refresh...';

        -- Load CRM source files
        SET @start_time = GETDATE();
        TRUNCATE TABLE bronze.crm_cust_info;
        BULK INSERT bronze.crm_cust_info
        FROM 'C:\path\to\datasets\source_crm\cust_info.csv'
        WITH (
            FIRSTROW = 2,
            FIELDTERMINATOR = ',',
            TABLOCK
        );
        SET @end_time = GETDATE();
        PRINT '[BRONZE] Loaded crm_cust_info (' + CAST(DATEDIFF(SECOND, @start_time, @end_time) AS NVARCHAR) + 's)';

        SET @start_time = GETDATE();
        TRUNCATE TABLE bronze.crm_prd_info;
        BULK INSERT bronze.crm_prd_info
        FROM 'C:\path\to\datasets\source_crm\prd_info.csv'
        WITH (
            FIRSTROW = 2,
            FIELDTERMINATOR = ',',
            TABLOCK
        );
        SET @end_time = GETDATE();
        PRINT '[BRONZE] Loaded crm_prd_info (' + CAST(DATEDIFF(SECOND, @start_time, @end_time) AS NVARCHAR) + 's)';

        SET @start_time = GETDATE();
        TRUNCATE TABLE bronze.crm_sales_details;
        BULK INSERT bronze.crm_sales_details
        FROM 'C:\path\to\datasets\source_crm\sales_details.csv'
        WITH (
            FIRSTROW = 2,
            FIELDTERMINATOR = ',',
            TABLOCK
        );
        SET @end_time = GETDATE();
        PRINT '[BRONZE] Loaded crm_sales_details (' + CAST(DATEDIFF(SECOND, @start_time, @end_time) AS NVARCHAR) + 's)';

        -- Load ERP source files
        SET @start_time = GETDATE();
        TRUNCATE TABLE bronze.erp_loc_a101;
        BULK INSERT bronze.erp_loc_a101
        FROM 'C:\path\to\datasets\source_erp\loc_a101.csv'
        WITH (
            FIRSTROW = 2,
            FIELDTERMINATOR = ',',
            TABLOCK
        );
        SET @end_time = GETDATE();
        PRINT '[BRONZE] Loaded erp_loc_a101 (' + CAST(DATEDIFF(SECOND, @start_time, @end_time) AS NVARCHAR) + 's)';

        SET @start_time = GETDATE();
        TRUNCATE TABLE bronze.erp_cust_az12;
        BULK INSERT bronze.erp_cust_az12
        FROM 'C:\path\to\datasets\source_erp\cust_az12.csv'
        WITH (
            FIRSTROW = 2,
            FIELDTERMINATOR = ',',
            TABLOCK
        );
        SET @end_time = GETDATE();
        PRINT '[BRONZE] Loaded erp_cust_az12 (' + CAST(DATEDIFF(SECOND, @start_time, @end_time) AS NVARCHAR) + 's)';

        SET @start_time = GETDATE();
        TRUNCATE TABLE bronze.erp_px_cat_g1v2;
        BULK INSERT bronze.erp_px_cat_g1v2
        FROM 'C:\path\to\datasets\source_erp\px_cat_g1v2.csv'
        WITH (
            FIRSTROW = 2,
            FIELDTERMINATOR = ',',
            TABLOCK
        );
        SET @end_time = GETDATE();
        PRINT '[BRONZE] Loaded erp_px_cat_g1v2 (' + CAST(DATEDIFF(SECOND, @start_time, @end_time) AS NVARCHAR) + 's)';

        SET @batch_end_time = GETDATE();
        PRINT '[BRONZE] Completed in ' + CAST(DATEDIFF(SECOND, @batch_start_time, @batch_end_time) AS NVARCHAR) + 's';
    END TRY
    BEGIN CATCH
        PRINT '[BRONZE] Load failed.';
        PRINT 'Error Message: ' + ERROR_MESSAGE();
        PRINT 'Error Number:  ' + CAST(ERROR_NUMBER() AS NVARCHAR);
        PRINT 'Error State:   ' + CAST(ERROR_STATE() AS NVARCHAR);
    END CATCH
END;
GO