package sync;

import java.nio.file.Path;
import java.nio.file.Paths;
import java.sql.*;

/**
 * Minimal test: connect to Informix and SQL Server via JDBC, run one query each.
 * Uses the same config as sync: --config (static) and --database (credentials).
 * If only --config is given, that file must contain [Source] and [Destination] (single-file mode).
 *
 * Run: make test-connect
 * Or:  mvn compile exec:java -Ptest-connect -Dexec.args="--config etc/static.ini --database etc/database.ini"
 */
public class ConnectionTest {

    public static void main(String[] args) {
        Path configPath = Paths.get("etc/static.ini");
        Path databasePath = null;
        for (int i = 0; i < args.length; i++) {
            if ("--config".equals(args[i]) && i + 1 < args.length) {
                configPath = Paths.get(args[++i]);
            } else if ("--database".equals(args[i]) && i + 1 < args.length) {
                databasePath = Paths.get(args[++i]);
            }
        }

        SyncConfig cfg;
        try {
            if (databasePath != null) {
                Path db = databasePath;
                if (!db.toFile().exists()) db = Paths.get("etc").resolve(databasePath.getFileName());
                if (!db.toFile().exists()) {
                    System.err.println("Database config not found: " + databasePath);
                    System.exit(1);
                }
                cfg = new SyncConfig(configPath, db);
            } else {
                cfg = new SyncConfig(configPath);
            }
        } catch (Exception e) {
            System.err.println("Config: " + e.getMessage());
            System.exit(1);
            return;
        }

        if (hasInformixConfig(cfg)) {
            testInformix(cfg);
        } else {
            System.out.println("Informix: (no config) — skipped");
        }
        if (hasMssqlConfig(cfg)) {
            testMssql(cfg);
        } else {
            System.out.println("SQL Server: (no config) — skipped");
        }
    }

    static boolean hasInformixConfig(SyncConfig cfg) {
        return !cfg.getSourceDatabase().isEmpty() && !cfg.getSourceServer().isEmpty();
    }

    static boolean hasMssqlConfig(SyncConfig cfg) {
        return !cfg.getDestHost().isEmpty() && !cfg.getDestDatabase().isEmpty();
    }

    static void testInformix(SyncConfig cfg) {
        String host = cfg.getSourceHost();
        String port = cfg.getSourcePort();
        String user = cfg.getSourceUser();
        System.out.print("Informix: host=" + host + " port=" + port + " user=" + (user != null ? user : "") + " — ");
        try (Connection conn = Connections.openInformix(cfg)) {
            try (Statement st = conn.createStatement();
                 ResultSet rs = st.executeQuery("SELECT 1 FROM systables WHERE tabid = 1")) {
                if (rs.next()) { /* ok */ }
            }
            System.out.println("success");
        } catch (SQLException e) {
            System.out.println("fail (" + e.getMessage() + ")");
        }
    }

    static void testMssql(SyncConfig cfg) {
        String host = cfg.getDestHost();
        String port = cfg.getDestPort();
        String user = cfg.getDestUser();
        System.out.print("SQL Server: host=" + host + " port=" + port + " user=" + (user != null ? user : "") + " — ");
        try (Connection conn = Connections.openMssql(cfg)) {
            try (Statement st = conn.createStatement();
                 ResultSet rs = st.executeQuery("SELECT 1")) {
                if (rs.next()) { /* ok */ }
            }
            System.out.println("success");
        } catch (SQLException e) {
            System.out.println("fail (" + e.getMessage() + ")");
        }
    }
}
