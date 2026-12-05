{#
  Automated SalesIQ RAW ingestion.
  Run before dbt build in a scheduled job:
    dbt run-operation salesiq_load_raw_data --target dev

  DBT_SCHEMA_MODE=layer  -> loads into <target.database>.RAW
  DBT_SCHEMA_MODE=developer -> loads into <target.database>.<target.schema>

  The external stage and JSON file format are shared objects in
  <target.database>.RAW and are created once by docs/snowflake_setup.sql.
#}
{% macro salesiq_load_raw_data(entity='all') %}
    {%- set schema_mode = env_var('DBT_SCHEMA_MODE', 'developer') | lower -%}
    {%- if schema_mode == 'layer' -%}
        {%- set destination_schema = 'RAW' -%}
    {%- else -%}
        {%- set destination_schema = target.schema | upper -%}
    {%- endif -%}

    {%- set entities = ['customers', 'orders', 'products', 'shipping', 'suppliers'] -%}
    {%- if entity | lower != 'all' -%}
        {%- set requested_entity = entity | lower -%}
        {%- if requested_entity not in entities -%}
            {{ exceptions.raise_compiler_error(
                "Unsupported SalesIQ RAW entity '" ~ entity ~ "'. Choose customers, orders, products, shipping, suppliers, or all."
            ) }}
        {%- endif -%}
        {%- set entities = [requested_entity] -%}
    {%- endif -%}

    {%- set database_name = target.database | upper -%}
    {%- set stage_name = '@' ~ database_name ~ '.RAW.SALESIQ_S3_EXT_STAGE' -%}
    {%- set file_format_name = database_name ~ '.RAW.SALESIQ_JSON_FORMAT' -%}

    {% if execute %}
        {% do log('SalesIQ RAW ingestion target: ' ~ database_name ~ '.' ~ destination_schema, info=true) %}
        {% for current_entity in entities %}
            {%- set table_name = 'SALESIQ_RAW_' ~ current_entity | upper -%}
            {%- set full_table_name = database_name ~ '.' ~ destination_schema ~ '.' ~ table_name -%}
            {%- set pattern = '(?i).*(direct_data|history_data)/' ~ current_entity ~ '/[0-9]{4}/[0-9]{2}/[0-9]{2}/[^/]+[.]json' -%}

            {% do log('Ensuring RAW table exists: ' ~ full_table_name, info=true) %}
            {% do run_query(
                'CREATE TABLE IF NOT EXISTS ' ~ full_table_name ~ ' (' ~
                'PAYLOAD VARIANT, ' ~
                'SOURCE_FILENAME VARCHAR, ' ~
                'LOADED_AT TIMESTAMP_NTZ)'
            ) %}

            {% do log('Loading S3 files for entity: ' ~ current_entity, info=true) %}
            {% set copy_sql %}
                COPY INTO {{ full_table_name }}
                    (PAYLOAD, SOURCE_FILENAME, LOADED_AT)
                FROM (
                    SELECT
                        $1,
                        METADATA$FILENAME,
                        CURRENT_TIMESTAMP()::TIMESTAMP_NTZ
                    FROM {{ stage_name }}
                )
                PATTERN = '{{ pattern }}'
                FILE_FORMAT = (FORMAT_NAME = '{{ file_format_name }}')
                ON_ERROR = 'ABORT_STATEMENT'
                FORCE = FALSE
            {% endset %}
            {% do run_query(copy_sql) %}
        {% endfor %}
        {% do log('SalesIQ RAW ingestion completed for: ' ~ (entities | join(', ')), info=true) %}
    {% else %}
        {% do log('SalesIQ RAW ingestion macro parsed; SQL executes when invoked with dbt run-operation.', info=true) %}
    {% endif %}
{% endmacro %}
