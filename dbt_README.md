# SalesIQ dbt implementation guide

## Numbered medallion folders and model naming

```text
models/01_RAW/
models/02_BRONZE/
models/03_SILVER/
models/04_BUSINESS/
models/05_GOLD/
```

All model filenames and model identifiers use uppercase names with lowercase `.sql` extensions, for example `SALESIQ_RAW_CUSTOMERS.sql`. SQL identifiers (relations and columns) are uppercase. The model folder sequence is a visual convention; dbt's execution order comes from `ref()` and `source()` dependencies, not lexical folder order.

| Folder | Schema | Function |
|---|---|---|
| `01_RAW` | RAW | S3 COPY INTO landing and source views |
| `02_BRONZE` | BRONZE | Source-preserving payload layer |
| `03_SILVER` | SILVER | Typed, deduplicated entities |
| `04_BUSINESS` | BUSINESS | Business views and customer/order enrichment |
| `05_GOLD` | GOLD | BI-ready dimensions and facts |

## Entity ingestion objects

Each of CUSTOMERS, ORDERS, PRODUCTS, SUPPLIERS and SHIPPING has its own `SALESIQ_<ENTITY>_JSON_FORMAT`, `SALESIQ_<ENTITY>_EXT_STAGE`, `SALESIQ_RAW_<ENTITY>_LANDING`, and COPY INTO operation. Objects are created in the active target database's RAW schema by the model pre-hook. Landing schema is `PAYLOAD VARIANT, SOURCE_FILENAME VARCHAR, LOADED_AT TIMESTAMP_NTZ`.

The external stage points to `s3://<bucket>/<optional-root-prefix>/` and uses `SALESIQ_S3_INT`. Because the generated stage URL is the bucket root, the integration allow-list must include that root URL; the attached AWS IAM policy restricts actual listing/reads to `direct_data/` and `history_data/`. Its regex selects only `direct_data/<entity>/YYYY/MM/DD/*.json` and `history_data/<entity>/YYYY/MM/DD/*.json`. Entity folder names are lowercase because that is what the unchanged uploader writes. The JSON file format reads NDJSON records as individual VARIANT rows. SQL column aliases and relation identifiers are uppercase; JSON object keys in `PAYLOAD` retain their original lowercase spelling because semi-structured JSON key access is case-sensitive.

The macro uses `FORCE=FALSE` to honor Snowflake load history. A new uploaded key is loaded once. Controlled reprocessing requires an explicit backfill procedure and duplicate review. The stages are external; an internal stage is not needed for direct S3 ingestion.

See `docs/s3_ingestion_reference.md` for concrete per-entity object names and a complete COPY statement.

## Environment isolation

| Target | Database | dbt Cloud job |
|---|---|---|
| dev | `SALESIQ_DEV_DB` | `SALESIQ_DEV_JOB` |
| test | `SALESIQ_TEST_DB` | `SALESIQ_TEST_JOB` |
| prod | `SALESIQ_PROD_DB` | `SALESIQ_PROD_JOB` |

Each environment has its own dbt Cloud deployment environment, service user/role, and job. Configure `SALESIQ_S3_BUCKET`, `SALESIQ_STORAGE_INTEGRATION=SALESIQ_S3_INT`, and optional `SALESIQ_S3_ROOT_PREFIX` for each environment. Keep credentials in dbt Cloud environment variables.

## Build and run

```bash
dbt deps
dbt parse
dbt build --target dev
dbt build --target test
dbt build --target prod
```

Create one dbt Cloud job for each target and use the same command with its target. Set branches independently (e.g. develop/test/main), protect PROD, and promote only after DEV/TEST validation.

## DAG execution

Each dedicated `SALESIQ_RAW_<ENTITY>_LANDING` model calls its entity ingestion macro and selects its physical `SALESIQ_RAW_<ENTITY>_LANDING_TABLE` source. The corresponding `SALESIQ_RAW_<ENTITY>` view references that landing model. BRONZE references RAW; SILVER references BRONZE; BUSINESS references SILVER (and the order-enriched model joins orders to customers); GOLD references BUSINESS or SILVER. This ensures the intended layer dependencies. Independent entity models may execute in parallel. Use `dbt ls --output name` and the dbt Cloud run graph to inspect execution order.

## Snowflake storage integration and IAM

Run `docs/snowflake_setup.sql` with the required administrative roles, replacing `<AWS_ACCOUNT_ID>`, `<SALESIQ_SNOWFLAKE_ROLE>`, and `<SALESIQ_BUCKET>`. Then run `DESC INTEGRATION SALESIQ_S3_INT`. Use the returned `STORAGE_AWS_IAM_USER_ARN` and `STORAGE_AWS_EXTERNAL_ID` in the AWS IAM trust relationship. Attach the S3 ListBucket/GetObject policy from `docs/aws_iam_setup.md`. The Python uploader's AWS identity is separate and needs PutObject.

The dbt roles need USAGE on the warehouse, database, schemas and integration, plus create privileges in the target schemas. The bootstrap SQL contains per-environment role grants; review them against your organization's security model before execution.

## Source contract and current business logic

The existing example field mappings are:

- CUSTOMERS: `customer_id`, `customer_name`, `email`, `city`, `country`
- ORDERS: `order_id`, `customer_id`, `order_date`, `order_amount`, `order_status`
- PRODUCTS: `product_id`, `product_name`, `category`, `unit_price`
- SUPPLIERS: `supplier_id`, `supplier_name`, `country`
- SHIPPING: `shipment_id`, `order_id`, `carrier`, `ship_date`, `delivery_date`, `shipping_status`

The order enrichment joins orders to customers on CUSTOMER_ID. The provided source contract does not define PRODUCT_ID on orders or a product-to-supplier key; no unsupported product sales attribution or supplier join is fabricated.

## Validation checklist

1. Upload at least one NDJSON `.json` object for each entity under the expected date-partitioned S3 prefix.
2. Verify the storage integration and AWS trust/policy.
3. Run `dbt debug --target dev`, `dbt parse`, then `dbt build --target dev`.
4. Inspect entity landing tables and `COPY_HISTORY`; confirm loaded filenames and row counts.
5. Run dbt tests and inspect the DAG/run graph.
6. Promote the same code to TEST and then PROD after approvals.

A successful live run cannot be guaranteed from this archive alone because it contains no account credentials, IAM role, bucket permissions, or dbt Cloud configuration.


## Dedicated landing/COPY models

Every `COPY INTO` operation is owned by its own dbt model in `models/01_RAW/`:
`SALESIQ_RAW_CUSTOMERS_LANDING`, `SALESIQ_RAW_ORDERS_LANDING`,
`SALESIQ_RAW_PRODUCTS_LANDING`, `SALESIQ_RAW_SUPPLIERS_LANDING`, and
`SALESIQ_RAW_SHIPPING_LANDING`. The models create/populate separate physical
`*_LANDING_TABLE` tables and expose those tables as dbt views. The ordinary
`SALESIQ_RAW_<ENTITY>` views reference their matching landing models.

The macro uses defaults for the non-secret bucket and integration variables to
allow `dbt parse` to work without those variables being injected into a local
shell. Override these values in dbt Cloud or the runtime environment for each
environment. Snowflake credentials and AWS credentials must still be supplied
through secure environment/connection configuration.

```bash
dbt build --select SALESIQ_RAW_CUSTOMERS_LANDING+ --target dev
dbt build --select +SALESIQ_GOLD_FCT_SALES --target dev
dbt build --target dev
```


### Local PowerShell environment

dbt Core does not automatically read the project's `.env` file. The bucket and
integration have safe, non-secret defaults in the ingestion macro, which fixes
the reported parse error when these values are not injected. If overriding them
locally, set them in the same PowerShell session before running dbt:

```powershell
$env:SALESIQ_S3_BUCKET = "s3-salesiq-snowflake-project-2026"
$env:SALESIQ_STORAGE_INTEGRATION = "SALESIQ_S3_INT"
$env:SALESIQ_S3_ROOT_PREFIX = ""
dbt parse
dbt build --target dev
```

Snowflake connection variables referenced by `profiles.yml` (account, user,
password, warehouse and role) must also be configured in the shell or your
secure credential manager. Do not commit actual credentials.
