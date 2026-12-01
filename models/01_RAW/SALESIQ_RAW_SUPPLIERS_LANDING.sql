{{ config(
    materialized='view',
    pre_hook="{{ salesiq_ingest_from_s3('suppliers') }}",
    tags=['raw','ingestion','suppliers']
) }}

-- Dedicated ingestion model: creates/refreshes the entity landing table via COPY INTO,
-- then exposes the loaded rows as a dbt node for reliable downstream dependencies.
SELECT
    PAYLOAD,
    SOURCE_FILENAME,
    LOADED_AT
FROM {{ source('SALESIQ_RAW', 'SALESIQ_RAW_SUPPLIERS_LANDING_TABLE') }}
