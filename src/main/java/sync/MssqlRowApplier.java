package sync;

import java.sql.Connection;
import java.sql.SQLException;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

/** Applies delta rows to MS SQL via {@link MssqlApplier}. */
public final class MssqlRowApplier implements RowApplier {

    private final SyncConfig cfg;
    private final Connection connMs;
    private final String schema;

    public MssqlRowApplier(SyncConfig cfg, Connection connMs) {
        this.cfg = cfg;
        this.connMs = connMs;
        this.schema = cfg.getDestSchema();
    }

    @Override
    public String destinationLabel() {
        return "sql";
    }

    @Override
    public boolean apply(String sourceTable, long seq, String op, Map<String, Object> fullRow, TableMeta meta, Object createdTs) throws SQLException {
        Map<String, Object> dataRow = dataColumns(fullRow, meta);
        String destTable = cfg.getTableDestTableOverride(sourceTable);
        if (destTable.isEmpty()) destTable = meta.destTable;
        try {
            if ("U".equals(op) && DeltaKeyChange.keysChanged(meta, fullRow)) {
                System.err.println("[sync-sql] key change seq=" + seq + " table=" + sourceTable + " — delete old key, insert new key");
                Map<String, Object> deleteRow = DeltaKeyChange.rowWithOldKeyValues(meta, fullRow);
                MssqlApplier.apply(connMs, schema, destTable, "D", meta.dataColumnNames,
                        meta.destDataColumnNames, meta.keys, meta.destKeys, deleteRow, meta.nullDefaults);
                MssqlApplier.apply(connMs, schema, destTable, "I", meta.dataColumnNames,
                        meta.destDataColumnNames, meta.keys, meta.destKeys, dataRow, meta.nullDefaults);
            } else {
                MssqlApplier.apply(connMs, schema, destTable, op, meta.dataColumnNames,
                        meta.destDataColumnNames, meta.keys, meta.destKeys, dataRow, meta.nullDefaults);
            }
            connMs.commit();
            return true;
        } catch (SQLException e) {
            connMs.rollback();
            SyncLogger log = SyncLogger.get();
            if (log != null) log.error("target_apply_failed: " + e.getMessage(), e);
            if (e.getMessage() != null && e.getMessage().contains("Invalid object name")) {
                System.err.println("[sync-sql] Table " + destTable + " does not exist on MS SQL.");
            }
            System.err.println("[sync-sql] apply failed " + sourceTable + " seq=" + seq + ": " + e.getMessage());
            if (Sync.isRetryable(e)) return false;
            throw e;
        }
    }

    private static Map<String, Object> dataColumns(Map<String, Object> fullRow, TableMeta meta) {
        Map<String, Object> dataRow = new HashMap<String, Object>();
        for (String c : meta.dataColumnNames) {
            dataRow.put(c, fullRow.get(c));
        }
        return dataRow;
    }

    @Override
    public void close() {
        if (connMs != null) {
            try { connMs.close(); } catch (SQLException ignored) {}
        }
    }
}
