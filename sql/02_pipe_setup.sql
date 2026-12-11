-- Run AFTER the AWS IAM role trust policy is updated with values from DESC INTEGRATION S3_INT.
-- Replace <BUCKET> before running.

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

-- Copy notification_channel value from this output (SQS ARN for S3 event notification)
SHOW PIPES LIKE 'TXN_PIPE' IN SCHEMA INGEST_DB.RAW;
