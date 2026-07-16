# Three executables

The project is split into three programs so each destination has a simple, independent sync loop. Shared Informix delta read logic lives in `DeltaSyncRunner`; each executable wires one destination.

## Running without Maven

`make jar` produces `target/informix-mssql-sync-1.0-SNAPSHOT.jar` and `target/lib/`. Copy those (or flatten to `jar` + `lib/` next to `bin/`) to a host with only Java 8+. `bin/run-java` launches any main class; `bin/sync-sql`, `bin/sync-kafka`, `bin/source-tools`, and `bin/endpoint-cli` always use that jar (no Maven). For Maven-based local runs use `make run-sql` / `make run-kafka`.

```bash
bin/run-java sync.SqlSync --config etc/static_sql.ini --database etc/database.ini
# or simply:
bin/sync-sql --config etc/static_sql.ini --database etc/database.ini
```

## 1. sync-sql — MS SQL updates

Reads Informix delta tables and applies INSERT/UPDATE/DELETE to MS SQL.

```bash
bin/sync-sql --config etc/static_sql.ini --database etc/database.ini
bin/sync-sql --once   # process until idle, then exit
```

**Config:** `[Source]` (database file), `[Destination]`, `[Tables]`, `[Delta]`, per-table `Keys` and optional `DestTable`.

## 2. sync-kafka — Kafka feed

Reads delta tables and publishes JSON messages to Kafka (one topic per table).

```bash
bin/sync-kafka --config etc/eis_kafka.ini --database etc/database.ini
```

**Config:** `[Kafka]` section (`bootstrap_servers`, `user`, `password`, `state_dir`).

Per-table topic: `[table_name] Dest_kafka = TOPIC_NAME` (else `DestTable` or `[Tables]` RHS).

**Pause / unpause:**

```bash
bin/endpoint-cli --config etc/eis_kafka.ini set-admin kafka normal
bin/endpoint-cli --config etc/eis_kafka.ini set-service kafka in_service
```

**Kafka payload:** `{ "op": "I"|"U"|"D", "row": { ...columns..., "eppix_sequence": N, "eppix_timestamp": "..." } }`

## 3. source-tools — Informix setup

Generates DDL and triggers on the source; does not run sync.

```bash
bin/source-tools ddl --config etc/static_sql.ini --database etc/database.ini -o sql/delta_ddl.sql
bin/source-tools triggers --config etc/static_sql.ini -o sql/triggers.sql
bin/source-tools triggers --table my_new_table -o sql/triggers_my_new_table.sql
bin/source-tools connect --config etc/static_sql.ini --database etc/database.ini
```

## Find-next

Each sync run finds the next pending row with one SQL query (or prefetches a batch when `[Delta] PrefetchCount` is set): a **UNION ALL** of `MIN(delta_seq) WHERE delta_status = 'N'` over every configured delta table, then `FIRST 1 ORDER BY min_seq`. With prefetch, each table contributes up to N pending seq values, merged in global order, then full rows are fetched in one batch before apply.

## Dual feeds (SQL + Kafka)

Use **`[Delta] FeedTag`** so each destination has its own delta tables and triggers (e.g. `trgdlt_sql_sbu_sub_upgrade` vs `trgdlt_kafka_sbu_sub_upgrade`). Run `source-tools` once per config, then `sync-sql` and `sync-kafka` independently.

## Primary key changes

When an Informix UPDATE changes one or more key columns, destinations receive **DELETE (old key) + INSERT (new key)** — not a single UPDATE.

**On Informix:** UPDATE triggers store the prior key in `delta_old_<key>` columns (same types as the key). The delta row still has `delta_op = 'U'`.

**On apply:**

- **sync-sql** — `DELETE` WHERE old key, then `INSERT` new row (one MS SQL transaction).
- **sync-kafka** — two messages in order: `{ "op": "D", ... }` with the old key, then `{ "op": "I", ... }` with the new key.

If `delta_old_*` columns are missing (legacy delta tables), key-change detection is skipped and the row is applied as a normal UPDATE.

**Deploy:** Regenerate DDL and triggers, add `delta_old_*` columns to existing delta tables, then replace triggers:

```bash
bin/source-tools ddl --config etc/static_sql.ini --database etc/database.ini -o sql/delta_ddl.sql
bin/source-tools triggers --config etc/static_sql.ini --database etc/database.ini -o sql/triggers.sql
```

See `doc/behaviour.md` for the full contract.
