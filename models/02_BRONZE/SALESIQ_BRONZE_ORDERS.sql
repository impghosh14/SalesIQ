{{ config(materialized='table', tags=['bronze','orders']) }}

-- Bronze preserves the source payload and ingestion metadata.
SELECT PAYLOAD, SOURCE_FILENAME, LOADED_AT
FROM {{ ref('SALESIQ_RAW_ORDERS') }}
