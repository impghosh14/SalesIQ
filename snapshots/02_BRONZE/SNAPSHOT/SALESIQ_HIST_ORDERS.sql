{% snapshot SALESIQ_HIST_ORDERS %}
{{
  config(
    target_schema=salesiq_snapshot_schema(),
    unique_key='ORDER_ID',
    strategy='check',
    check_cols=['CUSTOMER_ID', 'ORDER_DATE', 'ORDER_AMOUNT', 'ORDER_STATUS']
  )
}}
SELECT ORDER_ID, CUSTOMER_ID, ORDER_DATE, ORDER_AMOUNT, ORDER_STATUS
FROM {{ ref('SALESIQ_BRONZE_ORDERS') }}
WHERE ORDER_ID IS NOT NULL
QUALIFY ROW_NUMBER() OVER (PARTITION BY ORDER_ID ORDER BY LOADED_AT DESC, SOURCE_FILENAME DESC) = 1
{% endsnapshot %}
