# Informix → MS SQL Sync — Project Overview

## Layout

| Directory | Contents |
|-----------|----------|
| **src/** | Source: `src/main/java/sync/*.java`, `src/main/resources/` |
| **bin/** | Executables: `sync`, `gen-ddl`, `gen-triggers` (scripts that run the app) |
| **etc/** | Config: `static.ini` (no credentials), `database.ini` (credentials; from `database.ini.example`), optional `sync.ini` (single-file) |
| **sql/** | SQL: `check_keys.sql` (diagnostic), generated `delta_ddl.sql`, `triggers.sql` |
| **target/** | Build output (from `make build`) |

Root also has **pom.xml**, **Makefile**, and docs.

## What we have

- **Sync** — Main loop: find next delta row (registry or MIN per table), apply to MS SQL, mark done. Run: `make run` or `./bin/sync`.
- **GenDeltaDdl** — Generates `CREATE TABLE ... _delta` DDL. Run: `make gen-ddl` or `./bin/gen-ddl -o sql/delta_ddl.sql`.
- **GenDeltaTriggers** — Generates base→delta triggers and optional registry table + delta→registry triggers. Run: `make gen-triggers` or `./bin/gen-triggers -o sql/triggers.sql`.

**Config**: Two-file (recommended): `--config etc/static.ini --database etc/database.ini`. Static has tables/delta/type mapping; database.ini has [Source] and [Destination] only (do not commit). Single-file: `--config etc/sync.ini` (no `--database`). **bin/** scripts use two-file if `etc/database.ini` exists, else single-file.

## Optional: registry table

- **dtt_delta_triggered_tables** (or [Delta] RegistryTable): one row per pending delta.
- Triggers on each delta table insert into the registry on INSERT.
- Sync uses the registry when it exists (one query per iteration); otherwise falls back to one MIN per delta table. After processing a row from the registry, deletes that row.

## How to use

### Minimal (no registry)

1. Fill config: copy **etc/database.ini.example** to **etc/database.ini** and set [Source] and [Destination]. **etc/static.ini** has [Tables], [Delta], etc. (no secrets).
2. Generate and run on Informix:
   - `./bin/gen-ddl -o sql/delta_ddl.sql` → run the DDL on Informix to create `table_delta` tables.
   - `./bin/gen-triggers -o sql/triggers.sql` → run the trigger SQL on Informix; create sequence (e.g. `CREATE SEQUENCE static_sync_seq;` — emitted by gen-triggers).
3. Run sync: `make run` or `./bin/sync` (or `make run-once` / `./bin/sync --once`).

### With registry

Same as above; when running the trigger SQL, also run the part that creates **dtt_delta_triggered_tables** and the delta→registry triggers (all in the generated triggers file).

### Multi-endpoint (optional)

When **[Endpoint.*]** sections (or [Endpoints] names) are present, sync runs in multi-endpoint mode: each source table can list which endpoints receive its updates (`[TableName] Endpoints = id1, id2`). Endpoint types: **Mssql**, **Kafka** (one topic per table). Example config: **etc/endpoints.ini.example** (Kafka + Mssql scaffolding; merge into static.ini). Each endpoint has local state (connection/service/admin, last successful sequence) in **state/** (or [Delta] EndpointStateDir). Purge waits until all in-service/paused endpoints have applied a sequence; trip switch moves paused endpoints to out of service when unprocessed count exceeds [Delta] TripSwitchThreshold; alerts (system-driven pause/out-of-service) use [Alerts] msisdns and command with `{msisdn}` and `{message}`. See **doc/ENDPOINT_STATE_AND_RECOVERY.md** for state model, backoff, and recovery.

**Endpoint CLI** (view/alter state):  
`mvn exec:java -Pendpoint-cli -Dexec.args="--config etc/static.ini view"`  
`mvn exec:java -Pendpoint-cli -Dexec.args="--config etc/static.ini set-service prod-mssql in_service"`  
`mvn exec:java -Pendpoint-cli -Dexec.args="--config etc/static.ini set-admin prod-mssql paused"`  
`mvn exec:java -Pendpoint-cli -Dexec.args="--config etc/static.ini set-last-seq prod-mssql 12345"`

### Makefile targets

- **make build** — compile
- **make run** — sync loop
- **make run-once** — sync once
- **make gen-ddl** / **make gen-triggers** — generate DDL to stdout
- **make test-connect** — test Informix + MS SQL connectivity
- **make jar** — build executable jar
- **make clean** — remove target/
- **make help** — list targets
