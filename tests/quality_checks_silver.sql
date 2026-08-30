/* Script purpose: this script performs various quality checks for data consistency, accurancy,
and standardization across the 'silver' schema. It includes checks for:
- Null or duplicate primary keys.
-Unwanted spaces in string fields.
- data standardiztaion and consistency.
- invalid data ranges and orders.
- Data consistency between related fields. 
*/
--=============================================--
-- Table: crm_cust_info ----
--=============================================--

--Check for Nulls or Duplicates in primary key
--Expectation: no result

SELECT 
cst_id,
COUNT(*)
FROM silver.crm_cust_info
GROUP BY cst_id
HAVING COUNT(*)  > 1 OR cst_id IS NULL


--check for unwanted spaces 
--Expectations: No results
SELECT cst_lastname
FROM silver.crm_cust_info
WHERE cst_lastname != TRIM(cst_lastname)



-- Data Standardization & Consistency
SELECT DISTINCT cst_gndr
FROM silver.crm_cust_info




--================================================--
-- Table : crm.prd_info----
--================================================--


--check for NULLs or duplicates in primary key 
--Expectation: No Result 
SELECT 
prd_id,
COUNT(*)
FROM silver.crm_prd_info
GROUP BY prd_id
HAVING COUNT(*) > 1 OR prd_id IS NULL 

--Check for unwanted Spaces
--Expectations: NO results
SELECT prd_nm
FROM silver.crm_prd_info
WHERE prd_nm != TRIM(prd_nm)

--CHeck for NULLS or negative numbers--
SELECT prd_cost
FROM silver.crm_prd_info
WHERE  prd_cost < 0 OR prd_cost IS null 

-- DAta Standardization & Consistency--
SELECT DISTINCT prd_line
FROM silver.crm_prd_info

--Check for Invalid Data Orders--
SELECT *
FROM silver.crm_prd_info
WHERE prd_end_dt < prd_start_dt


----=====================================================--
----Table : silver.crm_sales_details-----------------------
---=====================================================---

--Check for invalid dates--
SELECT 
NULLIF(sls_order_dt, 0) sls_order_dt
FROM silver.crm_sales_details
WHERE sls_order_dt <= 0 
or LEN(sls_order_dt) != 8
or sls_ship_dt > 20500101 
or sls_ship_dt < 19000101

--Check for invalid dtae orders --
SELECT	* 
FROM silver.crm_sales_details
WHERE sls_order_dt > sls_ship_dt OR sls_order_dt > sls_due_dt

--Check Data Consistency: between Sales, Quantity, and price
-- >> Sales = quantity * price
-- >> values must not be NULL,  zero, or negative. 
SELECT DISTINCT
sls_sales AS old_sls_sales,
sls_quantity,
sls_price as old_sls_price,
CASE WHEN sls_sales IS NULL OR sls_sales <= 0 OR sls_sales != sls_quantity * ABS(sls_price) THEN sls_quantity * ABS(sls_price)
	 ELSE sls_sales
END AS sls_sales,

CASE WHEN sls_price is null or sls_price <= 0
	THEN sls_sales / NULLIF(sls_quantity, 0)
	ELSE sls_price
END AS sls_price
FROM silver.crm_sales_details






--================================================================
---Table: silver.erp_cust_az12--==================================
--================================================================

--Identify out-of-range dates--
SELECT bdate
FROM silver.erp_cust_az12
WHERE bdate < '1924-01-01' OR bdate > GETDATE()

--Data Standardization and Consistency
SELECT DISTINCT gen
FROM silver.erp_cust_AZ12


---=========================================--
--Table: silver.erp_LOC_A101--==--------------
---=========================================--



--==============================================--
--Table :  silver.erp_PX_CAT_G1V2--===============
--================================================

--Check for unwanted spaces
SELECT * FROM silver.erp_PX_CAT_G1V2
WHERE cat != TRIM(cat) OR subcat != TRIM(subcat) OR MAINTENANCE != TRIM(MAINTENANCE)
--Data Standardization and consistency--
SELECT DISTINCT
cat, subcat, maintenance
FROM silver.erp_PX_CAT_G1V2;


