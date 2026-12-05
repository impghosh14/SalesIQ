# SalesIQ dbt implementation guide

## Project architecture

```text
models/01_RAW/       -- dbt models with custom COPY INTO materialization; physical tables
models/02_BRONZE/    -- dbt tables preserving JSON payload and ingestion metadata
models/03_SILVER/    -- typed, deduplicated, joined business models; dimensions and facts
models/04_GOLD/      -- final dashboard-specific reporting views for Tableau
macros/              -- schema routing, JSON extraction and RAW ingestion materialization
```

There are five RAW dbt models: `SALESIQ_RAW_CUSTOMERS`, `SALESIQ_RAW_ORDERS`, `SALESIQ_RAW_PRODUCTS`, `SALESIQ_RAW_SHIPPING`, and `SALESIQ_RAW_SUPPLIERS`. Each model creates its physical table if necessary and runs a dedicated `COPY INTO` for its entity. The copy pattern includes both `direct_data` and `history_data`; `FORCE=FALSE` respects Snowflake load history.

## Medallion layers

| Folder | Scheduled schema | Materialization | Responsibility |
|---|---|---|---|
| `models/01_RAW` | RAW | Physical table via custom COPY INTO materialization | Source JSON and ingestion metadata |
| `models/02_BRONZE` | BRONZE | Table | Source-preserving payload layer |
| `models/03_SILVER` | SILVER | Table | Cleansing, typing, deduplication, joins, reusable business logic, facts and dimensions |
| `models/04_GOLD` | GOLD | View | Final dashboard-facing reporting datasets for Tableau |

Fact and dimension models belong in SILVER. GOLD is reserved for final dashboard-specific views. There is no separate BUSINESS layer.

## RAW individual and full execution

```bash
# One RAW entity only
dbt run --select SALESIQ_RAW_CUSTOMERS

# One entity and all downstream models/tests
dbt build --select SALESIQ_RAW_CUSTOMERS+

# Entire pipeline, including all five RAW COPY INTO models
dbt build
```

The RAW files are now enabled dbt model nodes. They are no longer standalone-only SQL scripts. Use `dbt build` for scheduled execution so the dependency graph and tests are respected. The older `dbt run-operation salesiq_load_raw_data` macro remains available for ad hoc use, but is not required for the scheduled job.

## SILVER JSON handling

Silver models use Snowflake `GET_IGNORE_CASE` through `salesiq_json_value`, so common uppercase/lowercase JSON key differences do not silently produce all-null fields. They also normalize either a top-level JSON object or a top-level JSON array into rows. Entity key aliases are included for common variants (for example `CATEGORY`/`CATAGORY`). Non-empty Silver tests make a zero-row result visible as a failing test instead of a seemingly successful empty build. Review the source key mappings if your actual JSON uses different business field names.

## Developer-specific schemas

In developer mode (`DBT_SCHEMA_MODE=developer`), the schema comes from the active dbt target's `target.schema`. In dbt Cloud, each developer must use their own personal development credentials/schema. For local CLI runs, set `DBT_USER_SCHEMA` in the developer's local environment. No individual schema name is hardcoded in project SQL or macros. The RAW custom materialization creates the selected schema if it does not exist, provided the role has `CREATE SCHEMA` on the database. Existing schemas also require the relevant create/select privileges.

## Scheduled environment schemas

In deployment mode (`DBT_SCHEMA_MODE=layer`), the schema routing macro uses the folder-level schema config. Models are written to RAW, BRONZE, SILVER and GOLD. The selected dbt Cloud deployment environment supplies the database, role and warehouse:

- DEV → `SALESIQ_DEV_DB`
- TEST → `SALESIQ_TEST_DB`
- PROD → `SALESIQ_PROD_DB`

Create one dbt Cloud deployment environment and scheduled job per environment. Set `DBT_SCHEMA_MODE=layer` in each deployment environment and run `dbt build`. Do not set a personal default schema for scheduled jobs.

## Profile configuration

Use `profiles.example.yml` as a local CLI template. Set `DBT_USER_SCHEMA` to your own schema in your local `.env`; the file deliberately has no hardcoded `PGHOSH` fallback. dbt Cloud uses the schema configured in the developer's personal connection credentials for development.

## Source field mappings

The starter transformations expect the following business concepts: CUSTOMERS (customer ID, name, email, city, country); ORDERS (order ID, customer ID, date, amount, status); PRODUCTS (product ID, name, category, unit price); SUPPLIERS (supplier ID, name, country); SHIPPING (shipment ID, order ID, carrier, ship date, delivery date, status). Key extraction is case-insensitive and includes common aliases. If a source JSON uses different field names, inspect the `PAYLOAD` object in the RAW table and add the exact alias to the relevant Silver model.

## Validation commands

```bash
dbt deps
dbt debug --target dev
dbt parse
dbt ls --resource-type model
dbt build --target dev
```

See `docs/dbt_cloud_jobs.md` for daily orchestration and Snowflake grants.
