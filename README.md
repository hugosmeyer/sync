# Informix → MS/SQL sync

Keeps MS/SQL tables in sync with an Informix source by reading from delta tables (filled by Informix triggers) and applying changes in global sequence order. **Java 8+ / Maven**, JDBC only.

**See [PROJECT_OVERVIEW.md](PROJECT_OVERVIEW.md) for usage (minimal path vs registry optimization).**

## Layout

| Directory | Contents |
|-----------|----------|
| **src/** | Java sources (`src/main/java/sync/`) and resources |
| **bin/** | Shell scripts: `sync-sql`, `sync-kafka`, `source-tools`, `endpoint-cli` |
| **etc/** | Config: `static.ini` (no secrets), `database.ini` (credentials; copy from `database.ini.example`), optional `sync.ini` (single-file) |
| **sql/** | SQL artifacts: `check_keys.sql` (diagnostic), and generated `delta_ddl.sql`, `triggers.sql` |
| **target/** | Build output. After `make jar`: JAR + `target/lib/` (dependencies for `java -jar`). |

## Requirements

- Java 8+
- Maven 3.x (build only; not required to run after `make jar`)

## Config: two-file (recommended) or single-file

**Two-file (recommended)** — Keeps credentials out of version control and gives testers their own DB file.

- **etc/static.ini** — No secrets: [Delta], [TypeMapping], [Tables], per-table Keys and col=type:default. Safe to commit.
- **etc/database.ini** — [Source] and [Destination] only: Host, Port, Database, Server, User, Password, Encrypt, TrustServerCertificate. Copy from **etc/database.ini.example** and fill in. Add **etc/database.ini** to .gitignore (done in repo).

Use: `--config etc/static.ini --database etc/database.ini`. The **bin/** scripts use two-file mode if `etc/database.ini` exists; otherwise they use single-file **etc/sync.ini**.

**Single-file** — One file with everything (e.g. **etc/sync.ini**): `--config etc/sync.ini` (no `--database`). Use for backward compatibility or when you don’t need to split.

## Build and run

**First time (two-file):** copy `etc/database.ini.example` to `etc/database.ini` and set [Source] and [Destination].

```bash
make build          # compile
make run-sql        # MS SQL sync loop
make run-kafka      # Kafka sync loop
make run-once       # MS SQL sync once and exit
make source-tools   # ddl / triggers / connect help
make clean          # remove target/
make help           # list targets
```

Override: `make run-sql CONFIG=etc/static_sql.ini DATABASE=etc/database.ini`

Or use the scripts in **bin/** (they run from project root; use two-file config if `etc/database.ini` exists):

```bash
./bin/sync-sql --config etc/static_sql.ini --database etc/database.ini
./bin/sync-sql --once
./bin/sync-kafka --config etc/eis_kafka.ini --database etc/database.ini
./bin/source-tools ddl -o sql/delta_ddl.sql
./bin/source-tools triggers -o sql/triggers.sql
```

**Without Maven (AIX / production):** build the jar once where Maven is available, then ship jar + deps. The `bin/` scripts prefer the packaged jar and do not need Maven:

```bash
make jar
# Copy to the target host (flat layout):
#   informix-mssql-sync-1.0-SNAPSHOT.jar
#   lib/          (from target/lib/)
#   bin/          (run-java, sync-sql, sync-kafka, source-tools, endpoint-cli)
#   etc/

./bin/sync-sql --config etc/static_sql.ini --database etc/database.ini
./bin/sync-kafka --config etc/eis_kafka.ini --database etc/database.ini
./bin/source-tools ddl --config etc/static_sql.ini --database etc/database.ini -o sql/delta_ddl.sql
```

Optional: `SYNC_HOME=/path/to/deploy`, `SYNC_JAR=/path/to/jar`, `JAVA_HOME=...`. Local development with Maven: `make run-sql` / `make run-kafka` (not `bin/*`).

## How it works

- Column lists for each delta table are read from Informix **systables** / **syscolumns**.
- Sync finds the smallest unprocessed `delta_seq` (optionally from a registry table first), applies the row to MS/SQL (INSERT/UPDATE/DELETE per `delta_op`), then marks the delta row done on Informix.
- Conflict handling: UPDATE→0 rows → INSERT; DELETE→0 rows → OK; INSERT→unique violation → DELETE then INSERT.
- Informix uses auto-commit; MS/SQL uses transactions. Retries on transient errors.

## Test harness

A separate program drives **inserts**, **updates**, and **deletes** on the **source** (Informix) tables from `static.ini` using **scenario-based generation**: **N iterations of each scenario per table**, recording every change in a **journal file**. It can **verify** the **target** (MS SQL) state and **reverse** the changes on source (writing a second journal for a second verify after sync). See **doc/behaviour.md** for the scenario matrix and positive vs negative cases.

**Flow:**  
`generate(n)` → journal A → run sync → `verify(A)` → `reverse(A)` → journal B → run sync → `verify(B)`.

For a **tester-oriented walkthrough** (run the test, then change source or destination data and see what happens), see **doc/TESTER_GUIDE.md**.

- **generate** — For each table, runs **N** iterations of each of **19 scenarios** (1 activity: I, D, U; 2 activities: D→I, I→D, I→U, U→D; 3 activities: 12 ordered triples). Each iteration uses one primary key. Scenarios that need an existing row consume from a pool of up to 12×N existing rows; when the pool is empty for that table, generation stops for that table (other tables continue). Writes a JSON Lines journal (table, op I/U/D, key, row or old/new). Tables without a single numeric key or with no template row are skipped.
- **verify** — Reads a journal and checks that the target DB has the expected state (rows present/absent and values as in the journal).
- **reverse** — Reads a journal and undoes each change on the source (insert→delete, delete→insert, update→revert), writing a reverse journal so you can verify the target after the next sync.

**Make targets** — Override `CONFIG` and `DATABASE` like other targets (no `--config`/`--database`; those are passed from CONFIG/DATABASE):

```bash
make test-harness-generate CONFIG=etc/static.ini DATABASE=etc/test_dbs.ini N=10 OUT=tst/journal.jsonl
# run sync (e.g. make run-once CONFIG=etc/static.ini DATABASE=etc/test_dbs.ini)
make test-harness-verify CONFIG=etc/static.ini DATABASE=etc/test_dbs.ini F=tst/journal.jsonl
make test-harness-reverse CONFIG=etc/static.ini DATABASE=etc/test_dbs.ini F=tst/journal.jsonl OUT=tst/reversed.jsonl
# run sync again, then:
make test-harness-verify CONFIG=etc/static.ini DATABASE=etc/test_dbs.ini F=tst/reversed.jsonl
```

Or: `mvn compile exec:java -Ptest-harness -Dexec.args="--config etc/static.ini --database etc/database.ini generate -n 5 -o sql/journal.jsonl"`.  
Add **`--debug`** (before the subcommand) to see why steps fail or are skipped.  
**Primary keys:** `static.ini` has `Keys = ...` per table (inferred from delta DDL). To vet against your Informix DB, run:  
`make test-harness-dump-keys` (or `... dump-keys`) and compare the output with the `Keys` lines in `static.ini`; fix any mismatches.  
Generate uses each table that has a single numeric key and at least one existing row; it clones a row and inserts with the next key value, **n** times per table.
