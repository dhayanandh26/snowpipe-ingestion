-- Verification queries for Snowpipe auto-ingest.
-- Wait 1-2 minutes after uploading a CSV before checking COPY_HISTORY.

-- Pipe status
SELECT SYSTEM$PIPE_STATUS('INGEST_DB.RAW.TXN_PIPE');

-- Load history
SELECT file_name, status, row_count, first_error_message, last_load_time
FROM TABLE(INFORMATION_SCHEMA.COPY_HISTORY(
  TABLE_NAME => 'TRANSACTIONS',
  START_TIME => DATEADD(hours, -1, CURRENT_TIMESTAMP())
));

-- Loaded table rows
SELECT * FROM INGEST_DB.RAW.TRANSACTIONS;

-- Manual reload if auto-ingest is not triggered
-- ALTER PIPE INGEST_DB.RAW.TXN_PIPE REFRESH;
