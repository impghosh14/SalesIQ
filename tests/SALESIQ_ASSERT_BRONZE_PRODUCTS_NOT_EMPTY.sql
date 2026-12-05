-- Fail clearly when an entity's source data did not produce any Bronze records.
SELECT 'PRODUCTS' AS ENTITY
WHERE (SELECT COUNT(*) FROM {{ ref('SALESIQ_BRONZE_DIM_PRODUCTS') }}) = 0
