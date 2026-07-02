# TODO

## Version 2 (out of scope for current delivery)

- **Multi-destination:** One table → multiple targets (e.g. same stream to SQL Server and Kafka). Config: table = target1,target2; target types and connection details per target.
- **Single queue table (suq_static_update_queue):** Consider replacing per-table delta tables + registry with one table: (sequence, datetime, tablename, operation, text) where text is char(0)-separated values. Would simplify topology and trigger count; trade-off is loss of typing and schema-evolution handling.
- **Eppix Data Distribution / generalization:** Generalize naming and config for multiple pipelines/targets. Current INI becomes one slice; "Type" becomes target type; concepts (update_events, update_status, update_queue) and table name prefixes become configurable or part of a larger config.

## Other

- Manual interventions / quarantine console (show quarantined items, pass/retry). For now operator awareness via watgaanaan (count + file path).
