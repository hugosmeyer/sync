package sync;

import java.util.List;
import java.util.Map;

/**
 * One delta row to apply to an endpoint: table (destination name), operation, key values, data row.
 * Row is keyed by source column names; TableMeta (if present) gives dest mapping for MS SQL.
 * sequence and eppixTimestamp are included in Kafka payload as eppix_sequence and eppix_timestamp.
 */
public final class ApplyRequest {
    public final String tableName;
    public final String op;
    public final List<Object> keyValues;
    /** Data row: source column name -> value (for MS SQL we use TableMeta to map to dest). */
    public final Map<String, Object> row;
    /** Optional: required for MssqlEndpoint to build INSERT/UPDATE/DELETE. */
    public final TableMeta tableMeta;
    /** Delta sequence (e.g. delta_seq). In row as eppix_sequence for partition ordering / point-in-time reporting. */
    public final long sequence;
    /** Delta timestamp (e.g. delta_created). In row as eppix_timestamp for cutoff in point-in-time reporting. */
    public final Object eppixTimestamp;

    public ApplyRequest(String tableName, String op, List<Object> keyValues, Map<String, Object> row) {
        this(tableName, op, keyValues, row, null, 0L, null);
    }

    public ApplyRequest(String tableName, String op, List<Object> keyValues, Map<String, Object> row, TableMeta tableMeta) {
        this(tableName, op, keyValues, row, tableMeta, 0L, null);
    }

    public ApplyRequest(String tableName, String op, List<Object> keyValues, Map<String, Object> row, TableMeta tableMeta, long sequence, Object eppixTimestamp) {
        this.tableName = tableName;
        this.op = op != null ? op.trim().toUpperCase() : "I";
        this.keyValues = keyValues;
        this.row = row;
        this.tableMeta = tableMeta;
        this.sequence = sequence;
        this.eppixTimestamp = eppixTimestamp;
    }
}
