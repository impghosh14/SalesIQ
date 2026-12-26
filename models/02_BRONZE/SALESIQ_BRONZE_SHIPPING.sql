{{ config(materialized='table', tags=['bronze','shipping','base']) }}
WITH SOURCE_ROWS AS (
    SELECT F.VALUE AS ROW_DATA, R.LOADED_AT, R.SOURCE_FILENAME
    FROM {{ ref('SALESIQ_RAW_SHIPPING') }} R,
         {{ salesiq_flatten_payload('R.PAYLOAD') }} F
)
SELECT
    ROW_DATA AS PAYLOAD,
    {{ salesiq_json_value('ROW_DATA', ['SHIPMENT_ID','SHIPPING_ID','SHIPMENTID','ID']) }} AS SHIPMENT_ID,
    {{ salesiq_json_value('ROW_DATA', ['ORDER_ID','ORDERID']) }} AS ORDER_ID,
    {{ salesiq_json_value('ROW_DATA', ['CARRIER','SHIPPING_PARTNER','COURIER','CARRIER_NAME']) }} AS CARRIER,
    {{ salesiq_json_value('ROW_DATA', ['TRACKING_NUMBER','TRACKINGNUMBER','TRACKING_ID','AWB_NUMBER']) }} AS TRACKING_NUMBER,
 COALESCE(
    TRY_TO_TIMESTAMP_NTZ(
        NULLIF(TRIM(ROW_DATA:"Ship_Date"::VARCHAR), ''),
        'YYYY-MM-DD HH24.MI.SS'
    ),
    TRY_TO_TIMESTAMP_NTZ(
        NULLIF(TRIM(ROW_DATA:"Ship_Date"::VARCHAR), ''),
        'DD-MM-YYYY HH24.MI'
    ),
    TRY_TO_TIMESTAMP_NTZ(
        NULLIF(TRIM(ROW_DATA:"Ship_Date"::VARCHAR), ''),
        'YYYY-MM-DD HH24:MI:SS'
    )
) AS SHIP_DATE,
COALESCE(
    TRY_TO_TIMESTAMP_NTZ(
        NULLIF(TRIM(ROW_DATA:"Delivery_Date"::VARCHAR), ''),
        'YYYY-MM-DD HH24.MI.SS'
    ),
    TRY_TO_TIMESTAMP_NTZ(
        NULLIF(TRIM(ROW_DATA:"Delivery_Date"::VARCHAR), ''),
        'DD-MM-YYYY HH24.MI'
    ),
    TRY_TO_TIMESTAMP_NTZ(
        NULLIF(TRIM(ROW_DATA:"Delivery_Date"::VARCHAR), ''),
        'YYYY-MM-DD HH24:MI:SS'
    )
) AS DELIVERY_DATE,
    {{ salesiq_json_value('ROW_DATA', ['SHIPPING_STATUS','SHIPMENT_STATUS','STATUS','DELIVERY_STATUS']) }} AS SHIPPING_STATUS,
    {{ salesiq_json_value('ROW_DATA', ['DESTINATION_CITY','DESTINATIONCITY','DELIVERY_CITY']) }} AS DESTINATION_CITY,
    {{ salesiq_json_value('ROW_DATA', ['DESTINATION_STATE','DESTINATIONSTATE','DELIVERY_STATE']) }} AS DESTINATION_STATE,
    TRY_TO_DECIMAL(
    {{ salesiq_json_value('ROW_DATA', ['SHIPPING_COST_INR','SHIPPING_COST','SHIP_COST','COST']) }},
    18,2
) AS SHIPPING_COST_INR,
    SOURCE_FILENAME, LOADED_AT
FROM SOURCE_ROWS
