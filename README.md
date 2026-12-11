# snowpipe-ingestion

> **Status:** Setup scripts and SQL are written. Pipeline not yet run end-to-end. Will update this section after running it.

Batch ingestion setup using **Snowflake internal stage + Snowpipe (`COPY INTO`, `ALTER PIPE ... REFRESH`, `COPY_HISTORY`)**. The sample data in `sample_data/transactions_sample.csv` is synthetic.

## Note on storage
This project uses a Snowflake internal stage to stay free-tier friendly. The same pipe pattern works with S3 + auto-ingest (SQS), which is documented as a next step.

## Architecture

```text
Local CSV -> Snowflake Internal Stage (@INGEST_DB.RAW.INTERNAL_STAGE)
                | ALTER PIPE ... REFRESH
                v
           Snowpipe (TXN_PIPE) -> COPY INTO -> INGEST_DB.RAW.TRANSACTIONS
```

## Prerequisites

- Snowflake account (free trial works; no AWS account or card required for the internal stage setup)
- Git
- Optional (only for the S3 next step): AWS account and AWS CLI (`aws configure`)

## Project Structure

```text
snowpipe-ingestion/
├── README.md
├── docs/
│   └── setup.md
├── iam/                         # Optional AWS S3 policies for next step
│   ├── s3_read_policy.json
│   └── trust_policy.json
├── sample_data/
│   └── transactions_sample.csv
├── scripts/
│   └── upload_to_s3.sh          # Optional AWS S3 upload script
└── sql/
    ├── 01_snowflake_setup.sql   # DB, schema, table, CSV file format, internal stage
    ├── 02_pipe_setup.sql        # Snowpipe definition reading @INTERNAL_STAGE
    ├── 03_verify.sql            # LIST stage, ALTER PIPE REFRESH, COPY_HISTORY, SELECT
    ├── 04_cleanup.sql           # Drop pipe, stages, and database
    └── aws_s3_auto_ingest.sql   # Optional S3 + SQS AUTO_INGEST setup
```

## Setup (Free-Tier Internal Stage)

1. **Create database, table, file format, and internal stage**:
   Run `sql/01_snowflake_setup.sql` in a Snowflake Worksheet.
2. **Create Snowpipe**:
   Run `sql/02_pipe_setup.sql` in a Snowflake Worksheet.
3. **Upload `sample_data/transactions_sample.csv` to `@INGEST_DB.RAW.INTERNAL_STAGE`**:
   - **Option A (Snowsight UI)**: Go to **Data -> Databases -> INGEST_DB -> RAW -> Stages -> INTERNAL_STAGE -> + Files** and upload `sample_data/transactions_sample.csv`.
   - **Option B (SnowSQL CLI)**:
     ```sql
     PUT file://sample_data/transactions_sample.csv @INGEST_DB.RAW.INTERNAL_STAGE AUTO_COMPRESS=TRUE;
     ```
4. **Refresh pipe and verify**:
   Run `sql/03_verify.sql` (`ALTER PIPE INGEST_DB.RAW.TXN_PIPE REFRESH;`, `SYSTEM$PIPE_STATUS`, `COPY_HISTORY`, and `SELECT * FROM INGEST_DB.RAW.TRANSACTIONS`). Expected result: status `LOADED` and `5` rows in the table.

## Next Step: AWS S3 + Auto-Ingest (SQS)

When extending this pipeline to an AWS account, follow the S3 + SQS auto-ingest walkthrough in `docs/setup.md` using `sql/aws_s3_auto_ingest.sql`, `iam/s3_read_policy.json`, `iam/trust_policy.json`, and `scripts/upload_to_s3.sh`.

## Common Errors

| Error | Fix |
| --- | --- |
| Pipe does not load internal stage file | Internal stages require running `ALTER PIPE INGEST_DB.RAW.TXN_PIPE REFRESH;` manually |
| File loaded with 0 rows | Check `first_error_message` in `COPY_HISTORY` |
| Date parse error | Ensure `txn_time` uses `YYYY-MM-DD HH24:MI:SS` |
| Access Denied on optional S3 stage | Verify `STORAGE_AWS_IAM_USER_ARN` and `sts:ExternalId` in `iam/trust_policy.json` |

## Cleanup

Run `sql/04_cleanup.sql` in Snowflake (and set warehouse auto-suspend to avoid unnecessary trial credit usage). If you also tested the optional AWS S3 step, delete the S3 objects, bucket, and `snowflake-s3-role` IAM role.

## Notes

- Do not commit `.env` files, real account IDs, or keys.
