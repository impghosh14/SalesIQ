# SalesIQ dbt Cloud environments, schema routing and orchestration

## 1. Expected Snowflake layout

The active dbt environment selects the **database**. `DBT_SCHEMA_MODE` selects the **schema-routing strategy**.

| Execution context | Snowflake database | Model schema destination | Snapshot destination |
|---|---|---|---|
| dbt Studio / personal development | Database configured in the developer credentials (normally `SALESIQ_DEV_DB`) | Developer's personal schema, e.g. `DBT_PGHOSH` | Same personal schema |
| DEV deployment job | `SALESIQ_DEV_DB` | `RAW`, `BRONZE`, `SILVER`, `GOLD` | `BRONZE` |
| TEST deployment job | `SALESIQ_TEST_DB` | `RAW`, `BRONZE`, `SILVER`, `GOLD` | `BRONZE` |
| PROD deployment job | `SALESIQ_PROD_DB` | `RAW`, `BRONZE`, `SILVER`, `GOLD` | `BRONZE` |

Example deployment objects:

```text
SALESIQ_DEV_DB
  ├── RAW
  ├── BRONZE
  ├── SILVER
  └── GOLD

SALESIQ_TEST_DB
  ├── RAW
  ├── BRONZE
  ├── SILVER
  └── GOLD

SALESIQ_PROD_DB
  ├── RAW
  ├── BRONZE
  ├── SILVER
  └── GOLD
```

The folder names in the dbt project are mapped to Snowflake schemas through `dbt_project.yml`:
- `models/01_RAW/` -> `RAW`
- `models/02_BRONZE/` (including its `DIM` and `FACT` subfolders) -> `BRONZE`
- `models/03_SILVER/` -> `SILVER`
- `models/04_GOLD/` -> `GOLD`

The `DIM` and `FACT` folders are organizational folders; they do not create separate Snowflake schemas.

## 2. Required dbt environment variables

`DBT_SCHEMA_MODE` is now required. The project intentionally does not silently default to developer routing, because an unset variable in a scheduled job could otherwise put every model into the target/default schema.

### dbt Studio / development credentials

Studio must use:

```text
DBT_SCHEMA_MODE=developer
```

If `DBT_SCHEMA_MODE` already exists at the project or account level, **do not create a second variable**. Set a personal override for the existing variable:

1. In dbt, open your account menu and select **Account settings**.
2. Under **Your profile**, open **Credentials** and select this dbt project.
3. Find **Environment variables**, choose **Edit**, and set the personal value `DBT_SCHEMA_MODE` to `developer`.
4. Save the change, then restart/refresh the Studio IDE so the new value is loaded.

Also configure your personal Snowflake development credentials:
- Database: `SALESIQ_DEV_DB` (or the development database you intentionally use).
- Schema: your own default schema, e.g. `DBT_PGHOSH`.

In developer mode, every model and snapshot is routed to that personal `target.schema`, regardless of its layer folder. This keeps Studio runs isolated from the shared RAW/BRONZE/SILVER/GOLD schemas.

For local dbt CLI, set `DBT_SCHEMA_MODE=developer` and `DBT_USER_SCHEMA` in your local `.env`, and use the matching `DBT_USER_SCHEMA` value in `profiles.yml`. `DBT_USER_SCHEMA` supplies the local profile schema; `DBT_SCHEMA_MODE` controls routing.

### DEV deployment environment

Configure the dbt Cloud deployment environment's Snowflake connection:
- Database: `SALESIQ_DEV_DB`
- Role: your DEV deployment role
- Warehouse: your DEV warehouse

Set:

```text
DBT_SCHEMA_MODE=layer
```

### TEST deployment environment

Configure:
- Database: `SALESIQ_TEST_DB`
- Role: your TEST deployment role
- Warehouse: your TEST warehouse

Set:

```text
DBT_SCHEMA_MODE=layer
```

### PROD deployment environment

Configure:
- Database: `SALESIQ_PROD_DB`
- Role: your PROD deployment role
- Warehouse: your PROD warehouse

Set:

```text
DBT_SCHEMA_MODE=layer
```

**Important:** Set `DBT_SCHEMA_MODE` in each dbt Cloud environment's environment variables (or the relevant deployment environment/job environment-variable settings). Do not set `developer` globally for all environments. Check for a job-level override that could replace the environment value.

## 3. How the routing works

- `generate_schema_name.sql` is dbt's custom schema-generation macro.
- With `DBT_SCHEMA_MODE=developer`, dbt uses `target.schema`, which is the developer's personal schema.
- With `DBT_SCHEMA_MODE=layer`, dbt uses the model's configured `+schema` from `dbt_project.yml`: `RAW`, `BRONZE`, `SILVER`, or `GOLD`.
- The custom RAW materialization uses the model relation (`this`), so it creates and loads the RAW table in the routed schema and the active target database.
- Snapshots use `BRONZE` in layer mode and the personal `target.schema` in developer mode.
- The manual `dbt run-operation salesiq_load_raw_data` macro follows the same mode.

The project now validates `DBT_SCHEMA_MODE`. If it is missing or has a value other than `developer` or `layer`, parsing/compilation fails with an explicit message instead of silently routing models to an unintended schema.

## 4. Job orchestration patterns

### Recommended: one full pipeline job per environment

For the simplest and safest deployment, create one job per environment. Each job runs:

```bash
dbt deps
dbt build
dbt snapshot
```

`dbt build` builds selected models, tests and their required dependencies. Snapshots are a separate command in this project and run only after a successful build.

| Job | Environment | Database | `DBT_SCHEMA_MODE` |
|---|---|---|---|
| SalesIQ DEV | DEV deployment | `SALESIQ_DEV_DB` | `layer` |
| SalesIQ TEST | TEST deployment | `SALESIQ_TEST_DB` | `layer` |
| SalesIQ PROD | PROD deployment | `SALESIQ_PROD_DB` | `layer` |

### Optional: separate layer jobs

If you want separate scheduled jobs for each layer, use selectors deliberately:

| Job | Command | Result |
|---|---|---|
| RAW | `dbt build --select tag:raw` | Builds RAW ingestion models |
| BRONZE | `dbt build --select +tag:bronze` | Builds BRONZE models and their upstream dependencies, including RAW |
| SILVER | `dbt build --select +tag:silver` | Builds SILVER models and their upstream dependencies |
| GOLD | `dbt build --select +tag:gold` | Builds GOLD models and their upstream dependencies |

If you use `+tag:bronze`, dbt includes upstream dependencies. Therefore RAW models can run as part of the BRONZE job. If you want a strict layer-by-layer sequence that does not rebuild upstream layers, use `dbt build --select tag:bronze` after confirming the upstream RAW tables already exist and are current.

Run snapshots after the BRONZE layer has been successfully built:

```bash
dbt snapshot
```

Do not run the snapshot step when the preceding build step fails.

## 5. Developer workflow

With `DBT_SCHEMA_MODE=developer` and personal credentials configured:

```bash
dbt deps
dbt debug
dbt parse
dbt build
dbt snapshot
```

## 6. Grants and Snowflake prerequisites

Each deployment role must be able to use its environment database and create/use the four layer schemas. It must also have the required privileges on the existing S3 integration, RAW stage and JSON file format, and the privileges needed to create/update dbt tables, views and snapshots.

The existing S3 integration, IAM role, stage and file format are reused. They do not need to be recreated for schema routing.

## 7. Troubleshooting checklist

If all models are still created in one default schema:

1. Run `dbt parse` in the exact environment/job context.
2. Confirm the active environment database and schema in its Snowflake connection settings.
3. Confirm `DBT_SCHEMA_MODE=developer` in Studio and `DBT_SCHEMA_MODE=layer` in each deployment environment.
4. Check whether a job-level environment variable overrides the environment-level value.
5. Confirm the job is using the latest Git commit containing `macros/generate_schema_name.sql` and `macros/salesiq_schema_mode.sql`.
6. Confirm model folders still have their `+schema` settings in `dbt_project.yml`.
7. The `generate_schema_name` macro has a narrow exception for Fusion's internal `inline` component. It uses the active target schema because it is not a persisted layer model; all actual project models still require an explicit layer `+schema`.

If a layer schema does not exist, confirm the deployment role has permission to create it. dbt's model materializations and the custom RAW materialization create their target schemas as needed, subject to Snowflake grants.

## 8. Dependency graph

```text
RAW entity models
  └── BRONZE base entity models
       ├── BRONZE DIM models
       ├── BRONZE FACT models
       └── BRONZE SCD Type 2 snapshots (separate dbt snapshot command)

BRONZE facts + customer dimension
  └── SILVER business tables
       └── GOLD reporting views
```

Snapshots capture changes observed between snapshot runs. They do not reconstruct multiple historical versions already stored inside a history file; historical replay requires source effective-date/change-event columns.
