{{ config(materialized='table', tags=['silver','dimension','customers']) }}
SELECT CUSTOMER_ID, CUSTOMER_NAME, EMAIL, CITY, COUNTRY FROM {{ ref('SALESIQ_SILVER_CUSTOMERS') }}
