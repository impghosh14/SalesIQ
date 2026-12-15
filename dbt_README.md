# SalesIQ dbt implementation guide

## Project layout

```text
models/01_RAW/                    # unchanged RAW COPY INTO models
models/02_BRONZE/                 # flattened entity/source models
models/02_BRONZE/DIM/             # SALESIQ_DIM_CUSTOMERS / PRODUCTS / SUPPLIERS
models/02_BRONZE/FACT/            # SALESIQ_FACT_SALES / SHIPPING
models/03_SILVER/                 # business logic tables
models/04_GOLD/                   # Tableau-facing views
snapshots/02_BRONZE/SNAPSHOT/     # SALESIQ_HIST_* SCD Type 2 snapshot SQL
```

## Layer responsibilities

The five `SALESIQ_BRONZE_<ENTITY>` models are the first structured layer after RAW. They flatten top-level JSON objects/arrays, expose supported source attributes as typed columns, preserve the complete source object in `PAYLOAD`, and retain `SOURCE_FILENAME` and `LOADED_AT`.

Curated dimensions and facts live in BRONZE subfolders. Model names intentionally omit the word `BRONZE`: `SALESIQ_DIM_*` and `SALESIQ_FACT_*`. Cross-entity business joins and reporting-specific filters belong in SILVER.

## SILVER business models

- `SALESIQ_SILVER_ACTIVE_ORDERS_CURRENT_MONTH` is a table. It returns the latest record per order, joins the customer dimension for `CUSTOMER_NAME`, filters `ORDER_DATE` to the current calendar month, and treats `ACTIVE`, `OPEN`, `PENDING`, `PROCESSING`, and `CONFIRMED` as active statuses (case-insensitive, whitespace-trimmed).
- `SALESIQ_SILVER_COMPLETED_SALES` is a table. It returns the latest record per order with `ORDER_STATUS = 'COMPLETED'` (case-insensitive, whitespace-trimmed), enriched with customer name. It includes completed orders across all dates.

The status lists are explicit example business rules, not inferred source-system metadata. Confirm the official status dictionary with the business before production sign-off. If the business wants completed sales limited to the current month, add the same date range predicate used by the active-orders model.

## GOLD reporting views

- `SALESIQ_GOLD_ACTIVE_ORDERS_CURRENT_MONTH` is a view selecting from `SALESIQ_SILVER_ACTIVE_ORDERS_CURRENT_MONTH`.
- `SALESIQ_GOLD_COMPLETED_SALES` is a view selecting from `SALESIQ_SILVER_COMPLETED_SALES`.

Use the GOLD views as the Tableau-facing objects. SILVER remains table materialized; GOLD remains view materialized through `dbt_project.yml` and explicit model configs.

## BRONZE SCD Type 2 snapshots

Snapshot schema routing is controlled by `macros/salesiq_snapshot_schema.sql` (not by the model schema macro):
- `DBT_SCHEMA_MODE=developer`: snapshots are created in `target.schema` (for example, `DBT_PGHOSH`).
- `DBT_SCHEMA_MODE=layer`: snapshots are created in `BRONZE`.

The snapshot files must keep `target_schema=salesiq_snapshot_schema()`; do not hard-code `BRONZE` in individual snapshot configs.

The five `SALESIQ_HIST_*` files are dbt snapshots physically stored under `snapshots/02_BRONZE/SNAPSHOT/`. This is the correct dbt structure: snapshot resources must be located under a configured `snapshot-paths` directory. The folder name `SNAPSHOT` is simply the organisational subfolder; each snapshot calls `salesiq_snapshot_schema()`: developer mode routes to the dbt Cloud default schema (`target.schema`), while layer mode routes to BRONZE. Do not move snapshot SQL files into `models/02_BRONZE/`, because dbt would then parse them as models rather than snapshots.

Snapshots use each entity's business key and check tracked attributes for changes. dbt maintains `DBT_VALID_FROM`, `DBT_VALID_TO`, and `DBT_SCD_ID`. Run `dbt snapshot` after successful model builds. Snapshots capture changes observed between runs; they do not reconstruct multiple older versions already bundled in historical files without effective-date/change-event fields and a dedicated historical backfill.

## Date parsing

The `salesiq_json_date` macro tries Snowflake automatic date parsing, NTZ/TZ timestamp parsing, explicit ISO and common day/month formats, compact `YYYYMMDD`, and numeric epoch seconds/milliseconds. It cannot infer unknown JSON keys or nested structures. If shipping dates remain NULL, inspect actual payloads and map the exact source key/path rather than guessing.

## Developer and deployment schema routing

- `DBT_SCHEMA_MODE=developer`: models and snapshots use the active developer target schema.
- `DBT_SCHEMA_MODE=layer`: RAW models route to RAW, BRONZE models and snapshots to BRONZE, SILVER models to SILVER, and GOLD models to GOLD.

The selected dbt Cloud environment chooses the database: DEV=`SALESIQ_DEV_DB`, TEST=`SALESIQ_TEST_DB`, PROD=`SALESIQ_PROD_DB`. No developer schema is hardcoded.

## Commands

```bash
dbt deps
dbt debug
dbt parse
dbt ls --resource-type model
dbt build
dbt snapshot
```

`dbt build` includes the SILVER tables and GOLD views according to their `ref()` dependencies. The separate `dbt snapshot` command runs after the successful build.


### dbt Fusion 2.x compatibility

RAW model entity routing is stored under the supported `config.meta` dictionary (`meta={'salesiq_entity': '<entity>'}`) and read by the custom materialization with `config.meta_get('salesiq_entity')`. Do not define `salesiq_entity` as a top-level dbt config key; Fusion 2.x treats unknown top-level config keys as unused/invalid configuration.
