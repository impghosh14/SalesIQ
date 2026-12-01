{{ config(materialized='table', tags=['gold','dimension']) }}
SELECT PRODUCT_ID, PRODUCT_NAME, CATEGORY, UNIT_PRICE
FROM {{ ref('SALESIQ_BUSINESS_PRODUCTS') }}
