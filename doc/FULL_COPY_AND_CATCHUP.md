# Full copy and catch-up (live database)

When attaching sync to live databases, use a **defined order and catch-up strategy** so the destination matches the source without losing or double-applying changes.

## Approach

1. **Record position at start of full copy**  
   Before starting the bulk export from Informix, record the **current maximum sequence** across all delta tables (or the global sequence value). This is your **bootstrap position**: `BootstrapMinSeq`.

2. **Full copy**  
   Run your existing full copy (e.g. table-by-table export/import) from Informix to MS SQL. The database is live; rows may change during the copy. The copy does **not** need to be a single consistent snapshot across tables; you accept that tables are from slightly different points in time.

3. **Sync only deltas above bootstrap**  
   Set in config (or in the status table):
   - `[Delta] BootstrapMinSeq = <recorded_max_seq>`
   So the sync process **only applies** delta rows with `seq > BootstrapMinSeq`. It **does not delete** (or purge) delta rows with `seq <= BootstrapMinSeq` until they have been applied—so in practice you only apply and then delete rows above the bootstrap position.

4. **Catch-up**  
   Run sync (once or continuous). It will:
   - Read only rows with `seq > BootstrapMinSeq`
   - Apply them to MS SQL in order
   - Delete (or mark and later purge) those rows from the delta tables after apply

   When the backlog is drained (no more pending rows above bootstrap), the destination has caught up to the source from the moment of the full copy onward.

5. **Clear bootstrap (optional)**  
   After catch-up is done and you no longer need to protect old delta rows, you can set `BootstrapMinSeq = 0` so that any future rows with low sequence numbers (e.g. from a restart) are applied normally.

## Steps (checklist)

- [ ] **Before full copy**  
  - Query Informix for current max sequence (e.g. `SELECT MAX(delta_seq) FROM <each delta table>` and take the maximum, or use the global sequence value if you have one).  
  - Record this value as `bootstrap_max_seq`.

- [ ] **Configure bootstrap**  
  - In `[Delta]` set `BootstrapMinSeq = <bootstrap_max_seq>` (or write it to your status table if you use that).

- [ ] **Run full copy**  
  - Run your existing full copy from Informix to MS SQL (same transformations as sync where applicable).  
  - Do **not** truncate or drop delta tables; they continue to receive triggers.

- [ ] **Start sync**  
  - Start sync (once or continuous). It will only apply rows with `seq > bootstrap_max_seq`.  
  - Monitor backlog (e.g. status file for watgaanaan) until it goes to zero.

- [ ] **After catch-up**  
  - Optionally set `BootstrapMinSeq = 0` for normal operation.

## Notes

- **Consistency:** The full copy is not a single transactional snapshot. Referential consistency between tables is best-effort unless you use engine-level snapshot/export or a maintenance window.
- **Transformations:** For the same keys, the bulk copy should use the same transformations (null handling, type mapping) as the sync applier where possible, so that later updates/deletes match.
- **Delta rows:** Rows with `seq <= BootstrapMinSeq` remain in the delta tables until you decide to clear bootstrap; the sync process does not delete them while bootstrap is set.
