-- Fail clearly when an entity's source data did not produce any Silver records.
SELECT 'CUSTOMERS' AS ENTITY
WHERE (SELECT COUNT(*) FROM {{ ref('SALESIQ_SILVER_CUSTOMERS') }}) = 0
