{{ config(materialized='view', tags=['business','orders']) }}

-- Example business layer: enrich orders with customer attributes.
-- Add requirement-specific joins, calculations AND filters in this layer.
SELECT
    o.ORDER_ID,
    o.CUSTOMER_ID,
    c.CUSTOMER_NAME,
    c.EMAIL AS CUSTOMER_EMAIL,
    c.CITY AS CUSTOMER_CITY,
    c.COUNTRY AS CUSTOMER_COUNTRY,
    o.ORDER_DATE,
    o.ORDER_AMOUNT,
    o.ORDER_STATUS
FROM {{ ref('SALESIQ_SILVER_ORDERS') }} o
LEFT JOIN {{ ref('SALESIQ_SILVER_CUSTOMERS') }} c
    ON o.CUSTOMER_ID = c.CUSTOMER_ID
