# SalesIQ Data Platform

SalesIQ ingests JSON files from AWS S3 into Snowflake, transforms them with dbt, and publishes Tableau-ready reporting views.

## Architecture

- `models/01_RAW/`: five enabled dbt RAW models. Each creates its physical RAW table and executes its entity-specific `COPY INTO`; payload and ingestion metadata are retained here.
- `models/02_BRONZE/01_DIMENSION/`: typed, deduplicated customer, product and supplier dimensions.
- `models/02_BRONZE/02_FACT/`: sales and shipping fact tables, including customer enrichment and shipping date/duration logic.
- `snapshots/02_BRONZE/03_HISTORY/`: dbt SCD Type 2 snapshots. Customer attribute changes are versioned with `DBT_VALID_FROM` / `DBT_VALID_TO` metadata.
- `models/04_GOLD/`: final Tableau dashboard views.
- `python_uploader/`: existing Python uploader, unchanged.

The pass-through Bronze copies and the separate Silver layer have been removed. RAW is the immutable landing layer; Bronze now contains the first useful typed business entities.

## First run

1. Reuse the existing AWS/Snowflake integration, external stage and JSON file format; no S3/IAM changes are included in this revision.
2. Configure dbt Cloud developer credentials with the developer's own default schema.
3. Set `DBT_SCHEMA_MODE=developer` for personal development runs.
4. Run `dbt build` (or `dbt build --select SALESIQ_RAW_SHIPPING+` to ingest shipping and build its downstream models).

## Scheduled environments

Create separate dbt Cloud deployment jobs for DEV, TEST and PROD. Each environment uses its matching Snowflake database, role and warehouse and sets `DBT_SCHEMA_MODE=layer`. Run `dbt build`; dbt follows RAW → BRONZE → GOLD and executes tests/snapshots according to the configured job commands. See `docs/dbt_cloud_jobs.md`.

## Schema behavior

- Developer mode: all models use the active developer target schema.
- Scheduled layer mode: models route to `RAW`, `BRONZE` and `GOLD` in the selected environment database. Snapshots use `BRONZE` as their target schema.

See `dbt_README.md` for model details and `docs/dbt_cloud_jobs.md` for grants and orchestration.
