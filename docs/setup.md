# Detailed Setup Guide

This guide starts with the **100% free Snowflake internal stage** setup (no AWS account or credit card required), followed by the optional **AWS S3 + SQS Auto-Ingest** next step.

---

## Part 1: Snowflake Internal Stage + Snowpipe (Recommended Free-Tier Path)

### Step 1: Create Database, Table, File Format, and Internal Stage

1. Log into your **Snowflake** trial account and open a **Worksheet**.
2. Run `sql/01_snowflake_setup.sql` to create `INGEST_DB.RAW.TRANSACTIONS`, `CSV_FF`, and `INGEST_DB.RAW.INTERNAL_STAGE`.

`[Screenshot Placeholder: Snowflake Worksheet showing sql/01_snowflake_setup.sql success]`

### Step 2: Create Snowpipe

1. Run `sql/02_pipe_setup.sql` to create `INGEST_DB.RAW.TXN_PIPE` reading from `@INGEST_DB.RAW.INTERNAL_STAGE`.

### Step 3: Upload `sample_data/transactions_sample.csv`

- **Via Snowsight UI**: Navigate to **Data -> Databases -> INGEST_DB -> RAW -> Stages -> INTERNAL_STAGE -> + Files** and upload `sample_data/transactions_sample.csv`.
- **Via SnowSQL**:
  ```sql
  PUT file://sample_data/transactions_sample.csv @INGEST_DB.RAW.INTERNAL_STAGE AUTO_COMPRESS=TRUE;
  ```

`[Screenshot Placeholder: transactions_sample.csv listed inside INTERNAL_STAGE]`

### Step 4: Trigger Pipe Refresh and Verify

1. Run `sql/03_verify.sql` in Snowflake:
   - `LIST @INGEST_DB.RAW.INTERNAL_STAGE;`
   - `ALTER PIPE INGEST_DB.RAW.TXN_PIPE REFRESH;`
   - `SELECT SYSTEM$PIPE_STATUS('INGEST_DB.RAW.TXN_PIPE');`
   - `COPY_HISTORY` and `SELECT * FROM INGEST_DB.RAW.TRANSACTIONS;`
2. Confirm `COPY_HISTORY` shows `LOADED` with `row_count = 5`.

`[Screenshot Placeholder: COPY_HISTORY and TRANSACTIONS table showing 5 loaded rows]`

### Step 5: Cleanup

Run `sql/04_cleanup.sql` when finished.

---

## Part 2 (Optional Next Step): AWS S3 + Snowpipe Auto-Ingest (SQS)

Use this order if you later connect an AWS S3 bucket (`<BUCKET>`) and IAM role (`<ACCOUNT_ID>`):

1. **AWS — Create S3 bucket**: Create `<BUCKET>` (Block all public access ON) with an `incoming/` folder.
2. **Snowflake — Storage integration**: Replace `<ACCOUNT_ID>` and `<BUCKET>` locally in `sql/aws_s3_auto_ingest.sql`, run the `CREATE STORAGE INTEGRATION S3_INT` and `DESC INTEGRATION S3_INT;` statements as `ACCOUNTADMIN`, and copy `STORAGE_AWS_IAM_USER_ARN` and `STORAGE_AWS_EXTERNAL_ID`.
3. **AWS — IAM role & trust policy**: Create role `snowflake-s3-role`, attach `iam/s3_read_policy.json` (replace `<BUCKET>`), and update Trust Relationships with `iam/trust_policy.json` using the values from step 2.
4. **Snowflake — External stage & auto-ingest pipe**: Run the `S3_STAGE`, `TXN_PIPE` (`AUTO_INGEST = TRUE`), and `SHOW PIPES` statements in `sql/aws_s3_auto_ingest.sql`, and copy `notification_channel` (the SQS ARN).
5. **AWS — S3 event notification**: On `<BUCKET> -> Properties -> Event notifications`, create an event notification on prefix `incoming/` for **All object create events** pointing to the SQS ARN from step 4.
6. **Upload & verify**:
   ```bash
   ./scripts/upload_to_s3.sh <BUCKET> sample_data/transactions_sample.csv
   ```
   Wait 1-2 minutes, then run `COPY_HISTORY` and `SELECT * FROM INGEST_DB.RAW.TRANSACTIONS;`.
