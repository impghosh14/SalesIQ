# S3 ingestion and RAW dbt models

## S3 object layout

The existing Python uploader writes JSON files using this object-key layout:

```text
s3://<bucket>/direct_data/<entity>/YYYY/MM/DD/<file>.json
s3://<bucket>/history_data/<entity>/YYYY/MM/DD/<file>.json
```

Entity folders are `customers`, `orders`, `products`, `shipping`, and `suppliers`. The Python uploader is unchanged in this revision.

## Enabled RAW dbt models

```text
models/01_RAW/
  SALESIQ_RAW_CUSTOMERS.sql
  SALESIQ_RAW_ORDERS.sql
  SALESIQ_RAW_PRODUCTS.sql
  SALESIQ_RAW_SHIPPING.sql
  SALESIQ_RAW_SUPPLIERS.sql
```

Each file is a dbt model configured with the `salesiq_raw_copy` custom materialization. When selected, it creates the physical `SALESIQ_RAW_<ENTITY>` table if needed and executes one dedicated `COPY INTO` statement. The stage and JSON file format remain shared objects in the selected environment database's `RAW` schema.

## One-time setup versus daily loading

Run `docs/snowflake_setup.sql` once per account/environment after replacing its placeholders. It creates/reuses the storage integration, environment RAW schemas, external stage and JSON file format. Configure the AWS IAM trust and S3 read policy using `docs/aws_iam_setup.md`. The S3 integration setup is not repeated for each entity or daily job.

Daily loading is part of dbt model execution. Use `dbt run --select SALESIQ_RAW_CUSTOMERS` for one entity, or `dbt build` for the complete DAG. `FORCE=FALSE` honors Snowflake's file load history. Use unique object names for each new delivery; overwriting an already-loaded S3 key is not guaranteed to be reloaded.

## Database and schema selection

The selected dbt Cloud environment/target selects the environment database. In developer mode, the target schema comes from each developer's own dbt Cloud personal credentials (or local `DBT_USER_SCHEMA`). In scheduled layer mode, `DBT_SCHEMA_MODE=layer` routes models to RAW, BRONZE, SILVER and GOLD. No model SQL contains `USE DATABASE`, `USE SCHEMA`, or a hardcoded developer schema.
