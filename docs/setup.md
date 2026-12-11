# Detailed Setup Guide (AWS + Snowflake)

Follow the steps below in exact order so the Snowflake `STORAGE_AWS_IAM_USER_ARN`, `STORAGE_AWS_EXTERNAL_ID`, and Snowpipe SQS `notification_channel` ARN are available when needed.

> Replace placeholders (`<ACCOUNT_ID>`, `<BUCKET>`, `<REGION>`, `<STORAGE_AWS_IAM_USER_ARN>`, `<STORAGE_AWS_EXTERNAL_ID>`) locally without committing real credentials.

---

## Step 1: Create the S3 Bucket (`incoming/` folder)

1. Open **AWS Console -> S3 -> Create bucket**.
2. Set a globally unique **Bucket name** (for example, `<BUCKET>`), choose your **AWS Region** (ideally matching your Snowflake region, such as `ap-south-1`), and keep **Block all public access** enabled.
3. Click **Create bucket**.
4. Open the bucket and click **Create folder** -> name it `incoming`.

`[Screenshot Placeholder: S3 bucket created with incoming/ folder]`

---

## Step 2: Run Initial Snowflake Setup

1. Open a **Snowflake Worksheet** using the `ACCOUNTADMIN` role.
2. Copy `sql/01_snowflake_setup.sql`, replace `<ACCOUNT_ID>` and `<BUCKET>`, and run all statements.
3. From the `DESC INTEGRATION S3_INT;` result table, copy:
   - `STORAGE_AWS_IAM_USER_ARN`
   - `STORAGE_AWS_EXTERNAL_ID`

`[Screenshot Placeholder: DESC INTEGRATION S3_INT output showing IAM User ARN and External ID]`

---

## Step 3: Create AWS IAM Role and Trust Policy

1. Open **AWS Console -> IAM -> Roles -> Create role**.
2. Select **AWS account -> Another AWS account**:
   - Temporarily enter your own 12-digit `<ACCOUNT_ID>` (this will be replaced in the trust policy below).
   - Check **Require external ID** and paste `<STORAGE_AWS_EXTERNAL_ID>` from Step 2.
3. Name the role `snowflake-s3-role` and create it.
4. Open `snowflake-s3-role -> Permissions -> Add permissions -> Create inline policy -> JSON`.
5. Paste the contents of `iam/s3_read_policy.json` (with `<BUCKET>` replaced) and save it as `snowflake-s3-read`.
6. Open **Trust relationships -> Edit trust policy**, paste `iam/trust_policy.json` (with `<STORAGE_AWS_IAM_USER_ARN>` and `<STORAGE_AWS_EXTERNAL_ID>` replaced), and save.

`[Screenshot Placeholder: IAM role snowflake-s3-role permissions and trust policy]`

---

## Step 4: Create Snowflake Stage and Snowpipe

1. In Snowflake, copy `sql/02_pipe_setup.sql`, replace `<BUCKET>`, and run it.
2. From `SHOW PIPES LIKE 'TXN_PIPE' IN SCHEMA INGEST_DB.RAW;`, copy the **`notification_channel`** column value (the Snowflake-managed SQS queue ARN).

`[Screenshot Placeholder: SHOW PIPES output showing notification_channel SQS ARN]`

---

## Step 5: Configure S3 Event Notification

1. Open **AWS Console -> S3 -> `<BUCKET>` -> Properties -> Event notifications -> Create event notification**.
2. Configure:
   - **Event name**: `snowpipe-auto-ingest`
   - **Prefix**: `incoming/`
   - **Event types**: **All object create events**
   - **Destination**: **SQS queue -> Enter SQS queue ARN** -> paste the `notification_channel` ARN from Step 4.
3. Click **Save changes**.

`[Screenshot Placeholder: S3 Event Notification configured with SQS ARN]`

---

## Step 6: Upload Synthetic Sample Data and Verify

1. Upload the synthetic CSV file:
   ```bash
   ./scripts/upload_to_s3.sh <BUCKET> sample_data/transactions_sample.csv
   ```
2. Wait 1-2 minutes, then run `sql/03_verify.sql` in Snowflake to confirm:
   - `SYSTEM$PIPE_STATUS` reports the pipe is running
   - `COPY_HISTORY` shows status `LOADED` with `row_count = 5`
   - `SELECT * FROM INGEST_DB.RAW.TRANSACTIONS;` returns the 5 rows

`[Screenshot Placeholder: Snowflake COPY_HISTORY and TRANSACTIONS table showing 5 loaded rows]`

---

## Step 7: Cleanup

1. Run `sql/04_cleanup.sql` in Snowflake.
2. Delete objects in `s3://<BUCKET>/incoming/`, delete `<BUCKET>`, and delete the `snowflake-s3-role` IAM role in AWS.
