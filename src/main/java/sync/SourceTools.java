package sync;

import java.nio.file.Paths;

/**
 * Informix source setup tools: generate DDL, triggers, test connectivity.
 *
 * Usage:
 *   source-tools ddl [--config path] [--database path] [-o file] [--table name] [--indexes-only]
 *   source-tools triggers [--config path] [--database path] [-o file] [--table name] [--drop]
 *   source-tools connect [--config path] [--database path]
 */
public final class SourceTools {

    public static void main(String[] args) throws Exception {
        if (args.length == 0 || "--help".equals(args[0]) || "-h".equals(args[0])) {
            printHelp();
            return;
        }
        String cmd = args[0].toLowerCase();
        String[] rest = new String[args.length - 1];
        System.arraycopy(args, 1, rest, 0, rest.length);

        switch (cmd) {
            case "ddl":
                GenDeltaDdl.main(rest);
                break;
            case "triggers":
                GenDeltaTriggers.main(rest);
                break;
            case "connect":
                ConnectionTest.main(rest);
                break;
            default:
                System.err.println("Unknown command: " + cmd);
                printHelp();
                System.exit(1);
        }
    }

    private static void printHelp() {
        System.err.println("Usage: source-tools <command> [options]");
        System.err.println("Commands:");
        System.err.println("  ddl        Generate delta table DDL (--config, --database, -o, --table, --indexes-only)");
        System.err.println("  triggers   Generate Informix triggers on base tables (--config, --database, -o, --table, --drop)");
        System.err.println("  connect    Test Informix and MS SQL connectivity");
        System.err.println("");
        System.err.println("Examples:");
        System.err.println("  source-tools ddl --config etc/static_sql.ini --database etc/database.ini -o sql/delta_ddl.sql");
        System.err.println("  source-tools triggers --config etc/static_sql.ini --table my_new_table -o sql/triggers_my_new_table.sql");
    }
}
