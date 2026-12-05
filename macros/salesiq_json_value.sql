{% macro salesiq_json_value(payload_expr, keys, cast_type='VARCHAR') -%}
COALESCE(
    {%- for key in keys %}
        NULLIF(TRIM(GET_IGNORE_CASE({{ payload_expr }}, '{{ key }}')::{{ cast_type }}), ''){% if not loop.last %},{% endif %}
    {%- endfor %}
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
