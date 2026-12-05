{{ config(materialized='table', tags=['bronze','dimension','suppliers']) }}
WITH SOURCE_ROWS AS (
    SELECT F.VALUE AS ROW_DATA, R.LOADED_AT, R.SOURCE_FILENAME
    FROM {{ ref('SALESIQ_RAW_SUPPLIERS') }} R,
         {{ salesiq_flatten_payload('R.PAYLOAD') }} F
), EXTRACTED AS (
    SELECT
        {{ salesiq_json_value('ROW_DATA', ['SUPPLIER_ID','SUPPLIERID','ID']) }} AS SUPPLIER_ID,
        {{ salesiq_json_value('ROW_DATA', ['SUPPLIER_NAME','SUPPLIERNAME','NAME']) }} AS SUPPLIER_NAME,
        {{ salesiq_json_value('ROW_DATA', ['COUNTRY']) }} AS COUNTRY,
        LOADED_AT, SOURCE_FILENAME
    FROM SOURCE_ROWS
)
SELECT * FROM EXTRACTED
WHERE SUPPLIER_ID IS NOT NULL
QUALIFY ROW_NUMBER() OVER (PARTITION BY SUPPLIER_ID ORDER BY LOADED_AT DESC, SOURCE_FILENAME DESC) = 1
