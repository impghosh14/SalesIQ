{{ config(
    materialized='view',
    pre_hook="{{ salesiq_ingest_from_s3('orders') }}",
    tags=['raw','ingestion','orders']
) }}

SELECT
    PAYLOAD,
    SOURCE_FILENAME,
    LOADED_AT
FROM {{ source('SALESIQ_RAW', 'SALESIQ_RAW_ORDERS_LANDING') }}
