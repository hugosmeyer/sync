package sync;

import java.util.HashMap;
import java.util.Map;

/** Detect primary-key changes on UPDATE deltas and build a row image for DELETE-by-old-key. */
public final class DeltaKeyChange {

    private DeltaKeyChange() {}

    /**
     * True when delta row carries old key values and any key column differs from the new image.
     * Legacy UPDATE rows without {@code delta_old_*} columns return false.
     */
    public static boolean keysChanged(TableMeta meta, Map<String, Object> row) {
        if (meta.oldKeyColumns == null || meta.oldKeyColumns.isEmpty()) return false;
        boolean sawOldKey = false;
        for (int i = 0; i < meta.keys.size(); i++) {
            String oldCol = meta.oldKeyColumns.get(i);
            Object oldVal = row.get(oldCol);
            if (oldVal == null) continue;
            sawOldKey = true;
            Object newVal = row.get(meta.keys.get(i));
            if (!valuesEqual(oldVal, newVal)) return true;
        }
        return false;
    }

    /** Row map with key columns set from {@code delta_old_*} values (for DELETE of the prior key). */
    public static Map<String, Object> rowWithOldKeyValues(TableMeta meta, Map<String, Object> row) {
        Map<String, Object> out = new HashMap<String, Object>(row);
        for (int i = 0; i < meta.keys.size(); i++) {
            out.put(meta.keys.get(i), row.get(meta.oldKeyColumns.get(i)));
        }
        return out;
    }

    static boolean valuesEqual(Object a, Object b) {
        if (a == null && b == null) return true;
        if (a == null || b == null) return false;
        if (a instanceof String && b instanceof String) {
            return ((String) a).trim().equals(((String) b).trim());
        }
        return a.equals(b);
    }
}
