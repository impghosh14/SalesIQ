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
    {{ salesiq_json_value('ROW_DATA', ['CONTACT_NAME','CONTACTNAME','CONTACT_PERSON','CONTACT']) }} AS CONTACT_NAME,
    {{ salesiq_json_value('ROW_DATA', ['EMAIL','EMAIL_ID','EMAIL_ADDRESS']) }} AS EMAIL,
    {{ salesiq_json_value('ROW_DATA', ['PHONE','PHONE_NUMBER','MOBILE','MOBILE_NUMBER','CONTACT_NUMBER']) }} AS PHONE,
    {{ salesiq_json_value('ROW_DATA', ['CITY']) }} AS CITY,
    {{ salesiq_json_value('ROW_DATA', ['STATE','STATE_NAME']) }} AS STATE,
    {{ salesiq_json_value('ROW_DATA', ['COUNTRY']) }} AS COUNTRY,
    COALESCE(
    TRY_TO_TIMESTAMP_NTZ(
        NULLIF(TRIM(ROW_DATA:"Contract_Start_Date"::VARCHAR), ''),
        'YYYY-MM-DD HH24.MI.SS'
    ),
    TRY_TO_TIMESTAMP_NTZ(
        NULLIF(TRIM(ROW_DATA:"Contract_Start_Date"::VARCHAR), ''),
        'DD-MM-YYYY HH24.MI'
    ),
    TRY_TO_TIMESTAMP_NTZ(
        NULLIF(TRIM(ROW_DATA:"Contract_Start_Date"::VARCHAR), ''),
        'YYYY-MM-DD HH24:MI:SS'
    )
) AS CONTRACT_START_DATE,
    {{ salesiq_json_value('ROW_DATA', ['STATUS','SUPPLIER_STATUS','ACCOUNT_STATUS']) }} AS STATUS,
    SOURCE_FILENAME, LOADED_AT
FROM SOURCE_ROWS
