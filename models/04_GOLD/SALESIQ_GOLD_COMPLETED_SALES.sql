{{ config(materialized='view', tags=['gold','tableau','completed_sales']) }}

SELECT
    ORDER_ID,
    CUSTOMER_ID,
    CUSTOMER_NAME,
    ORDER_DATE,
    COMPLETED_SALES_AMOUNT,
    ORDER_STATUS,
    LOADED_AT,
    SOURCE_FILENAME
FROM {{ ref('SALESIQ_SILVER_COMPLETED_SALES') }}
