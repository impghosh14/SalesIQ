-- SALESIQ RAW LOAD: SUPPLIERS
-- Execute this file in a Snowflake session configured for the intended environment.
-- The active database selects DEV/TEST/PROD; the active schema selects the destination schema.
-- Run docs/snowflake_setup.sql once per account/environment before the first load.
-- This script loads both direct_data and history_data files for suppliers.

CREATE TABLE IF NOT EXISTS SALESIQ_RAW_SUPPLIERS (
    PAYLOAD          VARIANT,
    SOURCE_FILENAME  VARCHAR,
    LOADED_AT        TIMESTAMP_NTZ
);

COPY INTO SALESIQ_RAW_SUPPLIERS
    (PAYLOAD, SOURCE_FILENAME, LOADED_AT)
FROM (
    SELECT
        $1,
        METADATA$FILENAME,
        CURRENT_TIMESTAMP()::TIMESTAMP_NTZ
    FROM @RAW.SALESIQ_S3_EXT_STAGE
)
PATTERN = '(?i).*(direct_data|history_data)/suppliers/[0-9]{4}/[0-9]{2}/[0-9]{2}/[^/]+[.]json'
FILE_FORMAT = (FORMAT_NAME = 'RAW.SALESIQ_JSON_FORMAT')
ON_ERROR = 'ABORT_STATEMENT'
FORCE = FALSE;
