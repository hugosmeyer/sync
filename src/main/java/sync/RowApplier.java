package sync;

import java.util.Map;

/**
 * Applies one delta row to a single destination (MS SQL or Kafka).
 * Returns true when the row was successfully applied and the delta row may be consumed.
 */
public interface RowApplier extends AutoCloseable {
    /** Human-readable destination label for logs (e.g. "mssql", "kafka"). */
    String destinationLabel();

    /**
     * Apply one row. On transient failure return false (runner will retry).
     * Throw only for unrecoverable errors.
     */
    boolean apply(String sourceTable, long seq, String op, Map<String, Object> fullRow, TableMeta meta, Object createdTs) throws Exception;

    @Override
    void close();
}
