
{{ config(
    materialized = 'table',
    tags = ['silver', 'orders', 'base']
) }}

WITH SOURCE_DATA AS (

    SELECT
        Order_ID AS ORDER_ID,

        Customer_ID AS SOURCE_CUSTOMER_ID,

        Product_ID AS PRODUCT_ID,

        Order_Date AS ORDER_DATE_RAW,

        Total_Amount_INR AS ORDER_AMOUNT_RAW,

       Order_Status AS ORDER_STATUS_RAW,

        Quantity AS ORDER_QUANTITY_RAW,

       Payment_Method AS PAYMENT_METHOD,

       Payment_Status AS PAYMENT_STATUS,

        LOADED_AT,

        SOURCE_FILENAME

    FROM {{ ref('SALESIQ_BRONZE_ORDERS') }}

),

TRANSFORMED_DATA AS (

    SELECT
        ORDER_ID,

        SOURCE_CUSTOMER_ID,

        CASE
            WHEN SOURCE_CUSTOMER_ID LIKE 'CU%'
                 AND SOURCE_CUSTOMER_ID NOT LIKE 'CUS%'
            THEN 'CUS' || SUBSTR(SOURCE_CUSTOMER_ID, 3)
            ELSE SOURCE_CUSTOMER_ID
        END AS CUSTOMER_ID,

        PRODUCT_ID,

        COALESCE(
            TRY_TO_TIMESTAMP_NTZ(
                ORDER_DATE_RAW,
                'DD-MM-YYYY HH24.MI'
            ),
            TRY_TO_TIMESTAMP_NTZ(
                ORDER_DATE_RAW,
                'YYYY-MM-DD HH24:MI:SS'
            )
        ) AS ORDER_TIMESTAMP,

        TRY_TO_NUMBER(
            ORDER_AMOUNT_RAW,
            18,
            2
        ) AS ORDER_AMOUNT,

        UPPER(TRIM(ORDER_STATUS_RAW)) AS ORDER_STATUS,

        TRY_TO_NUMBER(
            ORDER_QUANTITY_RAW
        ) AS ORDER_QUANTITY,

        PAYMENT_METHOD,
        PAYMENT_STATUS,

        LOADED_AT,
        SOURCE_FILENAME,

        CASE
            WHEN ORDER_DATE_RAW IS NULL
              OR COALESCE(
                    TRY_TO_TIMESTAMP_NTZ(
                        ORDER_DATE_RAW,
                        'DD-MM-YYYY HH24.MI'
                    ),
                    TRY_TO_TIMESTAMP_NTZ(
                        ORDER_DATE_RAW,
                        'YYYY-MM-DD HH24:MI:SS'
                    )
                 ) IS NULL
            THEN 1
            ELSE 0
        END AS IS_ORDER_DATE_MISSING,

        CASE
            WHEN ORDER_AMOUNT_RAW IS NULL
              OR TRY_TO_NUMBER(
                    ORDER_AMOUNT_RAW,
                    18,
                    2
                 ) IS NULL
            THEN 1
            ELSE 0
        END AS IS_ORDER_AMOUNT_MISSING

    FROM SOURCE_DATA

),

DEDUPLICATED_DATA AS (

    SELECT *

    FROM TRANSFORMED_DATA

    QUALIFY
        CASE
            WHEN ORDER_ID IS NULL THEN 1
            ELSE ROW_NUMBER() OVER (
                PARTITION BY ORDER_ID
                ORDER BY
                    LOADED_AT DESC,
                    SOURCE_FILENAME DESC
            )
        END = 1

)

SELECT
    ORDER_ID,
    SOURCE_CUSTOMER_ID,
    CUSTOMER_ID,
    PRODUCT_ID,

    ORDER_TIMESTAMP,
    TO_DATE(ORDER_TIMESTAMP) AS ORDER_DATE,

    ORDER_AMOUNT,
    ORDER_STATUS,
    ORDER_QUANTITY,

    PAYMENT_METHOD,
    PAYMENT_STATUS,

    IS_ORDER_DATE_MISSING,
    IS_ORDER_AMOUNT_MISSING,

    LOADED_AT,
    SOURCE_FILENAME

FROM DEDUPLICATED_DATA
