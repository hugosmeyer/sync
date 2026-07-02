# Sync behaviour: source of record and destination states

## Context

- **Source (Informix)** is the **system of record**. All authoritative state comes from the source.
- **Destination (MS SQL)** may have been changed by other processes, manual edits, or prior partial syncs. We do not assume the destination is in a clean state when we apply a delta.
- Sync applies **deltas** (Insert, Delete, Update) from source to destination. For each delta we apply one op for one row (primary key). The **behaviour** of the applier must be defined for every combination of **op type** and **destination state** for that key.

This document defines those behaviours and separates:
- **Positive test cases** — the scenarios we generate and run in the test harness (normal path).
- **Expected behaviours** — the full contract the code must implement, including the “destination already diverged” cases we rely on but do not generate as separate setup.

---

## Scenario matrix

For a given primary key, when we **apply** a delta from source:

| Delta we apply | Destination state for that key | Behaviour (contract) |
|----------------|--------------------------------|------------------------|
| **I** (Insert) | No row | Insert the row. |
| **I** (Insert) | Row already exists | Overwrite with source (replace). Source is truth. |
| **D** (Delete) | Row exists | Delete the row. |
| **D** (Delete) | No row | No-op (idempotent). “Delete nothing” is success. |
| **U** (Update) | Row exists | Update the row to the after-image. |
| **U** (Update) | No row | Insert the after-image of the update. |
| **U** (Update), **keys changed** | Row exists under old key | Delete old key, then insert new key (see below). |
| **U** (Update), **keys changed** | No row under old key | Delete old key (no-op if missing), then insert new key. |

---

## Primary key changes

An Informix UPDATE that changes one or more key columns is still one delta row with `delta_op = 'U'`. The UPDATE trigger also stores the **prior** key values in `delta_old_<key>` columns on the delta table.

When sync detects that any key column differs from its `delta_old_*` value, both **sync-sql** and **sync-kafka** treat the delta as:

1. **DELETE** — remove the row identified by the **old** key.
2. **INSERT** — write the **new** after-image (new key and non-key columns).

This avoids orphan rows on MS SQL and gives Kafka consumers a clear remove-then-add sequence. If `delta_old_*` is not populated (tables not yet migrated), sync falls back to a normal UPDATE.

| Destination | Key-change behaviour |
|-------------|----------------------|
| **MS SQL** | `DELETE` WHERE old key, then `INSERT` new row (single transaction). |
| **Kafka** | Message `op: "D"` with old key, then message `op: "I"` with new key. Both must succeed before the delta seq is marked applied. |

Log lines when this path runs: `[sync-sql] key change …` / `[sync-kafka] key change …`.

---

## Positive test cases (what we generate)

The test harness **generates** only the **positive** (normal) cases. For each table we produce deltas that assume the destination is in the “expected” state: no row when we Insert, row present when we Update or Delete.

| # | Scenario | What we generate | Destination assumption |
|---|----------|-------------------|-------------------------|
| 1 | **I** → row missing on dest | Insert on source; journal record **I** (key, row). | Destination has no row for that key. |
| 2 | **D** → row present on dest | Delete on source; journal record **D** (key, row). | Destination has the row. |
| 3 | **U** → row present on dest | Update on source; journal record **U** (key, old, new). | Destination has the row (to be updated). |

**Scenario-based generation:** For each table the harness runs **N** iterations of each of **19 scenarios** (one primary key per iteration). Scenarios that need an existing row use a pool of up to **12×N** existing rows; when the pool is empty, generation stops for that table. Scenario list: 1 activity (3): I, D, U. 2 activities (4): D→I, I→D, I→U, U→D. 3 activities (12): I→U→U, I→U→D, I→D→I, I→D→D, U→U→U, U→U→D, U→D→I, U→D→D, D→I→U, D→I→D, D→I→I, D→D→I.

We do **not** in the harness pre-condition the destination to “row exists when applying I” or “no row when applying D/U”. We generate the normal sequence (e.g. insert then later update or delete) and verify that after sync the destination matches the source. The positive tests therefore cover:

- Apply **I** when destination has no row → insert.
- Apply **D** when destination has row → delete.
- Apply **U** when destination has row → update.

---

## Expected behaviours (full contract)

The **code** (applier) must implement the full matrix. We trust that the following are implemented as specified; they are the “negative” or edge cases relative to the positive tests above.

### Insert (I)

- **Destination has no row:** Insert the row. *(Positive case — we generate this.)*
- **Destination already has row:** Overwrite (replace) with the source row. Source is system of record.

### Delete (D)

- **Destination has row:** Delete the row. *(Positive case — we generate this.)*
- **Destination has no row:** No-op; do not fail. Idempotent delete.

### Update (U)

- **Destination has row:** Update the row to the after-image. *(Positive case — we generate this.)*
- **Destination has no row:** Insert the after-image of the update (treat as “row should exist with these values”; source is truth).
- **Primary key changed on source:** Delete by **old** key, then insert the **new** after-image. Applies to MS SQL and Kafka (two Kafka messages). Not generated as a dedicated harness scenario yet; relies on `delta_old_*` columns from Informix triggers.

---

## Summary

| Case | Generated as test? | Behaviour |
|------|--------------------|-----------|
| I, dest empty | Yes | Insert. |
| I, dest has row | No (trust code) | Overwrite. |
| D, dest has row | Yes | Delete. |
| D, dest empty | No (trust code) | No-op. |
| U, dest has row | Yes | Update. |
| U, dest empty | No (trust code) | Insert after-image. |
| U, keys changed | No (trust code) | Delete old key, insert new row. |

We generate the **positive** test cases implied by the scenario matrix and **trust** that the applier implements the **negative** cases (I when row exists, D when no row, U when no row) as described above.

---

## Logging when negative cases occur

When the applier hits a **negative** (destination-diverged) case, it **logs a warning** so people looking after the system are aware that the destination may have been changed by something else (“a snake in the grass”).

| Case | Log message (summary) |
|------|------------------------|
| **I**, dest already has row | `[sync] destination divergence (insert): row already existed for key … in <table> — overwriting (source is system of record); destination may have been changed by something else (see doc/behaviour.md)` |
| **D**, dest has no row | `[sync] destination divergence (delete): no row on destination for key … in <table> — destination may have been changed by something else (see doc/behaviour.md)` |
| **U**, dest has no row | `[sync] destination divergence (update): no row on destination for key … in <table> — inserting after-image; destination may have been changed by something else (see doc/behaviour.md)` |

Logging uses `java.util.logging` at **WARNING** level (logger: `sync.MssqlApplier`). Operators can route these warnings to monitoring or alerting so they know when destination and source were out of sync.
