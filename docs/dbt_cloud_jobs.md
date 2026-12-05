# dbt Cloud orchestration — SalesIQ

## Model execution design

RAW is now a set of real dbt model nodes backed by a custom Snowflake materialization (`salesiq_raw_copy`). Selecting a RAW model creates its physical table if needed and runs `COPY INTO` from the shared external stage. RAW is no longer disabled or a manual-only SQL folder. Bronze dimension and fact models use `ref()` to RAW models (and to each other where required), so dbt understands the dependency graph. The former pass-through Bronze and separate Silver layer are removed.

## Developer runs

Set `DBT_SCHEMA_MODE=developer`. dbt uses the schema in the active developer credentials (`target.schema`) for every layer. Each developer should have their own dbt Cloud personal development credentials / connection schema. Do not hardcode a person's schema in project files. For local CLI, set `DBT_USER_SCHEMA` in the local environment and use the appropriate target.

The RAW materialization creates the developer schema if it does not exist. The Snowflake role must have `USAGE` on the database and `CREATE SCHEMA` on the database, plus required object privileges.

Examples (dbt Cloud command):

```bash
dbt run --select SALESIQ_RAW_CUSTOMERS
dbt build --select SALESIQ_RAW_CUSTOMERS+
dbt build
```

The first command ingests only the customer entity. The second runs customer RAW plus all downstream dependencies selected by the graph. The third runs the complete project. If you select a downstream model alone, its upstream tables must already exist; use `+MODEL` to include parents or `MODEL+` to include descendants.

## Scheduled jobs (DEV / TEST / PROD)

Create one dbt Cloud deployment environment and one scheduled job per environment. Select the matching Snowflake connection/credentials so the target database is correct. Set `DBT_SCHEMA_MODE=layer` in each deployment environment. Do not set a developer-specific default schema in deployment mode. The schema routing macro sends each model to its folder schema: RAW, BRONZE, GOLD.

| Job | dbt Cloud deployment environment | Snowflake database | Role / warehouse |
|---|---|---|---|
| SalesIQ DEV Daily | DEV | `SALESIQ_DEV_DB` | DEV deployment role and warehouse |
| SalesIQ TEST Daily | TEST | `SALESIQ_TEST_DB` | TEST deployment role and warehouse |
| SalesIQ PROD Daily | PROD | `SALESIQ_PROD_DB` | PROD deployment role and warehouse |

Use this command in each job:

```bash
dbt build
```

The dbt DAG guarantees RAW ingestion runs before BRONZE dimensions/facts and then GOLD. Tests run as part of `dbt build`; a failed RAW operation or test fails the job. Schedule the jobs at the required daily time. Promote changes to TEST and PROD only after DEV validation.

## Required Snowflake grants

Run as an administrator and substitute the actual roles. For developer schemas, allow schema creation in the database (or pre-create personal schemas through an admin provisioning process):

```sql
GRANT USAGE ON DATABASE SALESIQ_DEV_DB TO ROLE SALESIQ_DEV_DEVELOPER;
GRANT CREATE SCHEMA ON DATABASE SALESIQ_DEV_DB TO ROLE SALESIQ_DEV_DEVELOPER;
GRANT USAGE ON INTEGRATION SALESIQ_S3_INT TO ROLE SALESIQ_DEV_DEVELOPER;
GRANT USAGE ON SCHEMA SALESIQ_DEV_DB.RAW TO ROLE SALESIQ_DEV_DEVELOPER;
GRANT USAGE ON STAGE SALESIQ_DEV_DB.RAW.SALESIQ_S3_EXT_STAGE TO ROLE SALESIQ_DEV_DEVELOPER;
GRANT USAGE ON FILE FORMAT SALESIQ_DEV_DB.RAW.SALESIQ_JSON_FORMAT TO ROLE SALESIQ_DEV_DEVELOPER;
```

For scheduled jobs, grant equivalent database/schema privileges to the deployment role in each environment. The scheduled role needs CREATE TABLE in RAW/BRONZE and CREATE VIEW in GOLD, plus SELECT/INSERT/ownership privileges needed for dbt table replacement and tests. Existing S3 integration, IAM role, stage and file format are reused; do not recreate them per job.

## Individual RAW model selection

```bash
dbt run --select SALESIQ_RAW_CUSTOMERS
dbt run --select SALESIQ_RAW_ORDERS
dbt run --select SALESIQ_RAW_PRODUCTS
dbt run --select SALESIQ_RAW_SHIPPING
dbt run --select SALESIQ_RAW_SUPPLIERS
```

Legacy `dbt run-operation salesiq_load_raw_data` remains supported for one entity or all entities:

```bash
dbt run-operation salesiq_load_raw_data --args '{"entity":"customers"}'
dbt run-operation salesiq_load_raw_data
```

Prefer dbt model selection and `dbt build` for scheduled pipelines because those operations participate in the dbt DAG and test lifecycle.

## SCD Type 2 snapshot schedule

`dbt build` does not execute snapshots in standard dbt Core. Add a separate `dbt snapshot` command after the successful model build in the deployment job so `SALESIQ_SNAPSHOT_CUSTOMERS` captures attribute changes. Run snapshots against the same environment target/database as the models.
