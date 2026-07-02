# Troubleshooting: “What is the problem?”

When sync seems to do nothing or not read from the delta tables, work through these checks.

---

## 1. No rows to read (find-next returns nothing)

**Symptom:** Sync starts, prints `[sync] find-next will read from delta table(s): ...` and the slow_sql UNION query, then sits idle (no “Processed N rows”) or exits without processing.

**Cause:** The delta table has no rows with `delta_status = 'N'` (pending).

**Check on Informix:**

```sql
SELECT COUNT(*) FROM sbu_sub_upgrade_trgdlt WHERE delta_status = 'N';
```

If this is 0, there is nothing for sync to process. Either no changes have been written to the delta table, or triggers are not populating it.

**Fix:** Ensure triggers are installed on the base table and that the delta table exists and is populated when the base table changes. Use `bin/gen-triggers` and deploy; insert/update/delete a test row on the base table and confirm a row appears in `*_trgdlt` with `delta_status = 'N'`.

---

## 2. Find-next view / procedure not deployed

**Symptom:** You see once:  
`[sync] View next_delta_row not found or failed (...); using direct delta table queries. ...`

**Cause:** `FindNextView = next_delta_row` (or a find-next procedure) is set in config but the view/procedure does not exist on Informix.

**Behaviour:** Sync already falls back to querying the delta tables directly (UNION ALL over each table’s delta table). No code change needed.

**Optional:**

- Leave the view/procedure empty in config to avoid the failed attempt: comment out or clear `FindNextView` / `FindNextProcedure` in `[Delta]`.
- Or create the view on Informix: run `bin/gen-ddl --config ... --database ...` and execute the generated `CREATE VIEW next_delta_row ...` on Informix.

---

## 3. Endpoint (e.g. Kafka) never succeeds → sync stuck on one row

**Symptom:** Sync finds a row (you see the find-next query and no “view not found” fallback), but it never advances: no “Processed N rows” and the same row is retried.

**Cause:** In multi-endpoint mode we only purge a row when **every** endpoint that blocks purge has applied that sequence. If the only endpoint (e.g. Kafka) always fails (auth, topic missing, network, wrong bootstrap), we never set `last_successful_sequence`, so we never purge, and we loop on the same row (with backoff).

**Check:**

- Stderr for Kafka (or endpoint) errors: connection, authentication, unknown topic, timeouts.
- Endpoint state: if you have `bin/endpoint-cli`, inspect the endpoint’s state and `last_successful_sequence`.
- Kafka: topic exists; bootstrap servers, user/password, and (if used) SASL/SSL settings match the broker.

**Fix:** Correct Kafka (or endpoint) config and connectivity so that `apply` returns success. Once the endpoint succeeds, we update `last_successful_sequence` and can purge; sync will then advance.

---

## 4. Table not sent to any endpoint (wrong config)

**Symptom:** Rows are read and “disappear” (purged) but nothing appears in Kafka (or other endpoint).

**Cause:** The table has **no** endpoints in config, or the endpoint id is wrong. When there are no endpoints for a table, we still allow purge (nothing blocks it), so we delete/mark the row as done without sending it anywhere.

**Check:**

- In the config file loaded by `--config` (e.g. `etc/static.ini`), the table section must list the endpoint, e.g.  
  `[sbu_sub_upgrade]`  
  `Endpoints = eva_kafka_sync`
- The id must match an `[Endpoint.<id>]` section in the **same** config file (endpoints are not loaded from a separate file unless you add that).

**Fix:** Add or correct `Endpoints = eva_kafka_sync` (or the right id) under the table’s section and ensure `[Endpoint.eva_kafka_sync]` (and class/bootstrap/user/password) is in the config that sync loads.

---

## 5. Wrong delta table name or suffix

**Symptom:** Errors like “table not found” or “object not found” for a delta table, or find-next never returns rows even though you know pending rows exist.

**Cause:** Delta table name is `source_table + DeltaTableSuffix`. If the suffix is wrong (e.g. `_delta` vs `_trgdlt`), we query a different table than the one your triggers write to.

**Check:** At startup sync prints:

```text
[sync] find-next will read from delta table(s): sbu_sub_upgrade_trgdlt
```

Confirm the suffix and table name match what exists in Informix (e.g. `sbu_sub_upgrade_trgdlt` with `delta_status = 'N'`).

**Fix:** Set `[Delta] DeltaTableSuffix = _trgdlt` (or whatever your delta tables use) in the config that sync loads.

---

## 6. Registry (dirty/full) and find-next path

If you use **RegistryStyle = dirty** and a **registry table**:

- Find-next may use the registry and/or a view/procedure first; if the view doesn’t exist we fall back to the direct delta query (see §2).
- If the registry is used and your table is never marked dirty, we may still scan all configured tables when the dirty set is empty (we pass `null` and query all delta tables in `tableMeta`). So “not reading” is more likely from no pending rows (§1) or endpoint stuck (§3) than from the registry alone.

If you use **RegistryStyle = full**: the next row comes from the registry table; if that table is not populated by your triggers, sync will not see your table’s rows. Ensure the trigger flow updates the registry as expected.

---

## Quick checklist

| Check | What to do |
|-------|------------|
| Pending rows? | On Informix: `SELECT COUNT(*) FROM sbu_sub_upgrade_trgdlt WHERE delta_status = 'N';` |
| View/procedure? | If missing, sync falls back; optionally clear `FindNextView`/`FindNextProcedure` or deploy the view. |
| Kafka/endpoint failing? | Fix broker config and credentials; check stderr and endpoint state. |
| Table has endpoints? | In config: `[sbu_sub_upgrade]` has `Endpoints = eva_kafka_sync` and `[Endpoint.eva_kafka_sync]` exists. |
| Delta table name? | Startup line shows which delta table(s) we use; match suffix to Informix (`DeltaTableSuffix`). |
