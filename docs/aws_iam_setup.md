# AWS IAM configuration for Snowflake S3 access

1. Create an IAM role dedicated to Snowflake external stages (for example `SALESIQ_SNOWFLAKE_ROLE`).
2. In Snowflake, run `DESC INTEGRATION SALESIQ_S3_INT` and copy the exact `STORAGE_AWS_IAM_USER_ARN` and `STORAGE_AWS_EXTERNAL_ID` values.
3. Configure the IAM role trust relationship using those values (do not invent or reuse an external ID):

```json
{
  "Version": "2012-10-17",
  "Statement": [{
    "Effect": "Allow",
    "Principal": {"AWS": "<STORAGE_AWS_IAM_USER_ARN_FROM_DESC_INTEGRATION>"},
    "Action": "sts:AssumeRole",
    "Condition": {"StringEquals": {"sts:ExternalId": "<STORAGE_AWS_EXTERNAL_ID_FROM_DESC_INTEGRATION>"}}
  }]
}
```

4. Attach an S3 permissions policy to that role. Replace the bucket name and keep the allowed prefixes limited to the two ingestion roots:

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {"Sid":"ListSalesIQPrefixes","Effect":"Allow","Action":["s3:ListBucket"],"Resource":"arn:aws:s3:::<SALESIQ_BUCKET>","Condition":{"StringLike":{"s3:prefix":["direct_data/*","history_data/*"]}}},
    {"Sid":"ReadSalesIQObjects","Effect":"Allow","Action":["s3:GetObject"],"Resource":["arn:aws:s3:::<SALESIQ_BUCKET>/direct_data/*","arn:aws:s3:::<SALESIQ_BUCKET>/history_data/*"]}
  ]
}
```

5. If the bucket uses SSE-KMS encryption, also grant the role the required KMS decrypt permissions and configure the KMS key policy. If bucket policies explicitly restrict access, allow the Snowflake role as well.
6. Create/enable the Snowflake integration with the same IAM role ARN and `STORAGE_ALLOWED_LOCATIONS = ('s3://<SALESIQ_BUCKET>/')`, because the generated entity stages point at the bucket root. The IAM policy above is the effective restriction to `direct_data/` and `history_data/`. If `SALESIQ_S3_ROOT_PREFIX` is non-empty, include that root-prefix URL in `STORAGE_ALLOWED_LOCATIONS` and adjust the IAM policy prefixes accordingly. Verify `DESC INTEGRATION` and test a stage listing.

The Python uploader uses its own AWS credentials/profile and requires `s3:PutObject` (and any required KMS encrypt permissions). This Snowflake role is for Snowflake reading S3; do not put its credentials in the uploader `.env`.
