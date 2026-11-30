{{ config(
    materialized='view',
    pre_hook="{{ salesiq_ingest_from_s3('suppliers') }}",
    tags=['raw','ingestion','suppliers']
) }}

SELECT
    PAYLOAD,
    SOURCE_FILENAME,
    LOADED_AT
FROM {{ source('SALESIQ_RAW', 'SALESIQ_RAW_SUPPLIERS_LANDING') }}
