# dbt Cloud environments and jobs

Create three dbt Cloud deployment environments, each connected to the same project/repository but isolated by target database and service role:

| Environment | Target | Database | Role | Suggested branch |
|---|---|---|---|---|
| DEV | `dev` | `SALESIQ_DEV_DB` | `SALESIQ_DEV_DBT_ROLE` | `develop` |
| TEST | `test` | `SALESIQ_TEST_DB` | `SALESIQ_TEST_DBT_ROLE` | `test` |
| PROD | `prod` | `SALESIQ_PROD_DB` | `SALESIQ_PROD_DBT_ROLE` | `main` |

For each environment configure Snowflake account, user, password/SSO, role and warehouse. Configure these project/job environment variables: `SALESIQ_S3_BUCKET`, `SALESIQ_STORAGE_INTEGRATION=SALESIQ_S3_INT`, and optional `SALESIQ_S3_ROOT_PREFIX` (blank when the two data roots are at the bucket root). Keep credentials in dbt Cloud, never commit them.

Create one job per environment and select the corresponding deployment environment and Git branch. Commands:

```bash
dbt deps
dbt build --target dev
```

Use `--target test` and `--target prod` in the respective jobs. Start with DEV, validate row counts and tests, promote to TEST, then PROD. Protect the production branch and require review. Schedule TEST/PROD only after validating the first complete build.

Useful selectors:

```bash
dbt build --select tag:raw --target dev
dbt build --select tag:bronze+ --target dev
dbt build --select SALESIQ_SILVER_ORDERS+ --target test
dbt build --select tag:gold --target prod
```

Folder prefixes make the project easy to browse. Actual execution order is determined by `ref()`/`source()` dependencies in the dbt DAG; independent entities may run concurrently according to job threads. Use dbt Cloud run results / compiled manifest to inspect the exact execution graph.


### S3 ingestion environment variables

Configure these non-secret values in each dbt Cloud deployment environment:
- `SALESIQ_S3_BUCKET=s3-salesiq-snowflake-project-2026`
- `SALESIQ_STORAGE_INTEGRATION=SALESIQ_S3_INT`
- `SALESIQ_S3_ROOT_PREFIX=` (leave empty when the keys begin directly with `direct_data/` and `history_data/`)

The project macro also supplies defaults for the bucket and integration so parsing
can proceed if the variables are absent. Environment-specific values should still
be explicitly configured in DEV, TEST and PROD. Never put Snowflake passwords or
AWS access keys in committed project files.
