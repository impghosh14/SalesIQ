{{ config(materialized='table', tags=['silver','dimension','products']) }}
SELECT PRODUCT_ID, PRODUCT_NAME, CATEGORY, UNIT_PRICE FROM {{ ref('SALESIQ_SILVER_PRODUCTS') }}
