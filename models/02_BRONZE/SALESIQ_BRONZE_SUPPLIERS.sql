{{ config(materialized='table', tags=['bronze','suppliers','base']) }}
WITH SOURCE_ROWS AS (
    SELECT F.VALUE AS ROW_DATA, R.LOADED_AT, R.SOURCE_FILENAME
    FROM {{ ref('SALESIQ_RAW_SUPPLIERS') }} R,
         {{ salesiq_flatten_payload('R.PAYLOAD') }} F
)
SELECT
    ROW_DATA AS PAYLOAD,
    {{ salesiq_json_value('ROW_DATA', ['SUPPLIER_ID','SUPPLIERID','ID']) }} AS SUPPLIER_ID,
    {{ salesiq_json_value('ROW_DATA', ['SUPPLIER_NAME','SUPPLIERNAME','NAME']) }} AS SUPPLIER_NAME,
    {{ salesiq_json_value('ROW_DATA', ['COUNTRY']) }} AS COUNTRY,
    SOURCE_FILENAME, LOADED_AT
FROM SOURCE_ROWS
