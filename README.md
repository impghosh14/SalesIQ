# SalesIQ — End-to-End S3 → Snowflake → dbt Platform

SalesIQ ingests five entity datasets from Amazon S3 into Snowflake and transforms them through a numbered dbt medallion architecture. The existing Python uploader is preserved unchanged.

## Architecture

`CSV → existing Python S3 uploader → S3 NDJSON → entity-specific Snowflake external stage + JSON file format → COPY INTO RAW landing table → RAW → BRONZE → SILVER → BUSINESS → GOLD → BI`

## Entities

`CUSTOMERS`, `ORDERS`, `PRODUCTS`, `SUPPLIERS`, `SHIPPING` are supported in the ingestion pipeline. Each has its own external stage, file format, landing table, RAW model and downstream layer models.

## Numbered dbt model layout

```text
models/
├── 01_RAW/       # S3 COPY INTO hook + RAW views
├── 02_BRONZE/    # Source-preserving VARIANT layer
├── 03_SILVER/    # Typed, standardized, deduplicated entities
├── 04_BUSINESS/  # Business-ready entity views and cross-entity joins
├── 05_GOLD/      # BI dimensions and fact tables
├── sources.yml
└── schema.yml
```

Model filenames and model identifiers are uppercase, for example `SALESIQ_RAW_CUSTOMERS.sql`; SQL extensions remain lowercase `.sql`. SQL identifiers are uppercase. The numbered folders express the intended progression, while dbt actually executes according to `ref()` and `source()` dependencies.

## S3 key layout

The unchanged uploader creates date-partitioned object keys:

```text
s3://<bucket>/direct_data/customers/YYYY/MM/DD/FILENAME.json
s3://<bucket>/history_data/customers/YYYY/MM/DD/FILENAME.json
```

The same pattern applies to `orders`, `products`, `suppliers`, and `shipping`. The uploader writes NDJSON (one JSON object per line) with a `.json` extension. It uses lowercase entity folder names. SQL relation/column identifiers are uppercase, while JSON keys inside `PAYLOAD` retain their original source spelling (lowercase) for case-sensitive JSON-path access.

## Environments

| Environment | Database | dbt Cloud job |
|---|---|---|
| DEV | `SALESIQ_DEV_DB` | `SALESIQ_DEV_JOB` |
| TEST | `SALESIQ_TEST_DB` | `SALESIQ_TEST_JOB` |
| PROD | `SALESIQ_PROD_DB` | `SALESIQ_PROD_JOB` |

Each database contains `RAW`, `BRONZE`, `SILVER`, `BUSINESS`, `GOLD`, and `SNAPSHOTS`. Use a dedicated least-privilege dbt role per environment.

## Setup and run

### 1. Python uploader (unchanged)

```powershell
python -m venv .venv
.venv\Scripts\Activate.ps1
pip install -r requirements.txt
copy .env.example .env
python python_uploader/upload_to_s3.py
```

Configure AWS credentials/profile, bucket, and prefixes in `.env`. Do not commit secrets. The uploader script has not been edited.

### 2. Snowflake and AWS

1. Create the S3 bucket and ensure the uploader can write to `direct_data/` and `history_data/`.
2. Follow [`docs/snowflake_setup.sql`](docs/snowflake_setup.sql) to create the three databases, schemas, roles and one account-level storage integration. Replace all placeholders.
3. Run `DESC INTEGRATION SALESIQ_S3_INT`; use the returned IAM user ARN and external ID in the AWS role trust policy.
4. Apply the restricted S3 read policy in [`docs/aws_iam_setup.md`](docs/aws_iam_setup.md).
5. The dbt RAW pre-hooks create the entity-specific stages, file formats, landing tables and `COPY INTO` commands automatically on first model execution.

### 3. dbt configuration

Install dbt-snowflake in your local environment or configure dbt Cloud. Copy `profiles.example.yml` to your local `~/.dbt/profiles.yml` and set connection environment variables. Set `SALESIQ_S3_BUCKET`, `SALESIQ_STORAGE_INTEGRATION`, and optional `SALESIQ_S3_ROOT_PREFIX` in dbt Cloud.

```bash
dbt deps
dbt debug --target dev
dbt parse
dbt build --target dev
```

Then run TEST and PROD with their matching targets after validating DEV. See [`docs/dbt_cloud_jobs.md`](docs/dbt_cloud_jobs.md) for three environment/job setup.

## Documentation

- [`dbt_README.md`](dbt_README.md): complete model/DAG, setup and run guide
- [`docs/snowflake_setup.sql`](docs/snowflake_setup.sql): databases, schemas, storage integration and grants
- [`docs/aws_iam_setup.md`](docs/aws_iam_setup.md): trust relationship and S3 policy
- [`docs/s3_ingestion_reference.md`](docs/s3_ingestion_reference.md): entity stages, file formats, landing tables and COPY examples
- [`docs/dbt_cloud_jobs.md`](docs/dbt_cloud_jobs.md): DEV/TEST/PROD environments and jobs

## Important limitations / source contract

The current input contract provides customer, order, product, supplier and shipping fields described in `dbt_README.md`. It does not define a product ID on orders or a product-to-supplier bridge, so the project does not invent those relationships. Replace AWS/Snowflake placeholders and validate the project against your live account before production use; no live cloud credentials are included in this archive.
