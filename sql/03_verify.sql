-- Verification queries for internal-stage Snowpipe ingestion.

-- List staged files
LIST @INGEST_DB.RAW.INTERNAL_STAGE;

-- Trigger pipe refresh for newly uploaded files in internal stage
ALTER PIPE INGEST_DB.RAW.TXN_PIPE REFRESH;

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
