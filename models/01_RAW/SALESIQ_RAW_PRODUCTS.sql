{{ config(
    materialized='view',
    pre_hook="{{ salesiq_ingest_from_s3('products') }}",
    tags=['raw','ingestion','products']
) }}

SELECT
    PAYLOAD,
    SOURCE_FILENAME,
    LOADED_AT
FROM {{ source('SALESIQ_RAW', 'SALESIQ_RAW_PRODUCTS_LANDING') }}
