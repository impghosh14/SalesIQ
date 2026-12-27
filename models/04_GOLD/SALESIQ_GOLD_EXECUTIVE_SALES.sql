{{ config(
    materialized = 'table',
    tags = ['gold', 'executive_sales', 'dashboard']
) }}

WITH SALES_BASE AS (

    SELECT *
    FROM {{ ref('SALESIQ_SILVER_EXECUTIVE_SALES_BASE') }}

)

SELECT

    -- Order details
    ORDER_ID,
    SOURCE_CUSTOMER_ID,
    CUSTOMER_ID,

    -- Customer details
    CUSTOMER_NAME,
    CITY AS CUSTOMER_CITY,
    STATE AS CUSTOMER_STATE,
    COUNTRY AS CUSTOMER_COUNTRY,

    -- Product details
    PRODUCT_ID,
    PRODUCT_NAME,
    CATEGORY AS PRODUCT_CATEGORY,

    -- Order date details
    ORDER_TIMESTAMP,
    ORDER_DATE,
    YEAR(ORDER_DATE) AS ORDER_YEAR,
    QUARTER(ORDER_DATE) AS ORDER_QUARTER,
    MONTH(ORDER_DATE) AS ORDER_MONTH,
    TO_VARCHAR(ORDER_DATE, 'MMMM') AS ORDER_MONTH_NAME,

    -- Missing date indicator
    CASE
        WHEN ORDER_DATE IS NULL THEN 1
        ELSE 0
    END AS IS_ORDER_DATE_MISSING,

    -- Order amount and quantity
    ORDER_AMOUNT,
    ORDER_STATUS,
    QUANTITY AS ORDER_QUANTITY,

    -- One record represents one order
    1 AS ORDER_COUNT,

    -- Valid sale indicator
    CASE
        WHEN ORDER_STATUS IN ('CANCELLED', 'RETURNED') THEN 0
        WHEN ORDER_STATUS IS NULL THEN 0
        ELSE 1
    END AS IS_VALID_SALE,

    -- Revenue from eligible orders
    CASE
        WHEN ORDER_STATUS IN ('CANCELLED', 'RETURNED') THEN 0
        WHEN ORDER_STATUS IS NULL THEN 0
        ELSE ORDER_AMOUNT
    END::NUMBER(18,2) AS ORDER_REVENUE,

    -- Order status flags
    CASE
        WHEN ORDER_STATUS = 'CANCELLED' THEN 1
        ELSE 0
    END AS IS_CANCELLED,

    CASE
        WHEN ORDER_STATUS = 'RETURNED' THEN 1
        ELSE 0
    END AS IS_RETURNED,

    CASE
        WHEN ORDER_STATUS = 'DELIVERED' THEN 1
        ELSE 0
    END AS IS_COMPLETED,

    -- Payment information
    PAYMENT_METHOD,
    PAYMENT_STATUS,

    -- Audit columns
    LOADED_AT,
    SOURCE_FILENAME

FROM SALES_BASE