{{ config(materialized='table', tags=['silver','suppliers']) }}

SELECT
    PAYLOAD:supplier_id::varchar AS SUPPLIER_ID,
    PAYLOAD:supplier_name::varchar AS SUPPLIER_NAME,
    PAYLOAD:country::varchar AS COUNTRY,
    LOADED_AT,
    SOURCE_FILENAME
FROM {{ ref('SALESIQ_BRONZE_SUPPLIERS') }}
WHERE PAYLOAD:supplier_id IS NOT NULL
QUALIFY ROW_NUMBER() OVER (
    PARTITION BY PAYLOAD:supplier_id::varchar
    ORDER BY LOADED_AT desc, SOURCE_FILENAME desc
) = 1
