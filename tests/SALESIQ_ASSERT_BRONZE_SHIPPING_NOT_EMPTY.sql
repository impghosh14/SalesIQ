-- Fail clearly when an entity's source data did not produce any Bronze records.
SELECT 'SHIPPING' AS ENTITY
WHERE (SELECT COUNT(*) FROM {{ ref('SALESIQ_BRONZE_FACT_SHIPPING') }}) = 0
