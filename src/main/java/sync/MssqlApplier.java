package sync;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.logging.Level;
import java.util.logging.Logger;

/**
 * Apply one delta row to MS SQL: INSERT, UPDATE, or DELETE with conflict resolution.
 * This class only writes to the destination (MS SQL); it never modifies Informix.
 * UPDATE 0 rows -> INSERT; DELETE 0 rows -> OK; INSERT unique violation -> DELETE then INSERT.
 * When we hit "destination divergence" we log a warning (see doc/behaviour.md).
 * Test markers (u_*, H_*) from the source are written as NULL on the destination; the source is never changed.
 */
public final class MssqlApplier {

    private static final Logger LOG = Logger.getLogger(MssqlApplier.class.getName());

    private static String q(String name) {
        return "[" + name + "]";
    }

    public static void apply(Connection conn, String schema, String destTable,
            String operation, List<String> sourceDataColumns, List<String> destDataColumns,
            List<String> sourceKeys, List<String> destKeys,
            Map<String, Object> row, Map<String, String> nullDefaults) throws SQLException {
        apply(conn, schema, destTable, operation, sourceDataColumns, destDataColumns, sourceKeys, destKeys, row, nullDefaults, 0);
    }

    /** Same as apply(..., 0). When queryTimeoutSeconds > 0, set on each PreparedStatement. */
    public static void apply(Connection conn, String schema, String destTable,
            String operation, List<String> sourceDataColumns, List<String> destDataColumns,
            List<String> sourceKeys, List<String> destKeys,
            Map<String, Object> row, Map<String, String> nullDefaults, int queryTimeoutSeconds) throws SQLException {
        String qual = q(schema) + "." + q(destTable);
        String op = (operation != null ? operation : "I").trim().toUpperCase();
        if (op.isEmpty()) op = "I";

        if ("D".equals(op)) {
            if (SyncLogger.get() != null) SyncLogger.get().debug("target_delete_start");
            applyDelete(conn, qual, destKeys, sourceKeys, row, queryTimeoutSeconds);
            if (SyncLogger.get() != null) SyncLogger.get().debug("target_delete_done");
            return;
        }
        if ("I".equals(op)) {
            if (SyncLogger.get() != null) SyncLogger.get().debug("target_insert_start");
            applyInsert(conn, qual, sourceDataColumns, destDataColumns, sourceKeys, destKeys, row, nullDefaults, queryTimeoutSeconds);
            if (SyncLogger.get() != null) SyncLogger.get().debug("target_insert_done");
            return;
        }
        if ("U".equals(op)) {
            if (SyncLogger.get() != null) SyncLogger.get().debug("target_update_start");
            applyUpdate(conn, qual, sourceDataColumns, destDataColumns, sourceKeys, destKeys, row, nullDefaults, queryTimeoutSeconds);
            if (SyncLogger.get() != null) SyncLogger.get().debug("target_update_done");
            return;
        }
        throw new IllegalArgumentException("Unknown operation: " + operation);
    }

    /** True if string is empty or a test marker (u_*, H_*) so we store NULL on destination; source (Informix) is never modified. */
    private static boolean isTestMarker(String s) {
        if (s == null) return true;
        String t = s.trim();
        return t.isEmpty() || t.matches("^[uH]_\\d+$") || "u".equals(t) || "H".equals(t);
    }

    /** Get value for column; replace null with default if configured; trim strings; treat test markers as null. */
    static Object getVal(Map<String, Object> row, String col, Map<String, String> nullDefaults) {
        Object v = row.get(col);
        boolean effectiveNull = false;
        if (v == null) {
            effectiveNull = true;
        } else if (v instanceof String) {
            String s = ((String) v).trim();
            if (isTestMarker(s)) {
                effectiveNull = true;
            } else {
                return s;
            }
        } else {
            return v;
        }
        if (effectiveNull && nullDefaults != null) {
            String def = nullDefaults.get(col != null ? col.toLowerCase() : "");
            if (def != null) return def;
        }
        return null;
    }

    static void applyDelete(Connection conn, String qualified, List<String> destKeys, List<String> sourceKeys, Map<String, Object> row) throws SQLException {
        applyDelete(conn, qualified, destKeys, sourceKeys, row, 0);
    }

    static void applyDelete(Connection conn, String qualified, List<String> destKeys, List<String> sourceKeys, Map<String, Object> row, int queryTimeoutSeconds) throws SQLException {
        StringBuilder whereClause = new StringBuilder();
        for (int i = 0; i < destKeys.size(); i++) {
            if (i > 0) whereClause.append(" AND ");
            whereClause.append(q(destKeys.get(i))).append(" = ?");
        }
        Object[] keyVals = new Object[sourceKeys.size()];
        for (int i = 0; i < sourceKeys.size(); i++) {
            Object v = row.get(sourceKeys.get(i));
            if (v instanceof String) v = ((String) v).trim();
            keyVals[i] = v;
        }
        // Defensive: COUNT with same WHERE; if not 0 or 1, quarantine and skip delete.
        String countSql = "SELECT COUNT(*) FROM " + qualified + " WHERE " + whereClause;
        PreparedStatement countPs = conn.prepareStatement(countSql);
        if (queryTimeoutSeconds > 0) countPs.setQueryTimeout(queryTimeoutSeconds);
        try {
            for (int i = 0; i < keyVals.length; i++) countPs.setObject(i + 1, keyVals[i]);
            ResultSet rs = countPs.executeQuery();
            int count = 0;
            if (rs.next()) count = rs.getInt(1);
            rs.close();
            if (count == 0) {
                LOG.log(Level.WARNING, "[sync] destination divergence (delete): no row on destination for key {0} in {1} — destination may have been changed by something else (see doc/behaviour.md)",
                        new Object[] { keySummary(sourceKeys, row), qualified });
                return;
            }
            if (count > 1) {
                SyncLogger log = SyncLogger.get();
                if (log != null) log.appendQuarantine(qualified, keySummary(sourceKeys, row), "delete_count=" + count);
                LOG.log(Level.WARNING, "[sync] defensive delete: count={0} for key {1} in {2} — row quarantined, delete skipped",
                        new Object[] { count, keySummary(sourceKeys, row), qualified });
                return;
            }
        } finally {
            countPs.close();
        }
        String deleteSql = "DELETE FROM " + qualified + " WHERE " + whereClause;
        PreparedStatement ps = conn.prepareStatement(deleteSql);
        if (queryTimeoutSeconds > 0) ps.setQueryTimeout(queryTimeoutSeconds);
        try {
            for (int i = 0; i < keyVals.length; i++) ps.setObject(i + 1, keyVals[i]);
            ps.executeUpdate();
        } finally {
            ps.close();
        }
    }

    static void applyInsert(Connection conn, String qualified, List<String> sourceDataColumns, List<String> destDataColumns, List<String> sourceKeys, List<String> destKeys,
            Map<String, Object> row, Map<String, String> nullDefaults) throws SQLException {
        applyInsert(conn, qualified, sourceDataColumns, destDataColumns, sourceKeys, destKeys, row, nullDefaults, 0);
    }

    static void applyInsert(Connection conn, String qualified, List<String> sourceDataColumns, List<String> destDataColumns, List<String> sourceKeys, List<String> destKeys,
            Map<String, Object> row, Map<String, String> nullDefaults, int queryTimeoutSeconds) throws SQLException {
        StringBuilder cols = new StringBuilder();
        StringBuilder placeholders = new StringBuilder();
        for (int i = 0; i < destDataColumns.size(); i++) {
            if (i > 0) { cols.append(", "); placeholders.append(", "); }
            cols.append(q(destDataColumns.get(i)));
            placeholders.append("?");
        }
        String sql = "INSERT INTO " + qualified + " (" + cols + ") VALUES (" + placeholders + ")";
        try {
            PreparedStatement ps = conn.prepareStatement(sql);
            if (queryTimeoutSeconds > 0) ps.setQueryTimeout(queryTimeoutSeconds);
            try {
                for (int i = 0; i < sourceDataColumns.size(); i++) {
                    ps.setObject(i + 1, getVal(row, sourceDataColumns.get(i), nullDefaults));
                }
                ps.executeUpdate();
            } finally {
                ps.close();
            }
        } catch (SQLException e) {
            if (!isUniqueViolation(e)) throw e;
            LOG.log(Level.WARNING, "[sync] destination divergence (insert): row already existed for key {0} in {1} — overwriting (source is system of record); destination may have been changed by something else (see doc/behaviour.md)",
                    new Object[] { keySummary(sourceKeys, row), qualified });
            applyDelete(conn, qualified, destKeys, sourceKeys, row, queryTimeoutSeconds);
            PreparedStatement ps = conn.prepareStatement(sql);
            if (queryTimeoutSeconds > 0) ps.setQueryTimeout(queryTimeoutSeconds);
            try {
                for (int i = 0; i < sourceDataColumns.size(); i++) {
                    ps.setObject(i + 1, getVal(row, sourceDataColumns.get(i), nullDefaults));
                }
                ps.executeUpdate();
            } finally {
                ps.close();
            }
        }
    }

    static void applyUpdate(Connection conn, String qualified, List<String> sourceDataColumns, List<String> destDataColumns, List<String> sourceKeys, List<String> destKeys,
            Map<String, Object> row, Map<String, String> nullDefaults) throws SQLException {
        applyUpdate(conn, qualified, sourceDataColumns, destDataColumns, sourceKeys, destKeys, row, nullDefaults, 0);
    }

    static void applyUpdate(Connection conn, String qualified, List<String> sourceDataColumns, List<String> destDataColumns, List<String> sourceKeys, List<String> destKeys,
            Map<String, Object> row, Map<String, String> nullDefaults, int queryTimeoutSeconds) throws SQLException {
        java.util.Set<String> destKeySet = new java.util.HashSet<String>();
        for (String k : destKeys) destKeySet.add(k.toLowerCase());

        StringBuilder setClause = new StringBuilder();
        List<String> setSourceCols = new ArrayList<String>();
        for (int i = 0; i < sourceDataColumns.size(); i++) {
            String dc = destDataColumns.get(i);
            if (destKeySet.contains(dc.toLowerCase())) continue;
            if (setClause.length() > 0) setClause.append(", ");
            setClause.append(q(dc)).append(" = ?");
            setSourceCols.add(sourceDataColumns.get(i));
        }
        if (setClause.length() == 0) {
            // Table has no non-key data columns; SET must not be empty. No-op: SET key = key.
            setClause.append(q(destKeys.get(0))).append(" = ").append(q(destKeys.get(0)));
        }
        StringBuilder whereClause = new StringBuilder();
        for (int i = 0; i < destKeys.size(); i++) {
            if (i > 0) whereClause.append(" AND ");
            whereClause.append(q(destKeys.get(i))).append(" = ?");
        }
        String sql = "UPDATE " + qualified + " SET " + setClause + " WHERE " + whereClause;
        PreparedStatement ps = conn.prepareStatement(sql);
        if (queryTimeoutSeconds > 0) ps.setQueryTimeout(queryTimeoutSeconds);
        try {
            int idx = 1;
            for (String c : setSourceCols) {
                ps.setObject(idx++, getVal(row, c, nullDefaults));
            }
            for (String k : sourceKeys) {
                Object v = row.get(k);
                if (v instanceof String) v = ((String) v).trim();
                ps.setObject(idx++, v);
            }
            int updated = ps.executeUpdate();
            if (updated == 0) {
                LOG.log(Level.WARNING, "[sync] destination divergence (update): no row on destination for key {0} in {1} — inserting after-image; destination may have been changed by something else (see doc/behaviour.md)",
                        new Object[] { keySummary(sourceKeys, row), qualified });
                applyInsert(conn, qualified, sourceDataColumns, destDataColumns, sourceKeys, destKeys, row, nullDefaults, queryTimeoutSeconds);
            }
        } finally {
            ps.close();
        }
    }

    static boolean isUniqueViolation(SQLException e) {
        String msg = e.getMessage();
        if (msg == null) return false;
        return msg.contains("2627") || msg.toUpperCase().contains("UNIQUE") || msg.toUpperCase().contains("PRIMARY KEY");
    }

    /** Short summary of key values for log messages. */
    private static String keySummary(List<String> sourceKeys, Map<String, Object> row) {
        if (sourceKeys == null || row == null) return "?";
        StringBuilder sb = new StringBuilder();
        for (int i = 0; i < sourceKeys.size(); i++) {
            if (i > 0) sb.append(",");
            Object v = row.get(sourceKeys.get(i));
            sb.append(v != null ? v.toString() : "null");
        }
        return sb.toString();
    }
}
