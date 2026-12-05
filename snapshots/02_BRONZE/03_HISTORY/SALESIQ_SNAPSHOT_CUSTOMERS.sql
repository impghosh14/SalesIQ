{% snapshot SALESIQ_SNAPSHOT_CUSTOMERS %}
{{
  config(
    target_schema='BRONZE',
    unique_key='CUSTOMER_ID',
    strategy='check',
    check_cols=['CUSTOMER_NAME', 'EMAIL', 'CITY', 'COUNTRY']
  )
}}
SELECT CUSTOMER_ID, CUSTOMER_NAME, EMAIL, CITY, COUNTRY
FROM {{ ref('SALESIQ_BRONZE_DIM_CUSTOMERS') }}
{% endsnapshot %}
