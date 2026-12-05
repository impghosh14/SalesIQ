{{ config(materialized='table', tags=['bronze','dimension','customers']) }}
WITH SOURCE_ROWS AS (
    SELECT F.VALUE AS ROW_DATA, R.LOADED_AT, R.SOURCE_FILENAME
    FROM {{ ref('SALESIQ_RAW_CUSTOMERS') }} R,
         {{ salesiq_flatten_payload('R.PAYLOAD') }} F
), EXTRACTED AS (
    SELECT
        {{ salesiq_json_value('ROW_DATA', ['CUSTOMER_ID','CUSTOMERID','ID']) }} AS CUSTOMER_ID,
        {{ salesiq_json_value('ROW_DATA', ['CUSTOMER_NAME','CUSTOMERNAME','NAME','FULL_NAME']) }} AS CUSTOMER_NAME,
        {{ salesiq_json_value('ROW_DATA', ['EMAIL','EMAIL_ADDRESS']) }} AS EMAIL,
        {{ salesiq_json_value('ROW_DATA', ['CITY']) }} AS CITY,
        {{ salesiq_json_value('ROW_DATA', ['COUNTRY']) }} AS COUNTRY,
        LOADED_AT, SOURCE_FILENAME
    FROM SOURCE_ROWS
)
SELECT * FROM EXTRACTED
WHERE CUSTOMER_ID IS NOT NULL
QUALIFY ROW_NUMBER() OVER (PARTITION BY CUSTOMER_ID ORDER BY LOADED_AT DESC, SOURCE_FILENAME DESC) = 1
