{{ config(materialized='table', tags=['bronze','shipping']) }}

-- Bronze preserves the source payload and ingestion metadata.
SELECT PAYLOAD, SOURCE_FILENAME, LOADED_AT
FROM {{ ref('SALESIQ_RAW_SHIPPING') }}
