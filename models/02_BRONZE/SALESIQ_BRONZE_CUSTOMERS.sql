{{ config(materialized='table', tags=['bronze','customers','base']) }}
WITH SOURCE_ROWS AS (
    SELECT F.VALUE AS ROW_DATA, R.LOADED_AT, R.SOURCE_FILENAME
    FROM {{ ref('SALESIQ_RAW_CUSTOMERS') }} R,
         {{ salesiq_flatten_payload('R.PAYLOAD') }} F
)
SELECT
    ROW_DATA AS PAYLOAD,
    {{ salesiq_json_value('ROW_DATA', ['CUSTOMER_ID','CUSTOMERID','ID']) }} AS CUSTOMER_ID,
    {{ salesiq_json_value('ROW_DATA', ['CUSTOMER_NAME','CUSTOMERNAME','NAME','FULL_NAME']) }} AS CUSTOMER_NAME,
    {{ salesiq_json_value('ROW_DATA', ['EMAIL','EMAIL_ADDRESS']) }} AS EMAIL,
    {{ salesiq_json_value('ROW_DATA', ['CITY']) }} AS CITY,
    {{ salesiq_json_value('ROW_DATA', ['COUNTRY']) }} AS COUNTRY,
    SOURCE_FILENAME, LOADED_AT
FROM SOURCE_ROWS


