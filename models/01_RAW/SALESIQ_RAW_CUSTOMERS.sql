-- SALESIQ RAW LOAD: CUSTOMERS
-- Reference/manual SQL equivalent. Scheduled ingestion uses the salesiq_load_raw_data dbt macro.
-- The dbt target selects DEV/TEST/PROD; DBT_SCHEMA_MODE selects RAW or the developer schema.
-- Run docs/snowflake_setup.sql once per account/environment before the first load.
-- This script loads both direct_data and history_data files for customers.

CREATE TABLE IF NOT EXISTS SALESIQ_RAW_CUSTOMERS (
    PAYLOAD          VARIANT,
    SOURCE_FILENAME  VARCHAR,
    LOADED_AT        TIMESTAMP_NTZ
);

COPY INTO SALESIQ_RAW_CUSTOMERS
    (PAYLOAD, SOURCE_FILENAME, LOADED_AT)
FROM (
    SELECT
        $1,
        METADATA$FILENAME,
        CURRENT_TIMESTAMP()::TIMESTAMP_NTZ
    FROM @RAW.SALESIQ_S3_EXT_STAGE
)
PATTERN = '(?i).*(direct_data|history_data)/customers/[0-9]{4}/[0-9]{2}/[0-9]{2}/[^/]+[.]json'
FILE_FORMAT = (FORMAT_NAME = 'RAW.SALESIQ_JSON_FORMAT')
ON_ERROR = 'ABORT_STATEMENT'
FORCE = FALSE;
