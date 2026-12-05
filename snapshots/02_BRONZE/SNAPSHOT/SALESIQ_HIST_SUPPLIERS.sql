{% snapshot SALESIQ_HIST_SUPPLIERS %}
{{
  config(
    target_schema=salesiq_snapshot_schema(),
    unique_key='SUPPLIER_ID',
    strategy='check',
    check_cols=['SUPPLIER_NAME', 'COUNTRY']
  )
}}
SELECT SUPPLIER_ID, SUPPLIER_NAME, COUNTRY
FROM {{ ref('SALESIQ_DIM_SUPPLIERS') }}
{% endsnapshot %}
