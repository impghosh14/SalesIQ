{{ config(materialized='table', tags=['silver','products']) }}

SELECT
    PAYLOAD:product_id::varchar AS PRODUCT_ID,
    PAYLOAD:product_name::varchar AS PRODUCT_NAME,
    PAYLOAD:category::varchar AS CATEGORY,
    try_to_decimal(PAYLOAD:unit_price::varchar, 18, 2) AS UNIT_PRICE,
    LOADED_AT,
    SOURCE_FILENAME
FROM {{ ref('SALESIQ_BRONZE_PRODUCTS') }}
WHERE PAYLOAD:product_id IS NOT NULL
QUALIFY ROW_NUMBER() OVER (
    PARTITION BY PAYLOAD:product_id::varchar
    ORDER BY LOADED_AT desc, SOURCE_FILENAME desc
) = 1
