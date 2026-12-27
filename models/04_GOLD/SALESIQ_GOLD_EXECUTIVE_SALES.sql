
{{ config(
    materialized = 'table',
    tags = ['gold', 'executive_sales', 'dashboard']
) }}

WITH SOURCE_DATA AS (

    SELECT *
    FROM {{ ref('SALESIQ_SILVER_EXECUTIVE_SALES_BASE') }}

),

GOLD_TRANSFORMATION AS (

    SELECT
        ORDER_ID,

        CUSTOMER_ID,
        CUSTOMER_NAME,
        CITY,
        STATE,
        COUNTRY,

        PRODUCT_ID,
        PRODUCT_NAME,
        CATEGORY,

        ORDER_DATE,
        ORDER_YEAR,
        ORDER_QUARTER,
        ORDER_MONTH,

        ORDER_STATUS,
        ORDER_AMOUNT,
        QUANTITY,

        PAYMENT_METHOD,
        PAYMENT_STATUS,

        CASE
            WHEN ORDER_STATUS = 'CANCELLED'
            THEN TRUE
            ELSE FALSE
        END AS IS_CANCELLED,

        CASE
            WHEN ORDER_STATUS = 'RETURNED'
            THEN TRUE
            ELSE FALSE
        END AS IS_RETURNED,

        CASE
            WHEN ORDER_STATUS = 'DELIVERED'
            THEN TRUE
            ELSE FALSE
        END AS IS_COMPLETED,

        CASE
            WHEN ORDER_STATUS = 'DELIVERED'
            THEN TRUE
            ELSE FALSE
        END AS IS_ELIGIBLE_SALE,

        CASE
            WHEN ORDER_STATUS = 'DELIVERED'
            THEN ORDER_AMOUNT
            ELSE 0
        END::NUMBER(18,2) AS NET_SALES_AMOUNT,

        LOADED_AT,
        SOURCE_FILENAME

    FROM SOURCE_DATA

)

SELECT *
FROM GOLD_TRANSFORMATION
