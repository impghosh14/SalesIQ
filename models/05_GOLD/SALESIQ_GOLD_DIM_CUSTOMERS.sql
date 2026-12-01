{{ config(materialized='table', tags=['gold','dimension']) }}
SELECT CUSTOMER_ID, CUSTOMER_NAME, EMAIL, CITY, COUNTRY
FROM {{ ref('SALESIQ_BUSINESS_CUSTOMERS') }}
