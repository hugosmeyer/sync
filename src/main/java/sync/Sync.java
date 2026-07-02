package sync;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.text.SimpleDateFormat;
import java.util.ArrayList;
import java.util.Collections;
import java.util.Comparator;
import java.util.Date;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.TimeZone;

/**
 * Informix delta read helpers (find-next, fetch, purge). Main entry points: {@link SqlSync}, {@link KafkaSync}.
 * {@link Sync#main} is deprecated and delegates to {@link SqlSync}.
 */
public final class Sync {

    public static void main(String[] args) throws Exception {
        System.err.println("[sync] Deprecated: use bin/sync-sql or bin/sync-kafka. Running MS SQL sync (sync-sql).");
        SqlSync.main(args);
    }

    /** Max seq across all delta tables (for backlog/status). */
    static long getNewestSeq(Connection conn, Map<String, TableMeta> tableMeta, String seqCol, String statusCol) throws SQLException {
        long maxSeq = 0;
        for (String src : tableMeta.keySet()) {
            String deltaTable = tableMeta.get(src).deltaTableName;
            String sql = "SELECT MAX(" + seqCol + ") FROM " + deltaTable;
            PreparedStatement ps = conn.prepareStatement(sql);
            try {
                ResultSet rs = ps.executeQuery();
                try {
                    if (rs.next() && !rs.wasNull()) {
                        long v = rs.getLong(1);
                        if (v > maxSeq) maxSeq = v;
                    }
                } finally {
                    rs.close();
                }
            } finally {
                ps.close();
            }
        }
        return maxSeq;
    }

    static String isoMs(long epochMs) {
        SimpleDateFormat f = new SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss.SSS'Z'");
        f.setTimeZone(TimeZone.getTimeZone("UTC"));
        return f.format(new Date(epochMs));
    }

    /** Per-table stats for status file. */
    static List<SyncLogger.TableStatusRow> getTableStatusRows(Connection conn, Map<String, TableMeta> tableMeta,
            String seqCol, String statusCol, String attemptedCol, String createdCol) throws SQLException {
        List<SyncLogger.TableStatusRow> out = new ArrayList<SyncLogger.TableStatusRow>();
        String pending = statusCol + " = 'N'";
        for (String src : tableMeta.keySet()) {
            String deltaTable = tableMeta.get(src).deltaTableName;
            String oldest = null, newest = null, lastCompleted = null;
            long count = 0;
            String sql1 = "SELECT MIN(" + createdCol + "), MAX(" + createdCol + "), COUNT(*) FROM " + deltaTable + " WHERE " + pending;
            PreparedStatement ps1 = conn.prepareStatement(sql1);
            try {
                ResultSet rs1 = ps1.executeQuery();
                if (rs1.next()) {
                    Object o1 = rs1.getObject(1);
                    Object o2 = rs1.getObject(2);
                    oldest = o1 != null ? o1.toString() : "";
                    newest = o2 != null ? o2.toString() : "";
                    count = rs1.getLong(3);
                }
            } finally {
                ps1.close();
            }
            String sql2 = "SELECT MAX(" + attemptedCol + ") FROM " + deltaTable + " WHERE " + statusCol + " = 'Y'";
            PreparedStatement ps2 = conn.prepareStatement(sql2);
            try {
                ResultSet rs2 = ps2.executeQuery();
                if (rs2.next()) {
                    Object o = rs2.getObject(1);
                    lastCompleted = o != null ? o.toString() : "";
                }
            } finally {
                ps2.close();
            }
            out.add(new SyncLogger.TableStatusRow(src, oldest, newest, lastCompleted, count));
        }
        return out;
    }

    static class MinSeqResult {
        final String tableName;
        final long seq;
        MinSeqResult(String tableName, long seq) {
            this.tableName = tableName;
            this.seq = seq;
        }
    }

    /** One prefetched delta row (source table name, global seq, full column map). */
    static final class PendingDelta {
        final String tableName;
        final long seq;
        final Map<String, Object> row;
        PendingDelta(String tableName, long seq, Map<String, Object> row) {
            this.tableName = tableName;
            this.seq = seq;
            this.row = row;
        }
    }

    /**
     * Prefetch up to {@code limit} pending rows in global {@code delta_seq} order.
     * Per table: {@code SELECT FIRST limit seq ... ORDER BY seq}, merge in Java, fetch full rows.
     */
    static List<PendingDelta> prefetchPendingDeltas(Connection conn, Map<String, TableMeta> tableMeta,
            String seqCol, String statusCol, int limit,
            Set<String> slowSqlPrinted, SyncLogger log) throws SQLException {
        if (limit <= 0) return Collections.emptyList();
        List<MinSeqResult> candidates = new ArrayList<MinSeqResult>();
        for (String src : tableMeta.keySet()) {
            TableMeta meta = tableMeta.get(src);
            String sql = "SELECT FIRST " + limit + " " + seqCol + " FROM " + meta.deltaTableName
                    + " WHERE " + statusCol + " = 'N' ORDER BY " + seqCol;
            if (slowSqlPrinted != null && slowSqlPrinted.add("prefetch_seq:" + meta.deltaTableName)) {
                System.err.println("[sync] slow_sql (prefetch seq, " + src + "): " + sql);
            }
            PreparedStatement ps = conn.prepareStatement(sql);
            try {
                ResultSet rs = ps.executeQuery();
                try {
                    while (rs.next()) {
                        long seq = rs.getLong(1);
                        if (!rs.wasNull()) candidates.add(new MinSeqResult(src, seq));
                    }
                } finally {
                    rs.close();
                }
            } finally {
                ps.close();
            }
        }
        if (candidates.isEmpty()) return Collections.emptyList();
        Collections.sort(candidates, new Comparator<MinSeqResult>() {
            @Override
            public int compare(MinSeqResult a, MinSeqResult b) {
                return Long.compare(a.seq, b.seq);
            }
        });
        int take = Math.min(limit, candidates.size());
        if (log != null) log.debug("prefetch_fetch_rows count=" + take);
        List<PendingDelta> out = new ArrayList<PendingDelta>(take);
        for (int i = 0; i < take; i++) {
            MinSeqResult c = candidates.get(i);
            TableMeta meta = tableMeta.get(c.tableName);
            Map<String, Object> row = fetchRow(conn, meta.deltaTableName, c.seq, meta.allColumnNames, seqCol);
            if (row != null) out.add(new PendingDelta(c.tableName, c.seq, row));
        }
        return out;
    }

    /** Upsert checkpoint for one table into status table (last_seq, last_applied_ts). */
    static void writeCheckpoint(Connection conn, String statusTable, String sourceTable, long seq) throws SQLException {
        String updateSql = "UPDATE " + statusTable + " SET last_seq = ?, last_applied_ts = CURRENT WHERE source_table = ?";
        PreparedStatement ps = conn.prepareStatement(updateSql);
        try {
            ps.setLong(1, seq);
            ps.setString(2, sourceTable);
            if (ps.executeUpdate() == 0) {
                String insertSql = "INSERT INTO " + statusTable + " (source_table, last_seq, last_applied_ts) VALUES (?, ?, CURRENT)";
                PreparedStatement ins = conn.prepareStatement(insertSql);
                try {
                    ins.setString(1, sourceTable);
                    ins.setLong(2, seq);
                    ins.executeUpdate();
                } finally {
                    ins.close();
                }
            }
        } finally {
            ps.close();
        }
    }

    /** Delete the applied row from the per-table delta so the table does not grow without bound. */
    static void deleteFromDeltaTable(Connection conn, String deltaTable, long seq, String seqCol) throws SQLException {
        String sql = "DELETE FROM " + deltaTable + " WHERE " + seqCol + " = ?";
        PreparedStatement ps = conn.prepareStatement(sql);
        try {
            ps.setLong(1, seq);
            ps.executeUpdate();
        } finally {
            ps.close();
        }
    }

    /** Mark delta row as applied (status='Y', attempted=CURRENT). Used when PurgeAfter > 0. */
    static void markSuccess(Connection conn, String deltaTable, long seq,
            String seqCol, String statusCol, String attemptedCol) throws SQLException {
        String sql = "UPDATE " + deltaTable + " SET " + statusCol + " = 'Y', " + attemptedCol + " = CURRENT WHERE " + seqCol + " = ?";
        PreparedStatement ps = conn.prepareStatement(sql);
        try {
            ps.setLong(1, seq);
            ps.executeUpdate();
        } finally {
            ps.close();
        }
    }

    /** Delete applied rows (status='Y') older than purgeAfterMinutes from all delta tables. Informix: CURRENT - n UNITS MINUTE. */
    static void purgeOldDeltaRows(Connection conn, Map<String, TableMeta> tableMeta,
            String seqCol, String statusCol, String attemptedCol, int purgeAfterMinutes) throws SQLException {
        if (purgeAfterMinutes <= 0) return;
        for (String src : tableMeta.keySet()) {
            String deltaTable = tableMeta.get(src).deltaTableName;
            String sql = "DELETE FROM " + deltaTable + " WHERE " + statusCol + " = 'Y' AND " + attemptedCol + " < CURRENT - " + purgeAfterMinutes + " UNITS MINUTE";
            PreparedStatement ps = conn.prepareStatement(sql);
            try {
                ps.executeUpdate();
            } finally {
                ps.close();
            }
        }
    }

    /**
     * Find (table, seq) with the smallest pending seq in one round-trip: UNION ALL of
     * SELECT 'table', MIN(delta_seq) FROM table_delta WHERE delta_status = 'N' per table, then FIRST 1 by min_seq.
     */
    static MinSeqResult findMinSeqUnionAll(Connection conn, Map<String, TableMeta> tableMeta,
            String seqCol, String statusCol, Set<String> onlyTables,
            Set<String> slowSqlPrinted, SyncLogger log) throws SQLException {
        Set<String> tablesToScan = (onlyTables != null && !onlyTables.isEmpty()) ? onlyTables : tableMeta.keySet();
        StringBuilder union = new StringBuilder();
        for (String src : tablesToScan) {
            if (!tableMeta.containsKey(src)) continue;
            if (union.length() > 0) union.append(" UNION ALL ");
            String deltaTable = tableMeta.get(src).deltaTableName;
            String escaped = src.replace("'", "''");
            union.append("(SELECT '").append(escaped).append("' AS source_table, MIN(").append(seqCol).append(") AS min_seq FROM ").append(deltaTable).append(" WHERE ").append(statusCol).append(" = 'N')");
        }
        if (union.length() == 0) return null;
        String sql = "SELECT FIRST 1 source_table, min_seq FROM (" + union + ") x WHERE min_seq IS NOT NULL ORDER BY min_seq";
        if (slowSqlPrinted != null && slowSqlPrinted.add("minseq_union:" + sql)) {
            System.err.println("[sync] slow_sql (find-next, min_seq UNION ALL): " + sql);
        }
        if (log != null) log.debug("find_next_minseq_query_start");
        PreparedStatement ps = conn.prepareStatement(sql);
        try {
            ResultSet rs = ps.executeQuery();
            try {
                if (rs.next()) {
                    String table = rs.getString(1);
                    long seq = rs.getLong(2);
                    if (table != null && !table.trim().isEmpty()) {
                        if (log != null) log.debug("find_next_minseq_query_done");
                        return new MinSeqResult(table.trim(), seq);
                    }
                }
            } finally {
                rs.close();
            }
        } finally {
            ps.close();
        }
        if (log != null) log.debug("find_next_minseq_query_done");
        return null;
    }

    static Map<String, Object> fetchRow(Connection conn, String deltaTable, long seq,
            List<String> columnNames, String seqCol) throws SQLException {
        StringBuilder cols = new StringBuilder();
        for (int i = 0; i < columnNames.size(); i++) {
            if (i > 0) cols.append(", ");
            cols.append(columnNames.get(i));
        }
        String sql = "SELECT " + cols + " FROM " + deltaTable + " WHERE " + seqCol + " = ?";
        PreparedStatement ps = conn.prepareStatement(sql);
        try {
            ps.setLong(1, seq);
            ResultSet rs = ps.executeQuery();
            try {
                if (!rs.next()) return null;
                Map<String, Object> row = new HashMap<String, Object>();
                for (int i = 0; i < columnNames.size(); i++) {
                    Object v = rs.getObject(i + 1);
                    row.put(columnNames.get(i), v);
                }
                return row;
            } finally {
                rs.close();
            }
        } finally {
            ps.close();
        }
    }

    static void markAttempted(Connection conn, String deltaTable, long seq, String seqCol, String attemptedCol) throws SQLException {
        String sql = "UPDATE " + deltaTable + " SET " + attemptedCol + " = CURRENT WHERE " + seqCol + " = ?";
        PreparedStatement ps = conn.prepareStatement(sql);
        try {
            ps.setLong(1, seq);
            ps.executeUpdate();
        } finally {
            ps.close();
        }
    }

    static boolean isRetryable(SQLException e) {
        String msg = e.getMessage();
        if (msg == null) return false;
        String m = msg.toLowerCase();
        return m.contains("timeout") || m.contains("timed out") || m.contains("deadlock") || m.contains("connection");
    }

    /** True if exception is Informix ISAM "record is locked" / physical-order read. */
    static boolean isLockError(SQLException e) {
        String msg = e.getMessage();
        if (msg == null) return false;
        String m = msg.toLowerCase();
        return m.contains("record is locked") || m.contains("physical-order read") || m.contains("isam error");
    }
}
