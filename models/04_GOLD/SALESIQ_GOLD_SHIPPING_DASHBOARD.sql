{{ config(materialized='view', tags=['gold','dashboard','shipping']) }}
SELECT SHIPMENT_ID, ORDER_ID, CARRIER, SHIP_DATE, DELIVERY_DATE, SHIPPING_STATUS, DELIVERY_DAYS
FROM {{ ref('SALESIQ_BRONZE_FACT_SHIPPING') }}
