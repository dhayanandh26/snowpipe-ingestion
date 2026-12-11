# snowpipe-ingestion

> **Status:** Setup scripts and SQL are written. Pipeline not yet run end-to-end. Will update this section after running it.

Automated batch ingestion: CSV files uploaded to AWS S3 are loaded into a Snowflake table by Snowpipe (`AUTO_INGEST`). The sample data in `sample_data/transactions_sample.csv` is synthetic.

## Architecture

```text
Local CSV -> S3 (s3://<BUCKET>/incoming/)
                | S3 event notification
                v
             SQS (managed by Snowflake)
                |
                v
Snowpipe (AUTO_INGEST) -> COPY INTO -> INGEST_DB.RAW.TRANSACTIONS
```

## Prerequisites

- AWS account with AWS CLI configured (`aws configure`)
- Snowflake account (trial is fine)
- Git

## Project Structure

```text
snowpipe-ingestion/
├── README.md
├── docs/
│   └── setup.md
├── iam/
│   ├── s3_read_policy.json
│   └── trust_policy.json
├── sample_data/
│   └── transactions_sample.csv
├── scripts/
│   └── upload_to_s3.sh
└── sql/
    ├── 01_snowflake_setup.sql
    ├── 02_pipe_setup.sql
    ├── 03_verify.sql
    └── 04_cleanup.sql
```

## Setup (run in this order)

1. **AWS — Create S3 bucket**: Create an S3 bucket `<BUCKET>` (keep Block all public access ON) and create an `incoming/` folder inside it.
2. **Snowflake — Storage integration & table**: Replace `<ACCOUNT_ID>` and `<BUCKET>` locally in `sql/01_snowflake_setup.sql` and run it as `ACCOUNTADMIN`. Copy `STORAGE_AWS_IAM_USER_ARN` and `STORAGE_AWS_EXTERNAL_ID` from the `DESC INTEGRATION S3_INT;` output.
3. **AWS — IAM role & trust policy**: Create IAM role `snowflake-s3-role`, attach an inline policy using `iam/s3_read_policy.json` (replace `<BUCKET>`), and update its Trust Policy using `iam/trust_policy.json` with the `STORAGE_AWS_IAM_USER_ARN` and `STORAGE_AWS_EXTERNAL_ID` values from step 2.
4. **Snowflake — Stage & Pipe**: Replace `<BUCKET>` locally in `sql/02_pipe_setup.sql` and run it. Copy the `notification_channel` (SQS ARN) from `SHOW PIPES`.
5. **AWS — S3 event notification**: On `<BUCKET>` -> Properties -> Event notifications, create an event notification on prefix `incoming/` for **All object create events** sending to the SQS ARN copied in step 4.
6. **Upload sample CSV**:
   ```bash
   ./scripts/upload_to_s3.sh <BUCKET> sample_data/transactions_sample.csv
   ```
7. **Verify**: Run `sql/03_verify.sql` in Snowflake (`COPY_HISTORY` and `SELECT * FROM INGEST_DB.RAW.TRANSACTIONS`). Expected result: file status `LOADED` and `5` rows in the table.

For detailed console instructions with screenshot placeholders, see `docs/setup.md`.

## Common Errors

| Error | Fix |
| --- | --- |
| Access Denied on stage | Verify `STORAGE_AWS_IAM_USER_ARN` and `sts:ExternalId` in the IAM role trust policy match `DESC INTEGRATION S3_INT` |
| Pipe does not load automatically | Check S3 event notification prefix (`incoming/`) and destination SQS ARN from `SHOW PIPES` |
| File loaded with 0 rows | Check `first_error_message` in `COPY_HISTORY` |
| Date parse error | Ensure `txn_time` uses `YYYY-MM-DD HH24:MI:SS` |

## Cleanup

Run `sql/04_cleanup.sql` in Snowflake, then delete the uploaded objects, S3 bucket, and `snowflake-s3-role` IAM role in AWS.

## Notes

- Replace all `<ACCOUNT_ID>`, `<BUCKET>`, `<STORAGE_AWS_IAM_USER_ARN>`, and `<STORAGE_AWS_EXTERNAL_ID>` placeholders locally. Do not commit real account IDs, keys, or secrets.
