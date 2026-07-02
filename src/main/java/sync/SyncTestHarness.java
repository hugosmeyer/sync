package sync;

import com.google.gson.Gson;
import com.google.gson.GsonBuilder;

import java.io.BufferedWriter;
import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.math.BigDecimal;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.Random;
import java.util.Set;

/**
 * Test harness for the sync mechanism: generate random I/D/U on source (Informix),
 * record in a journal file; verify target (MS SQL) state from that file; reverse
 * changes on source and write a reverse journal for a second verify after sync.
 *
 * Usage:
 *   generate: --config ... --database ... generate -n &lt;count&gt; -o &lt;journal.jsonl&gt;
 *   verify:   --config ... --database ... verify -f &lt;journal.jsonl&gt;
 *   reverse:  --config ... --database ... reverse -f &lt;journal.jsonl&gt; -o &lt;reversed.jsonl&gt;
 *
 * Flow: generate(n) -> file A; run sync; verify(file A); reverse(file A) -> file B; run sync; verify(file B).
 */
public final class SyncTestHarness {

    private static final Gson GSON = new GsonBuilder().create();

    /** When true, print why steps fail or are skipped (e.g. no keys, table not in [Tables], connection error). */
    private static boolean debug;

    public static void main(String[] args) {
        Path configPath = Paths.get("etc/static.ini");
        Path databasePath = null;
        String subcommand = null;
        int n = 0;
        Path journalPath = null;
        Path outPath = null;
        debug = false;

        for (int i = 0; i < args.length; i++) {
            switch (args[i]) {
                case "--config":
                    if (i + 1 < args.length) configPath = Paths.get(args[++i]);
                    break;
                case "--database":
                    if (i + 1 < args.length) databasePath = Paths.get(args[++i]);
                    break;
                case "--debug":
                    debug = true;
                    break;
                case "generate":
                case "verify":
                case "reverse":
                case "dump-keys":
                    subcommand = args[i];
                    break;
                case "-n":
                    if (i + 1 < args.length) n = Integer.parseInt(args[++i]);
                    break;
                case "-f":
                    if (i + 1 < args.length) journalPath = Paths.get(args[++i]);
                    break;
                case "-o":
                    if (i + 1 < args.length) outPath = Paths.get(args[++i]);
                    break;
                default:
                    break;
            }
        }

        if (subcommand == null) {
            System.err.println("Usage: SyncTestHarness [--debug] --config <static.ini> [--database <database.ini>] generate -n <count> -o <journal.jsonl>");
            System.err.println("   or: ... verify -f <journal.jsonl>");
            System.err.println("   or: ... reverse -f <journal.jsonl> -o <reversed.jsonl>");
            System.err.println("   or: ... dump-keys   (print Keys = ... from Informix for each table; vet vs static.ini)");
            System.err.println("  --debug  print why steps fail or are skipped");
            System.exit(1);
        }

        SyncConfig cfg;
        try {
            if (databasePath != null) {
                Path db = databasePath;
                if (!Files.exists(db)) db = configPath.getParent().resolve(databasePath.getFileName());
                if (!Files.exists(db)) {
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

        try {
            if ("generate".equals(subcommand)) {
                if (n <= 0 || outPath == null) {
                    System.err.println("generate requires -n <positive> and -o <output.jsonl>");
                    System.exit(1);
                }
                generate(cfg, n, outPath);
            } else if ("verify".equals(subcommand)) {
                if (journalPath == null) {
                    System.err.println("verify requires -f <journal.jsonl>");
                    System.exit(1);
                }
                verify(cfg, journalPath);
            } else if ("reverse".equals(subcommand)) {
                if (journalPath == null || outPath == null) {
                    System.err.println("reverse requires -f <journal.jsonl> and -o <reversed.jsonl>");
                    System.exit(1);
                }
                reverse(cfg, journalPath, outPath);
            } else if ("dump-keys".equals(subcommand)) {
                dumpKeys(cfg);
            }
        } catch (Exception e) {
            e.printStackTrace();
            System.exit(1);
        }
    }

    // ---------- Journal I/O ----------

    static List<TestCaseRecord> loadJournal(Path path) throws IOException {
        List<TestCaseRecord> list = new ArrayList<TestCaseRecord>();
        if (!Files.exists(path)) return list;
        for (String line : Files.readAllLines(path, StandardCharsets.UTF_8)) {
            line = line.trim();
            if (line.isEmpty()) continue;
            TestCaseRecord r = GSON.fromJson(line, TestCaseRecord.class);
            if (r != null && r.table != null && r.op != null) list.add(r);
        }
        return list;
    }

    static void appendRecord(Path path, TestCaseRecord record) throws IOException {
        try (BufferedWriter w = Files.newBufferedWriter(path, StandardCharsets.UTF_8,
                java.nio.file.StandardOpenOption.CREATE, java.nio.file.StandardOpenOption.APPEND)) {
            w.write(GSON.toJson(record));
            w.newLine();
        }
    }

    static void writeJournal(Path path, List<TestCaseRecord> records) throws IOException {
        try (BufferedWriter w = Files.newBufferedWriter(path, StandardCharsets.UTF_8)) {
            for (TestCaseRecord r : records) {
                w.write(GSON.toJson(r));
                w.newLine();
            }
        }
    }

    // ---------- Generate ----------

    static class TableInfo {
        final String sourceTable;
        final String destTable;
        final List<String> keys;
        final List<String> columns;
        final List<InformixMeta.ColDdl> colDdl;

        TableInfo(String sourceTable, String destTable, List<String> keys,
                  List<String> columns, List<InformixMeta.ColDdl> colDdl) {
            this.sourceTable = sourceTable;
            this.destTable = destTable;
            this.keys = keys;
            this.columns = columns;
            this.colDdl = colDdl;
        }
    }

    static void generate(SyncConfig cfg, int count, Path outPath) throws Exception {
        if (Files.exists(outPath)) Files.delete(outPath);

        try (Connection conn = Connections.openInformix(cfg)) {
            List<TableInfo> tables = new ArrayList<TableInfo>();
            for (IniReader.TableMapping tm : cfg.getTables()) {
                List<String> keys = cfg.getTableKeys(tm.sourceTable);
                if (keys.isEmpty()) {
                    try {
                        keys = InformixMeta.getPrimaryKeyColumns(conn, tm.sourceTable);
                    } catch (SQLException e) {
                        if (debug) System.err.println("[debug] " + tm.sourceTable + ": getPrimaryKeyColumns: " + e.getMessage());
                    }
                }
                if (keys.isEmpty()) {
                    try {
                        keys = InformixMeta.getFirstUniqueKeyColumns(conn, tm.sourceTable);
                    } catch (SQLException e) {
                        if (debug) System.err.println("[debug] " + tm.sourceTable + ": getFirstUniqueKeyColumns: " + e.getMessage());
                    }
                }
                if (keys.isEmpty()) {
                    if (debug) System.err.println("[debug] " + tm.sourceTable + ": no keys, skipped");
                    continue;
                }
                List<InformixMeta.ColDdl> colDdl;
                try {
                    colDdl = InformixMeta.getTableColumnsDdl(conn, tm.sourceTable);
                } catch (SQLException e) {
                    if (debug) System.err.println("[debug] " + tm.sourceTable + ": getTableColumnsDdl: " + e.getMessage());
                    continue;
                }
                List<String> columns = new ArrayList<String>();
                for (InformixMeta.ColDdl c : colDdl) columns.add(c.colname);
                if (columns.isEmpty()) {
                    if (debug) System.err.println("[debug] " + tm.sourceTable + ": no columns");
                    continue;
                }
                tables.add(new TableInfo(tm.sourceTable, tm.destTable, keys, columns, colDdl));
            }

            if (tables.isEmpty()) {
                System.err.println("No tables with keys/columns available. Use --debug to see why tables were skipped.");
                return;
            }
            if (debug) System.err.println("[debug] generate: using " + tables.size() + " tables, N=" + count + " per scenario per table");

            Random rnd = new Random();
            int totalDone = 0;
            for (TableInfo ti : tables) {
                Map<String, Object> templateRow = fetchOneRow(conn, ti);
                if (templateRow == null) {
                    if (debug) System.err.println("[debug] " + ti.sourceTable + ": no template row (empty?), skipping");
                    continue;
                }
                if (nextKey(conn, ti, templateRow) == null) {
                    if (debug) System.err.println("[debug] " + ti.sourceTable + ": need single numeric key for generated keys, skipping");
                    continue;
                }
                List<Map<String, Object>> pool = fetchExistingRows(conn, ti, 12 * count);
                if (debug && pool.size() < 12 * count)
                    System.err.println("[debug] " + ti.sourceTable + ": only " + pool.size() + " existing rows (need up to " + (12 * count) + " for full scenario set)");

                // ---- 1 activity (3 scenarios): I, D, U ----
                for (int i = 0; i < count; i++) {
                    TestCaseRecord rec = doInsert(conn, cfg, ti);
                    if (rec == null) break;
                    appendRecord(outPath, rec);
                    totalDone++;
                }
                for (int i = 0; i < count; i++) {
                    if (pool.isEmpty()) break;
                    Map<String, Object> row = pool.remove(0);
                    Map<String, Object> key = extractKey(ti, row);
                    deleteRow(conn, ti.sourceTable, key, row);
                    appendRecord(outPath, new TestCaseRecord(ti.sourceTable, "D", key, row, null, null));
                    totalDone++;
                }
                for (int i = 0; i < count; i++) {
                    if (pool.isEmpty()) break;
                    Map<String, Object> row = pool.remove(0);
                    Map<String, Object> key = extractKey(ti, row);
                    TestCaseRecord rec = doUpdateOnRow(conn, cfg, ti, key, row, rnd);
                    if (rec != null) {
                        appendRecord(outPath, rec);
                        totalDone++;
                    }
                }

                // ---- 2 activities (4 scenarios): D→I, I→D, I→U, U→D ----
                for (int i = 0; i < count; i++) {
                    if (pool.isEmpty()) break;
                    Map<String, Object> row = pool.remove(0);
                    Map<String, Object> key = extractKey(ti, row);
                    deleteRow(conn, ti.sourceTable, key, row);
                    appendRecord(outPath, new TestCaseRecord(ti.sourceTable, "D", key, row, null, null));
                    insertRowWithKey(conn, ti, key, templateRow);
                    Map<String, Object> newRow = new HashMap<String, Object>(templateRow);
                    newRow.putAll(key);
                    appendRecord(outPath, new TestCaseRecord(ti.sourceTable, "I", key, newRow, null, null));
                    totalDone += 2;
                }
                for (int i = 0; i < count; i++) {
                    TestCaseRecord rec = doInsert(conn, cfg, ti);
                    if (rec == null) break;
                    appendRecord(outPath, rec);
                    deleteRow(conn, ti.sourceTable, rec.key, rec.row);
                    appendRecord(outPath, new TestCaseRecord(ti.sourceTable, "D", rec.key, rec.row, null, null));
                    totalDone += 2;
                }
                for (int i = 0; i < count; i++) {
                    TestCaseRecord rec = doInsert(conn, cfg, ti);
                    if (rec == null) break;
                    appendRecord(outPath, rec);
                    TestCaseRecord uRec = doUpdateOnRow(conn, cfg, ti, rec.key, rec.row, rnd);
                    if (uRec != null) appendRecord(outPath, uRec);
                    totalDone += (uRec != null ? 2 : 1);
                }
                for (int i = 0; i < count; i++) {
                    if (pool.isEmpty()) break;
                    Map<String, Object> row = pool.remove(0);
                    Map<String, Object> key = extractKey(ti, row);
                    TestCaseRecord uRec = doUpdateOnRow(conn, cfg, ti, key, row, rnd);
                    if (uRec != null) {
                        appendRecord(outPath, uRec);
                        deleteRow(conn, ti.sourceTable, key, uRec.new_);
                        appendRecord(outPath, new TestCaseRecord(ti.sourceTable, "D", key, uRec.new_, null, null));
                        totalDone += 2;
                    }
                }

                // ---- 3 activities (12 scenarios) ----
                // I→U→U
                for (int i = 0; i < count; i++) {
                    TestCaseRecord rec = doInsert(conn, cfg, ti);
                    if (rec == null) break;
                    appendRecord(outPath, rec);
                    totalDone++;
                    TestCaseRecord u1 = doUpdateOnRow(conn, cfg, ti, rec.key, rec.row, rnd);
                    if (u1 == null) break;
                    appendRecord(outPath, u1);
                    totalDone++;
                    TestCaseRecord u2 = doUpdateOnRow(conn, cfg, ti, rec.key, u1.new_, rnd);
                    if (u2 != null) {
                        appendRecord(outPath, u2);
                        totalDone++;
                    }
                }
                // I→U→D
                for (int i = 0; i < count; i++) {
                    TestCaseRecord rec = doInsert(conn, cfg, ti);
                    if (rec == null) break;
                    appendRecord(outPath, rec);
                    totalDone++;
                    TestCaseRecord uRec = doUpdateOnRow(conn, cfg, ti, rec.key, rec.row, rnd);
                    if (uRec != null) {
                        appendRecord(outPath, uRec);
                        deleteRow(conn, ti.sourceTable, rec.key, uRec.new_);
                        appendRecord(outPath, new TestCaseRecord(ti.sourceTable, "D", rec.key, uRec.new_, null, null));
                        totalDone += 2;
                    }
                }
                // I→D→I
                for (int i = 0; i < count; i++) {
                    TestCaseRecord rec = doInsert(conn, cfg, ti);
                    if (rec == null) break;
                    appendRecord(outPath, rec);
                    deleteRow(conn, ti.sourceTable, rec.key, rec.row);
                    appendRecord(outPath, new TestCaseRecord(ti.sourceTable, "D", rec.key, rec.row, null, null));
                    insertRowWithKey(conn, ti, rec.key, templateRow);
                    Map<String, Object> newRow = new HashMap<String, Object>(templateRow);
                    newRow.putAll(rec.key);
                    appendRecord(outPath, new TestCaseRecord(ti.sourceTable, "I", rec.key, newRow, null, null));
                    totalDone += 3;
                }
                // I→D→D (only one D in journal — second delete is no-op, omit so reverse does one insert)
                for (int i = 0; i < count; i++) {
                    TestCaseRecord rec = doInsert(conn, cfg, ti);
                    if (rec == null) break;
                    appendRecord(outPath, rec);
                    deleteRow(conn, ti.sourceTable, rec.key, rec.row);
                    appendRecord(outPath, new TestCaseRecord(ti.sourceTable, "D", rec.key, rec.row, null, null));
                    totalDone += 2;
                }
                // U→U→U
                for (int i = 0; i < count; i++) {
                    if (pool.isEmpty()) break;
                    Map<String, Object> row = pool.remove(0);
                    Map<String, Object> key = extractKey(ti, row);
                    TestCaseRecord u1 = doUpdateOnRow(conn, cfg, ti, key, row, rnd);
                    if (u1 == null) break;
                    appendRecord(outPath, u1);
                    totalDone++;
                    TestCaseRecord u2 = doUpdateOnRow(conn, cfg, ti, key, u1.new_, rnd);
                    if (u2 == null) break;
                    appendRecord(outPath, u2);
                    totalDone++;
                    TestCaseRecord u3 = doUpdateOnRow(conn, cfg, ti, key, u2.new_, rnd);
                    if (u3 != null) {
                        appendRecord(outPath, u3);
                        totalDone++;
                    }
                }
                // U→U→D
                for (int i = 0; i < count; i++) {
                    if (pool.isEmpty()) break;
                    Map<String, Object> row = pool.remove(0);
                    Map<String, Object> key = extractKey(ti, row);
                    TestCaseRecord u1 = doUpdateOnRow(conn, cfg, ti, key, row, rnd);
                    if (u1 == null) break;
                    appendRecord(outPath, u1);
                    totalDone++;
                    TestCaseRecord u2 = doUpdateOnRow(conn, cfg, ti, key, u1.new_, rnd);
                    if (u2 != null) {
                        appendRecord(outPath, u2);
                        deleteRow(conn, ti.sourceTable, key, u2.new_);
                        appendRecord(outPath, new TestCaseRecord(ti.sourceTable, "D", key, u2.new_, null, null));
                        totalDone += 2;
                    }
                }
                // U→D→I
                for (int i = 0; i < count; i++) {
                    if (pool.isEmpty()) break;
                    Map<String, Object> row = pool.remove(0);
                    Map<String, Object> key = extractKey(ti, row);
                    TestCaseRecord uRec = doUpdateOnRow(conn, cfg, ti, key, row, rnd);
                    if (uRec == null) break;
                    appendRecord(outPath, uRec);
                    deleteRow(conn, ti.sourceTable, key, uRec.new_);
                    appendRecord(outPath, new TestCaseRecord(ti.sourceTable, "D", key, uRec.new_, null, null));
                    insertRowWithKey(conn, ti, key, templateRow);
                    Map<String, Object> newRow = new HashMap<String, Object>(templateRow);
                    newRow.putAll(key);
                    appendRecord(outPath, new TestCaseRecord(ti.sourceTable, "I", key, newRow, null, null));
                    totalDone += 3;
                }
                // U→D→D (only one D in journal — second delete is no-op, omit so reverse does one insert)
                for (int i = 0; i < count; i++) {
                    if (pool.isEmpty()) break;
                    Map<String, Object> row = pool.remove(0);
                    Map<String, Object> key = extractKey(ti, row);
                    TestCaseRecord uRec = doUpdateOnRow(conn, cfg, ti, key, row, rnd);
                    if (uRec == null) break;
                    appendRecord(outPath, uRec);
                    deleteRow(conn, ti.sourceTable, key, uRec.new_);
                    appendRecord(outPath, new TestCaseRecord(ti.sourceTable, "D", key, uRec.new_, null, null));
                    totalDone += 2;
                }
                // D→I→U
                for (int i = 0; i < count; i++) {
                    if (pool.isEmpty()) break;
                    Map<String, Object> row = pool.remove(0);
                    Map<String, Object> key = extractKey(ti, row);
                    deleteRow(conn, ti.sourceTable, key, row);
                    appendRecord(outPath, new TestCaseRecord(ti.sourceTable, "D", key, row, null, null));
                    totalDone++;
                    insertRowWithKey(conn, ti, key, templateRow);
                    Map<String, Object> newRow = new HashMap<String, Object>(templateRow);
                    newRow.putAll(key);
                    TestCaseRecord uRec = doUpdateOnRow(conn, cfg, ti, key, newRow, rnd);
                    if (uRec != null) {
                        appendRecord(outPath, new TestCaseRecord(ti.sourceTable, "I", key, newRow, null, null));
                        appendRecord(outPath, uRec);
                        totalDone += 2;
                    }
                }
                // D→I→D
                for (int i = 0; i < count; i++) {
                    if (pool.isEmpty()) break;
                    Map<String, Object> row = pool.remove(0);
                    Map<String, Object> key = extractKey(ti, row);
                    deleteRow(conn, ti.sourceTable, key, row);
                    appendRecord(outPath, new TestCaseRecord(ti.sourceTable, "D", key, row, null, null));
                    insertRowWithKey(conn, ti, key, templateRow);
                    Map<String, Object> newRow = new HashMap<String, Object>(templateRow);
                    newRow.putAll(key);
                    appendRecord(outPath, new TestCaseRecord(ti.sourceTable, "I", key, newRow, null, null));
                    deleteRow(conn, ti.sourceTable, key, newRow);
                    appendRecord(outPath, new TestCaseRecord(ti.sourceTable, "D", key, newRow, null, null));
                    totalDone += 3;
                }
                // D→I→I (second I = replace: delete then insert)
                for (int i = 0; i < count; i++) {
                    if (pool.isEmpty()) break;
                    Map<String, Object> row = pool.remove(0);
                    Map<String, Object> key = extractKey(ti, row);
                    deleteRow(conn, ti.sourceTable, key, row);
                    appendRecord(outPath, new TestCaseRecord(ti.sourceTable, "D", key, row, null, null));
                    insertRowWithKey(conn, ti, key, templateRow);
                    Map<String, Object> newRow = new HashMap<String, Object>(templateRow);
                    newRow.putAll(key);
                    appendRecord(outPath, new TestCaseRecord(ti.sourceTable, "I", key, newRow, null, null));
                    deleteRow(conn, ti.sourceTable, key, newRow);
                    insertRowWithKey(conn, ti, key, templateRow);
                    Map<String, Object> newRow2 = new HashMap<String, Object>(templateRow);
                    newRow2.putAll(key);
                    appendRecord(outPath, new TestCaseRecord(ti.sourceTable, "I", key, newRow2, null, null));
                    totalDone += 3;
                }
                // D→D→I (only one D in journal — second delete is no-op, omit so reverse does one insert per key)
                for (int i = 0; i < count; i++) {
                    if (pool.isEmpty()) break;
                    Map<String, Object> row = pool.remove(0);
                    Map<String, Object> key = extractKey(ti, row);
                    deleteRow(conn, ti.sourceTable, key, row);
                    appendRecord(outPath, new TestCaseRecord(ti.sourceTable, "D", key, row, null, null));
                    insertRowWithKey(conn, ti, key, templateRow);
                    Map<String, Object> newRow = new HashMap<String, Object>(templateRow);
                    newRow.putAll(key);
                    appendRecord(outPath, new TestCaseRecord(ti.sourceTable, "I", key, newRow, null, null));
                    totalDone += 3;
                }
            }
            System.out.println("Generated " + totalDone + " test cases (1/2/3-activity scenarios, N=" + count + " per scenario per table, " + tables.size() + " tables) -> " + outPath);
        }
    }

    private static TestCaseRecord doInsert(Connection conn, SyncConfig cfg, TableInfo ti) throws SQLException {
        Map<String, Object> row = fetchOneRow(conn, ti);
        if (row == null) {
            if (debug) System.err.println("[debug] doInsert " + ti.sourceTable + ": no row (table empty or query failed)");
            return null;
        }
        Map<String, Object> key = nextKey(conn, ti, row);
        if (key == null) {
            if (debug) System.err.println("[debug] doInsert " + ti.sourceTable + ": nextKey null (need single numeric key)");
            return null;
        }
        Map<String, Object> newRow = new HashMap<String, Object>(row);
        for (Map.Entry<String, Object> e : key.entrySet()) {
            newRow.put(e.getKey(), e.getValue());
        }
        insertRow(conn, ti, newRow);
        return new TestCaseRecord(ti.sourceTable, "I", key, newRow, null, null);
    }

    /** Extract key map from a full row using table's key columns. */
    private static Map<String, Object> extractKey(TableInfo ti, Map<String, Object> row) {
        Map<String, Object> key = new HashMap<String, Object>();
        for (String k : ti.keys) {
            Object v = row.get(k);
            if (v instanceof String) v = ((String) v).trim();
            key.put(k, v);
        }
        return key;
    }

    /** Fetch up to limit existing rows from the table (for scenarios that need an existing key). */
    private static List<Map<String, Object>> fetchExistingRows(Connection conn, TableInfo ti, int limit) {
        if (limit <= 0 || ti.keys.isEmpty()) return new ArrayList<Map<String, Object>>();
        StringBuilder cols = new StringBuilder();
        for (int i = 0; i < ti.columns.size(); i++) {
            if (i > 0) cols.append(", ");
            cols.append(ti.columns.get(i));
        }
        String orderBy = ti.keys.get(0);
        String sql = "SELECT FIRST " + limit + " " + cols + " FROM " + ti.sourceTable + " ORDER BY " + orderBy;
        List<Map<String, Object>> out = new ArrayList<Map<String, Object>>();
        try {
            PreparedStatement ps = conn.prepareStatement(sql);
            try {
                ResultSet rs = ps.executeQuery();
                try {
                    while (rs.next()) {
                        Map<String, Object> row = new HashMap<String, Object>();
                        for (int i = 0; i < ti.columns.size(); i++) {
                            row.put(ti.columns.get(i), rs.getObject(i + 1));
                        }
                        out.add(row);
                    }
                } finally {
                    rs.close();
                }
            } finally {
                ps.close();
            }
        } catch (SQLException e) {
            if (debug) System.err.println("[debug] fetchExistingRows " + ti.sourceTable + ": " + e.getMessage());
            return out;
        }
        return out;
    }

    /** True if we can safely update this column (produce a value Informix JDBC will accept). */
    private static boolean isUpdatableColumnType(String ddlType) {
        if (ddlType == null) return false;
        String u = ddlType.toUpperCase();
        if (u.startsWith("CHAR(") || u.startsWith("VARCHAR(") || u.startsWith("LVARCHAR(")
                || u.startsWith("NCHAR(") || u.startsWith("NVARCHAR(")) return true;
        if ("SMALLINT".equals(u) || "INTEGER".equals(u) || "SERIAL".equals(u)
                || "BIGINT".equals(u) || "INT8".equals(u) || "SERIAL8".equals(u) || "BIGSERIAL".equals(u))
            return true;
        if ("FLOAT".equals(u) || "SMALLFLOAT".equals(u) || u.startsWith("DECIMAL(")) return true;
        return false;
    }

    /** Prefix for string values we write when updating a column in test scenarios. Only SyncTestHarness creates this; Sync and MssqlApplier never construct it (they only pass through data from the delta table). If seen in production, the harness was run against the wrong DB. */
    private static final String TEST_UPDATE_STRING_PREFIX = "H_";

    /** Pattern for test-only values we write (u_ or H_ + digits), or truncated (single u/H). Used when reversing so we do not re-apply them. */
    private static final java.util.regex.Pattern TEST_MARKER_PATTERN = java.util.regex.Pattern.compile("^[uH]_\\d+$");

    private static boolean isTestMarkerValue(Object v) {
        if (!(v instanceof String)) return false;
        String s = ((String) v).trim();
        if ("u".equals(s) || "H".equals(s)) return true;
        return TEST_MARKER_PATTERN.matcher(s).matches();
    }

    /** Return a copy of the row with any test-marker string values (u_123, H_123, or lone u/H) replaced by empty string, so reversal does not re-apply them. */
    private static Map<String, Object> sanitizeTestMarkersFromRow(Map<String, Object> row) {
        if (row == null) return null;
        Map<String, Object> out = new HashMap<String, Object>();
        for (Map.Entry<String, Object> e : row.entrySet()) {
            Object v = e.getValue();
            if (isTestMarkerValue(v)) v = "";
            out.put(e.getKey(), v);
        }
        return out;
    }

    /** Produce a new value for an update that matches the column type (so Informix JDBC accepts it). */
    private static Object newValueForColumn(String ddlType, Object oldVal) {
        if (ddlType == null) return null;
        String u = ddlType.toUpperCase();
        if (u.startsWith("CHAR(") || u.startsWith("VARCHAR(") || u.startsWith("LVARCHAR(")
                || u.startsWith("NCHAR(") || u.startsWith("NVARCHAR("))
            return TEST_UPDATE_STRING_PREFIX + System.currentTimeMillis();
        if ("SMALLINT".equals(u) || "INTEGER".equals(u) || "SERIAL".equals(u)) {
            long v = oldVal instanceof Number ? ((Number) oldVal).longValue() + 1 : 1;
            return Integer.valueOf((int) v);
        }
        if ("BIGINT".equals(u) || "INT8".equals(u) || "SERIAL8".equals(u) || "BIGSERIAL".equals(u)) {
            long v = oldVal instanceof Number ? ((Number) oldVal).longValue() + 1 : 1;
            return Long.valueOf(v);
        }
        if ("FLOAT".equals(u) || "SMALLFLOAT".equals(u)) {
            double v = oldVal instanceof Number ? ((Number) oldVal).doubleValue() + 1.0 : 1.0;
            return Double.valueOf(v);
        }
        if (u.startsWith("DECIMAL(")) {
            BigDecimal v = oldVal instanceof BigDecimal ? ((BigDecimal) oldVal).add(BigDecimal.ONE)
                    : (oldVal instanceof Number ? BigDecimal.valueOf(((Number) oldVal).doubleValue()).add(BigDecimal.ONE) : BigDecimal.ONE);
            return v;
        }
        return null;
    }

    /** Coerce a value for Informix JDBC setObject (avoids "Input value is not valid"). */
    private static Object coerceValueForInformix(String ddlType, Object value) {
        if (value == null) return null;
        if (ddlType == null) return value;
        String u = ddlType.toUpperCase();
        if (value instanceof String) return ((String) value).trim();
        if ("SMALLINT".equals(u) || "INTEGER".equals(u) || "SERIAL".equals(u)) {
            if (value instanceof Number) return Integer.valueOf(((Number) value).intValue());
            return value;
        }
        if ("BIGINT".equals(u) || "INT8".equals(u) || "SERIAL8".equals(u) || "BIGSERIAL".equals(u)) {
            if (value instanceof Number) return Long.valueOf(((Number) value).longValue());
            return value;
        }
        if ("FLOAT".equals(u) || "SMALLFLOAT".equals(u)) {
            if (value instanceof Number) return Double.valueOf(((Number) value).doubleValue());
            return value;
        }
        if (u.startsWith("DECIMAL(")) {
            if (value instanceof BigDecimal) return value;
            if (value instanceof Number) return BigDecimal.valueOf(((Number) value).doubleValue());
            return value;
        }
        if (u.startsWith("CHAR(") || u.startsWith("VARCHAR(") || u.startsWith("LVARCHAR(")
                || u.startsWith("NCHAR(") || u.startsWith("NVARCHAR(")) {
            return value != null ? value.toString().trim() : null;
        }
        return value;
    }

    /** Return a copy of row with values coerced for Informix JDBC (for insert/update/reverse). */
    private static Map<String, Object> normalizeRowForInformix(Map<String, Object> row,
            Map<String, String> colNameToDdlType) {
        if (row == null || colNameToDdlType == null) return row;
        Map<String, Object> out = new HashMap<String, Object>();
        for (Map.Entry<String, Object> e : row.entrySet()) {
            String col = e.getKey();
            String ddl = colNameToDdlType.get(col);
            out.put(col, coerceValueForInformix(ddl, e.getValue()));
        }
        return out;
    }

    /** Perform one update on a given row (pick one non-key column, change value); returns U record. */
    private static TestCaseRecord doUpdateOnRow(Connection conn, SyncConfig cfg, TableInfo ti,
            Map<String, Object> key, Map<String, Object> row, Random rnd) throws SQLException {
        List<String> keys = cfg.getTableKeys(ti.sourceTable);
        if (keys.isEmpty()) return null;
        java.util.Set<String> keySet = new java.util.HashSet<String>();
        for (String k : keys) keySet.add(k.toLowerCase());
        java.util.Map<String, String> colToType = new HashMap<String, String>();
        for (InformixMeta.ColDdl c : ti.colDdl) colToType.put(c.colname, c.ddlType);
        List<String> dataCols = new ArrayList<String>();
        for (String c : row.keySet()) {
            if (keySet.contains(c.toLowerCase())) continue;
            if (isUpdatableColumnType(colToType.get(c))) dataCols.add(c);
        }
        if (dataCols.isEmpty()) return null;
        String col = dataCols.get(rnd.nextInt(dataCols.size()));
        String ddlType = colToType.get(col);
        Object oldVal = row.get(col);
        Object newVal = newValueForColumn(ddlType, oldVal);
        if (newVal == null) return null;
        Map<String, Object> newRow = new HashMap<String, Object>(row);
        newRow.put(col, newVal);
        updateRow(conn, ti.sourceTable, key, newRow, keys);
        return new TestCaseRecord(ti.sourceTable, "U", key, null, new HashMap<String, Object>(row), newRow);
    }

    /** Insert a row with the given key using template row for other columns. */
    private static void insertRowWithKey(Connection conn, TableInfo ti, Map<String, Object> key,
            Map<String, Object> templateRow) throws SQLException {
        Map<String, Object> newRow = new HashMap<String, Object>(templateRow);
        for (Map.Entry<String, Object> e : key.entrySet()) {
            newRow.put(e.getKey(), e.getValue());
        }
        insertRow(conn, ti, newRow);
    }

    private static Map<String, Object> fetchOneRow(Connection conn, TableInfo ti) {
        StringBuilder cols = new StringBuilder();
        for (int i = 0; i < ti.columns.size(); i++) {
            if (i > 0) cols.append(", ");
            cols.append(ti.columns.get(i));
        }
        String sql = "SELECT FIRST 1 " + cols + " FROM " + ti.sourceTable;
        try {
            PreparedStatement ps = conn.prepareStatement(sql);
            try {
                ResultSet rs = ps.executeQuery();
                try {
                    if (!rs.next()) return null;
                    Map<String, Object> row = new HashMap<String, Object>();
                    for (int i = 0; i < ti.columns.size(); i++) {
                        row.put(ti.columns.get(i), rs.getObject(i + 1));
                    }
                    return row;
                } finally {
                    rs.close();
                }
            } finally {
                ps.close();
            }
        } catch (SQLException e) {
            return null;
        }
    }

    private static Map<String, Object> nextKey(Connection conn, TableInfo ti, Map<String, Object> templateRow) {
        if (ti.keys.size() != 1) return null; // only single-column key for simple impl
        String keyCol = ti.keys.get(0);
        Object v = templateRow.get(keyCol);
        if (v == null) return null;
        if (v instanceof Number) {
            long next = ((Number) v).longValue() + 1;
            String sql = "SELECT MAX(" + keyCol + ") FROM " + ti.sourceTable;
            try {
                PreparedStatement ps = conn.prepareStatement(sql);
                try {
                    ResultSet rs = ps.executeQuery();
                    try {
                        if (rs.next() && rs.getObject(1) != null) {
                            next = ((Number) rs.getObject(1)).longValue() + 1;
                        }
                    } finally {
                        rs.close();
                    }
                } finally {
                    ps.close();
                }
            } catch (SQLException e) {
                return null;
            }
            Map<String, Object> key = new HashMap<String, Object>();
            key.put(keyCol, next);
            return key;
        }
        return null;
    }

    private static void insertRow(Connection conn, TableInfo ti, Map<String, Object> row) throws SQLException {
        Map<String, String> colToType = new HashMap<String, String>();
        for (InformixMeta.ColDdl c : ti.colDdl) colToType.put(c.colname, c.ddlType);
        Map<String, Object> safeRow = normalizeRowForInformix(row, colToType);
        StringBuilder cols = new StringBuilder();
        StringBuilder placeholders = new StringBuilder();
        for (int i = 0; i < ti.columns.size(); i++) {
            if (i > 0) { cols.append(", "); placeholders.append(", "); }
            cols.append(ti.columns.get(i));
            placeholders.append("?");
        }
        String sql = "INSERT INTO " + ti.sourceTable + " (" + cols + ") VALUES (" + placeholders + ")";
        PreparedStatement ps = conn.prepareStatement(sql);
        try {
            for (int i = 0; i < ti.columns.size(); i++) {
                ps.setObject(i + 1, safeRow.get(ti.columns.get(i)));
            }
            ps.executeUpdate();
        } finally {
            ps.close();
        }
    }

    private static TestCaseRecord doDelete(Connection conn, List<TestCaseRecord> inserted, Random rnd) {
        if (inserted.isEmpty()) return null;
        TestCaseRecord rec = inserted.remove(rnd.nextInt(inserted.size()));
        if (!"I".equals(rec.op)) return null;
        deleteRow(conn, rec.table, rec.key, rec.row);
        return new TestCaseRecord(rec.table, "D", rec.key, rec.row, null, null);
    }

    /** Returns the number of rows deleted (0 if row was already absent). */
    private static int deleteRow(Connection conn, String table, Map<String, Object> key, Map<String, Object> row) {
        List<String> keyCols = new ArrayList<String>(key.keySet());
        StringBuilder where = new StringBuilder();
        for (int i = 0; i < keyCols.size(); i++) {
            if (i > 0) where.append(" AND ");
            where.append(keyCols.get(i)).append(" = ?");
        }
        String sql = "DELETE FROM " + table + " WHERE " + where;
        try {
            PreparedStatement ps = conn.prepareStatement(sql);
            try {
                for (int i = 0; i < keyCols.size(); i++) {
                    ps.setObject(i + 1, key.get(keyCols.get(i)));
                }
                return ps.executeUpdate();
            } finally {
                ps.close();
            }
        } catch (SQLException e) {
            throw new RuntimeException(e);
        }
    }

    private static TestCaseRecord doUpdate(Connection conn, SyncConfig cfg, List<TestCaseRecord> inserted, Random rnd) throws SQLException {
        if (inserted.isEmpty()) return null;
        TestCaseRecord rec = inserted.get(rnd.nextInt(inserted.size()));
        if (!"I".equals(rec.op)) return null;
        List<String> keys = cfg.getTableKeys(rec.table);
        if (keys.isEmpty()) return null;
        Map<String, String> colToType = new HashMap<String, String>();
        for (InformixMeta.ColDdl c : InformixMeta.getTableColumnsDdl(conn, rec.table)) {
            colToType.put(c.colname, c.ddlType);
        }
        java.util.Set<String> keySet = new java.util.HashSet<String>();
        for (String k : keys) keySet.add(k.toLowerCase());
        List<String> dataCols = new ArrayList<String>();
        for (String c : rec.row.keySet()) {
            if (!keySet.contains(c.toLowerCase()) && isUpdatableColumnType(colToType.get(c))) dataCols.add(c);
        }
        if (dataCols.isEmpty()) return null;
        String col = dataCols.get(rnd.nextInt(dataCols.size()));
        Object newVal = newValueForColumn(colToType.get(col), rec.row.get(col));
        if (newVal == null) return null;
        Map<String, Object> newRow = new HashMap<String, Object>(rec.row);
        newRow.put(col, newVal);
        Map<String, Object> normKey = normalizeRowForInformix(rec.key, colToType);
        Map<String, Object> normNewRow = normalizeRowForInformix(newRow, colToType);
        updateRow(conn, rec.table, normKey, normNewRow, keys);
        TestCaseRecord uRec = new TestCaseRecord(rec.table, "U", rec.key, null, new HashMap<String, Object>(rec.row), newRow);
        rec.row = newRow;
        return uRec;
    }

    private static void updateRow(Connection conn, String table, Map<String, Object> key,
                                  Map<String, Object> newRow, List<String> keyCols) {
        java.util.Set<String> keySet = new java.util.HashSet<String>();
        for (String k : keyCols) keySet.add(k.toLowerCase());
        StringBuilder set = new StringBuilder();
        List<String> setCols = new ArrayList<String>();
        for (String c : newRow.keySet()) {
            if (!keySet.contains(c.toLowerCase())) {
                if (set.length() > 0) set.append(", ");
                set.append(c).append(" = ?");
                setCols.add(c);
            }
        }
        if (setCols.isEmpty()) return;
        StringBuilder where = new StringBuilder();
        for (int i = 0; i < keyCols.size(); i++) {
            if (i > 0) where.append(" AND ");
            where.append(keyCols.get(i)).append(" = ?");
        }
        String sql = "UPDATE " + table + " SET " + set + " WHERE " + where;
        try {
            PreparedStatement ps = conn.prepareStatement(sql);
            try {
                int idx = 1;
                for (String c : setCols) ps.setObject(idx++, newRow.get(c));
                for (String k : keyCols) ps.setObject(idx++, key.get(k));
                ps.executeUpdate();
            } finally {
                ps.close();
            }
        } catch (SQLException e) {
            throw new RuntimeException(e);
        }
    }

    // ---------- Verify ----------

    /** Stable string for (table, key) so we can collapse journal to last state per key. */
    private static String recordKey(String table, Map<String, Object> key) {
        if (key == null || key.isEmpty()) return table + "|";
        Map<String, Object> sorted = new java.util.TreeMap<String, Object>(key);
        return table + "|" + sorted.toString();
    }

    static void verify(SyncConfig cfg, Path journalPath) throws Exception {
        List<TestCaseRecord> records = loadJournal(journalPath);
        if (records.isEmpty()) {
            System.out.println("No records in " + journalPath + "; nothing to verify.");
            return;
        }
        Map<String, TableMeta> meta = buildTargetMeta(cfg, records);
        if (meta.isEmpty()) {
            if (debug) System.err.println("[debug] Informix meta empty; trying journal-only meta.");
            meta = buildTargetMetaFromJournal(cfg, records);
        }
        if (meta.isEmpty()) {
            System.err.println("Could not build table metadata for target. Check: (1) config has [Tables] and per-table Keys or Informix has PKs, (2) --database has [Source] if using Informix for meta. Use --debug for details.");
            return;
        }
        if (debug) System.err.println("[debug] Built meta for tables: " + meta.keySet());

        // Collapse to final state per (table, key): target has applied all ops in delta order;
        // journal order matches generate order which matches delta order, so last op per key = final state.
        Map<String, TestCaseRecord> finalStateByKey = new HashMap<String, TestCaseRecord>();
        for (TestCaseRecord r : records) {
            if (r.table == null || r.key == null) continue;
            String keyStr = recordKey(r.table, r.key);
            finalStateByKey.put(keyStr, r);
        }

        try (Connection conn = Connections.openMssql(cfg)) {
            String schema = cfg.getDestSchema();
            int ok = 0;
            int fail = 0;
            for (Map.Entry<String, TestCaseRecord> e : finalStateByKey.entrySet()) {
                TestCaseRecord r = e.getValue();
                TableMeta m = meta.get(r.table);
                if (m == null) {
                    System.err.println("Skip: no meta for table " + r.table + (debug ? " (table not in [Tables])" : ""));
                    fail++;
                    continue;
                }
                boolean pass = checkOne(conn, schema, m.destTable, m.destKeys, m.keys, m.destDataColumnNames, m.dataColumnNames, r);
                if (pass) {
                    ok++;
                    if (debug) System.err.println("[debug] ok " + r.table + " key=" + r.key);
                } else {
                    fail++;
                }
            }
            System.out.println("Verify " + journalPath + ": " + ok + " ok, " + fail + " failed (by final state per key).");
            if (fail > 0) {
                System.err.println("Hint: run sync after generate, then verify. Use DEBUG=1 (make) or --debug (mvn) for details.");
                System.exit(1);
            }
        }
    }

    private static Map<String, TableMeta> buildTargetMeta(SyncConfig cfg, List<TestCaseRecord> records) {
        try (Connection conn = Connections.openInformix(cfg)) {
            Map<String, TableMeta> out = new HashMap<String, TableMeta>();
            for (TestCaseRecord r : records) {
                if (out.containsKey(r.table)) continue;
                List<String> keys = cfg.getTableKeys(r.table);
                if (keys.isEmpty()) {
                    try {
                        keys = InformixMeta.getPrimaryKeyColumns(conn, r.table);
                    } catch (SQLException e) {
                        if (debug) System.err.println("[debug] " + r.table + ": no Keys in config, Informix PK failed: " + e.getMessage());
                        continue;
                    }
                }
                if (keys.isEmpty()) {
                    if (debug) System.err.println("[debug] " + r.table + ": no primary key (config Keys empty and Informix has no PK)");
                    continue;
                }
                IniReader.TableMapping tm = null;
                for (IniReader.TableMapping t : cfg.getTables()) {
                    if (t.sourceTable.equals(r.table)) { tm = t; break; }
                }
                if (tm == null) {
                    if (debug) System.err.println("[debug] " + r.table + ": not in [Tables]");
                    continue;
                }
                try {
                    String deltaTable = cfg.getDeltaTableName(r.table);
                    Set<String> deltaCols = KeyColumns.deltaColumnSet(cfg, keys);
                    InformixMeta.ColumnMeta colMeta = InformixMeta.getDeltaTableColumns(conn, deltaTable, deltaCols);
                    Set<String> excluded = cfg.getTableExcludedColumns(r.table);
                    Map<String, String> colMap = cfg.getTableColumnMapping(r.table);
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
                    List<String> oldKeyCols = KeyColumns.oldKeyColumns(keys);
                    Map<String, String> nullDefs = cfg.getTableNullDefaults(r.table);
                    out.put(r.table, new TableMeta(tm.destTable, colMeta.allColumnNames, dataCols, destDataCols, keys, destKeys, oldKeyCols, nullDefs, deltaTable));
                } catch (SQLException e) {
                    if (debug) System.err.println("[debug] " + r.table + ": getDeltaTableColumns failed: " + e.getMessage());
                }
            }
            return out;
        } catch (Exception e) {
            System.err.println("Build meta from Informix failed: " + e.getMessage());
            if (debug) e.printStackTrace();
            return new HashMap<String, TableMeta>();
        }
    }

    /** Build table metadata from journal + config only (no Informix). Use when verify runs without source DB. */
    private static Map<String, TableMeta> buildTargetMetaFromJournal(SyncConfig cfg, List<TestCaseRecord> records) {
        Map<String, TableMeta> out = new HashMap<String, TableMeta>();
        for (TestCaseRecord r : records) {
            if (out.containsKey(r.table)) continue;
            IniReader.TableMapping tm = null;
            for (IniReader.TableMapping t : cfg.getTables()) {
                if (t.sourceTable.equals(r.table)) { tm = t; break; }
            }
            if (tm == null) {
                if (debug) System.err.println("[debug] " + r.table + ": not in [Tables] (journal fallback)");
                continue;
            }
            List<String> keys = cfg.getTableKeys(r.table);
            if (keys.isEmpty() && r.key != null) {
                keys = new ArrayList<String>(r.key.keySet());
            }
            if (keys.isEmpty()) {
                if (debug) System.err.println("[debug] " + r.table + ": no keys (config Keys empty and record.key null)");
                continue;
            }
            Map<String, Object> row = r.row != null ? r.row : (r.new_ != null ? r.new_ : r.old);
            if (row == null) {
                if (debug) System.err.println("[debug] " + r.table + ": no row/new/old in record");
                continue;
            }
            java.util.Set<String> keySet = new java.util.HashSet<String>();
            for (String k : keys) keySet.add(k.toLowerCase());
            List<String> dataCols = new ArrayList<String>();
            for (String c : row.keySet()) {
                if (!keySet.contains(c != null ? c.toLowerCase() : "")) dataCols.add(c);
            }
            Set<String> excluded = cfg.getTableExcludedColumns(r.table);
            Map<String, String> colMap = cfg.getTableColumnMapping(r.table);
            List<String> dataColsFiltered = new ArrayList<String>();
            List<String> destDataCols = new ArrayList<String>();
            for (String c : dataCols) {
                if (excluded.contains(c != null ? c.toLowerCase() : "")) continue;
                dataColsFiltered.add(c);
                String dest = colMap.get(c != null ? c.toLowerCase() : "");
                destDataCols.add(dest != null ? dest : c);
            }
            List<String> destKeys = new ArrayList<String>();
            for (String k : keys) {
                String dk = colMap.get(k.toLowerCase());
                destKeys.add(dk != null ? dk : k);
            }
            List<String> oldKeyCols = KeyColumns.oldKeyColumns(keys);
            List<String> allCols = new ArrayList<String>(keys);
            allCols.addAll(dataColsFiltered);
            Map<String, String> nullDefs = cfg.getTableNullDefaults(r.table);
            out.put(r.table, new TableMeta(tm.destTable, allCols, dataColsFiltered, destDataCols, keys, destKeys, oldKeyCols, nullDefs, cfg.getDeltaTableName(r.table)));
        }
        return out;
    }

    private static boolean checkOne(Connection conn, String schema, String destTable,
                                    List<String> destKeys, List<String> sourceKeys, List<String> destDataColumns, List<String> sourceDataColumns, TestCaseRecord r) throws SQLException {
        List<Object> keyVals = new ArrayList<Object>();
        for (String k : sourceKeys) keyVals.add(r.key != null ? r.key.get(k) : null);
        Map<String, Object> expected = r.getExpectedRowForVerify();
        if (expected == null) {
            return !rowExists(conn, schema, destTable, destKeys, keyVals);
        }
        Map<String, Object> actual = selectByKey(conn, schema, destTable, destDataColumns, destKeys, keyVals);
        if (actual == null) {
            System.err.println("Missing row: " + r.table + " key=" + r.key);
            return false;
        }
        for (int i = 0; i < sourceDataColumns.size(); i++) {
            String srcCol = sourceDataColumns.get(i);
            String destCol = destDataColumns.get(i);
            Object exp = expected.get(srcCol);
            Object act = actual.get(destCol);
            if (valuesEqual(exp, act)) continue;
            System.err.println("Mismatch " + r.table + " " + srcCol + " (dest " + destCol + "): expected " + exp + " got " + act);
            return false;
        }
        return true;
    }

    /** Compare expected vs actual: nulls equal, equals() match, numerics equal as numbers, strings equal after trim (source CHAR-padded vs dest trimmed), or dest truncated (expected starts with actual). */
    private static boolean valuesEqual(Object exp, Object act) {
        if (exp == null && act == null) return true;
        if (exp == null || act == null) return false;
        if (exp.equals(act)) return true;
        if (exp instanceof Number && act instanceof Number) {
            double a = ((Number) exp).doubleValue();
            double b = ((Number) act).doubleValue();
            return Double.compare(a, b) == 0;
        }
        String sexp = exp.toString().trim();
        String sact = act.toString().trim();
        if (sexp.equals(sact)) return true;
        if (sexp.isEmpty() && sact.isEmpty()) return true;
        if (sact.length() < sexp.length() && sexp.startsWith(sact)) return true;
        return false;
    }

    /** Normalize key value for binding: whole-number Double/Float -> Long so it matches int/bigint columns. */
    private static Object normalizeKeyValue(Object v) {
        if (v instanceof Number) {
            Number n = (Number) v;
            double d = n.doubleValue();
            if (d == (long) d) return Long.valueOf((long) d);
        }
        return v;
    }

    private static boolean rowExists(Connection conn, String schema, String destTable,
                                    List<String> destKeyCols, List<Object> keyVals) throws SQLException {
        StringBuilder where = new StringBuilder();
        for (int i = 0; i < destKeyCols.size(); i++) {
            if (i > 0) where.append(" AND ");
            where.append("[").append(destKeyCols.get(i)).append("] = ?");
        }
        String sql = "SELECT 1 FROM [" + schema + "].[" + destTable + "] WHERE " + where;
        PreparedStatement ps = conn.prepareStatement(sql);
        try {
            for (int i = 0; i < keyVals.size(); i++) {
                ps.setObject(i + 1, normalizeKeyValue(keyVals.get(i)));
            }
            ResultSet rs = ps.executeQuery();
            try {
                return rs.next();
            } finally {
                rs.close();
            }
        } finally {
            ps.close();
        }
    }

    private static Map<String, Object> selectByKey(Connection conn, String schema, String destTable,
                                                   List<String> destDataColumns, List<String> destKeyCols, List<Object> keyVals) throws SQLException {
        StringBuilder cols = new StringBuilder();
        for (int i = 0; i < destDataColumns.size(); i++) {
            if (i > 0) cols.append(", ");
            cols.append("[").append(destDataColumns.get(i)).append("]");
        }
        StringBuilder where = new StringBuilder();
        for (int i = 0; i < destKeyCols.size(); i++) {
            if (i > 0) where.append(" AND ");
            where.append("[").append(destKeyCols.get(i)).append("] = ?");
        }
        String sql = "SELECT " + cols + " FROM [" + schema + "].[" + destTable + "] WHERE " + where;
        PreparedStatement ps = conn.prepareStatement(sql);
        try {
            for (int i = 0; i < keyVals.size(); i++) {
                ps.setObject(i + 1, normalizeKeyValue(keyVals.get(i)));
            }
            ResultSet rs = ps.executeQuery();
            try {
                if (!rs.next()) return null;
                Map<String, Object> row = new HashMap<String, Object>();
                for (int i = 0; i < destDataColumns.size(); i++) {
                    row.put(destDataColumns.get(i), rs.getObject(i + 1));
                }
                return row;
            } finally {
                rs.close();
            }
        } finally {
            ps.close();
        }
    }

    // ---------- Reverse ----------

    static void reverse(SyncConfig cfg, Path journalPath, Path outPath) throws Exception {
        List<TestCaseRecord> records = loadJournal(journalPath);
        if (records.isEmpty()) {
            System.out.println("No records in " + journalPath);
            return;
        }
        if (Files.exists(outPath)) Files.delete(outPath);

        List<TestCaseRecord> reverseRecords = new ArrayList<TestCaseRecord>();
        try (Connection conn = Connections.openInformix(cfg)) {
            for (int i = records.size() - 1; i >= 0; i--) {
                TestCaseRecord r = records.get(i);
                TestCaseRecord rev = applyReverse(conn, cfg, r);
                if (rev != null) {
                    reverseRecords.add(rev);
                    appendRecord(outPath, rev);
                }
            }
        }
        System.out.println("Reversed " + records.size() + " operations -> " + outPath + " (" + reverseRecords.size() + " records).");
    }

    private static TestCaseRecord applyReverse(Connection conn, SyncConfig cfg, TestCaseRecord r) throws SQLException {
        List<String> keys = cfg.getTableKeys(r.table);
        if (keys.isEmpty()) {
            try {
                keys = InformixMeta.getPrimaryKeyColumns(conn, r.table);
            } catch (SQLException e) { return null; }
        }
        if (keys.isEmpty()) return null;

        Map<String, String> colToType = new HashMap<String, String>();
        try {
            for (InformixMeta.ColDdl c : InformixMeta.getTableColumnsDdl(conn, r.table)) {
                colToType.put(c.colname, c.ddlType);
            }
        } catch (SQLException e) {
            return null;
        }
        Map<String, Object> normKey = new HashMap<String, Object>();
        for (String k : keys) {
            Object v = r.key != null ? r.key.get(k) : null;
            normKey.put(k, coerceValueForInformix(colToType.get(k), v));
        }

        if (r.isInsert()) {
            int deleted = deleteRow(conn, r.table, normKey, r.row);
            if (deleted == 0) return null;
            return new TestCaseRecord(r.table, "D", r.key, r.row, null, null);
        }
        if (r.isDelete()) {
            Map<String, Object> rowToInsert = sanitizeTestMarkersFromRow(r.row);
            insertRowByTableInfo(conn, r.table, rowToInsert, cfg, keys);
            return new TestCaseRecord(r.table, "I", r.key, r.row, null, null);
        }
        if (r.isUpdate()) {
            Map<String, Object> oldSanitized = sanitizeTestMarkersFromRow(r.old);
            Map<String, Object> normOld = normalizeRowForInformix(oldSanitized, colToType);
            updateRow(conn, r.table, normKey, normOld, keys);
            return new TestCaseRecord(r.table, "U", r.key, null, r.new_, r.old);
        }
        return null;
    }

    private static void insertRowByTableInfo(Connection conn, String sourceTable, Map<String, Object> row,
                                            SyncConfig cfg, List<String> keys) throws SQLException {
        List<InformixMeta.ColDdl> colDdl = InformixMeta.getTableColumnsDdl(conn, sourceTable);
        List<String> columns = new ArrayList<String>();
        for (InformixMeta.ColDdl c : colDdl) columns.add(c.colname);
        TableInfo ti = new TableInfo(sourceTable, null, keys, columns, colDdl);
        insertRow(conn, ti, row);
    }

    // ---------- Dump keys (vet primary keys from Informix) ----------

    /** Print Keys = ... for each table from Informix (PK or first unique). Compare with static.ini and vet. */
    static void dumpKeys(SyncConfig cfg) throws Exception {
        try (Connection conn = Connections.openInformix(cfg)) {
            for (IniReader.TableMapping tm : cfg.getTables()) {
                List<String> keys = null;
                try {
                    keys = InformixMeta.getPrimaryKeyColumns(conn, tm.sourceTable);
                } catch (SQLException e) {
                    if (debug) System.err.println("[debug] " + tm.sourceTable + " PK: " + e.getMessage());
                }
                if (keys == null || keys.isEmpty()) {
                    try {
                        keys = InformixMeta.getFirstUniqueKeyColumns(conn, tm.sourceTable);
                    } catch (SQLException e) {
                        if (debug) System.err.println("[debug] " + tm.sourceTable + " unique: " + e.getMessage());
                    }
                }
                if (keys == null) keys = new ArrayList<String>();
                StringBuilder sb = new StringBuilder();
                for (int i = 0; i < keys.size(); i++) {
                    if (i > 0) sb.append(", ");
                    sb.append(keys.get(i));
                }
                System.out.println("[" + tm.sourceTable + "]");
                System.out.println("Keys = " + (sb.length() > 0 ? sb.toString() : ""));
                System.out.println();
            }
        }
    }
}
