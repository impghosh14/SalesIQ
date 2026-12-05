{{ config(materialized='view', tags=['gold','dashboard','products']) }}
SELECT PRODUCT_ID, PRODUCT_NAME, CATEGORY, UNIT_PRICE
FROM {{ ref('SALESIQ_SILVER_DIM_PRODUCTS') }}
