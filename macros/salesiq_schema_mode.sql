{# Centralized execution-mode validation for safe schema routing. #}
{% macro salesiq_schema_mode() -%}
    {%- set schema_mode = env_var('DBT_SCHEMA_MODE') | lower | trim -%}
    {%- if schema_mode not in ['developer', 'layer'] -%}
        {{ exceptions.raise_compiler_error(
            "Invalid DBT_SCHEMA_MODE='" ~ schema_mode ~ "'. Set it to 'developer' for Studio/development, or 'layer' for scheduled deployment jobs."
        ) }}
    {%- endif -%}
    {{ return(schema_mode) }}
{%- endmacro %}
