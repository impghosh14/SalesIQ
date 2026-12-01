{{ config(
    materialized='view',
    tags=['raw','shipping']
) }}

-- Curated RAW entry point; the dedicated LANDING model owns the S3 COPY INTO operation.
SELECT
    PAYLOAD,
    SOURCE_FILENAME,
    LOADED_AT
FROM {{ ref('SALESIQ_RAW_SHIPPING_LANDING') }}
