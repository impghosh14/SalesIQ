-- Fail clearly when an entity's source data did not produce any Silver records.
SELECT 'SHIPPING' AS ENTITY
WHERE (SELECT COUNT(*) FROM {{ ref('SALESIQ_SILVER_SHIPPING') }}) = 0
