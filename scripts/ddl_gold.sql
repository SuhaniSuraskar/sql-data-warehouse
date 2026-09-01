/* 
===================================================================
DDL Script: Create Gold Views
===================================================================
Script Purpose:
      This script creates views for the gold layer in the data warehouse.
      The gold layer represents the final dimension and fact tables (star schema)

      Each view performs transformations and combines data from the silver layer 
      to produce a clean, enriched, business-ready dataset.
*/

--- It is a dimension table beacause the table did not mention any transactions, details --
-- All the objects in the gold layer is a virtual view-- 
CREATE VIEW gold.dim_customers AS 
SELECT 
	ROW_NUMBER() OVER(ORDER BY cst_id) AS customer_key,
	ci.cst_id AS customer_id,
	ci.cst_key AS customer_number,
	ci.cst_firstname as first_name ,	
	ci.cst_lastname as last_name,
	la.cntry as country,
	ci.cst_material_status as marital_status,
	CASE WHEN ci.cst_gndr != 'n/a' THEN ci.cst_gndr  -- CRM is the master for gender info
		 ELSE COALESCE(ca.gen, 'n/a')
	END AS gender,
	ca.bdate as birthday,
	ci.cst_create_date as create_date
FROM silver.crm_cust_info ci
LEFT JOIN silver.erp_cust_AZ12 ca
ON ci.cst_key = ca.CID
LEFT JOIN silver.erp_LOC_A101 la
ON ci.cst_key = la.CID

SELECT * FROM gold.dim_customers

CREATE VIEW gold.dim_products as 
SELECT 
	ROW_NUMBER() OVER (ORDER BY pn.prd_start_dt, pn.prd_key) as product_key, -- Surrogate key
	pn.prd_id as product_id,
	pn.prd_key as product_number,
	pn.prd_nm as prodcut_name,
	pn.cat_id as category_id,
	pc.cat as category,
	pc.SUBCAT as subcategory,
	pc.MAINTENANCE  ,
	pn.prd_cost as cost,
	pn.prd_line as product_line,
	pn.prd_start_dt as start_date
FROM silver.crm_prd_info pn
LEFT JOIN silver.erp_PX_CAT_G1V2 pc
ON pn.cat_id = pc.ID
WHERE prd_end_dt IS NULL --Filter out all historical data

SELECT * FROM gold.dim_products

-- It is a fact because it has lot keys, measures and dates--
CREATE VIEW gold.fact_sales as 
SELECT 
	sd.sls_ord_num as order_number,
	pr.product_key,
	cu.customer_key,
	sd.sls_order_dt as order_date,
	sd.sls_ship_dt as shipping_date,
	sd.sls_due_dt as due_date,
	sd.sls_sales as sales_amount,
	sd.sls_quantity as quantity,
	sd.sls_price
FROM silver.crm_sales_details sd
LEFT JOIN gold.dim_products pr
ON sd.sls_prd_key = pr.product_number
LEFT JOIN gold.dim_customers cu
ON sd.sls_cust_id = cu.customer_id

-- Fact Check --
SELECT * FROM  gold.fact_sales f
LEFT JOIN gold.dim_customers c
ON c.customer_key = f.customer_key
LEFT JOIN gold.dim_products p
ON p.product_key = f.product_key
WHERE c.customer_key IS NULL OR p.product_key IS NULL
