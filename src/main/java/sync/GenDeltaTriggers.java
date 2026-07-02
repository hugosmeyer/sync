package sync;

import java.io.*;
import java.nio.file.*;
import java.sql.Connection;
import java.sql.SQLException;
import java.util.ArrayList;
import java.util.List;

/**
 * Generate Informix triggers that populate delta tables for all tables in sync.ini.
 * Connects to Informix (read-only), reads base table columns, outputs CREATE TRIGGER
 * for INSERT/UPDATE/DELETE to stdout or --output file. Does not execute any DDL.
 */
public final class GenDeltaTriggers {

    public static void main(String[] args) {
        System.err.println("GenDeltaTriggers: generating CREATE TRIGGER DDL (read-only; base tables only).");
        Path configPath = Paths.get("etc/static.ini");
        Path databasePath = null;
        String outputPath = null;
        String singleTable = null;
        boolean drop = false;
        for (int i = 0; i < args.length; i++) {
            if ("--help".equals(args[i]) || "-h".equals(args[i])) {
                System.err.println("Usage: GenDeltaTriggers [--config path] [--database path] [--output path] [--table name] [--drop]");
                System.err.println("  --table, -t   Generate triggers for this table only (source table name from [Tables]).");
                System.err.println("               When used, sequence is not emitted (it must already exist).");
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
            } else if ("--drop".equals(args[i])) {
                drop = true;
            }
        }

        SyncConfig cfg;
        try {
            cfg = databasePath != null ? new SyncConfig(configPath, databasePath) : new SyncConfig(configPath);
        } catch (IOException e) {
            System.err.println("Config: " + e.getMessage());
            System.exit(1);
            return;
        }

        List<IniReader.TableMapping> tables = cfg.getTables();
        if (tables == null || tables.isEmpty()) {
            System.err.println("No tables in [Tables].");
            System.exit(1);
            return;
        }
        if (singleTable != null) {
            boolean found = false;
            for (IniReader.TableMapping tm : tables) { if (singleTable.equals(tm.sourceTable)) { found = true; break; } }
            if (!found) {
                System.err.println("Table '" + singleTable + "' not in [Tables]. Use the source table name (LHS of the mapping).");
                System.exit(1);
                return;
            }
            System.err.println("GenDeltaTriggers: generating for table only: " + singleTable);
        }

        Connection conn;
        try {
            conn = Connections.openInformix(cfg);
        } catch (SQLException e) {
            System.err.println("Cannot connect to Informix: " + e.getMessage());
            System.exit(1);
            return;
        }

        PrintWriter out;
        try {
            out = outputPath != null ? new PrintWriter(new OutputStreamWriter(new FileOutputStream(outputPath), "UTF-8")) : new PrintWriter(new OutputStreamWriter(System.out, "UTF-8"));
        } catch (IOException e) {
            System.err.println("Output: " + e.getMessage());
            try { conn.close(); } catch (SQLException ignored) {}
            System.exit(1);
            return;
        }

        String seqName = cfg.getDeltaSequenceName();
        String seqCol = cfg.getDeltaSeq();
        String createdCol = cfg.getDeltaCreated();
        String statusCol = cfg.getDeltaStatus();
        String attemptedCol = cfg.getDeltaAttempted();
        String opCol = cfg.getDeltaOp();

        try {
            String feedTag = cfg.getDeltaFeedTag();
            if (!feedTag.isEmpty()) {
                out.println("-- FeedTag = " + feedTag + " (delta: trgdlt_" + feedTag + "_<source>, triggers: tr_" + feedTag + "_<source>_*)");
                out.println();
            }

            if (singleTable == null) {
                out.println("-- Shared sequence for global order across all delta tables (create once, then create triggers).");
                out.println("CREATE SEQUENCE " + seqName + ";");
                out.println("-- If NEXTVAL in trigger fails (some Informix versions), use an SPL function that returns " + seqName + ".NEXTVAL and call it from the trigger.");
                out.println();
            } else {
                if (drop) {
                    out.println("-- Drop triggers for table " + singleTable + " only.");
                    out.println("DROP TRIGGER IF EXISTS " + cfg.getTriggerName(singleTable, "ins") + ";");
                    out.println("DROP TRIGGER IF EXISTS " + cfg.getTriggerName(singleTable, "upd") + ";");
                    out.println("DROP TRIGGER IF EXISTS " + cfg.getTriggerName(singleTable, "del") + ";");
                }
                out.println("-- Triggers for table " + singleTable + " only. Ensure " + seqName + " already exists (run without --table once to create it).");
                out.println();
            }

            for (IniReader.TableMapping tm : tables) {
                String src = tm.sourceTable;
                if (singleTable != null && !singleTable.equals(src)) continue;
                String deltaTable = cfg.getDeltaTableName(src);
                List<InformixMeta.ColDdl> baseCols;
                try {
                    baseCols = InformixMeta.getTableColumnsDdl(conn, src);
                } catch (SQLException e) {
                    out.println("-- Skipping " + src + ": " + e.getMessage());
                    continue;
                }
                List<String> baseNames = new ArrayList<String>();
                for (InformixMeta.ColDdl c : baseCols) baseNames.add(c.colname);
                List<String> keys;
                try {
                    keys = KeyColumns.resolve(cfg, conn, src);
                } catch (SQLException e) {
                    out.println("-- Skipping " + src + " (keys): " + e.getMessage());
                    continue;
                }
                List<String> oldKeyNames = KeyColumns.oldKeyColumns(keys);
                List<String> allCols = new ArrayList<String>(baseNames);
                allCols.addAll(oldKeyNames);
                allCols.add(seqCol);
                allCols.add(createdCol);
                allCols.add(statusCol);
                allCols.add(attemptedCol);
                allCols.add(opCol);
                String colsList = join(allCols);

                String trigIns = cfg.getTriggerName(src, "ins");
                if (drop) out.println("DROP TRIGGER IF EXISTS " + trigIns + ";");
                String valsIns = joinRefs(baseNames, "new_ins");
                if (!oldKeyNames.isEmpty()) valsIns += ", " + joinNulls(oldKeyNames.size());
                valsIns += ", " + seqName + ".NEXTVAL, CURRENT, 'N', NULL, 'I'";
                out.println("CREATE TRIGGER " + trigIns);
                out.println("  INSERT ON " + src + " REFERENCING NEW AS new_ins");
                out.println("  FOR EACH ROW");
                out.println("  (");
                out.println("    INSERT INTO " + deltaTable + " (" + colsList + ")");
                out.println("    VALUES (" + valsIns + ")");
                out.println("  );");
                out.println();

                String trigUpd = cfg.getTriggerName(src, "upd");
                if (drop) out.println("DROP TRIGGER IF EXISTS " + trigUpd + ";");
                String valsUpd = joinRefs(baseNames, "new_upd");
                if (!oldKeyNames.isEmpty()) valsUpd += ", " + joinRefs(keys, "old_upd");
                valsUpd += ", " + seqName + ".NEXTVAL, CURRENT, 'N', NULL, 'U'";
                out.println("CREATE TRIGGER " + trigUpd);
                out.println("  UPDATE ON " + src + " REFERENCING OLD AS old_upd NEW AS new_upd");
                out.println("  FOR EACH ROW");
                out.println("  (");
                out.println("    INSERT INTO " + deltaTable + " (" + colsList + ")");
                out.println("    VALUES (" + valsUpd + ")");
                out.println("  );");
                out.println();

                String trigDel = cfg.getTriggerName(src, "del");
                if (drop) out.println("DROP TRIGGER IF EXISTS " + trigDel + ";");
                String valsDel = joinRefs(baseNames, "old_del");
                if (!oldKeyNames.isEmpty()) valsDel += ", " + joinNulls(oldKeyNames.size());
                valsDel += ", " + seqName + ".NEXTVAL, CURRENT, 'N', NULL, 'D'";
                out.println("CREATE TRIGGER " + trigDel);
                out.println("  DELETE ON " + src + " REFERENCING OLD AS old_del");
                out.println("  FOR EACH ROW");
                out.println("  (");
                out.println("    INSERT INTO " + deltaTable + " (" + colsList + ")");
                out.println("    VALUES (" + valsDel + ")");
                out.println("  );");
                out.println();
            }
        } finally {
            out.flush();
            if (outputPath != null) out.close();
            try { conn.close(); } catch (SQLException ignored) {}
        }
    }

    private static String join(List<String> list) {
        StringBuilder sb = new StringBuilder();
        for (int i = 0; i < list.size(); i++) {
            if (i > 0) sb.append(", ");
            sb.append(list.get(i));
        }
        return sb.toString();
    }

    private static String joinRefs(List<String> colNames, String alias) {
        StringBuilder sb = new StringBuilder();
        for (int i = 0; i < colNames.size(); i++) {
            if (i > 0) sb.append(", ");
            sb.append(alias).append(".").append(colNames.get(i));
        }
        return sb.toString();
    }

    private static String joinNulls(int count) {
        StringBuilder sb = new StringBuilder();
        for (int i = 0; i < count; i++) {
            if (i > 0) sb.append(", ");
            sb.append("NULL");
        }
        return sb.toString();
    }
}
