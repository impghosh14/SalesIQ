# SalesIQ dbt implementation guide

## Project architecture

```text
models/01_RAW/                         -- COPY INTO landing tables; source JSON + load metadata
models/02_BRONZE/01_DIMENSION/         -- typed, deduplicated customer/product/supplier dimensions
models/02_BRONZE/02_FACT/              -- sales and shipping facts; joins and business rules
snapshots/02_BRONZE/03_HISTORY/        -- SCD Type 2 history (dbt snapshots)
models/04_GOLD/                        -- Tableau-facing reporting views
macros/                                -- schema routing, JSON/date extraction and RAW ingestion
```

There are five enabled RAW dbt models: customers, orders, products, shipping and suppliers. Each creates its physical table if necessary and executes an entity-specific `COPY INTO` from both `direct_data` and `history_data`. `FORCE=FALSE` respects Snowflake load history.

## Medallion layers

| Folder | Scheduled schema | Materialization | Responsibility |
|---|---|---|---|
| `models/01_RAW` | RAW | Table via custom COPY INTO materialization | Original JSON payload, source filename, load timestamp |
| `models/02_BRONZE/01_DIMENSION` | BRONZE | Table | Cleaned, typed and deduplicated dimensions |
| `models/02_BRONZE/02_FACT` | BRONZE | Table | Sales/shipping facts, joins and business logic |
| `snapshots/02_BRONZE/03_HISTORY` | BRONZE | dbt snapshot (SCD Type 2) | Historical versions of tracked customer attributes |
| `models/04_GOLD` | GOLD | View | Dashboard-ready Tableau datasets |

The duplicate pass-through Bronze payload tables and the separate SILVER layer have been removed intentionally. Bronze is now the curated layer directly after RAW. Gold remains the presentation layer.

## Execution

```bash
# One RAW model only
 dbt run --select SALESIQ_RAW_SHIPPING

# RAW shipping plus all downstream dependent models
 dbt build --select SALESIQ_RAW_SHIPPING+

# Entire platform
 dbt build
```

Use `dbt build` for the scheduled job. To keep SCD2 history current, configure the deployment job to run `dbt build` followed by `dbt snapshot` (or use a dbt build command sequence supported by the dbt Cloud job). Snapshots are not automatically executed by `dbt build` in standard dbt Core behavior.

## JSON and date extraction

`GET_IGNORE_CASE` handles case differences. The JSON helper supports one or multiple candidate keys without generating invalid one-argument `COALESCE` calls. The date helper attempts Snowflake automatic date parsing, timestamp parsing, and common explicit formats. Shipping aliases include common ship/dispatch and delivered date names. If a source uses a different key or stores dates in a nested object, inspect RAW `PAYLOAD` and add the exact JSON path/key; SQL cannot infer a field that is absent from the source.

## SCD Type 2 history

`SALESIQ_SNAPSHOT_CUSTOMERS` snapshots `SALESIQ_BRONZE_DIM_CUSTOMERS` using `CUSTOMER_ID` as the business key and checks `CUSTOMER_NAME`, `EMAIL`, `CITY`, and `COUNTRY`. dbt maintains validity columns (`DBT_VALID_FROM`, `DBT_VALID_TO`) and a current version where `DBT_VALID_TO` is NULL. Add other snapshot models under the same `03_HISTORY` folder as additional entities need historization.

## Developer and deployment schemas

In `DBT_SCHEMA_MODE=developer`, models and snapshots use the active dbt target schema. In `DBT_SCHEMA_MODE=layer`, models route to RAW, BRONZE and GOLD in the selected database; the customer snapshot targets BRONZE. Deployment environments select their own database:

- DEV → `SALESIQ_DEV_DB`
- TEST → `SALESIQ_TEST_DB`
- PROD → `SALESIQ_PROD_DB`

The developer schema and role must have the relevant object privileges. The existing S3 integration, IAM role, stage and file format are reused.

## Validation

```bash
dbt deps
dbt debug --target dev
dbt parse
dbt ls --resource-type model
dbt build --target dev
dbt snapshot --target dev
```

Check RAW shipping values before trusting date outputs:

```sql
SELECT PAYLOAD, SOURCE_FILENAME, LOADED_AT
FROM SALESIQ_DEV_DB.DBT_PGHOSH.SALESIQ_RAW_SHIPPING
LIMIT 10;
```

Compare source keys and date formats with the aliases in `SALESIQ_BRONZE_FACT_SHIPPING.sql`.
