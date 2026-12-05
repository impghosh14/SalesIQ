{{ config(materialized='table', tags=['silver','customers']) }}

SELECT
    PAYLOAD:customer_id::varchar AS CUSTOMER_ID,
    PAYLOAD:customer_name::varchar AS CUSTOMER_NAME,
    PAYLOAD:email::varchar AS EMAIL,
    PAYLOAD:city::varchar AS CITY,
    PAYLOAD:country::varchar AS COUNTRY,
    LOADED_AT,
    SOURCE_FILENAME
FROM {{ ref('SALESIQ_BRONZE_CUSTOMERS') }}
WHERE PAYLOAD:customer_id IS NOT NULL
QUALIFY ROW_NUMBER() OVER (
    PARTITION BY PAYLOAD:customer_id::varchar
    ORDER BY LOADED_AT desc, SOURCE_FILENAME desc
) = 1
