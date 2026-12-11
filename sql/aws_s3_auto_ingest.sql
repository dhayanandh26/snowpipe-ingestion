-- Optional next step: AWS S3 + SQS AUTO_INGEST setup (requires an AWS account).
-- Run as ACCOUNTADMIN after replacing <ACCOUNT_ID> and <BUCKET>.

CREATE OR REPLACE STORAGE INTEGRATION S3_INT
  TYPE = EXTERNAL_STAGE
  STORAGE_PROVIDER = 'S3'
  ENABLED = TRUE
  STORAGE_AWS_ROLE_ARN = 'arn:aws:iam::<ACCOUNT_ID>:role/snowflake-s3-role'
  STORAGE_ALLOWED_LOCATIONS = ('s3://<BUCKET>/incoming/');

-- Step A: Copy STORAGE_AWS_IAM_USER_ARN and STORAGE_AWS_EXTERNAL_ID into iam/trust_policy.json
DESC INTEGRATION S3_INT;

-- Step B: After updating the AWS IAM trust policy, create external stage and auto-ingest pipe
CREATE OR REPLACE STAGE INGEST_DB.RAW.S3_STAGE
  URL = 's3://<BUCKET>/incoming/'
  STORAGE_INTEGRATION = S3_INT
  FILE_FORMAT = INGEST_DB.RAW.CSV_FF;

CREATE OR REPLACE PIPE INGEST_DB.RAW.TXN_PIPE
  AUTO_INGEST = TRUE
AS
COPY INTO INGEST_DB.RAW.TRANSACTIONS
  (transaction_id, account_id, txn_type, amount, txn_time, status)
FROM @INGEST_DB.RAW.S3_STAGE
ON_ERROR = 'SKIP_FILE';

-- Step C: Copy notification_channel (SQS ARN) for the S3 event notification
SHOW PIPES LIKE 'TXN_PIPE' IN SCHEMA INGEST_DB.RAW;
