package sync;

import java.util.List;
import java.util.Map;

/** Per-table metadata for sync: columns (source + dest), keys (source + dest), null defaults. */
public final class TableMeta {
    public final String destTable;
    public final List<String> allColumnNames;
    /** Source data column names (for reading from delta row); same order as destDataColumnNames. */
    public final List<String> dataColumnNames;
    /** Destination data column names (for INSERT/UPDATE SQL). */
    public final List<String> destDataColumnNames;
    /** Source key column names (for reading from row). */
    public final List<String> keys;
    /** Destination key column names (for WHERE clause). */
    public final List<String> destKeys;
    /** Delta columns holding OLD key values on UPDATE ({@code delta_old_<key>}); parallel to keys. */
    public final List<String> oldKeyColumns;
    public final Map<String, String> nullDefaults;
    /** Informix delta table name for this source (includes FeedTag when configured). */
    public final String deltaTableName;

    public TableMeta(String destTable, List<String> allColumnNames, List<String> dataColumnNames,
            List<String> destDataColumnNames, List<String> keys, List<String> destKeys,
            List<String> oldKeyColumns, Map<String, String> nullDefaults, String deltaTableName) {
        this.destTable = destTable;
        this.allColumnNames = allColumnNames;
        this.dataColumnNames = dataColumnNames;
        this.destDataColumnNames = destDataColumnNames;
        this.keys = keys;
        this.destKeys = destKeys;
        this.oldKeyColumns = oldKeyColumns;
        this.nullDefaults = nullDefaults;
        this.deltaTableName = deltaTableName;
    }
}
