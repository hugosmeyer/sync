# Status table (sus_static_update_status) and status file

## Status table (checkpoint)

Used to persist “last applied” position per table for watgaanaan and resume. Written at interval (every `CheckpointIntervalRows` applied rows).

**Table (Informix):**

```sql
CREATE TABLE sus_static_update_status (
  source_table VARCHAR(128) NOT NULL PRIMARY KEY,
  last_seq     INTEGER NOT NULL,
  last_applied_ts DATETIME YEAR TO FRACTION(3) NOT NULL
);
```

- `source_table`: source table name  
- `last_seq`: last applied sequence number for that table  
- `last_applied_ts`: when that row was last updated  

Sync updates the row for the table just processed every `CheckpointIntervalRows` rows (upsert: UPDATE if row exists, else INSERT).

## Status file (for watgaanaan)

When `[Status] file` is set, sync writes a tab-separated status file at `[Status] interval_seconds` with:

- **status**: `running` or `idle`
- **since**: run start time (ISO8601)
- **last_error**: last error message and time (from `[Logs] errors`)
- **last_processed_seq**, **newest_seq**, **backlog**
- **rate_per_sec**, **eta_ms**
- **Per-table block**: `table_name`, `oldest_unprocessed_datetime`, `newest_unprocessed_datetime`, `last_completed_datetime`, `count_unprocessed`

Watgaanaan can show this and where to find the quarantine file (e.g. count and path).
