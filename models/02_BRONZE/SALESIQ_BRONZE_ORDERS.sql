{{ config(materialized='view', tags=['bronze','orders']) }}

-- Bronze preserves the source PAYLOAD AND ingestion metadata without business transformations.
SELECT
    PAYLOAD,
    SOURCE_FILENAME,
    LOADED_AT
FROM {{ ref('SALESIQ_RAW_ORDERS') }}
