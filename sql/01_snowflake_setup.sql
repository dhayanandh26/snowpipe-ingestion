-- Snowflake setup: database, schema, table, file format, storage integration.
-- Run as ACCOUNTADMIN. Replace <ACCOUNT_ID> and <BUCKET> before running.

CREATE DATABASE IF NOT EXISTS INGEST_DB;
CREATE SCHEMA IF NOT EXISTS INGEST_DB.RAW;

CREATE OR REPLACE TABLE INGEST_DB.RAW.TRANSACTIONS (
  transaction_id STRING,
  account_id     STRING,
  txn_type       STRING,
  amount         NUMBER(12,2),
  txn_time       TIMESTAMP_NTZ,
  status         STRING,
  load_ts        TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP()
);

CREATE OR REPLACE FILE FORMAT INGEST_DB.RAW.CSV_FF
  TYPE = 'CSV'
  SKIP_HEADER = 1
  FIELD_OPTIONALLY_ENCLOSED_BY = '"'
  NULL_IF = ('', 'NULL')
  EMPTY_FIELD_AS_NULL = TRUE;

-- Lets Snowflake assume an AWS role to read from S3 (no keys stored in Snowflake)
CREATE OR REPLACE STORAGE INTEGRATION S3_INT
  TYPE = EXTERNAL_STAGE
  STORAGE_PROVIDER = 'S3'
  ENABLED = TRUE
  STORAGE_AWS_ROLE_ARN = 'arn:aws:iam::<ACCOUNT_ID>:role/snowflake-s3-role'
  STORAGE_ALLOWED_LOCATIONS = ('s3://<BUCKET>/incoming/');

-- Copy STORAGE_AWS_IAM_USER_ARN and STORAGE_AWS_EXTERNAL_ID from this output
DESC INTEGRATION S3_INT;
