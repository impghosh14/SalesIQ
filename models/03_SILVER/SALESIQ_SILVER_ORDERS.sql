{{ config(materialized='table', tags=['silver','orders']) }}

SELECT
    PAYLOAD:order_id::varchar AS ORDER_ID,
    PAYLOAD:customer_id::varchar AS CUSTOMER_ID,
    try_to_date(PAYLOAD:order_date::varchar) AS ORDER_DATE,
    try_to_decimal(PAYLOAD:order_amount::varchar, 18, 2) AS ORDER_AMOUNT,
    PAYLOAD:order_status::varchar AS ORDER_STATUS,
    LOADED_AT,
    SOURCE_FILENAME
FROM {{ ref('SALESIQ_BRONZE_ORDERS') }}
WHERE PAYLOAD:order_id IS NOT NULL
QUALIFY ROW_NUMBER() OVER (
    PARTITION BY PAYLOAD:order_id::varchar
    ORDER BY LOADED_AT desc, SOURCE_FILENAME desc
) = 1
