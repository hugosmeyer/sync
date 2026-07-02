# Disaster recovery: full copy then sync takeover

When you have to **restore or rebuild the MS SQL target from a full copy** of the source (e.g. after a disaster, migration, or initial bulk load), you need the sync to **take over from the right point** so nothing is missed and nothing is applied twice.

The sync can **restart from a specific sequence number**: it will **skip** applying any delta row with `seq ≤ N` (treating that data as already present in the target) but still **consume** those rows on Informix so it can advance to `seq > N`. Only deltas with `seq > N` are applied to MS SQL.

## Prerequisites

- You have a **full copy** of the source data on the target (tables and data), consistent **up to** a known point in time or a known **maximum delta sequence number** on Informix.
- Informix delta tables (and registry) are still intact and contain rows with `delta_seq` from before and after that point.

## Step 1: Establish the cutoff sequence number

Before or when you create the full copy, determine the **maximum delta sequence number** that is reflected in that copy.

- **Option A:** If the full copy was taken at a point in time and you know that “all changes with `delta_seq ≤ N` are in the copy,” use that **N**.
- **Option B:** Before starting the full copy, query Informix for the current maximum seq across delta tables (e.g. run a query or note the value from your backup/copy process). Use that value as **N** — meaning “the full copy includes all applied work up to and including seq N.”

Use **N** in the next step.

## Step 2: Run sync with the bootstrap sequence

Tell the sync to **only apply rows with seq > N** (and to consume rows with seq ≤ N without applying).

**Option A — Config (persistent):**  
In `etc/static.ini` (or your sync config), under `[Delta]`:

```ini
BootstrapMinSeq = N
```

Then start the sync as usual:

```bash
./bin/sync --config etc/static.ini --database etc/database.ini
```

**Option B — Command line (one-off):**  
Override without editing config:

```bash
./bin/sync --config etc/static.ini --database etc/database.ini --bootstrap-min-seq N
```

With `--bootstrap-min-seq N`, the sync will skip applying any row with `seq ≤ N` but still remove/mark them done on Informix, then apply only rows with `seq > N`. No rows are missed; the target is not re-applied for data already in the full copy.

## Step 3: Let the sync run until caught up

- The sync will quickly **consume** (skip and mark done) all delta rows with `seq ≤ N`, then **apply** all rows with `seq > N` to the target.
- Watch stdout and logs until backlog is gone and the sync is idle or processing only new changes.

## Step 4: Remove the bootstrap setting (when caught up)

Once the sync has applied all deltas up to “now” and you want normal behaviour again:

- **If you used config:** Set `BootstrapMinSeq = 0` or remove/comment out the line, then restart the sync.
- **If you used `--bootstrap-min-seq`:** Stop the sync and restart **without** `--bootstrap-min-seq`. From then on, every new delta row will be applied as usual.

## Summary

| Step | Action |
|------|--------|
| 1 | Determine the maximum seq **N** that your full copy includes. |
| 2 | Run sync with `BootstrapMinSeq = N` in config, or `--bootstrap-min-seq N` on the command line. |
| 3 | Let sync run until it has applied all deltas after N. |
| 4 | Remove the bootstrap setting and run sync normally. |

This way, after a full copy, the sync takes over from the correct sequence number and does not miss or duplicate any changes.
