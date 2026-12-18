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
        TRY_TO_DATE(NULLIF(TRIM({{ raw_date }}::STRING), '')),
        TO_DATE(TRY_TO_TIMESTAMP_NTZ(NULLIF(TRIM({{ raw_date }}::STRING), ''))),
        TO_DATE(TRY_TO_TIMESTAMP_TZ(NULLIF(TRIM({{ raw_date }}::STRING), ''))),
        TO_DATE(TRY_TO_TIMESTAMP_NTZ(NULLIF(TRIM({{ raw_date }}::STRING), ''), 'YYYY-MM-DD HH24:MI:SS')),
        TO_DATE(TRY_TO_TIMESTAMP_NTZ(NULLIF(TRIM({{ raw_date }}::STRING), ''), 'DD-MM-YYYY HH24:MI:SS')),
        TO_DATE(TRY_TO_TIMESTAMP_NTZ(NULLIF(TRIM({{ raw_date }}::STRING), ''), 'DD/MM/YYYY HH24:MI:SS')),
        TRY_TO_DATE(NULLIF(TRIM({{ raw_date }}::STRING), ''), 'YYYY-MM-DD'),
        TRY_TO_DATE(NULLIF(TRIM({{ raw_date }}::STRING), ''), 'DD-MM-YYYY'),
        TRY_TO_DATE(NULLIF(TRIM({{ raw_date }}::STRING), ''), 'MM/DD/YYYY'),
        TRY_TO_DATE(NULLIF(TRIM({{ raw_date }}::STRING), ''), 'DD/MM/YYYY'),
        TRY_TO_DATE(NULLIF(TRIM({{ raw_date }}::STRING), ''), 'YYYY/MM/DD'),
        TRY_TO_DATE(NULLIF(TRIM({{ raw_date }}::STRING), ''), 'YYYYMMDD'),
        TRY_TO_DATE(NULLIF(TRIM({{ raw_date }}::STRING), ''), 'DD-MON-YYYY'),
        TRY_TO_DATE(NULLIF(TRIM({{ raw_date }}::STRING), ''), 'MM-DD-YYYY'),
        TRY_TO_DATE(NULLIF(TRIM({{ raw_date }}::STRING), ''), 'DD.MM.YYYY')
    )
{%- endmacro %}

{# Normalize a top-level JSON object or array into one row per object. #}
{% macro salesiq_flatten_payload(payload_expr) -%}
LATERAL FLATTEN(
    INPUT => IFF(
        TYPEOF({{ payload_expr }}) = 'ARRAY',
        {{ payload_expr }},
        ARRAY_CONSTRUCT({{ payload_expr }})
    )
)
{%- endmacro %}
