-- Fail clearly when an entity's source data did not produce any Silver records.
SELECT 'SUPPLIERS' AS ENTITY
WHERE (SELECT COUNT(*) FROM {{ ref('SALESIQ_SILVER_SUPPLIERS') }}) = 0
