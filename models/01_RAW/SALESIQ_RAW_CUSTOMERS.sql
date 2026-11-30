{{ config(
    materialized='view',
    pre_hook="{{ salesiq_ingest_from_s3('customers') }}",
    tags=['raw','ingestion','customers']
) }}

SELECT
    PAYLOAD,
    SOURCE_FILENAME,
    LOADED_AT
FROM {{ source('SALESIQ_RAW', 'SALESIQ_RAW_CUSTOMERS_LANDING') }}
