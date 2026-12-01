{{ config(materialized='view', tags=['business','products','suppliers']) }}

-- Example business layer: product/supplier association.
-- The starter source contract does not define PRODUCT_ID ON suppliers, so this
-- model intentionally does not invent a join key. It provides a union-ready
-- supplier reference view for downstream business rules.
SELECT
    SUPPLIER_ID,
    SUPPLIER_NAME,
    COUNTRY AS SUPPLIER_COUNTRY
FROM {{ ref('SALESIQ_SILVER_SUPPLIERS') }}
