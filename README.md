# SalesIQ — End-to-End S3 → Snowflake → dbt Platform

SalesIQ ingests five entity datasets from Amazon S3 into Snowflake and transforms them through a numbered dbt medallion architecture. The existing Python uploader is preserved unchanged.

## Architecture

`JSON/NDJSON → existing Python S3 uploader → S3 → entity-specific Snowflake external stage + JSON file format → dedicated dbt LANDING model (COPY INTO) → RAW → BRONZE → SILVER → BUSINESS → GOLD → BI`

## Entities

`CUSTOMERS`, `ORDERS`, `PRODUCTS`, `SUPPLIERS`, and `SHIPPING` are supported. Each has its own external stage, file format, physical landing table, dedicated dbt LANDING model, RAW model and downstream layer models.

## Numbered dbt model layout

```text
models/
├── 01_RAW/       # Dedicated S3 COPY INTO LANDING models + RAW views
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

## Dedicated ingestion models and execution graph

Each entity now has a dedicated dbt model in `models/01_RAW/`:

- `SALESIQ_RAW_CUSTOMERS_LANDING.sql`
- `SALESIQ_RAW_ORDERS_LANDING.sql`
- `SALESIQ_RAW_PRODUCTS_LANDING.sql`
- `SALESIQ_RAW_SUPPLIERS_LANDING.sql`
- `SALESIQ_RAW_SHIPPING_LANDING.sql`

Each `*_LANDING` model owns only that entity's stage/file-format/table setup and `COPY INTO` pre-hook. The physical Snowflake table is named `SALESIQ_RAW_<ENTITY>_LANDING_TABLE`; the dbt `*_LANDING` view reads from that table. The corresponding `SALESIQ_RAW_<ENTITY>` model then references the `*_LANDING` model. This avoids a dbt relation name colliding with the physical COPY target and makes the ingestion operation visible as a node in the DAG.

The `COPY INTO` command runs when its landing model is built. `FORCE=FALSE` preserves Snowflake load history, so already-loaded object keys are not intentionally reloaded. Direct and historical paths are both matched:
`direct_data/<entity>/YYYY/MM/DD/*.json` and `history_data/<entity>/YYYY/MM/DD/*.json`.

Useful graph-aware commands:

```bash
# Build the complete project in dependency order
dbt build --target dev

# Build one entity's landing node and all downstream dependents
dbt build --select SALESIQ_RAW_CUSTOMERS_LANDING+ --target dev

# Build all upstream dependencies needed by a selected Gold model
dbt build --select +SALESIQ_GOLD_FCT_SALES --target dev

# Inspect the dependency graph / node names
dbt ls --select tag:raw --output name
dbt ls --select SALESIQ_RAW_CUSTOMERS_LANDING+ --output name
```

dbt follows `ref()` dependencies; independent entity branches may run in parallel according to `threads`. It does not guarantee a serial one-at-a-time execution unless you configure one thread.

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
5. Each dedicated `SALESIQ_RAW_<ENTITY>_LANDING` model creates its entity-specific stage, file format and physical landing table, then runs its own `COPY INTO` pre-hook.

### 3. dbt configuration

Install dbt-snowflake in your local environment or configure dbt Cloud. Copy `profiles.example.yml` to your local `~/.dbt/profiles.yml` and set connection environment variables. Set `SALESIQ_S3_BUCKET`, `SALESIQ_STORAGE_INTEGRATION`, and optional `SALESIQ_S3_ROOT_PREFIX` in dbt Cloud. The project has non-secret fallback values for the bucket (`s3-salesiq-snowflake-project-2026`) and integration (`SALESIQ_S3_INT`) so parsing does not fail when those two variables are absent; explicitly configure them in each environment for production. dbt does not automatically load `.env`; for local overrides in PowerShell, set `$env:SALESIQ_S3_BUCKET`, `$env:SALESIQ_STORAGE_INTEGRATION`, and `$env:SALESIQ_S3_ROOT_PREFIX` in the terminal before running dbt.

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
