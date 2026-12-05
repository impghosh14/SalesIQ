{{ config(
    materialized='salesiq_raw_copy',
    meta={'salesiq_entity': 'suppliers'},
    tags=['raw','suppliers']
) }}

-- This dbt model uses the salesiq_raw_copy materialization.
-- It creates the physical RAW table and executes COPY INTO from the shared S3 stage.
-- It selects the entity-specific S3 path through config.meta_get('salesiq_entity').
-- Select it with: dbt build --select SALESIQ_RAW_SUPPLIERS
