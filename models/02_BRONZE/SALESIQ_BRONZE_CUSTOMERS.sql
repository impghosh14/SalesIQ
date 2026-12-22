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
    {{ salesiq_json_value('ROW_DATA', ['PHONE','PHONE_NUMBER','MOBILE','MOBILE_NUMBER','CONTACT_NUMBER']) }} AS PHONE,
 COALESCE(
    TRY_TO_TIMESTAMP_NTZ(
        NULLIF(TRIM(ROW_DATA:"Signup_Date"::VARCHAR), ''),
        'YYYY-MM-DD HH24.MI.SS'
    ),
    TRY_TO_TIMESTAMP_NTZ(
        NULLIF(TRIM(ROW_DATA:"Signup_Date"::VARCHAR), ''),
        'DD-MM-YYYY HH24.MI'
    ),
    TRY_TO_TIMESTAMP_NTZ(
        NULLIF(TRIM(ROW_DATA:"Signup_Date"::VARCHAR), ''),
        'YYYY-MM-DD HH24:MI:SS'
    )
) AS SINGUP_DATE,
    {{ salesiq_json_value('ROW_DATA', ['CITY']) }} AS CITY,
    {{ salesiq_json_value('ROW_DATA', ['STATE','STATE_NAME']) }} AS STATE,
    {{ salesiq_json_value('ROW_DATA', ['COUNTRY']) }} AS COUNTRY, 
    {{ salesiq_json_value('ROW_DATA', ['POSTAL_CODE','POSTCODE','ZIP_CODE','ZIPCODE','PIN_CODE','PINCODE']) }} AS POSTAL_CODE,
    {{ salesiq_json_value('ROW_DATA', ['STATUS','CUSTOMER_STATUS','ACCOUNT_STATUS']) }} AS STATUS,
    SOURCE_FILENAME, LOADED_AT
FROM SOURCE_ROWS


