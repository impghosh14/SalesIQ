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
    {{ salesiq_json_value('ROW_DATA', ['BRAND','BRAND_NAME','MANUFACTURER']) }} AS BRAND,
    TRY_TO_DECIMAL({{ salesiq_json_value('ROW_DATA', ['UNIT_PRICE','Unit_Price_INR','Unit_Price_INR','SELLING_PRICE','ACTUAL_MRP','MRP','PRICE']) }}, 18, 2) AS UNIT_PRICE,
      TRY_TO_NUMBER(
    {{ salesiq_json_value('ROW_DATA', ['STOCK_QUANTITY','STOCK_QTY','QUANTITY','AVAILABLE_STOCK']) }}
    ) AS STOCK_QUANTITY,
    {{ salesiq_json_value('ROW_DATA', ['SUPPLIER_ID','SUPPLIERID','VENDOR_ID']) }} AS SUPPLIER_ID,
    COALESCE(
    TRY_TO_TIMESTAMP_NTZ(
        NULLIF(TRIM(ROW_DATA:"Created_Date"::VARCHAR), ''),
        'YYYY-MM-DD HH24.MI.SS'
    ),
    TRY_TO_TIMESTAMP_NTZ(
        NULLIF(TRIM(ROW_DATA:"Created_Date"::VARCHAR), ''),
        'DD-MM-YYYY HH24.MI'
    ),
    TRY_TO_TIMESTAMP_NTZ(
        NULLIF(TRIM(ROW_DATA:"Created_Date"::VARCHAR), ''),
        'YYYY-MM-DD HH24:MI:SS'
    )
) AS CREATED_DATE,
     {{ salesiq_json_value('ROW_DATA', ['IS_TAXABLE','ISTAXABLE','TAXABLE','TAX_STATUS']) }} AS IS_TAXABLE,
    {{ salesiq_json_value('ROW_DATA', ['PRODUCT_TYPE','PRODUCTTYPE','TYPE','ITEM_TYPE']) }} AS PRODUCT_TYPE,
    {{ salesiq_json_value('ROW_DATA', ['STATUS','PRODUCT_STATUS','ACTIVE_STATUS']) }} AS STATUS,
  
    
    SOURCE_FILENAME, LOADED_AT
FROM SOURCE_ROWS
