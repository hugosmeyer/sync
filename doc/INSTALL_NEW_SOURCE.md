# Installing sync on a new Informix source database

Use this runbook when bringing up the Informix → MS SQL sync against a **new source database** (new server, clone, or test instance).

## Prerequisites

- **Config for the new source:** `etc/static.ini` has `[Tables]` and `[Delta]` as usual. Create (or copy) a database config that points at the **new** Informix: e.g. `etc/new_source.ini` with `[Source]` host, port, database, user, password for the new DB.
- **Target:** MS SQL target can be the same as existing or a new one; set `[Target]` in the same database config or in static config as needed.
- **Informix:** The new source DB must already have the **base tables** (the ones listed in `[Tables]`) and their columns; the generated DDL only adds delta tables, registry, sequence, triggers, and view.

## 1. Generate DDL

From the project root, run:

```bash
./bin/install-new-source --config etc/static.ini --database etc/new_source.ini
```

(If you use the default `etc/database.ini`, you can omit both and run `./bin/install-new-source`.)

This writes:

| File | Contents |
|------|----------|
| `ddl/01_delta_tables_and_registry.sql` | CREATE TABLE for each delta table (`<table>_trgdlt`) and the registry table; safe INSERTs to pre-populate the registry. |
| `ddl/02_sequence_and_triggers.sql` | CREATE SEQUENCE, registry table (duplicate – see step 3), CREATE TRIGGER for each table (insert into delta + queue trigger to set `has_updates`), and INSERTs for registry (duplicate). |
| `ddl/03_next_delta_row_view.sql` | CREATE VIEW `next_delta_row` for one-round-trip find-next. |

## 2. Run on Informix: delta tables and registry

Run **all** of `01_delta_tables_and_registry.sql` on the new Informix database.

- Creates every `<table>_trgdlt` delta table and the registry table (`dtt_delta_triggered_tables` or whatever is in `[Delta] RegistryTable`).
- Uses `CREATE TABLE IF NOT EXISTS` for the registry where supported; INSERTs use `WHERE NOT EXISTS` so they are safe to run once.

## 3. Run on Informix: sequence and triggers (skip registry)

Run **most** of `02_sequence_and_triggers.sql`, but **omit** the parts that create or populate the registry, because step 2 already did that.

- **Run:** the `CREATE SEQUENCE` block and **all** `CREATE TRIGGER` statements (insert/update/delete on base tables + queue trigger on each delta table).
- **Skip:**  
  - The block that starts with `-- Registry (dirty style):` or `-- Optional: registry table` and includes `CREATE TABLE <registry> ...` (and any following `CREATE INDEX` for the registry).  
  - The block that starts with `-- Pre-populate registry` and all the `INSERT INTO <registry> ...` lines.

If you run the registry CREATE or INSERTs from 02, you will get “table already exists” or duplicate-key errors; skipping those lines avoids that.

## 4. Run on Informix: find-next view

Run **all** of `03_next_delta_row_view.sql` on the same Informix database.

Creates the view the sync uses when `[Delta] FindNextView = next_delta_row` is set.

## 5. Config and sync

- In `etc/static.ini` (or the config you use), keep `[Delta] RegistryStyle = dirty` and `FindNextView = next_delta_row`.
- Start sync with the database config that points at the new source (and desired target):

  ```bash
  ./bin/sync --config etc/static.ini --database etc/new_source.ini
  ```

- You should **not** see `[sync] slow_sql (find-next, min_seq UNION ALL)`; if you do, the view is not in use (wrong DB, view missing, or config not pointing at the new DB).
- Check stdout for timestamped “Processed N rows” and that no errors are thrown.

## Optional: indexes

For better find-next performance, run the index DDL after the tables and triggers exist:

```bash
./bin/gen-ddl --config etc/static.ini --database etc/new_source.ini --indexes-only -o ddl/indexes.sql
```

Run `ddl/indexes.sql` on Informix. If some indexes already exist (e.g. from an older run), Informix may error on those lines; that is expected. See `doc/INDEXES.md` for details.

## Summary order on Informix

1. Run **all** of `01_delta_tables_and_registry.sql`.
2. Run **02_sequence_and_triggers.sql** but **skip** the registry CREATE block and the registry Pre-populate INSERT block.
3. Run **all** of `03_next_delta_row_view.sql`.
4. (Optional) Run `indexes.sql` if generated.

Then start the sync process with the config that uses the new source.
