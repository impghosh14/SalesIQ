# dbt environments, developer schemas, and scheduled ingestion jobs

Each dbt target selects its environment database, role, and warehouse:

| Environment | Target | Database | Role |
|---|---|---|---|
| DEV | `dev` | `SALESIQ_DEV_DB` | `SALESIQ_DEV_DBT_ROLE` |
| TEST / QA | `test` | `SALESIQ_TEST_DB` | `SALESIQ_TEST_DBT_ROLE` |
| PROD | `prod` | `SALESIQ_PROD_DB` | `SALESIQ_PROD_DBT_ROLE` |

Keep the existing environment-specific warehouse configured for each target.

## One-time prerequisites

Run `docs/snowflake_setup.sql` once per account/environment after configuring the AWS IAM trust relationship and `SALESIQ_S3_INT`. It creates the shared `RAW` schema, external stage, and JSON file format in each environment database. The stage and file format names are `SALESIQ_S3_EXT_STAGE` and `SALESIQ_JSON_FORMAT`.

The execution role must have permission to use the storage integration, stage, and file format, and to create/insert into tables in the destination schema. The destination schema must already exist.

## Developer / dbt Studio execution

For an individual developer, set `DBT_SCHEMA_MODE=developer` (the default) and set `DBT_USER_SCHEMA` to their personal schema, e.g. `DBT_PGHOSH`. The dbt profile target selects the environment database. Run RAW ingestion through the macro, not by selecting the disabled `01_RAW` SQL files as dbt models:

```bash
dbt run-operation salesiq_load_raw_data --target dev --args '{"entity":"customers"}'
dbt build --target dev --select SALESIQ_BRONZE_CUSTOMERS+
```

Omit `--args` or use `{"entity":"all"}` to load all five entities. In developer mode, RAW tables are created in the profile's personal schema and the source definitions read from that same schema. The stage and file format are still read from the database's shared `RAW` schema.

## Scheduled deployment jobs

For each dbt Cloud deployment environment, configure:

```text
DBT_SCHEMA_MODE=layer
DBT_DEFAULT_SCHEMA=RAW
```

The selected dbt target still chooses DEV, TEST, or PROD database. The ingestion macro writes RAW tables to `<target.database>.RAW`; BRONZE, SILVER, and GOLD models are routed to their respective layer schemas by `generate_schema_name.sql`.

Create a dbt Cloud job with the following commands, in this exact order:

```bash
dbt run-operation salesiq_load_raw_data --target dev
dbt build --target dev
```

Use `--target test` in the TEST/QA job and `--target prod` in the PROD job. Configure the job's schedule (for example, daily) in dbt Cloud. The first command creates the RAW entity tables if needed and runs `COPY INTO` for customers, orders, products, shipping, and suppliers. The second command builds the enabled dbt models after ingestion completes.

The macro uses `FORCE = FALSE`, so Snowflake's COPY load history prevents already-loaded files from being loaded again. Newly arrived files are picked up on subsequent scheduled runs. A failed COPY uses `ON_ERROR = 'ABORT_STATEMENT'`, so the job fails rather than silently proceeding with a partial file load; investigate the error and rerun after correcting it.

## RAW SQL files

`models/01_RAW/SALESIQ_RAW_<ENTITY>.sql` are retained as standalone reference/manual SQL equivalents. The folder remains disabled for dbt model execution because `COPY INTO` is an ingestion command, not a dbt table model. Automated jobs must call `salesiq_load_raw_data` using `dbt run-operation`.

## Promotion

Validate DEV, then TEST/QA, then PROD. Promote the same approved commit through environments, protect the production branch, and require approval for production deployment.
