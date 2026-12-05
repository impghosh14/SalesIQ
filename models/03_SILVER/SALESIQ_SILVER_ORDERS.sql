{{ config(materialized='table', tags=['silver','orders']) }}
WITH SOURCE_ROWS AS (
    SELECT F.VALUE AS ROW_DATA, B.LOADED_AT, B.SOURCE_FILENAME
    FROM {{ ref('SALESIQ_BRONZE_ORDERS') }} B,
         {{ salesiq_flatten_payload('B.PAYLOAD') }} F
), EXTRACTED AS (
    SELECT
        {{ salesiq_json_value('ROW_DATA', ['ORDER_ID','ORDERID','ID']) }} AS ORDER_ID,
        {{ salesiq_json_value('ROW_DATA', ['CUSTOMER_ID','CUSTOMERID']) }} AS CUSTOMER_ID,
        TRY_TO_DATE({{ salesiq_json_value('ROW_DATA', ['ORDER_DATE','ORDERDATE','DATE']) }}) AS ORDER_DATE,
        TRY_TO_DECIMAL({{ salesiq_json_value('ROW_DATA', ['ORDER_AMOUNT','TOTAL_AMOUNT','AMOUNT','TOTAL']) }}, 18, 2) AS ORDER_AMOUNT,
        {{ salesiq_json_value('ROW_DATA', ['ORDER_STATUS','STATUS']) }} AS ORDER_STATUS,
        LOADED_AT, SOURCE_FILENAME
    FROM SOURCE_ROWS
)
SELECT * FROM EXTRACTED
WHERE ORDER_ID IS NOT NULL
QUALIFY ROW_NUMBER() OVER (PARTITION BY ORDER_ID ORDER BY LOADED_AT DESC, SOURCE_FILENAME DESC) = 1
