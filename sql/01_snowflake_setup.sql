-- Snowflake internal stage setup (100% free-tier friendly, no AWS account required).
-- Run in a Snowflake Worksheet.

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

-- Internal named stage stored inside Snowflake (no external cloud bucket needed)
CREATE OR REPLACE STAGE INGEST_DB.RAW.INTERNAL_STAGE
  FILE_FORMAT = INGEST_DB.RAW.CSV_FF;
