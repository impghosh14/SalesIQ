{% macro salesiq_ingest_from_s3(entity) %}
    {#
      COPY INTO is deliberately owned by the entity-specific
      SALESIQ_RAW_<ENTITY>_LANDING dbt model pre-hook.
      The physical Snowflake table has a _TABLE suffix so the dbt
      landing model can expose it as a normal dependency in the DAG.
    #}
    {% set database = target.database | upper %}
    {% set entity_name = entity | upper %}
    {% set entity_path = entity | lower %}
    {% set bucket = env_var('SALESIQ_S3_BUCKET', 's3-salesiq-snowflake-project-2026') | trim %}
    {% set integration = env_var('SALESIQ_STORAGE_INTEGRATION', 'SALESIQ_S3_INT') | trim %}
    {% set root_prefix = env_var('SALESIQ_S3_ROOT_PREFIX', '') | trim('/') %}
    {% set stage_name = 'SALESIQ_' ~ entity_name ~ '_EXT_STAGE' %}
    {% set format_name = 'SALESIQ_' ~ entity_name ~ '_JSON_FORMAT' %}
    {% set landing_table = database ~ '.RAW.SALESIQ_RAW_' ~ entity_name ~ '_LANDING_TABLE' %}
    {% set stage_url = 's3://' ~ bucket ~ '/' ~ (root_prefix ~ '/' if root_prefix else '') %}
    {% set pattern = '(?i).*(direct_data|history_data)/' ~ entity_path ~ '/[0-9]{4}/[0-9]{2}/[0-9]{2}/[^/]+[.]json' %}

    {% if not bucket %}
        {{ exceptions.raise_compiler_error("SALESIQ_S3_BUCKET must be set to a non-empty S3 bucket name.") }}
    {% endif %}
    {% if not integration %}
        {{ exceptions.raise_compiler_error("SALESIQ_STORAGE_INTEGRATION must be set to a non-empty Snowflake storage integration name.") }}
    {% endif %}

    {% do run_query('CREATE SCHEMA IF NOT EXISTS ' ~ database ~ '.RAW') %}
    {% do run_query("CREATE FILE FORMAT IF NOT EXISTS " ~ database ~ ".RAW." ~ format_name ~ " TYPE = JSON STRIP_OUTER_ARRAY = FALSE") %}
    {% do run_query("CREATE STAGE IF NOT EXISTS " ~ database ~ ".RAW." ~ stage_name ~ " URL = '" ~ stage_url ~ "' STORAGE_INTEGRATION = " ~ integration ~ " FILE_FORMAT = (FORMAT_NAME = '" ~ database ~ ".RAW." ~ format_name ~ "')") %}
    {% do run_query("CREATE TABLE IF NOT EXISTS " ~ landing_table ~ " (PAYLOAD VARIANT, SOURCE_FILENAME VARCHAR, LOADED_AT TIMESTAMP_NTZ)") %}

    {% set copy_sql %}
        COPY INTO {{ landing_table }} (PAYLOAD, SOURCE_FILENAME, LOADED_AT)
        FROM (
            SELECT $1, METADATA$FILENAME, CURRENT_TIMESTAMP()::TIMESTAMP_NTZ
            FROM @{{ database }}.RAW.{{ stage_name }}
        )
        PATTERN = '{{ pattern }}'
        FILE_FORMAT = (FORMAT_NAME = '{{ database }}.RAW.{{ format_name }}')
        ON_ERROR = 'ABORT_STATEMENT'
        FORCE = FALSE
    {% endset %}
    {% do run_query(copy_sql) %}
    {{ return('SELECT 1') }}
{% endmacro %}
