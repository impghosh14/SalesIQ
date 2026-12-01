{{ config(materialized='view', tags=['business','shipping']) }}

SELECT SHIPMENT_ID, ORDER_ID, CARRIER, SHIP_DATE, DELIVERY_DATE, SHIPPING_STATUS
FROM {{ ref('SALESIQ_SILVER_SHIPPING') }}
