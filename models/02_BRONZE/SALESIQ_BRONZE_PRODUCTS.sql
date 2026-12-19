{{ config(materialized='table', tags=['bronze','products','base']) }}
WITH SOURCE_ROWS AS (
    SELECT F.VALUE AS ROW_DATA, R.LOADED_AT, R.SOURCE_FILENAME
    FROM {{ ref('SALESIQ_RAW_PRODUCTS') }} R,
         {{ salesiq_flatten_payload('R.PAYLOAD') }} F
)
SELECT
    ROW_DATA AS PAYLOAD,
    {{ salesiq_json_value('ROW_DATA', ['PRODUCT_ID','PRODUCTID','ID']) }} AS PRODUCT_ID,
    {{ salesiq_json_value('ROW_DATA', ['PRODUCT_NAME','PRODUCTNAME','NAME']) }} AS PRODUCT_NAME,
    {{ salesiq_json_value('ROW_DATA', ['CATEGORY','CATAGORY','PRODUCT_CATEGORY']) }} AS CATEGORY,
    {{ salesiq_json_value('ROW_DATA', ['SUB_CATEGORY','SUBCATEGORY','SUB_CATAGORY']) }} AS SUB_CATEGORY,
    TRY_TO_DECIMAL({{ salesiq_json_value('ROW_DATA', ['UNIT_PRICE','Unit_Price_INR','Unit_Price_INR','SELLING_PRICE','ACTUAL_MRP','MRP','PRICE']) }}, 18, 2) AS UNIT_PRICE,
    SOURCE_FILENAME, LOADED_AT
FROM SOURCE_ROWS
