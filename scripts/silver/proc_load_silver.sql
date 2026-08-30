/* 
=============================================================
Stored Procedure: Load Silver Layer(Bronze -> Silver)
=============================================================
Script Purpose: This SP perfroms the ETL process to populate the 'silver' 
schema tables from the 'bronze' schema.
Actions Performed 
  - Truncates Silver Tables.
  - Inserts transformed and cleaned data from bronze into silver tables.
*/

CREATE OR ALTER PROCEDURE silver.load_silver AS 
BEGIN
	PRINT '>> Truncating Table: Silver.crm_cust_info';
	TRUNCATE TABLE silver.crm_cust_info;
	PRINT '>> Inserting data into: silver.crm_cust_info';
	INSERT INTO silver.crm_cust_info (
		cst_id,
		cst_key,
		cst_firstname,
		cst_lastname,
		cst_material_status,
		cst_gndr , 
		cst_create_date
	)
	SELECT 
		cst_id,
		cst_key,
		TRIM(cst_firstname) AS cst_firstname,
		TRIM(cst_lastname) AS cst_lastname,
		CASE WHEN UPPER(TRIM(cst_material_status)) = 'S' THEN 'Single'
			 WHEN UPPER(TRIM(cst_material_status)) = 'M' THEN 'Married'
			 ELSE 'n/a'
		END AS cst_material_status,
		CASE WHEN UPPER(TRIM(cst_gndr)) = 'F' THEN 'Female'
			 WHEN UPPER(TRIM(cst_gndr)) = 'M' THEN 'Male'
			ELSE 'n/a'
		END cst_gndr,
		cst_create_date 
		FROM (
			SELECT 
			*,
			ROW_NUMBER() OVER(PARTITION BY cst_id ORDER BY cst_create_date DESC) AS flag_last
			FROM bronze.crm_cust_info
			WHERE cst_id IS NOT NULl
	)t WHERE flag_last = 1  

	PRINT '>> Truncating Table: Silver.crm_prd_info';
	TRUNCATE TABLE silver.crm_prd_info;
	PRINT '>> Inserting data into: silver.crm_prd_info';
	INSERT INTO silver.crm_prd_info(
		prd_id,
		cat_id,
		prd_key,
		prd_nm,
		prd_cost,
		prd_line,
		prd_start_dt,
		prd_end_dt )
	SELECT 
		prd_id,
		REPLACE(SUBSTRING(prd_key, 1, 5), '-', '_') AS cat_id, -- Extract category id
		SUBSTRING(prd_key , 7 , LEN(prd_key)) AS prd_key, -- Extract product key
		prd_nm,
		ISNULL(prd_cost, 0 ) AS prd_cost,
		CASE WHEN upper(TRIM(prd_line)) = 'M' THEN 'Mountain'
			 WHEN upper(TRIM(prd_line)) = 'R' THEN 'Road'
			 WHEN upper(TRIM(prd_line)) = 'S' THEN 'other Sales'
			 WHEN upper(TRIM(prd_line)) = 'T' THEN 'Touring'
			 ELSE 'n/a' 
		END AS prd_line, --Map product line codes to descriptive values
		prd_start_dt,
			DATEADD(
			DAY, 
			-1, 
			LEAD(prd_start_dt) OVER (
				PARTITION BY prd_key 
				ORDER BY prd_start_dt
			)
		) AS prd_end_dt -- Caculate end date as one day before the next start date 	
	FROM bronze.crm_prd_info


	PRINT '>> Truncating Table: Silver.crm_sales_details';
	TRUNCATE TABLE silver.crm_sales_details;
	PRINT '>> Inserting data into: silver.crm_sales_details';
	INSERT INTO silver.crm_sales_details (
		sls_ord_num,
		sls_prd_key,
		sls_cust_id,
		sls_order_dt,
		sls_ship_dt,
		sls_due_dt,
		sls_sales,
		sls_quantity,
		sls_price)
	SELECT 
		sls_ord_num,
		sls_prd_key,
		sls_cust_id,
		CASE 
			WHEN sls_order_dt = 0 OR LEN(sls_order_dt) != 8 THEN NULL
			ELSE CAST(CAST(sls_order_dt AS VARCHAR) AS DATE)
		END AS sls_order_dt,
		CASE 
			WHEN sls_ship_dt = 0 OR LEN(sls_ship_dt) != 8 THEN NULL
			ELSE CAST(CAST(sls_ship_dt AS VARCHAR) AS DATE)
		END AS sls_ship_dt,
		CASE 
			WHEN sls_due_dt = 0 OR LEN(sls_due_dt) != 8 THEN NULL
			ELSE CAST(CAST(sls_due_dt AS VARCHAR) AS DATE)
		END AS sls_due_dt,
		CASE 
			WHEN sls_sales IS NULL OR sls_sales <= 0 OR sls_sales != sls_quantity * ABS(sls_price) THEN sls_quantity * ABS(sls_price)
			ELSE sls_sales
		END AS sls_sales,
		sls_quantity,
		CASE 
			WHEN sls_price is null or sls_price <= 0
			THEN sls_sales / NULLIF(sls_quantity, 0)
			ELSE sls_price
		END AS sls_price
	FROM bronze.crm_sales_details


	PRINT '>> Truncating Table: Silver.erp_cust_AZ12';
	TRUNCATE TABLE silver.erp_cust_AZ12;
	PRINT '>> Inserting data into: silver.erp_cust_AZ12';
	INSERT INTO silver.erp_cust_AZ12(
		cid, 
		bdate,
		gen )
	SELECT 
		CASE WHEN cid LIKE 'NAS%' THEN SUBSTRING(cid, 4, LEN(cid)) --Remove 'NAS' prefix if present
			 ELSE cid
		END AS cid,
		CASE WHEN bdate > GETDATE() ThEN NULL
			 ELSE bdate
		END as bdate, -- Set future birthdays to NULL
		CASE WHEN UPPER(TRIM(GEN)) IN ('F', 'FEMALE') THEN 'Female'
			 WHEN UPPER(TRIM(GEN)) IN ('M', 'MALE') THEN 'Male'
			 ELSE 'n/a'
		END AS gen --Normalize gender values and handle unknown cases
	 FROM bronze.erp_cust_az12

	PRINT '>> Truncating Table: Silver.erp_LOC_A101';
	TRUNCATE TABLE silver.erp_LOC_A101;
	PRINT '>> Inserting data into: silver.erp_LOC_A101';
	INSERT INTO silver.erp_LOC_A101 
	(cid, cntry)
	SELECT
		REPLACE(cid, '-' , ' ') cid,
		CASE WHEN TRIM(cntry) = 'DE' THEN 'Germany'
			 WHEN TRIM(CNTRY) IN ('US', 'USA' ) THEN 'United States'
			 WHEN TRIM(CNTRY) = '' OR cntry IS NULL THEN 'N/A' 
			 ELSE cntry
		END AS cntry
	FROM bronze.erp_LOC_A101

	PRINT '>> Truncating Table: Silver.erp_PX_CAT_G1V2';
	TRUNCATE TABLE silver.erp_PX_CAT_G1V2;
	PRINT '>> Inserting data into: silver.erp_PX_CAT_G1V2';
	INSERT INTO bronze.erp_PX_CAT_G1V2 (id, cat, subcat, MAINTENANCE)
	SELECT 
	id,
	cat,
	subcat,
	MAINTENANCE
	FROM bronze.erp_PX_CAT_G1V2;

END
