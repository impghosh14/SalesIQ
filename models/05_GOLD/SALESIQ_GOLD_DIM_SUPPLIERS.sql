{{ config(materialized='table', tags=['gold','dimension']) }}
SELECT SUPPLIER_ID, SUPPLIER_NAME, SUPPLIER_COUNTRY AS COUNTRY
FROM {{ ref('SALESIQ_BUSINESS_SUPPLIERS_REFERENCE') }}
