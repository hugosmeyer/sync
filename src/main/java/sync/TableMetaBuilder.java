package sync;

import java.sql.Connection;
import java.sql.SQLException;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;

/** Build TableMeta map from config and Informix metadata. */
public final class TableMetaBuilder {

    public static Map<String, TableMeta> build(SyncConfig cfg, Connection connIfx) throws SQLException {
        Map<String, TableMeta> tableMeta = new HashMap<String, TableMeta>();
        for (IniReader.TableMapping tm : cfg.getTables()) {
            List<String> keys = KeyColumns.resolve(cfg, connIfx, tm.sourceTable);
            if (keys.isEmpty()) {
                System.err.println("Skipping " + tm.sourceTable + ": no Keys, no PK, and no unique index in Informix.");
                continue;
            }
            List<String> oldKeyCols = KeyColumns.oldKeyColumns(keys);
            Set<String> deltaCols = KeyColumns.deltaColumnSet(cfg, keys);
            InformixMeta.ColumnMeta colMeta = InformixMeta.getDeltaTableColumns(connIfx, cfg.getDeltaTableName(tm.sourceTable), deltaCols);
            java.util.Set<String> excluded = cfg.getTableExcludedColumns(tm.sourceTable);
            Map<String, String> colMap = cfg.getTableColumnMapping(tm.sourceTable);
            List<String> dataCols = new ArrayList<String>();
            List<String> destDataCols = new ArrayList<String>();
            for (String c : colMeta.dataColumnNames) {
                if (excluded.contains(c.toLowerCase())) continue;
                dataCols.add(c);
                String dest = colMap.get(c.toLowerCase());
                destDataCols.add(dest != null ? dest : c);
            }
            List<String> destKeys = new ArrayList<String>();
            for (String k : keys) {
                String dk = colMap.get(k.toLowerCase());
                destKeys.add(dk != null ? dk : k);
            }
            Map<String, String> nullDefs = cfg.getTableNullDefaults(tm.sourceTable);
            tableMeta.put(tm.sourceTable, new TableMeta(tm.destTable, colMeta.allColumnNames,
                    dataCols, destDataCols, keys, destKeys, oldKeyCols, nullDefs, cfg.getDeltaTableName(tm.sourceTable)));
        }
        return tableMeta;
    }
}
