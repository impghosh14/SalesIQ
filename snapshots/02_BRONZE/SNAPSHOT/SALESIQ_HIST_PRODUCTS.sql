{% snapshot SALESIQ_HIST_PRODUCTS %}
{{
  config(
    target_schema=salesiq_snapshot_schema(),
    unique_key='PRODUCT_ID',
    strategy='check',
    check_cols=['PRODUCT_NAME', 'CATEGORY', 'SUB_CATEGORY', 'UNIT_PRICE']
  )
}}
SELECT PRODUCT_ID, PRODUCT_NAME, CATEGORY, SUB_CATEGORY, UNIT_PRICE
FROM {{ ref('SALESIQ_DIM_PRODUCTS') }}
{% endsnapshot %}
