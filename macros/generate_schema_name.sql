{% macro generate_schema_name(custom_schema_name, node) -%}
    {%- set schema_mode = salesiq_schema_mode() -%}

    {%- if schema_mode == 'layer' -%}
        {%- if custom_schema_name is none -%}
            {%- if node.name == 'inline' -%}
                {{ target.schema | trim | upper }}
            {%- else -%}
                {{ exceptions.raise_compiler_error(
                    "Layer routing is enabled, but no +schema is configured for model " ~ node.name
                ) }}
            {%- endif -%}
        {%- else -%}
            {{ custom_schema_name | trim | upper }}
        {%- endif -%}
    {%- else -%}
        {%- if target.schema is none or target.schema | trim == '' -%}
            {{ exceptions.raise_compiler_error(
                "Studio/developer routing requires a personal target.schema. Configure your dbt development credentials."
            ) }}
        {%- endif -%}
        {{ target.schema | trim | upper }}
    {%- endif -%}
{%- endmacro %}
