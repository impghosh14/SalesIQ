-- Fail clearly when an entity's source data did not produce any Bronze records.
SELECT 'ORDERS' AS ENTITY
WHERE (SELECT COUNT(*) FROM {{ ref('SALESIQ_BRONZE_FACT_SALES') }}) = 0
