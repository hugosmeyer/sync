package sync;

import java.sql.Connection;
import java.sql.SQLException;
import java.util.ArrayDeque;
import java.util.List;
import java.util.Map;
import java.util.Set;

/**
 * Shared Informix delta read loop: find-next (UNION over delta tables), fetch, apply via {@link RowApplier}, purge.
 * Used by sync-sql and sync-kafka (one destination per process).
 */
public final class DeltaSyncRunner {

    private static final int MAX_RETRIES = 5;
    private static final int PURGE_EVERY_N_ROWS = 1000;

    public void run(SyncConfig cfg, RowApplier applier, boolean once, Long bootstrapMinSeqOverride) throws Exception {
        try {
            SyncLogger.init(cfg);
        } catch (java.io.IOException e) {
            System.err.println("Log init: " + e.getMessage());
        }
        SyncLogger log = SyncLogger.get();
        if (log != null) log.debug("starting");

        List<IniReader.TableMapping> tables = cfg.getTables();
        if (tables.isEmpty()) {
            System.err.println("No tables in [Tables].");
            return;
        }

        Connection connIfx = null;
        try {
            connIfx = Connections.openInformix(cfg);
            if (log != null) log.debug("source_connected");

            Map<String, TableMeta> tableMeta = TableMetaBuilder.build(cfg, connIfx);
            if (tableMeta.isEmpty()) {
                System.err.println("No tables with keys; nothing to sync.");
                return;
            }

            String feedTag = cfg.getDeltaFeedTag();
            int prefetchCount = cfg.getPrefetchCount();
            StringBuilder deltaTableList = new StringBuilder();
            for (String src : tableMeta.keySet()) {
                deltaTableList.append(deltaTableList.length() > 0 ? ", " : "").append(tableMeta.get(src).deltaTableName);
            }
            System.err.println("[sync-" + applier.destinationLabel() + "] FeedTag=" + (feedTag.isEmpty() ? "(none)" : feedTag)
                    + " delta table(s): " + deltaTableList
                    + (prefetchCount > 0 ? " PrefetchCount=" + prefetchCount : " (row-at-a-time find-next)"));
            if (feedTag.isEmpty()) {
                System.err.println("[sync-" + applier.destinationLabel() + "] Tip: set [Delta] FeedTag when the same source table feeds multiple destinations (e.g. FeedTag = sql / kafka).");
            }

            String seqCol = cfg.getDeltaSeq();
            String statusCol = cfg.getDeltaStatus();
            String attemptedCol = cfg.getDeltaAttempted();
            String createdCol = cfg.getDeltaCreated();
            String opCol = cfg.getDeltaOp();
            int purgeAfterMinutes = cfg.getPurgeAfterMinutes();
            long bootstrapMinSeq = bootstrapMinSeqOverride != null ? bootstrapMinSeqOverride : cfg.getBootstrapMinSeq();
            String statusTable = cfg.getStatusTable();
            int checkpointIntervalRows = cfg.getCheckpointIntervalRows();

            int processed = 0;
            long lastProcessedSeq = 0;
            long runStartMs = System.currentTimeMillis();
            final int MAX_LOCK_RETRIES = 5;
            Set<String> slowSqlPrinted = new java.util.HashSet<String>();
            ArrayDeque<Sync.PendingDelta> prefetchQueue = new ArrayDeque<Sync.PendingDelta>();

            while (true) {
                Sync.PendingDelta pending = null;
                for (int lockRetry = 0; ; lockRetry++) {
                    try {
                        if (prefetchQueue.isEmpty()) {
                            if (prefetchCount > 0) {
                                if (log != null) log.debug("prefetch_start limit=" + prefetchCount);
                                List<Sync.PendingDelta> batch = Sync.prefetchPendingDeltas(
                                        connIfx, tableMeta, seqCol, statusCol, prefetchCount, slowSqlPrinted, log);
                                prefetchQueue.addAll(batch);
                                if (log != null) log.debug("prefetch_done size=" + batch.size());
                            } else {
                                if (log != null) log.debug("finding_next_row");
                                Sync.MinSeqResult min = Sync.findMinSeqUnionAll(
                                        connIfx, tableMeta, seqCol, statusCol, null, slowSqlPrinted, log);
                                if (min != null) {
                                    TableMeta meta = tableMeta.get(min.tableName);
                                    Map<String, Object> row = Sync.fetchRow(
                                            connIfx, meta.deltaTableName, min.seq, meta.allColumnNames, seqCol);
                                    if (row != null) {
                                        prefetchQueue.add(new Sync.PendingDelta(min.tableName, min.seq, row));
                                    }
                                }
                            }
                        }
                        pending = prefetchQueue.poll();
                        break;
                    } catch (SQLException e) {
                        if (Sync.isLockError(e) && lockRetry < MAX_LOCK_RETRIES) {
                            System.err.println("[sync] Informix lock, retry " + (lockRetry + 1) + "/" + MAX_LOCK_RETRIES + " in 2s: " + e.getMessage());
                            Thread.sleep(2000);
                            continue;
                        }
                        throw e;
                    }
                }

                if (pending == null) {
                    if (purgeAfterMinutes > 0) {
                        Sync.purgeOldDeltaRows(connIfx, tableMeta, seqCol, statusCol, attemptedCol, purgeAfterMinutes);
                    }
                    if (log != null && log.shouldWriteStatus()) {
                        long newestSeq = Sync.getNewestSeq(connIfx, tableMeta, seqCol, statusCol);
                        long backlog = newestSeq > lastProcessedSeq ? newestSeq - lastProcessedSeq : 0;
                        double rate = processed > 0 ? (processed * 1000.0 / (System.currentTimeMillis() - runStartMs)) : 0;
                        long etaMs = rate > 0 && backlog > 0 ? (long) (backlog * 1000.0 / rate) : 0;
                        List<SyncLogger.TableStatusRow> rows = Sync.getTableStatusRows(connIfx, tableMeta, seqCol, statusCol, attemptedCol, createdCol);
                        log.statusFile("idle", Sync.isoMs(runStartMs), lastProcessedSeq, newestSeq, backlog, rate, etaMs, rows);
                    }
                    if (processed > 0) {
                        System.out.println(Sync.isoMs(System.currentTimeMillis()) + " Processed " + processed + " rows this run.");
                    }
                    if (once) break;
                    Thread.sleep(2000);
                    continue;
                }

                String sourceTable = pending.tableName;
                long seq = pending.seq;
                Map<String, Object> row = pending.row;
                TableMeta metaAtMin = tableMeta.get(sourceTable);
                String deltaTable = metaAtMin.deltaTableName;

                if (bootstrapMinSeq > 0 && seq <= bootstrapMinSeq) {
                    if (purgeAfterMinutes <= 0) {
                        Sync.deleteFromDeltaTable(connIfx, deltaTable, seq, seqCol);
                    } else {
                        Sync.markSuccess(connIfx, deltaTable, seq, seqCol, statusCol, attemptedCol);
                    }
                    continue;
                }

                String op = (String) row.get(opCol);
                if (op == null) op = "I";
                op = op.trim().toUpperCase();
                if (op.isEmpty()) op = "I";

                boolean applied = false;
                for (int attempt = 0; attempt < MAX_RETRIES; attempt++) {
                    if (applier.apply(sourceTable, seq, op, row, metaAtMin, row.get(createdCol))) {
                        applied = true;
                        break;
                    }
                    if (attempt < MAX_RETRIES - 1) {
                        System.err.println("[sync-" + applier.destinationLabel() + "] retry " + (attempt + 1) + " for " + sourceTable + " seq=" + seq);
                        Thread.sleep(2000);
                    }
                }

                if (!applied) continue;

                if (purgeAfterMinutes <= 0) {
                    Sync.deleteFromDeltaTable(connIfx, deltaTable, seq, seqCol);
                } else {
                    Sync.markSuccess(connIfx, deltaTable, seq, seqCol, statusCol, attemptedCol);
                }

                processed++;
                lastProcessedSeq = seq;
                if (statusTable != null && !statusTable.trim().isEmpty() && checkpointIntervalRows > 0 && processed % checkpointIntervalRows == 0) {
                    Sync.writeCheckpoint(connIfx, statusTable, sourceTable, seq);
                }
                if (processed % 100 == 0) {
                    System.out.println(Sync.isoMs(System.currentTimeMillis()) + " Processed " + processed + " rows.");
                }
                if (purgeAfterMinutes > 0 && processed % PURGE_EVERY_N_ROWS == 0) {
                    Sync.purgeOldDeltaRows(connIfx, tableMeta, seqCol, statusCol, attemptedCol, purgeAfterMinutes);
                }
            }
        } finally {
            applier.close();
            if (connIfx != null) try { connIfx.close(); } catch (SQLException ignored) {}
            if (log != null) try { log.close(); } catch (java.io.IOException ignored) {}
        }
    }
}
