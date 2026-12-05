{{ config(materialized='table', tags=['silver','dimension','suppliers']) }}
SELECT SUPPLIER_ID, SUPPLIER_NAME, COUNTRY FROM {{ ref('SALESIQ_SILVER_SUPPLIERS') }}
