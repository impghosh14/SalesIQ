{{ config(materialized='table', tags=['silver','shipping']) }}

SELECT
    PAYLOAD:shipment_id::varchar AS SHIPMENT_ID,
    PAYLOAD:order_id::varchar AS ORDER_ID,
    PAYLOAD:carrier::varchar AS CARRIER,
    try_to_date(PAYLOAD:ship_date::varchar) AS SHIP_DATE,
    try_to_date(PAYLOAD:delivery_date::varchar) AS DELIVERY_DATE,
    PAYLOAD:shipping_status::varchar AS SHIPPING_STATUS,
    LOADED_AT,
    SOURCE_FILENAME
FROM {{ ref('SALESIQ_BRONZE_SHIPPING') }}
WHERE PAYLOAD:shipment_id IS NOT NULL
QUALIFY ROW_NUMBER() OVER (
    PARTITION BY PAYLOAD:shipment_id::varchar
    ORDER BY LOADED_AT desc, SOURCE_FILENAME desc
) = 1
