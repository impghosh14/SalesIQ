{{ config(materialized='table', tags=['silver','orders','enriched']) }}

-- Reusable business enrichment belongs in SILVER, not in a separate BUSINESS layer.
SELECT
    O.ORDER_ID,
    O.CUSTOMER_ID,
    C.CUSTOMER_NAME,
    C.EMAIL AS CUSTOMER_EMAIL,
    C.CITY AS CUSTOMER_CITY,
    C.COUNTRY AS CUSTOMER_COUNTRY,
    O.ORDER_DATE,
    O.ORDER_AMOUNT,
    O.ORDER_STATUS,
    O.LOADED_AT,
    O.SOURCE_FILENAME
FROM {{ ref('SALESIQ_SILVER_ORDERS') }} O
LEFT JOIN {{ ref('SALESIQ_SILVER_CUSTOMERS') }} C
    ON O.CUSTOMER_ID = C.CUSTOMER_ID
