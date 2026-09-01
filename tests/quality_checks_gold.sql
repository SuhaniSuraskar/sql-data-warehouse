/* 
===============================================
--Quality Checks 
--=============================================
Script Purpose:
      This script perfroms quality checks to validate the integrity, consistency,
      and accurancy of the gold layer. These checks ensure:
      -Uniqueness of surrogate keys in dimension tables.
      - Referential integrity between fact and dimensions tables.
      - Validation of relationships in the data model for anaytical purpose.
*/


SELECT 
  customer_key,
  COUNT(*) AS duplicate_count
FROM gold.dim_customers
GROUP BY customer_key
HAVING COUNT(*) > 1;

--================================================
-- Checking 'gold.product_key'
--================================================
-- check for uniqueness of product key in gold.dim_products
-- Expectations: No results
SELECT 
  product_key,
  COUNT(*) AS duplicate_count 
FROM gold.dim_products
GROUP BY product_key
HAVING COUNT(*) > 1;

--===============================================
-- Checking 'gold.fact_sales'
--===============================================
--Check the data model connectivity between fact and dimensions
SELECT *
FROM gold.fact_sales f
LEFT JOIN gold.dim_customers c
ON c.customer_key = f.customer_key
LEFT JOIN gold.dim_products p
ON p.product_key = f.product_key
WHERE p.product_key IS NULL OR c.customer_key IS NULL
