{{ config(materialized='table', tags=['bronze','suppliers']) }}

-- Bronze preserves the source payload and ingestion metadata.
SELECT PAYLOAD, SOURCE_FILENAME, LOADED_AT
FROM {{ ref('SALESIQ_RAW_SUPPLIERS') }}
