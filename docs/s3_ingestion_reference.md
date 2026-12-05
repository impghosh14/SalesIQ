# S3 ingestion and RAW SQL scripts

## S3 object layout

The unchanged Python uploader writes JSON files using this object-key layout:

```text
s3://<bucket>/direct_data/<entity>/YYYY/MM/DD/<file>.json
s3://<bucket>/history_data/<entity>/YYYY/MM/DD/<file>.json
```

Entity folders are `customers`, `orders`, `products`, `shipping`, and `suppliers`.

## Dedicated RAW loading files

The executable, entity-specific Snowflake SQL files are located in the dbt project under `models/01_RAW/`:

```text
models/01_RAW/
  SALESIQ_RAW_CUSTOMERS.sql
  SALESIQ_RAW_ORDERS.sql
  SALESIQ_RAW_PRODUCTS.sql
  SALESIQ_RAW_SHIPPING.sql
  SALESIQ_RAW_SUPPLIERS.sql
```

Each file creates its physical `SALESIQ_RAW_<ENTITY>` table in the **current Snowflake schema** and executes one dedicated `COPY INTO` command. The source stage and JSON file format are referenced from the `RAW` schema in the current database. Each pattern matches both `direct_data` and `history_data` for that entity.

These files are standalone Snowflake SQL, not dbt models. `models/01_RAW` is disabled for dbt model execution in `dbt_project.yml`, so `dbt run`/`dbt build` will not try to wrap a COPY command in CREATE TABLE/VIEW. Open the required SQL file in a Snowflake worksheet and execute it with the intended database and schema selected in the worksheet context.

## One-time setup versus repeatable loading

Run `docs/snowflake_setup.sql` once after replacing `<AWS_ACCOUNT_ID>`, `<SALESIQ_SNOWFLAKE_ROLE>`, and `<SALESIQ_BUCKET>`. It creates/reuses the account-level storage integration, environment RAW schemas, and one external stage plus JSON file format per environment database. Configure the AWS IAM trust and S3 read policy using `docs/aws_iam_setup.md`.

After setup, execute the relevant entity SQL file whenever new S3 files arrive. `FORCE = FALSE` respects Snowflake load history; already loaded files are skipped.

## Database and schema selection

The RAW SQL files intentionally contain no `USE DATABASE`, `USE SCHEMA`, or hard-coded environment database. The active Snowflake session context determines the destination:

- Select the DEV database for DEV loads, TEST database for TEST/QA loads, or PROD database for PROD loads.
- Select your personal default schema when running manually as an individual developer.
- Select `RAW` when running an environment-level scheduled ingestion process.

The scripts therefore work across environments and schema modes without editing their SQL. The `RAW` stage and file format are shared per environment database.
