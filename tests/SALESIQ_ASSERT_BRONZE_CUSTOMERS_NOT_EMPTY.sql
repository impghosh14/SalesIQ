-- Fail clearly when an entity's source data did not produce any Bronze records.
SELECT 'CUSTOMERS' AS ENTITY
WHERE (SELECT COUNT(*) FROM {{ ref('SALESIQ_BRONZE_DIM_CUSTOMERS') }}) = 0
