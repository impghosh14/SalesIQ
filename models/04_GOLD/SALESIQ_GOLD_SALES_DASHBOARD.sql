{{ config(materialized='view', tags=['gold','dashboard','sales']) }}
SELECT
    F.ORDER_ID, F.CUSTOMER_ID, F.CUSTOMER_NAME, F.CUSTOMER_COUNTRY,
    F.ORDER_DATE, F.ORDER_AMOUNT, F.ORDER_STATUS
FROM {{ ref('SALESIQ_BRONZE_FACT_SALES') }} F
