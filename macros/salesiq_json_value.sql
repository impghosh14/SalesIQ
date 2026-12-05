{% macro salesiq_json_value(payload_expr, keys, cast_type='VARCHAR') -%}
{%- if keys | length == 1 -%}
    NULLIF(TRIM(GET_IGNORE_CASE({{ payload_expr }}, '{{ keys[0] }}')::{{ cast_type }}), '')
{%- else -%}
    COALESCE(
        {%- for key in keys %}
            NULLIF(TRIM(GET_IGNORE_CASE({{ payload_expr }}, '{{ key }}')::{{ cast_type }}), ''){% if not loop.last %},{% endif %}
        {%- endfor %}
    )
{%- endif -%}
{%- endmacro %}

{% macro salesiq_json_date(payload_expr, keys) -%}
{%- set raw_date = salesiq_json_value(payload_expr, keys) -%}
COALESCE(
    TRY_TO_DATE({{ raw_date }}),
    TO_DATE(TRY_TO_TIMESTAMP_NTZ({{ raw_date }})),
    TO_DATE(TRY_TO_TIMESTAMP_TZ({{ raw_date }})),
    TRY_TO_DATE({{ raw_date }}, 'DD-MM-YYYY'),
    TRY_TO_DATE({{ raw_date }}, 'MM/DD/YYYY'),
    TRY_TO_DATE({{ raw_date }}, 'DD/MM/YYYY'),
    TRY_TO_DATE({{ raw_date }}, 'YYYY/MM/DD'),
    TRY_TO_DATE({{ raw_date }}, 'YYYYMMDD')
)
{%- endmacro %}

{# Normalize a top-level JSON object or top-level array into one row per object. #}
{% macro salesiq_flatten_payload(payload_expr) -%}
LATERAL FLATTEN(
    INPUT => IFF(
        TYPEOF({{ payload_expr }}) = 'ARRAY',
        {{ payload_expr }},
        ARRAY_CONSTRUCT({{ payload_expr }})
    )
)
{%- endmacro %}
