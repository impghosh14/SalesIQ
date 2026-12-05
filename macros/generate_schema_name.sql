{% macro generate_schema_name(custom_schema_name, node) -%}
    {%- set schema_mode = env_var('DBT_SCHEMA_MODE', 'developer') | lower | trim -%}
    {%- if schema_mode == 'layer' and custom_schema_name is not none -%}
        {{ custom_schema_name | trim | upper }}
    {%- else -%}
        {{ target.schema | trim | upper }}
    {%- endif -%}
{%- endmacro %}
