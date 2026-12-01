{{ config(
    materialized='view',
    pre_hook="{{ salesiq_ingest_from_s3('products') }}",
    tags=['raw','ingestion','products']
) }}

-- Dedicated ingestion model: creates/refreshes the entity landing table via COPY INTO,
-- then exposes the loaded rows as a dbt node for reliable downstream dependencies.
SELECT
    PAYLOAD,
    SOURCE_FILENAME,
    LOADED_AT
FROM {{ source('SALESIQ_RAW', 'SALESIQ_RAW_PRODUCTS_LANDING_TABLE') }}
