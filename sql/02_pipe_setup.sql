-- Creates the Snowpipe reading from the Snowflake internal stage.
-- Note: Internal stages do not support AUTO_INGEST (SQS); trigger loads with ALTER PIPE ... REFRESH.

CREATE OR REPLACE PIPE INGEST_DB.RAW.TXN_PIPE
AS
COPY INTO INGEST_DB.RAW.TRANSACTIONS
  (transaction_id, account_id, txn_type, amount, txn_time, status)
FROM @INGEST_DB.RAW.INTERNAL_STAGE
ON_ERROR = 'SKIP_FILE';

-- After uploading sample_data/transactions_sample.csv to @INGEST_DB.RAW.INTERNAL_STAGE
-- (via Snowsight UI "+ Files" or SnowSQL PUT), run:
-- PUT file://sample_data/transactions_sample.csv @INGEST_DB.RAW.INTERNAL_STAGE AUTO_COMPRESS=TRUE;
-- ALTER PIPE INGEST_DB.RAW.TXN_PIPE REFRESH;
