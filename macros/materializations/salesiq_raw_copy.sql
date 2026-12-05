{% materialization salesiq_raw_copy, adapter='snowflake' %}
    {%- set target_relation = this.incorporate(type='table') -%}
    {%- set entity_name = config.get('salesiq_entity') -%}
    {% if entity_name is none %}
        {{ exceptions.raise_compiler_error("salesiq_entity must be configured for RAW model " ~ this.identifier) }}
    {% endif %}
    {% if execute %}
        {% do log('Preparing RAW ingestion model: ' ~ target_relation, info=true) %}
        {% do adapter.create_schema(target_relation) %}
        {% if load_relation(target_relation) is none %}
            {% call statement('create_raw_table') %}
                CREATE TABLE {{ target_relation }} (
                    PAYLOAD VARIANT,
                    SOURCE_FILENAME VARCHAR,
                    LOADED_AT TIMESTAMP_NTZ
                )
            {% endcall %}
        {% endif %}
        {% call statement('copy_raw_files') %}
            {{ salesiq_raw_copy_sql(target_relation, entity_name) }}
        {% endcall %}
    {% endif %}
    {{ return({'relations': [target_relation]}) }}
{% endmaterialization %}
