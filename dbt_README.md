# SalesIQ dbt implementation guide

## Project architecture

```text
models/01_RAW/       -- standalone Snowflake COPY INTO SQL files (not dbt models)
models/02_BRONZE/    -- dbt tables preserving JSON payload and ingestion metadata
models/03_SILVER/    -- typed, deduplicated, joined business models; dimensions and facts
models/04_GOLD/      -- dashboard-specific reporting views for Tableau
```

RAW has five executable SQL scripts: `SALESIQ_RAW_CUSTOMERS.sql`, `SALESIQ_RAW_ORDERS.sql`, `SALESIQ_RAW_PRODUCTS.sql`, `SALESIQ_RAW_SHIPPING.sql`, and `SALESIQ_RAW_SUPPLIERS.sql`. Each script creates its physical RAW table if it does not exist and executes its own COPY INTO command. Each command loads matching objects from both `direct_data` and `history_data`.

The `models/01_RAW/` folder is explicitly disabled in `dbt_project.yml`, so dbt does not treat these standalone COPY scripts as model queries. Execute them directly in a Snowflake worksheet.

## Medallion layers

| Folder | Snowflake schema | Materialization | Responsibility |
|---|---|---|---|
| `models/01_RAW` | Current schema selected by the Snowflake session | Physical tables loaded by COPY INTO | Source JSON and ingestion metadata |
| `models/02_BRONZE` | `<DEVELOPER>_BRONZE` | Table | Source-preserving payload layer |
| `models/03_SILVER` | `<DEVELOPER>_SILVER` | Table | Cleansing, typing, deduplication, joins, reusable business logic, facts and dimensions |
| `models/04_GOLD` | `<DEVELOPER>_GOLD` | View | Dashboard-specific final reporting datasets for Tableau |

Fact and dimension models belong in SILVER because they are reusable business/semantic models. GOLD is reserved for final dashboard-facing views. There is no separate BUSINESS layer.

## Run order

1. Run `docs/snowflake_setup.sql` once for the account/environment setup.
2. Configure the AWS trust relationship and S3 read policy as described in `docs/aws_iam_setup.md`.
3. Open and execute the required `models/01_RAW/SALESIQ_RAW_<ENTITY>.sql` file in a Snowflake worksheet. Repeat whenever new files arrive.
4. Run `dbt build --target dev` to build BRONZE, SILVER and GOLD.
5. Repeat RAW loading and dbt build against TEST and PROD using their own database prefixes, roles, warehouses and dbt targets.

## Developer-specific schemas

In developer mode, set the profile schema to each developer's own schema, for example `PGHOSH`. All dbt models and that developer's RAW source table use this personal schema. Another developer uses their own schema. In scheduled layer mode, dbt writes to the physical `RAW`, `BRONZE`, `SILVER`, and `GOLD` schemas. The target database remains environment-specific (`SALESIQ_DEV_DB`, `SALESIQ_TEST_DB`, or `SALESIQ_PROD_DB`).

## Profile configuration

Use `profiles.example.yml` as a template. For developer runs, set `DBT_USER_SCHEMA` to a personal schema such as `PGHOSH`. For scheduled jobs, set `DBT_SCHEMA_MODE=layer` and `DBT_DEFAULT_SCHEMA=RAW`. Each target selects its own database, role, and warehouse. Keep credentials in environment variables or a secure credential manager.

## Commands

```bash
dbt deps
dbt debug --target dev
dbt parse
dbt build --target dev

dbt build --target test
dbt build --target prod
```

RAW scripts are executed directly in Snowflake, not via dbt. dbt builds only the BRONZE, SILVER and GOLD model folders.

## Source field contract

The sample transformations retain the existing example mappings: CUSTOMERS (`customer_id`, `customer_name`, `email`, `city`, `country`); ORDERS (`order_id`, `customer_id`, `order_date`, `order_amount`, `order_status`); PRODUCTS (`product_id`, `product_name`, `category`, `unit_price`); SUPPLIERS (`supplier_id`, `supplier_name`, `country`); SHIPPING (`shipment_id`, `order_id`, `carrier`, `ship_date`, `delivery_date`, `shipping_status`). The order enrichment joins on `CUSTOMER_ID`. No unsupported product/order or product/supplier join key is invented.


## Schema routing modes

The selected dbt target determines the database (`SALESIQ_DEV_DB`, `SALESIQ_TEST_DB`, or `SALESIQ_PROD_DB`). No RAW SQL file hard-codes a database or issues `USE DATABASE` / `USE SCHEMA`; its destination is the current Snowflake session schema.

- Developer Studio: `DBT_SCHEMA_MODE=developer` (default), `DBT_USER_SCHEMA=<your schema>`. Models and the RAW source use the developer's profile schema.
- Scheduled environment job: `DBT_SCHEMA_MODE=layer`, `DBT_DEFAULT_SCHEMA=RAW`. dbt models route to their configured `BRONZE`, `SILVER`, or `GOLD` schemas; the RAW source is read from `RAW`.

`models/01_RAW` contains executable worksheet SQL and is disabled as a dbt model path. The stage and JSON file format are created once per environment database under its `RAW` schema by `docs/snowflake_setup.sql`.


## Automated RAW ingestion

RAW ingestion is automated with the `salesiq_load_raw_data` macro in `macros/SALESIQ_LOAD_RAW_DATA.sql`. In a scheduled dbt Cloud job, run `dbt run-operation salesiq_load_raw_data --target <target>` first, followed by `dbt build --target <target>`. The macro loads all five entities from both `direct_data` and `history_data` using the environment database's shared RAW stage and JSON file format. See `docs/dbt_cloud_jobs.md` for developer and scheduled-job commands. The SQL files in `models/01_RAW/` remain reference/manual scripts and are intentionally disabled as dbt models.
