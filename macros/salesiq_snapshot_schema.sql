{% macro salesiq_snapshot_schema() -%}
    {%- set schema_mode = env_var('DBT_SCHEMA_MODE', 'developer') | lower | trim -%}
    {%- if schema_mode == 'layer' -%}
        BRONZE
    {%- else -%}
        {{ target.schema | trim | upper }}
    {%- endif -%}
{%- endmacro %}
