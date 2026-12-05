# dbt environments, developer schemas, and deployment jobs

Each dbt target selects its environment database and role:

| Environment | Target | Database | Role |
|---|---|---|---|
| DEV | `dev` | `SALESIQ_DEV_DB` | `SALESIQ_DEV_DBT_ROLE` |
| TEST / QA | `test` | `SALESIQ_TEST_DB` | `SALESIQ_TEST_DBT_ROLE` |
| PROD | `prod` | `SALESIQ_PROD_DB` | `SALESIQ_PROD_DBT_ROLE` |

Keep the existing environment-specific warehouse configured for each target.

## Developer / dbt Studio execution

For an individual developer, set `DBT_SCHEMA_MODE=developer` (the default) and set `DBT_USER_SCHEMA` to their personal schema, e.g. `PGHOSH`. Do not set `DBT_DEFAULT_SCHEMA` unless you need to override the profile schema. dbt builds all enabled models in that developer's schema in the selected environment database. The RAW source is read from that same personal schema when using this mode. This supports an individual developer running their own RAW SQL file in their own default schema and building their models without writing into shared layer schemas.

## Scheduled environment jobs

For deployment jobs, set these environment variables in each dbt Cloud environment:

```text
DBT_SCHEMA_MODE=layer
DBT_DEFAULT_SCHEMA=RAW
```

The target's `database` still selects DEV, TEST, or PROD. In layer mode, dbt routes models according to their configured layer: BRONZE models to `BRONZE`, SILVER models to `SILVER`, and GOLD models to `GOLD`. The RAW source is read from `RAW`. The profile schema `RAW` is the default execution context for the scheduled environment.

## Job commands

```bash
# DEV
dbt build --target dev

# TEST / QA
dbt build --target test

# PROD
dbt build --target prod
```

RAW ingestion is a separate SQL step: execute the required `models/01_RAW/SALESIQ_RAW_<ENTITY>.sql` script with the correct database and schema context before the dbt transformation build. The SQL files are intentionally excluded from dbt model execution.

Use the same approved commit for promotion. Validate DEV, then TEST/QA, then PROD. Protect the production branch and require approval.
