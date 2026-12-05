# SalesIQ Data Platform

SalesIQ ingests JSON files from AWS S3 into Snowflake, transforms them with dbt, and publishes Tableau-ready reporting views.

## Architecture

- `models/01_RAW/`: five enabled dbt RAW models. A custom Snowflake materialization creates each physical RAW table and executes its entity-specific `COPY INTO`.
- `models/02_BRONZE/`: source-preserving dbt tables with JSON payload and ingestion metadata.
- `models/03_SILVER/`: typed, deduplicated and conformed tables, reusable business logic, dimensions and facts.
- `models/04_GOLD/`: final dashboard-specific Tableau views.
- `macros/materializations/salesiq_raw_copy.sql`: custom materialization that makes COPY INTO a first-class dbt model operation.
- `python_uploader/`: existing Python uploader, unchanged.

## First run

1. Complete the existing AWS/Snowflake integration setup once using `docs/snowflake_setup.sql` and `docs/aws_iam_setup.md`. The S3 bucket, integration, stage and file format are reused; this project revision does not change them.
2. Configure the dbt Cloud developer credentials with the developer's own default schema, or set `DBT_USER_SCHEMA` for local CLI use.
3. Set `DBT_SCHEMA_MODE=developer` for personal development runs.
4. Run one RAW entity with `dbt run --select SALESIQ_RAW_CUSTOMERS`, or run the full pipeline with `dbt build`.

## Scheduled environments

Create separate dbt Cloud deployment environments/jobs for DEV, TEST and PROD. Each environment must use its matching Snowflake database, role and warehouse, and set `DBT_SCHEMA_MODE=layer`. Run `dbt build`; dbt follows the model dependency graph from RAW through BRONZE and SILVER to GOLD, and runs tests. See `docs/dbt_cloud_jobs.md`.

## Schema behavior

- Developer mode: all layers are isolated in the active developer credential's `target.schema`. Each developer uses their own schema setting; no developer name is hardcoded in project SQL. The RAW materialization can create the schema when the role has `CREATE SCHEMA` on the database.
- Scheduled layer mode: models are routed to `RAW`, `BRONZE`, `SILVER` and `GOLD` in the database selected by the deployment environment.

See `dbt_README.md` for model details and `docs/dbt_cloud_jobs.md` for grants and orchestration.
