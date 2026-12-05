{{ config(materialized='view', tags=['gold','tableau','active_orders']) }}

SELECT
    ORDER_ID,
    CUSTOMER_ID,
    CUSTOMER_NAME,
    ORDER_DATE,
    ORDER_AMOUNT,
    ORDER_STATUS,
    LOADED_AT,
    SOURCE_FILENAME
FROM {{ ref('SALESIQ_SILVER_ACTIVE_ORDERS_CURRENT_MONTH') }}
