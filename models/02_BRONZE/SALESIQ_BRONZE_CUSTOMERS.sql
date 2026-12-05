{{ config(materialized='table', tags=['bronze','customers']) }}

-- Bronze preserves the ingested JSON payload and file-level metadata.
SELECT
    PAYLOAD,
    SOURCE_FILENAME,
    LOADED_AT
FROM {{ source('SALESIQ_RAW', 'SALESIQ_RAW_CUSTOMERS') }}
