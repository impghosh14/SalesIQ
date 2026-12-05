# SalesIQ Data Platform

SalesIQ loads JSON data from AWS S3 into Snowflake and transforms it with dbt for Tableau reporting.

## Architecture

- `models/01_RAW/`: five standalone SQL scripts, one COPY INTO per source entity.
- `models/02_BRONZE/`: source-preserving dbt tables.
- `models/03_SILVER/`: cleansed and conformed dbt tables, including facts and dimensions.
- `models/04_GOLD/`: final Tableau dashboard reporting views.
- `python_uploader/`: existing Python uploader, unchanged.

## Getting started

1. Configure AWS/Snowflake using `docs/snowflake_setup.sql` and `docs/aws_iam_setup.md`.
2. Execute the needed entity-specific SQL file under `models/01_RAW/` in Snowflake.
3. Configure dbt using `profiles.example.yml`.
4. Run `dbt build --target dev`.

See `dbt_README.md`, `docs/s3_ingestion_reference.md`, and `docs/dbt_cloud_jobs.md` for detailed instructions.


**Scheduled ingestion:** Configure a dbt Cloud job to run `dbt run-operation salesiq_load_raw_data --target <target>` followed by `dbt build --target <target>`. See `docs/dbt_cloud_jobs.md` for the required environment variables and setup.
