# Tester guide: run the test, change data, see what happens

This guide is for anyone who wants to run the sync test and try changing data (on source or destination) to see whether the destination ends up as expected.

## Quick run (automated test)

From the project root, with config and DB pointing at your test databases:

```bash
./run_a_test.sh 3
```

This will:

1. **Generate** test data on the **source** (Informix): inserts, updates, deletes across configured tables, and write a journal file under `tst/`.
2. **Run sync** once (source → destination).
3. **Verify** that the **destination** (MS SQL) matches the journal.
4. **Reverse** the changes on the source and write a reverse journal.
5. **Run sync** again (repeatedly until no rows are processed, so all reverse-created deltas are applied).
6. **Verify** the destination against the reverse journal.

If everything is green, the harness and sync are behaving as designed.

---

## Invitation: change data and observe

After the automated test (or instead of it), you can **change data yourself** and see what happens.

### Option A: Change the **source** (Informix)

- Insert, update, or delete rows in the Informix tables that are in `static.ini`.
- Run sync:  
  `make run-once CONFIG=etc/static.ini DATABASE=etc/test_dbs.ini`
- Then inspect the **destination** (MS SQL): it should reflect those changes (source is the system of record).

You are not using the journal here; you are checking that “what I did on Informix shows up on MS SQL after sync.”

### Option B: Change the **destination** (MS SQL) on purpose

- Run generate and sync once so the destination is in a known state.
- Using any tool (SSMS, sqlcmd, etc.), **edit or delete rows** in the MS SQL tables, or **insert** rows that don’t exist on the source.
- Run sync again:  
  `make run-once CONFIG=etc/static.ini DATABASE=etc/test_dbs.ini`
- **Expected:** The sync reapplies source deltas (and any new ones). Where the destination had been changed:
  - **Insert** when destination already had a row → we **overwrite** (source wins).
  - **Delete** when destination had no row → **no-op** (idempotent).
  - **Update** when destination had no row → we **insert the after-image**.

Check the **sync logs**. When the applier hits one of these “destination was different” cases, it logs a **WARNING** like:

- `[sync] destination divergence (insert): row already existed for key ...`
- `[sync] destination divergence (delete): no row on destination for key ...`
- `[sync] destination divergence (update): no row on destination for key ...`

So: change the destination, run sync, and confirm that (1) the destination ends up matching the source and (2) you see these warnings where you forced a divergence. See **doc/behaviour.md** for the full contract.

### Option C: Use the journal to verify a specific run

- Run **generate** and save the journal:  
  `make test-harness-generate CONFIG=etc/static.ini DATABASE=etc/test_dbs.ini N=5 OUT=tst/my_run.jsonl`
- Run **sync** (e.g. `make run-once CONFIG=etc/static.ini DATABASE=etc/test_dbs.ini`).
- Run **verify** against that journal:  
  `make test-harness-verify CONFIG=etc/static.ini DATABASE=etc/test_dbs.ini F=tst/my_run.jsonl`

Verify checks that the destination state matches the **final state** implied by the journal (last insert/update/delete per key). So you can generate, sync, and then confirm “destination matches what the journal says.”

---

## What you need

- **Config:** `etc/static.ini` (tables and keys) and a database config (e.g. `etc/test_dbs.ini`) with `[Source]` (Informix) and `[Destination]` (MS SQL).
- **Databases:** Informix and MS SQL test instances reachable with the credentials in the config.
- **Make:** The project uses a `Makefile`; use `make run-once`, `make test-harness-generate`, etc. with `CONFIG=` and `DATABASE=` as above. Or use `./run_a_test.sh N` for the full automated flow.

---

## Where to look when something is wrong

- **Sync output:** Printed to stdout; progress and errors appear there.
- **Divergence warnings:** Logged at WARNING level (e.g. `sync.MssqlApplier` if you use Java logging). Redirect or capture stderr to see them.
- **Verify failures:** The verify step prints “Missing row” or “Mismatch” for keys where the destination doesn’t match the journal; use `DEBUG=1` (or `--debug` in the harness) for more detail.
- **Behaviour contract:** **doc/behaviour.md** describes how insert/update/delete are applied when the destination is already present or absent.

---

## Summary

1. Run `./run_a_test.sh 3` to confirm the full generate → sync → verify → reverse → sync → verify cycle.
2. Change data on the **source** and run sync; confirm the destination reflects it.
3. Change data on the **destination** and run sync; confirm the destination is corrected to match the source and that divergence warnings appear where you forced a mismatch.
4. Use the journal and **verify** to check that the destination matches the expected final state for a given run.

If anything doesn’t match what you expect, note the step (generate, sync, verify), the table and key (if any), and the logs or messages you see so we can track it down.
