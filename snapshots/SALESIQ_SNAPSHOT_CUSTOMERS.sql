{% snapshot SALESIQ_SNAPSHOT_CUSTOMERS %}
{{
  config(
    target_schema='SNAPSHOTS',
    unique_key='CUSTOMER_ID',
    strategy='check',
    check_cols=['CUSTOMER_NAME', 'EMAIL', 'CITY', 'COUNTRY']
  )
}}
select CUSTOMER_ID, CUSTOMER_NAME, EMAIL, CITY, COUNTRY
from {{ ref('SALESIQ_SILVER_CUSTOMERS') }}
{% endsnapshot %}
