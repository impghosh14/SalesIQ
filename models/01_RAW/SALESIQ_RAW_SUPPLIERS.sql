{{ config(materialized='salesiq_raw_copy', salesiq_entity='suppliers', tags=['raw','suppliers']) }}

-- This dbt model uses the salesiq_raw_copy materialization.
-- It creates the physical RAW table and executes COPY INTO from the shared S3 stage.
-- Select it with: dbt run --select SALESIQ_RAW_SUPPLIERS
