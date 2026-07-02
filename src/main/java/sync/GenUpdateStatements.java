package sync;

import java.io.File;
import java.sql.Connection;
import java.util.List;

/**
 * For each table in static.ini [Tables], get the last column from Informix
 * (syscolumns ORDER BY colno) and print:
 *   update &lt;tablename&gt; set &lt;lastcol&gt; = &lt;lastcol&gt;;
 *
 * Uses the same config as Sync (--config, --database). Requires Informix connection.
 *
 * Usage:
 *   java -cp ... sync.GenUpdateStatements [--config path] [--database path]
 *   or: ./gen_update_statements.sh
 */
public final class GenUpdateStatements {

    public static void main(String[] args) throws Exception {
        String configPath = "etc/static.ini";
        String databasePath = null;
        for (int i = 0; i < args.length; i++) {
            if ("--config".equals(args[i]) && i + 1 < args.length) {
                configPath = args[++i];
            } else if ("--database".equals(args[i]) && i + 1 < args.length) {
                databasePath = args[++i];
            }
        }
        File f = new File(configPath);
        if (!f.exists()) f = new File("etc/sync.ini");
        if (!f.exists()) f = new File("sync.ini");
        if (!f.exists()) f = new File("../etc/static.ini");
        if (!f.exists()) {
            System.err.println("Config not found: " + configPath);
            System.exit(1);
        }
        SyncConfig cfg;
        if (databasePath != null) {
            File dbFile = new File(databasePath);
            if (!dbFile.exists()) dbFile = new File("etc/" + databasePath);
            if (!dbFile.exists()) {
                System.err.println("Database config not found: " + databasePath);
                System.exit(1);
            }
            cfg = new SyncConfig(f.toPath(), dbFile.toPath());
        } else {
            cfg = new SyncConfig(f.toPath());
        }

        List<IniReader.TableMapping> tables = cfg.getTables();
        if (tables.isEmpty()) {
            System.err.println("No tables in [Tables].");
            System.exit(1);
        }

        try (Connection conn = Connections.openInformix(cfg)) {
            for (IniReader.TableMapping tm : tables) {
                String table = tm.sourceTable;
                try {
                    List<InformixMeta.ColDdl> cols = InformixMeta.getTableColumnsDdl(conn, table);
                    if (cols.isEmpty()) {
                        System.err.println("No columns for table: " + table);
                        continue;
                    }
                    String lastCol = cols.get(cols.size() - 1).colname;
                    System.out.println("update " + table + " set " + lastCol + " = " + lastCol + ";");
                } catch (Exception e) {
                    System.err.println(table + ": " + e.getMessage());
                }
            }
        }
    }
}
