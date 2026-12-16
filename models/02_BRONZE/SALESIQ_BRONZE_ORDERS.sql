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

   {{ salesiq_json_date('ROW_DATA', ['ORDER_DATE','Order_Date','ORDERDATE','DATE','CREATED_DATE','ORDER_CREATED_DATE']) }} AS ORDER_DATE,
  /*TRY_TO_DATE(
    LEFT(ROW_DATA:"Order_Date"::VARCHAR, 10),
    'DD-MM-YYYY'
) AS ORDER_DATE,*/

    TRY_TO_DECIMAL({{ salesiq_json_value('ROW_DATA', ['ORDER_AMOUNT','TOTAL_AMOUNT','Total_Amount_INR','AMOUNT','TOTAL','GRAND_TOTAL']) }}, 18, 2) AS ORDER_AMOUNT,
   /*TRY_TO_DECIMAL(
    ROW_DATA:"Total_Amount_INR"::VARCHAR,
    18,
    2
) AS ORDER_AMOUNT,*/
    {{ salesiq_json_value('ROW_DATA', ['ORDER_STATUS','STATUS']) }} AS ORDER_STATUS,
    SOURCE_FILENAME, LOADED_AT
FROM SOURCE_ROWS
