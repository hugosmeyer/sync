# Recommended indexes for sync performance

Finding the next record to process can be slow when delta tables and the registry are large. These indexes speed up the queries used by the sync.

Names and dbspace match `etc/static.ini` (DeltaTableSuffix = `_trgdlt`, RegistryTable = `dtt_delta_triggered_tables`, Dbspace = `caux6dbs`). Adjust if your config differs.

**Pending = 'N':** The sync and triggers use `delta_status = 'N'` for pending rows (not `<> 'Y' OR IS NULL`) so the index is used. Triggers already insert with `'N'`. If you have existing rows with `delta_status` NULL, backfill once: `UPDATE <table>_trgdlt SET delta_status = 'N' WHERE delta_status IS NULL;` per delta table.

**Re-running the index script:** The generator emits plain `CREATE INDEX` (no `IF NOT EXISTS`, for compatibility with older Informix). If an index with that name or on those columns already exists, Informix will error for that line—**that’s expected** when tables were created with the full DDL (which already creates these indexes). Skip or ignore those errors; the rest will create any missing indexes.

---

## 1. Registry table (dirty style)

Speeds up: `SELECT source_table FROM dtt_delta_triggered_tables WHERE has_updates = 'Y'` (used every time we look for the next row).

```sql
CREATE INDEX dtt_delta_triggered_tables_has_updates
  ON dtt_delta_triggered_tables (has_updates) in caux6dbs;
```

If the index already exists, Informix will error; drop it first or use `IF NOT EXISTS` if your version supports it.

---

## 2. Each delta table (find MIN(seq) for pending rows)

Speeds up: `SELECT MIN(delta_seq) FROM <table>_trgdlt WHERE delta_status = 'N'` (used for find-next and for clearing the registry flag). Pending rows use `delta_status = 'N'`; applied rows use `'Y'`, so the equality predicate allows the index on `(delta_status, delta_seq)` to be used.

**Per delta table** (one index per table; repeat for every table in `[Tables]`):

```sql
CREATE INDEX <table>_trgdlt_status_seq
  ON <table>_trgdlt (delta_status, delta_seq) in caux6dbs;
```

Example for one table:

```sql
CREATE INDEX tp_tariff_plan_trgdlt_status_seq
  ON tp_tariff_plan_trgdlt (delta_status, delta_seq) in caux6dbs;
```

Optional second index (helps purge and ordered scans):

```sql
CREATE INDEX <table>_trgdlt_seq_status
  ON <table>_trgdlt (delta_seq, delta_status) in caux6dbs;
```

---

## Generating index DDL for all tables

To generate **only** the `CREATE INDEX` statements (no `CREATE TABLE`), for use on an existing database:

```bash
bin/gen-ddl --config etc/static.ini --database etc/database.ini --indexes-only
```

Pipe the output to your Informix client or save to a file and run it. **Ignore "index already exists"** for tables that were created with the full DDL (they already have these indexes). On very old Informix, index names may hit length limits (e.g. 18 chars); if you see syntax errors on long names, create the missing indexes by hand with shorter names on the same columns.

The full DDL generator (without `--indexes-only`) also emits these indexes when creating new tables; the registry (dirty style) gets the `_has_updates` index. Generated `CREATE INDEX` no longer uses `IF NOT EXISTS` so it runs on older Informix.

---

## Summary

| What | Index | Speeds up |
|------|--------|-----------|
| Registry (dirty) | `(has_updates)` | `WHERE has_updates = 'Y'` |
| Each delta table | `(delta_status, delta_seq)` | `MIN(delta_seq) WHERE status <> 'Y'` |
| Each delta table | `(delta_seq, delta_status)` | Purge, ordered scan |

After adding the registry index and the `(delta_status, delta_seq)` index on each delta table, “find next record” should drop from ~0.5 s to a few tens of ms under load.

---

## Optional: one-round-trip find-next (view or stored procedure)

If find-next is still slow after indexes and the cost is **network round-trip** (not server time), you can use a **view** (simplest) or a **stored procedure** so the client does one call instead of two.

### View (recommended)

No dynamic SQL; one static `SELECT * FROM next_delta_row` returns `(source_table, min_seq)`.

1. **Generate the view:** `bin/gen-ddl --config etc/static.ini --database etc/database.ini --view`
2. **Run the emitted SQL** on Informix to create view `next_delta_row`.
3. **In `etc/static.ini` under [Delta] add:** `FindNextView = next_delta_row`
4. Restart the sync.

The view UNIONs **all** delta tables every time (no dirty filter). With indexes on `(delta_status, delta_seq)` each `MIN(seq)` is cheap. If you have very many tables and only a few are usually dirty, the procedure (dirty-only) may be faster.

### Stored procedure

The procedure builds a UNION only over **dirty** tables (from the registry), so it can be faster when many tables exist but few are dirty.

**Warning:** When many tables have `has_updates='Y'`, the procedure can be **slower** than the default two-query path. Prefer the view or default path if in doubt.

1. **Generate the procedure:** `bin/gen-ddl --config etc/static.ini --database etc/database.ini --procedure`
2. **Run the emitted SQL** on Informix to create `get_next_delta_row()`.
3. **In `etc/static.ini` under [Delta] add:** `FindNextProcedure = get_next_delta_row`
4. Restart the sync. If find-next gets slower, use `FindNextView` or comment out and use the default path.
