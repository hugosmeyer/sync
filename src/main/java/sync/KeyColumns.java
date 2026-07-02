package sync;

import java.sql.Connection;
import java.sql.SQLException;
import java.util.ArrayList;
import java.util.HashSet;
import java.util.List;
import java.util.Set;

/** Resolve configured or Informix-discovered key columns for a source table. */
public final class KeyColumns {

    private KeyColumns() {}

    public static List<String> resolve(SyncConfig cfg, Connection conn, String sourceTable) throws SQLException {
        List<String> keys = cfg.getTableKeys(sourceTable);
        if (keys.isEmpty()) {
            keys = InformixMeta.getPrimaryKeyColumns(conn, sourceTable);
        }
        if (keys.isEmpty()) {
            keys = InformixMeta.getFirstUniqueKeyColumns(conn, sourceTable);
        }
        return keys;
    }

    /** Delta column names storing OLD key values on UPDATE (parallel to keys). */
    public static List<String> oldKeyColumns(List<String> keys) {
        List<String> out = new ArrayList<String>(keys.size());
        for (String k : keys) {
            out.add(SyncConfig.deltaOldKeyColumn(k));
        }
        return out;
    }

    /** Delta metadata column names to exclude from synced data (standard delta cols + old keys). */
    public static Set<String> deltaColumnSet(SyncConfig cfg, List<String> keys) {
        Set<String> s = new HashSet<String>(cfg.getDeltaColumnSet());
        for (String oldCol : oldKeyColumns(keys)) {
            s.add(oldCol.toLowerCase());
        }
        return s;
    }
}
