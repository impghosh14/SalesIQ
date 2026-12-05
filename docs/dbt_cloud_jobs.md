# SalesIQ dbt Cloud jobs and orchestration

## Dependency graph

```text
RAW entity models
  └── BRONZE base entity models
       ├── BRONZE/DIM models
       ├── BRONZE/FACT models
       └── BRONZE/SNAPSHOT SCD Type 2 snapshots (separate dbt snapshot command)

BRONZE facts + customer dimension
  └── SILVER tables
       ├── SALESIQ_SILVER_ACTIVE_ORDERS_CURRENT_MONTH
       └── SALESIQ_SILVER_COMPLETED_SALES
            └── GOLD views
                 ├── SALESIQ_GOLD_ACTIVE_ORDERS_CURRENT_MONTH
                 └── SALESIQ_GOLD_COMPLETED_SALES
```

Snapshots are not part of `dbt build` in standard dbt Core behavior. Run the snapshot command only after a successful build. The snapshots capture changes observed between runs; they do not reconstruct multiple historical versions already stored inside a history file. A full historical backfill requires source effective-date/change-event columns to be identified and mapped.

## Developer workflow

Set `DBT_SCHEMA_MODE=developer` in the development environment. dbt uses the active developer credential's `target.schema`; no personal schema is hardcoded. Run:

```bash
dbt deps
dbt debug
dbt parse
dbt build
dbt snapshot
```

## Deployment environments and scheduled jobs

Create separate dbt Cloud deployment environments for DEV, TEST and PROD. Configure each environment's Snowflake connection to the matching database, role and warehouse, and set `DBT_SCHEMA_MODE=layer`.

| Job | Database | Schema routing | Commands (in order) |
|---|---|---|---|
| SalesIQ DEV | `SALESIQ_DEV_DB` | RAW / BRONZE / SILVER / GOLD | `dbt build` then `dbt snapshot` |
| SalesIQ TEST | `SALESIQ_TEST_DB` | RAW / BRONZE / SILVER / GOLD | `dbt build` then `dbt snapshot` |
| SalesIQ PROD | `SALESIQ_PROD_DB` | RAW / BRONZE / SILVER / GOLD | `dbt build` then `dbt snapshot` |

In each dbt Cloud job, add two sequential commands/steps: first `dbt build`; second `dbt snapshot`. Do not configure the snapshot command to run when the build step fails. `dbt build` now includes the SILVER business tables and GOLD reporting views. Schedule DEV first, validate the output, then promote the same commit to TEST and PROD under your release process.

## Grants

The executing Snowflake role requires database usage and permission to create/use the layer schemas. It needs USAGE on the existing storage integration, RAW schema, external stage and JSON file format; CREATE TABLE in RAW/BRONZE/SILVER; CREATE VIEW in GOLD; and the privileges needed for dbt to replace/update its own models and snapshots. Grant equivalent environment-specific permissions to DEV, TEST and PROD deployment roles. The current S3 integration, IAM role, stage and file format are reused; do not recreate them.

## Useful selectors

```bash
dbt build --select +SALESIQ_RAW_CUSTOMERS+
dbt build --select +SALESIQ_RAW_SHIPPING+
dbt build --select +SALESIQ_SILVER_ACTIVE_ORDERS_CURRENT_MONTH+
dbt build --select +SALESIQ_GOLD_COMPLETED_SALES
dbt snapshot
```


### dbt Fusion 2.x compatibility

RAW model entity routing is stored under the supported `config.meta` dictionary (`meta={'salesiq_entity': '<entity>'}`) and read by the custom materialization with `config.meta_get('salesiq_entity')`. Do not define `salesiq_entity` as a top-level dbt config key; Fusion 2.x treats unknown top-level config keys as unused/invalid configuration.
