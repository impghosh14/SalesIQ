{# Build the COPY statement used by both the custom materialization and run-operation. #}
{% macro salesiq_raw_copy_sql(target_relation, entity) %}
    {%- set database_name = target_relation.database | upper -%}
    {%- set entity_name = entity | lower -%}
    {%- set stage_name = '@' ~ database_name ~ '.RAW.SALESIQ_S3_EXT_STAGE' -%}
    {%- set file_format_name = database_name ~ '.RAW.SALESIQ_JSON_FORMAT' -%}
    {%- set pattern = '(?i).*(direct_data|history_data)/' ~ entity_name ~ '/[0-9]{4}/[0-9]{2}/[0-9]{2}/[^/]+[.]json' -%}
COPY INTO {{ target_relation }}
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
{% endmacro %}

{# Individual or all-entity manual invocation from dbt Cloud; no worksheet SQL required. #}
{% macro salesiq_load_raw_data(entity='all') %}
    {%- set schema_mode = env_var('DBT_SCHEMA_MODE', 'developer') | lower | trim -%}
    {%- if schema_mode == 'layer' -%}
        {%- set destination_schema = 'RAW' -%}
    {%- else -%}
        {%- set destination_schema = target.schema | upper -%}
    {%- endif -%}
    {%- set database_name = target.database | upper -%}
    {%- set entities = ['customers', 'orders', 'products', 'shipping', 'suppliers'] -%}
    {%- if entity | lower != 'all' -%}
        {%- set requested_entity = entity | lower | trim -%}
        {%- if requested_entity not in entities -%}
            {{ exceptions.raise_compiler_error("Unsupported entity '" ~ entity ~ "'. Choose customers, orders, products, shipping, suppliers, or all.") }}
        {%- endif -%}
        {%- set entities = [requested_entity] -%}
    {%- endif -%}
    {% if execute %}
        {% do run_query('CREATE SCHEMA IF NOT EXISTS ' ~ database_name ~ '.' ~ destination_schema) %}
        {% for current_entity in entities %}
            {%- set relation = api.Relation.create(database=database_name, schema=destination_schema, identifier='SALESIQ_RAW_' ~ current_entity | upper, type='table') -%}
            {% do log('Ensuring RAW table exists: ' ~ relation, info=true) %}
            {% do run_query('CREATE TABLE IF NOT EXISTS ' ~ relation ~ ' (PAYLOAD VARIANT, SOURCE_FILENAME VARCHAR, LOADED_AT TIMESTAMP_NTZ)') %}
            {% do log('Loading S3 files for entity: ' ~ current_entity, info=true) %}
            {% do run_query(salesiq_raw_copy_sql(relation, current_entity)) %}
        {% endfor %}
        {% do log('SalesIQ RAW ingestion completed: ' ~ (entities | join(', ')), info=true) %}
    {% else %}
        {% do log('SalesIQ RAW ingestion macro parsed; SQL executes with dbt run-operation.', info=true) %}
    {% endif %}
{% endmacro %}
