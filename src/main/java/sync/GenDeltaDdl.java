package sync;

import java.io.*;
import java.nio.file.*;
import java.sql.Connection;
import java.sql.SQLException;
import java.util.List;
import java.util.NoSuchElementException;

/**
 * Generate Informix DDL for all delta tables defined in sync.ini.
 * Connects to Informix (read-only), reads systables/syscolumns, outputs CREATE TABLE ... _delta
 * to stdout or --output file. Does not execute any DDL.
 */
public final class GenDeltaDdl {

    public static void main(String[] args) {
        try {
            mainOrThrow(args);
        } catch (NoSuchElementException e) {
            System.err.println("[ERROR] NoSuchElementException (often from missing config or empty iterator): " + (e.getMessage() != null ? e.getMessage() : e.getClass().getSimpleName()));
            e.printStackTrace(System.err);
            System.err.println("Tip: use --database etc/database.ini if [Source] is in database.ini.");
            System.exit(1);
        } catch (Throwable t) {
            System.err.println("[ERROR] " + t.getClass().getSimpleName() + ": " + t.getMessage());
            t.printStackTrace(System.err);
            System.exit(1);
        }
    }

    private static void mainOrThrow(String[] args) throws Exception {
        System.err.println("GenDeltaDdl: generating CREATE TABLE ... _delta DDL (read-only; queries base tables only, never delta_seq).");
        Path configPath = Paths.get("etc/static.ini");
        Path databasePath = null;
        String outputPath = null;
        String singleTable = null;
        boolean indexesOnly = false;
        for (int i = 0; i < args.length; i++) {
            if ("--help".equals(args[i]) || "-h".equals(args[i])) {
                System.err.println("Usage: GenDeltaDdl [--config path] [--database path] [--output path] [--table name] [--indexes-only]");
                System.err.println("  --table, -t   Generate DDL for this table only (source table name from [Tables]).");
                System.exit(0);
            }
            if ("--config".equals(args[i]) || "-c".equals(args[i])) {
                if (i + 1 < args.length) configPath = Paths.get(args[++i]);
            } else if ("--database".equals(args[i]) || "-d".equals(args[i])) {
                if (i + 1 < args.length) databasePath = Paths.get(args[++i]);
            } else if ("--output".equals(args[i]) || "-o".equals(args[i])) {
                if (i + 1 < args.length) outputPath = args[++i];
            } else if ("--table".equals(args[i]) || "-t".equals(args[i])) {
                if (i + 1 < args.length) singleTable = args[++i];
            } else if ("--indexes-only".equals(args[i])) {
                indexesOnly = true;
            }
        }

        SyncConfig cfg;
        try {
            cfg = databasePath != null ? new SyncConfig(configPath, databasePath) : new SyncConfig(configPath);
        } catch (IOException e) {
            throw new RuntimeException("Config: " + e.getMessage(), e);
        }

        List<IniReader.TableMapping> tables = cfg.getTables();
        if (tables == null || tables.isEmpty()) {
            throw new IllegalStateException("No tables in [Tables]. Add entries under [Tables] in " + configPath);
        }
        if (singleTable != null) {
            boolean found = false;
            for (IniReader.TableMapping tm : tables) { if (singleTable.equals(tm.sourceTable)) { found = true; break; } }
            if (!found) throw new IllegalStateException("Table '" + singleTable + "' not in [Tables]. Use the source table name (LHS of the mapping).");
            System.err.println("GenDeltaDdl: generating for table only: " + singleTable);
        }

        PrintWriter out;
        try {
            out = outputPath != null ? new PrintWriter(new OutputStreamWriter(new FileOutputStream(outputPath), "UTF-8")) : new PrintWriter(new OutputStreamWriter(System.out, "UTF-8"));
        } catch (IOException e) {
            throw new RuntimeException("Output: " + e.getMessage(), e);
        }

        Connection conn;
        try {
            conn = Connections.openInformix(cfg);
        } catch (SQLException e) {
            throw new RuntimeException("Cannot connect to Informix: " + e.getMessage() + " (ensure [Source] is set, e.g. via --database etc/database.ini)", e);
        }

        try {
            String seqCol = cfg.getDeltaSeq();
            String createdCol = cfg.getDeltaCreated();
            String statusCol = cfg.getDeltaStatus();
            String attemptedCol = cfg.getDeltaAttempted();
            String opCol = cfg.getDeltaOp();
            String dbspace = cfg.getDbspace();
            String inDbspace = (dbspace != null && !dbspace.trim().isEmpty()) ? " in " + dbspace.trim() : "";
            String feedTag = cfg.getDeltaFeedTag();
            if (!feedTag.isEmpty()) {
                out.println("-- FeedTag = " + feedTag + " (delta: trgdlt_" + feedTag + "_<source>, triggers: tr_" + feedTag + "_<source>_*)");
                out.println();
            }

            if (indexesOnly) {
                out.println("-- Indexes only (existing delta tables). Run on Informix to speed up find-next UNION.");
            }

            for (IniReader.TableMapping tm : tables) {
                String src = tm.sourceTable;
                if (singleTable != null && !singleTable.equals(src)) continue;
                String deltaTable = cfg.getDeltaTableName(src);

                if (!indexesOnly) {
                    List<InformixMeta.ColDdl> baseCols;
                    try {
                        baseCols = InformixMeta.getTableColumnsDdl(conn, src);
                    } catch (SQLException e) {
                        out.println("-- Skipping " + deltaTable + ": " + e.getMessage());
                        continue;
                    }
                    StringBuilder body = new StringBuilder();
                    for (InformixMeta.ColDdl c : baseCols) {
                        if (body.length() > 0) body.append(",\n");
                        body.append("  ").append(c.colname).append(" ").append(ColtypeToDdl.toDeltaDdl(c.ddlType));
                    }
                    List<String> keys = KeyColumns.resolve(cfg, conn, src);
                    for (String k : keys) {
                        String ddlType = null;
                        for (InformixMeta.ColDdl c : baseCols) {
                            if (c.colname.equalsIgnoreCase(k)) {
                                ddlType = ColtypeToDdl.toDeltaDdl(c.ddlType);
                                break;
                            }
                        }
                        if (ddlType != null) {
                            body.append(",\n  ").append(SyncConfig.deltaOldKeyColumn(k)).append(" ").append(ddlType);
                        }
                    }
                    body.append(",\n  ").append(seqCol).append(" INTEGER");
                    body.append(",\n  ").append(createdCol).append(" DATETIME YEAR TO FRACTION(3)");
                    body.append(",\n  ").append(statusCol).append(" CHAR(1) DEFAULT 'N'");
                    body.append(",\n  ").append(attemptedCol).append(" DATETIME YEAR TO FRACTION(3)");
                    body.append(",\n  ").append(opCol).append(" CHAR(1)");
                    out.println("CREATE TABLE " + deltaTable);
                    out.println("(");
                    out.println(body);
                    out.println(")" + inDbspace + ";");
                    out.println();
                }

                out.println("-- Index on status and seq: speeds up MIN(" + seqCol + ") WHERE " + statusCol + " = 'N' (equality hits index).");
                out.println("CREATE INDEX " + deltaTable + "_status_seq ON " + deltaTable + " (" + statusCol + ", " + seqCol + ")" + inDbspace + ";");
                out.println("-- Index on seq and status: for ORDER BY " + seqCol + " and purge by status.");
                out.println("CREATE INDEX " + deltaTable + "_seq_status ON " + deltaTable + " (" + seqCol + ", " + statusCol + ")" + inDbspace + ";");
                out.println();
            }
        } finally {
            out.flush();
            if (outputPath != null) out.close();
            try { conn.close(); } catch (SQLException ignored) {}
        }
    }
}
