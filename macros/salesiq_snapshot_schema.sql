{% macro salesiq_snapshot_schema() -%}
    {%- set schema_mode = salesiq_schema_mode() -%}
    {%- if schema_mode == 'layer' -%}
        BRONZE
    {%- else -%}
        {%- if target.schema is none or target.schema | trim == '' -%}
            {{ exceptions.raise_compiler_error(
                "Studio/developer snapshot routing requires a personal target.schema. Configure your dbt development credentials."
            ) }}
        {%- endif -%}
        {{ target.schema | trim | upper }}
    {%- endif -%}
{%- endmacro %}
