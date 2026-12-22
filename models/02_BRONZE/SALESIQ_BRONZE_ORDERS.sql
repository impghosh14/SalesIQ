{{ config(materialized='table', tags=['bronze','orders','base']) }}
WITH SOURCE_ROWS AS (
    SELECT F.VALUE AS ROW_DATA, R.LOADED_AT, R.SOURCE_FILENAME
    FROM {{ ref('SALESIQ_RAW_ORDERS') }} R,
         {{ salesiq_flatten_payload('R.PAYLOAD') }} F
)
SELECT
    ROW_DATA AS PAYLOAD,
    {{ salesiq_json_value('ROW_DATA', ['ORDER_ID','ORDERID','ID']) }} AS ORDER_ID,
    {{ salesiq_json_value('ROW_DATA', ['CUSTOMER_ID','CUSTOMERID']) }} AS CUSTOMER_ID,
 COALESCE(
    TRY_TO_TIMESTAMP_NTZ(
        NULLIF(TRIM(ROW_DATA:"Order_Date"::VARCHAR), ''),
        'YYYY-MM-DD HH24.MI.SS'
    ),
    TRY_TO_TIMESTAMP_NTZ(
        NULLIF(TRIM(ROW_DATA:"Order_Date"::VARCHAR), ''),
        'DD-MM-YYYY HH24.MI'
    ),
    TRY_TO_TIMESTAMP_NTZ(
        NULLIF(TRIM(ROW_DATA:"Order_Date"::VARCHAR), ''),
        'YYYY-MM-DD HH24:MI:SS'
    )
) AS ORDER_DATE,
    {{ salesiq_json_value('ROW_DATA', ['PRODUCT_ID','PRODUCTID','PRODUCT_CODE']) }} AS PRODUCT_ID,
    {{ salesiq_json_value('ROW_DATA', ['QUANTITY','QTY','ORDER_QUANTITY']) }} AS QUANTITY,
   TRY_TO_DECIMAL({{ salesiq_json_value('ROW_DATA', ['ORDER_AMOUNT','TOTAL_AMOUNT','Total_Amount_INR','AMOUNT','TOTAL','GRAND_TOTAL']) }}, 18, 2) AS ORDER_AMOUNT,
    {{ salesiq_json_value('ROW_DATA', ['PAYMENT_METHOD','PAYMENTMODE','PAYMENT_TYPE','PAYMENT_MODE']) }} AS PAYMENT_METHOD,
    {{ salesiq_json_value('ROW_DATA', ['PAYMENT_STATUS','PAYMENTSTATUS','TRANSACTION_STATUS']) }} AS PAYMENT_STATUS,
    {{ salesiq_json_value('ROW_DATA', ['ORDER_STATUS','STATUS']) }} AS ORDER_STATUS,
   
    
    
    SOURCE_FILENAME, LOADED_AT
FROM SOURCE_ROWS
