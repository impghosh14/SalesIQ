# SalesIQ Data Platform

SalesIQ loads JSON files from AWS S3 into Snowflake through dbt. The project keeps the existing RAW ingestion layout, creates structured BRONZE source models, maintains SCD Type 2 snapshots associated with BRONZE, and now includes example business-ready SILVER tables and GOLD reporting views.

## Architecture

```text
models/
  01_RAW/                         # entity-specific COPY INTO models
  02_BRONZE/
    SALESIQ_BRONZE_<ENTITY>.sql   # typed source attributes + full JSON payload + metadata
    DIM/                          # SALESIQ_DIM_* dimensions
    FACT/                         # SALESIQ_FACT_* facts
  03_SILVER/
    SALESIQ_SILVER_ACTIVE_ORDERS_CURRENT_MONTH.sql
    SALESIQ_SILVER_COMPLETED_SALES.sql
  04_GOLD/
    SALESIQ_GOLD_ACTIVE_ORDERS_CURRENT_MONTH.sql
    SALESIQ_GOLD_COMPLETED_SALES.sql
snapshots/02_BRONZE/SNAPSHOT/     # SALESIQ_HIST_* dbt SCD Type 2 snapshots
macros/                           # schema routing, JSON/date extraction, RAW ingestion
python_uploader/                  # original uploader; unchanged
```

The snapshot SQL files must live under dbt's configured `snapshot-paths`; therefore they are physically under `snapshots/02_BRONZE/SNAPSHOT/`, while their target schema is BRONZE in layer mode. They are not ordinary models and cannot be placed under `models/02_BRONZE/` and still be discovered by dbt's snapshot command.

## Data flow

1. **RAW** stores the original JSON payload as VARIANT, source filename and load timestamp. Direct and history S3 prefixes are loaded with `FORCE=FALSE`.
2. **BRONZE base models** flatten top-level JSON objects/arrays, expose supported attributes as typed columns, preserve the full source object in `PAYLOAD`, and retain ingestion metadata.
3. **BRONZE/DIM** contains deduplicated customer, product and supplier dimensions. **BRONZE/FACT** contains entity-level sales and shipping facts.
4. **BRONZE snapshots** maintain SCD Type 2 versions for customers, orders, products, shipping and suppliers. Snapshot files are stored in `snapshots/02_BRONZE/SNAPSHOT/` and target the developer default schema in developer mode and BRONZE in layer mode.
5. **SILVER** contains business logic as tables: active orders for the current calendar month and completed sales.
6. **GOLD** contains Tableau-facing views selecting from the corresponding SILVER tables.

## Business logic examples

- `SALESIQ_SILVER_ACTIVE_ORDERS_CURRENT_MONTH` includes orders whose `ORDER_DATE` falls in the current calendar month and whose normalized status is one of `ACTIVE`, `OPEN`, `PENDING`, `PROCESSING`, or `CONFIRMED`. The month is evaluated at query/model-refresh time using Snowflake `CURRENT_DATE()`.
- `SALESIQ_SILVER_COMPLETED_SALES` includes orders whose normalized `ORDER_STATUS` is exactly `COMPLETED`. It is not restricted to the current month.
- Both SILVER models enrich orders with `CUSTOMER_NAME` using the BRONZE customer dimension.
- `SALESIQ_GOLD_ACTIVE_ORDERS_CURRENT_MONTH` and `SALESIQ_GOLD_COMPLETED_SALES` are views over their matching SILVER tables. Build the models on the normal dbt schedule so the SILVER tables stay current.

These status values are explicit starter business rules. If the source system uses different status labels, update the filters to match the agreed SalesIQ status dictionary.

## First run

Reuse the existing Snowflake storage integration, stage and JSON file format. No AWS/IAM changes are part of this revision. Configure dbt Cloud developer credentials with the developer's own default schema and set `DBT_SCHEMA_MODE=developer` using the Studio personal override for that existing variable (do not create a duplicate project variable). Then run:

```bash
dbt deps
dbt debug
dbt parse
dbt build
dbt snapshot
```

`dbt build` runs all models and tests in dependency order. `dbt snapshot` runs after a successful build to capture SCD Type 2 changes.

## Environments

Use separate dbt Cloud deployment environments for DEV, TEST and PROD, each with its own Snowflake database, role and warehouse. Set `DBT_SCHEMA_MODE=layer` for deployment jobs. Run `dbt build` followed by `dbt snapshot`. See `docs/dbt_cloud_jobs.md`.


### dbt Fusion 2.x compatibility

RAW model entity routing is stored under the supported `config.meta` dictionary (`meta={'salesiq_entity': '<entity>'}`) and read by the custom materialization with `config.meta_get('salesiq_entity')`. Do not define `salesiq_entity` as a top-level dbt config key; Fusion 2.x treats unknown top-level config keys as unused/invalid configuration.

## dbt environment and schema routing

See [dbt Cloud environments, schema routing and orchestration](docs/dbt_cloud_jobs.md) for the required `DBT_SCHEMA_MODE` settings and DEV/TEST/PROD database configuration.
