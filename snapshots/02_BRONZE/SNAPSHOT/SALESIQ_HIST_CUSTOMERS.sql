{% snapshot SALESIQ_HIST_CUSTOMERS %}
{{
  config(
    target_schema=salesiq_snapshot_schema(),
    unique_key='CUSTOMER_ID',
    strategy='check',
    check_cols=['CUSTOMER_NAME', 'EMAIL', 'CITY', 'COUNTRY']
  )
}}
SELECT CUSTOMER_ID, CUSTOMER_NAME, EMAIL, CITY, COUNTRY
FROM {{ ref('SALESIQ_DIM_CUSTOMERS') }}
{% endsnapshot %}
