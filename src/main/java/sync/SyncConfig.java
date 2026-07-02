package sync;

import java.io.IOException;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;

/**
 * Loads config: either one INI file (static + database together) or two files
 * (static.ini for tables/delta/type mapping, database.ini for [Source]/[Destination] credentials).
 */
public final class SyncConfig {

    private final Map<String, Map<String, String>> ini;

    /** Single file: use for everything (backward compatible). */
    public SyncConfig(Path iniPath) throws IOException {
        this.ini = IniReader.load(iniPath);
    }

    /** Two files: static (tables, delta, type mapping) + database (Source/Destination credentials). Database overrides. */
    public SyncConfig(Path staticPath, Path databasePath) throws IOException {
        Map<String, Map<String, String>> base = IniReader.load(staticPath);
        Map<String, Map<String, String>> db = IniReader.load(databasePath);
        this.ini = IniReader.merge(copyIni(base), db);
    }

    private static Map<String, Map<String, String>> copyIni(Map<String, Map<String, String>> src) {
        Map<String, Map<String, String>> out = new HashMap<String, Map<String, String>>();
        for (Map.Entry<String, Map<String, String>> e : src.entrySet()) {
            out.put(e.getKey(), new HashMap<String, String>(e.getValue()));
        }
        return out;
    }

    public String getSourceHost() { return IniReader.get(ini, "Source", "Host", ""); }
    public String getSourcePort() { return IniReader.get(ini, "Source", "Port", "1533"); }
    public String getSourceDatabase() { return IniReader.get(ini, "Source", "Database", ""); }
    public String getSourceServer() { return IniReader.get(ini, "Source", "Server", ""); }
    public String getSourceUser() { return IniReader.get(ini, "Source", "User", ""); }
    public String getSourcePassword() { return IniReader.get(ini, "Source", "Password", ""); }

    public String getDestHost() { return IniReader.get(ini, "Destination", "Host", ""); }
    public String getDestPort() { return IniReader.get(ini, "Destination", "Port", "1433"); }
    public String getDestDatabase() { return IniReader.get(ini, "Destination", "Database", ""); }
    public String getDestSchema() { return IniReader.get(ini, "Destination", "Schema", "dbo"); }
    public String getDestUser() { return IniReader.get(ini, "Destination", "User", ""); }
    public String getDestPassword() { return IniReader.get(ini, "Destination", "Password", ""); }

    public String getDeltaSeq() { return IniReader.get(ini, "Delta", "SequenceColumn", "delta_seq"); }
    public String getDeltaCreated() { return IniReader.get(ini, "Delta", "CreatedColumn", "delta_created"); }
    public String getDeltaStatus() { return IniReader.get(ini, "Delta", "StatusColumn", "delta_status"); }
    public String getDeltaAttempted() { return IniReader.get(ini, "Delta", "AttemptedColumn", "delta_attempted"); }
    public String getDeltaOp() { return IniReader.get(ini, "Delta", "OperationColumn", "delta_op"); }
    public String getDeltaSequenceName() { return IniReader.get(ini, "Delta", "SequenceName", "static_sync_seq"); }
    /** @deprecated Delta tables use fixed prefix {@code trgdlt_}; kept for config compatibility only. */
    public String getDeltaTableSuffix() { return IniReader.get(ini, "Delta", "DeltaTableSuffix", "_delta"); }
    /**
     * Optional tag associating this config's triggers/delta tables with one destination (e.g. sql, kafka).
     * Delta table = {@code trgdlt_FeedTag_source} (or {@code trgdlt_source} when unset).
     * Trigger = {@code tr_FeedTag_source_kind} (kind = ins, upd, del).
     * Use separate config files per destination with different FeedTag (and ideally separate SequenceName).
     */
    public String getDeltaFeedTag() {
        String v = IniReader.get(ini, "Delta", "FeedTag", "");
        if (v == null) return "";
        v = v.trim();
        if (v.isEmpty()) return "";
        if (!v.matches("[A-Za-z0-9_]+")) {
            throw new IllegalArgumentException("[Delta] FeedTag must be alphanumeric/underscore: " + v);
        }
        return v;
    }
    /** Informix delta table for a source table: trgdlt_{FeedTag_}sourceTable. */
    public String getDeltaTableName(String sourceTable) {
        String tag = getDeltaFeedTag();
        if (tag.isEmpty()) return "trgdlt_" + sourceTable;
        return "trgdlt_" + tag + "_" + sourceTable;
    }
    /** Trigger on base table: tr_{FeedTag_}sourceTable_{kind} (kind = ins, upd, del). */
    public String getTriggerName(String sourceTable, String kind) {
        String tag = getDeltaFeedTag();
        if (tag.isEmpty()) return "tr_" + sourceTable + "_" + kind;
        return "tr_" + tag + "_" + sourceTable + "_" + kind;
    }
    /** Purge applied rows from delta tables after this many minutes (0 = delete immediately). */
    public int getPurgeAfterMinutes() {
        String v = IniReader.get(ini, "Delta", "PurgeAfter", "0");
        try { return Math.max(0, Integer.parseInt(v.trim())); } catch (NumberFormatException e) { return 0; }
    }
    /** DBSPACE for CREATE TABLE/INDEX (e.g. mydbspace). If set, appends " in <dbspace>" to DDL. Empty = default dbspace. */
    public String getDbspace() { return IniReader.get(ini, "Delta", "Dbspace", ""); }
    /** Minimum sequence to apply (bootstrap). Only rows with seq > this are applied. 0 = no lower bound. */
    public long getBootstrapMinSeq() {
        String v = IniReader.get(ini, "Delta", "BootstrapMinSeq", "0");
        try { return Math.max(0, Long.parseLong(v.trim())); } catch (NumberFormatException e) { return 0; }
    }
    /** Checkpoint to status table every N applied rows. 0 = disabled. */
    public int getCheckpointIntervalRows() {
        String v = IniReader.get(ini, "Delta", "CheckpointIntervalRows", "100");
        try { return Math.max(0, Integer.parseInt(v.trim())); } catch (NumberFormatException e) { return 100; }
    }
    /** Status table for checkpoint (e.g. sus_static_update_status). Empty = do not checkpoint to DB. */
    public String getStatusTable() { return IniReader.get(ini, "Delta", "StatusTable", ""); }
    /**
     * Number of pending delta rows to prefetch from Informix per batch (full row data, global seq order).
     * 0 = fetch one row at a time (legacy find-next + fetch). Typical values: 100–2000.
     */
    public int getPrefetchCount() {
        String v = IniReader.get(ini, "Delta", "PrefetchCount", "0");
        try { return Math.max(0, Integer.parseInt(v.trim())); } catch (NumberFormatException e) { return 0; }
    }

    /** [Logs] updates = path. Fixed-interval summary; empty = no updates log. */
    public String getLogUpdates() { return IniReader.get(ini, "Logs", "updates", ""); }
    /** [Logs] errors = path. Every error with timestamp; empty = stderr only. */
    public String getLogErrors() { return IniReader.get(ini, "Logs", "errors", ""); }
    /** [Logs] debug = path. Milestone-level with ms timestamp and elapsed; empty = no debug log. */
    public String getLogDebug() { return IniReader.get(ini, "Logs", "debug", ""); }
    /** [Logs] updates_interval_seconds. How often to write updates summary. Default 60. */
    public int getLogUpdatesIntervalSeconds() {
        String v = IniReader.get(ini, "Logs", "updates_interval_seconds", "60");
        try { return Math.max(1, Integer.parseInt(v.trim())); } catch (NumberFormatException e) { return 60; }
    }
    /** [Status] file = path for watgaanaan. Empty = do not write status file. */
    public String getStatusFile() { return IniReader.get(ini, "Status", "file", ""); }
    /** [Status] interval_seconds. How often to write status file. Default 30. */
    public int getStatusIntervalSeconds() {
        String v = IniReader.get(ini, "Status", "interval_seconds", "30");
        try { return Math.max(1, Integer.parseInt(v.trim())); } catch (NumberFormatException e) { return 30; }
    }
    /** [Quarantine] file = path. Append rows when defensive delete count != 0 and != 1. Empty = no quarantine file. */
    public String getQuarantineFile() { return IniReader.get(ini, "Quarantine", "file", ""); }

    public List<IniReader.TableMapping> getTables() {
        return IniReader.getTables(ini);
    }

    /** Primary key columns for a source table (from [TableName] Keys = a,b,c). */
    public List<String> getTableKeys(String sourceTable) {
        String keys = IniReader.get(ini, sourceTable, "Keys", "");
        List<String> out = new ArrayList<String>();
        if (keys.isEmpty()) return out;
        for (String k : keys.split(",")) {
            String t = k.trim().toLowerCase();
            if (!t.isEmpty()) out.add(t);
        }
        return out;
    }

    /**
     * Source columns to exclude from sync (don't take to target).
     * Any line in the table section with key = source column and value empty means exclude.
     */
    public Set<String> getTableExcludedColumns(String sourceTable) {
        Set<String> out = new HashSet<String>();
        Map<String, String> sec = ini.get(sourceTable);
        if (sec == null) return out;
        for (Map.Entry<String, String> e : sec.entrySet()) {
            if ("keys".equalsIgnoreCase(e.getKey())) continue;
            String key = e.getKey().trim().toLowerCase();
            if (key.isEmpty()) continue;
            String val = e.getValue();
            if (val == null || val.trim().isEmpty()) out.add(key);
        }
        return out;
    }

    /**
     * Source column -> destination column name. If not in map, dest = source.
     * From lines: source_col = dest_col  or  source_col = dest_col NULL:''  or  source_col =  (excluded, not in mapping).
     */
    public Map<String, String> getTableColumnMapping(String sourceTable) {
        Map<String, String> out = new HashMap<String, String>();
        Map<String, String> sec = ini.get(sourceTable);
        if (sec == null) return out;
        for (Map.Entry<String, String> e : sec.entrySet()) {
            if ("keys".equalsIgnoreCase(e.getKey())) continue;
            String src = e.getKey().trim().toLowerCase();
            if (src.isEmpty()) continue;
            String val = e.getValue();
            if (val == null || val.trim().isEmpty()) continue;
            String dest = parseColumnValue(val, out, src, null);
            if (dest != null) out.put(src, dest);
        }
        return out;
    }

    /**
     * Null replacement: source column -> default literal (from NULL:'' or NULL:0 etc. at end of line).
     */
    public Map<String, String> getTableNullDefaults(String sourceTable) {
        Map<String, String> out = new HashMap<String, String>();
        Map<String, String> sec = ini.get(sourceTable);
        if (sec == null) return out;
        for (Map.Entry<String, String> e : sec.entrySet()) {
            if ("keys".equalsIgnoreCase(e.getKey())) continue;
            String src = e.getKey().trim().toLowerCase();
            if (src.isEmpty()) continue;
            String val = e.getValue();
            if (val == null || val.trim().isEmpty()) continue;
            parseColumnValue(val, null, src, out);
        }
        return out;
    }

    /**
     * Parse value: "dest_col" or "dest_col NULL:''" or "dest_col NULL:0".
     * If mapping non-null, put (src -> dest). If nullDefaults non-null, put (src -> literal) when NULL: present.
     * Returns dest column name (or null if excluded by empty value; caller handles that).
     */
    private static String parseColumnValue(String value, Map<String, String> mapping, String src, Map<String, String> nullDefaults) {
        String v = value.trim();
        String destPart = v;
        String nullLit = null;
        int nullIdx = v.toUpperCase().indexOf(" NULL:");
        if (nullIdx >= 0) {
            destPart = v.substring(0, nullIdx).trim();
            nullLit = v.substring(nullIdx + 6).trim(); // after " NULL:"
            if (nullLit.startsWith("'") && nullLit.endsWith("'") && nullLit.length() >= 2)
                nullLit = nullLit.substring(1, nullLit.length() - 1);
            if (nullLit.equals("''")) nullLit = "";
        }
        if (nullDefaults != null && nullLit != null) nullDefaults.put(src, nullLit);
        return destPart.isEmpty() ? src : destPart.toLowerCase();
    }

    public Map<String, String> getTypeMapping() {
        Map<String, String> out = new HashMap<String, String>();
        Map<String, String> sec = ini.get("TypeMapping");
        if (sec == null) return out;
        for (Map.Entry<String, String> e : sec.entrySet()) {
            String k = e.getKey().trim().toLowerCase();
            if (k.isEmpty()) continue;
            out.put(k, e.getValue().trim());
        }
        return out;
    }

    /** Informix column for the prior key value on UPDATE (prefix + key column name). */
    public static String deltaOldKeyColumn(String keyCol) {
        return "delta_old_" + (keyCol != null ? keyCol.toLowerCase() : "");
    }

    /** Delta column names as set (for excluding from data columns). */
    public java.util.Set<String> getDeltaColumnSet() {
        java.util.Set<String> s = new java.util.HashSet<String>();
        s.add(getDeltaSeq().toLowerCase());
        s.add(getDeltaCreated().toLowerCase());
        s.add(getDeltaStatus().toLowerCase());
        s.add(getDeltaAttempted().toLowerCase());
        s.add(getDeltaOp().toLowerCase());
        return s;
    }

    // ---------- Multi-endpoint ----------
    /** Directory for per-endpoint state files. Default "state". */
    public String getEndpointStateDir() {
        String v = IniReader.get(ini, "Delta", "EndpointStateDir", "state");
        return v != null && !v.trim().isEmpty() ? v.trim() : "state";
    }
    /** Unprocessed-row count above which a paused endpoint is moved to out of service. Also used as "keep last N" when all out of service. */
    public int getTripSwitchThreshold() {
        String v = IniReader.get(ini, "Delta", "TripSwitchThreshold", "10000");
        try { return Math.max(1, Integer.parseInt(v.trim())); } catch (NumberFormatException e) { return 10000; }
    }
    /** Endpoint ids from [Endpoints] names = id1,id2 or from [Endpoint.*] section names. */
    public List<String> getEndpointIds() {
        List<String> out = new ArrayList<String>();
        String names = IniReader.get(ini, "Endpoints", "names", "");
        if (names != null && !names.trim().isEmpty()) {
            for (String n : names.split(",")) {
                String t = n.trim();
                if (!t.isEmpty()) out.add(t);
            }
        }
        if (out.isEmpty()) {
            for (String section : ini.keySet()) {
                if (section != null && section.startsWith("Endpoint.") && section.length() > "Endpoint.".length())
                    out.add(section.substring("Endpoint.".length()));
            }
        }
        if (ini.containsKey("Kafka") && !out.contains("kafka")) {
            out.add("kafka");
        }
        return out;
    }
    /** True if multi-endpoint mode (we have at least one [Endpoint.*] or [Endpoints] names). */
    public boolean isMultiEndpointMode() {
        return !getEndpointIds().isEmpty();
    }
    /** Class for endpoint: Mssql, Kafka. From [Endpoint.id] class = ... */
    public String getEndpointClass(String endpointId) {
        String v = IniReader.get(ini, "Endpoint." + endpointId, "class", "Mssql");
        return v != null ? v.trim() : "Mssql";
    }
    /** Per-endpoint Destination overrides. Fallback to [Destination] when not set. */
    public String getEndpointHost(String endpointId) {
        String v = IniReader.get(ini, "Endpoint." + endpointId, "Host", "");
        return (v != null && !v.trim().isEmpty()) ? v.trim() : getDestHost();
    }
    public String getEndpointPort(String endpointId) {
        String v = IniReader.get(ini, "Endpoint." + endpointId, "Port", "");
        return (v != null && !v.trim().isEmpty()) ? v.trim() : getDestPort();
    }
    public String getEndpointDatabase(String endpointId) {
        String v = IniReader.get(ini, "Endpoint." + endpointId, "Database", "");
        return (v != null && !v.trim().isEmpty()) ? v.trim() : getDestDatabase();
    }
    public String getEndpointUser(String endpointId) {
        String v = IniReader.get(ini, "Endpoint." + endpointId, "User", "");
        return (v != null && !v.trim().isEmpty()) ? v.trim() : getDestUser();
    }
    public String getEndpointPassword(String endpointId) {
        String v = IniReader.get(ini, "Endpoint." + endpointId, "Password", "");
        return (v != null && !v.trim().isEmpty()) ? v.trim() : getDestPassword();
    }
    public String getEndpointSchema(String endpointId) {
        String v = IniReader.get(ini, "Endpoint." + endpointId, "Schema", "");
        return (v != null && !v.trim().isEmpty()) ? v.trim() : getDestSchema();
    }
    /** Kafka bootstrap servers. [Endpoint.id] bootstrap_servers or [EndpointClass.Kafka] bootstrap_servers. */
    public String getEndpointBootstrapServers(String endpointId) {
        String v = IniReader.get(ini, "Endpoint." + endpointId, "bootstrap_servers", "");
        if (v != null && !v.trim().isEmpty()) return v.trim();
        return IniReader.get(ini, "EndpointClass.Kafka", "bootstrap_servers", "localhost:9092");
    }
    /** Kafka SASL username. [Endpoint.id] user or [EndpointClass.Kafka] user. Empty = no auth. */
    public String getEndpointKafkaUser(String endpointId) {
        if (!"Kafka".equalsIgnoreCase(getEndpointClass(endpointId))) return "";
        String v = IniReader.get(ini, "Endpoint." + endpointId, "user", "");
        if (v != null && !v.trim().isEmpty()) return v.trim();
        return IniReader.get(ini, "EndpointClass.Kafka", "user", "");
    }
    /** Kafka SASL password. [Endpoint.id] password or [EndpointClass.Kafka] password. */
    public String getEndpointKafkaPassword(String endpointId) {
        if (!"Kafka".equalsIgnoreCase(getEndpointClass(endpointId))) return "";
        String v = IniReader.get(ini, "Endpoint." + endpointId, "password", "");
        if (v != null && !v.trim().isEmpty()) return v.trim();
        return IniReader.get(ini, "EndpointClass.Kafka", "password", "");
    }
    /** Timeout ms: [Endpoint.id] timeout_ms overrides [EndpointClass.X] timeout_ms. */
    public int getEndpointTimeoutMs(String endpointId) {
        String instance = IniReader.get(ini, "Endpoint." + endpointId, "timeout_ms", "");
        if (instance != null && !instance.trim().isEmpty()) {
            try { return Math.max(100, Integer.parseInt(instance.trim())); } catch (NumberFormatException e) { }
        }
        String clazz = getEndpointClass(endpointId);
        String classVal = IniReader.get(ini, "EndpointClass." + clazz, "timeout_ms", "30000");
        try { return Math.max(100, Integer.parseInt(classVal.trim())); } catch (NumberFormatException e) { return 30000; }
    }
    /** Endpoint ids configured for this source table. From [TableName] Endpoints = id1,id2. If empty in multi-endpoint mode, table is skipped for endpoints. */
    public List<String> getTableEndpoints(String sourceTable) {
        List<String> out = new ArrayList<String>();
        String v = IniReader.get(ini, sourceTable, "Endpoints", "");
        if (v == null || v.trim().isEmpty()) return out;
        for (String n : v.split(",")) {
            String t = n.trim();
            if (!t.isEmpty()) out.add(t);
        }
        return out;
    }
    /** Default destination name for a source table (from [Tables] source = dest). */
    public String getTableDestTable(String sourceTable) {
        for (IniReader.TableMapping tm : getTables()) {
            if (sourceTable.equals(tm.sourceTable)) return tm.destTable;
        }
        return "";
    }
    /** Per-table override for the single [Destination] MS SQL table name. [TableName] DestTable = x. When set, used instead of [Tables] RHS in legacy (non–multi-endpoint) mode. */
    public String getTableDestTableOverride(String sourceTable) {
        String v = IniReader.get(ini, sourceTable, "DestTable", "");
        return (v != null && !v.trim().isEmpty()) ? v.trim() : "";
    }
    /** Destination name (table or topic) for this source table and endpoint. [TableName] Dest_<endpointId> overrides; else DestTable (e.g. MS SQL table name); else default from [Tables]. */
    public String getTableDestNameForEndpoint(String sourceTable, String endpointId) {
        String defaultDest = getTableDestTable(sourceTable);
        String override = IniReader.get(ini, sourceTable, "Dest_" + endpointId, "");
        if (override != null && !override.trim().isEmpty()) return override.trim();
        String destTable = getTableDestTableOverride(sourceTable);
        if (!destTable.isEmpty()) return destTable;
        return defaultDest;
    }
    /** Source tables that send to this endpoint. */
    public List<String> getTablesForEndpoint(String endpointId) {
        List<String> out = new ArrayList<String>();
        for (IniReader.TableMapping tm : getTables()) {
            if (getTableEndpoints(tm.sourceTable).contains(endpointId))
                out.add(tm.sourceTable);
        }
        return out;
    }
    /** [Alerts] msisdns = comma-separated. */
    public List<String> getAlertsMsisdns() {
        List<String> out = new ArrayList<String>();
        String v = IniReader.get(ini, "Alerts", "msisdns", "");
        if (v == null || v.trim().isEmpty()) return out;
        for (String n : v.split(",")) {
            String t = n.trim();
            if (!t.isEmpty()) out.add(t);
        }
        return out;
    }
    /** [Alerts] command = template with {msisdn} and {message}. */
    public String getAlertsCommand() {
        return IniReader.get(ini, "Alerts", "command", "");
    }
    /** Backoff: class-level then [Delta] or defaults. */
    public int getBackoffInitialMs() {
        String v = IniReader.get(ini, "Delta", "BackoffInitialMs", "1000");
        try { return Math.max(0, Integer.parseInt(v.trim())); } catch (NumberFormatException e) { return 1000; }
    }
    public int getBackoffMaxMs() {
        String v = IniReader.get(ini, "Delta", "BackoffMaxMs", "60000");
        try { return Math.max(1000, Integer.parseInt(v.trim())); } catch (NumberFormatException e) { return 60000; }
    }
    public double getBackoffMultiplier() {
        String v = IniReader.get(ini, "Delta", "BackoffMultiplier", "2.0");
        try { return Math.max(1.0, Double.parseDouble(v.trim())); } catch (NumberFormatException e) { return 2.0; }
    }
    public int getBackoffThresholdConsecutiveFailures() {
        String v = IniReader.get(ini, "Delta", "BackoffThresholdConsecutiveFailures", "10");
        try { return Math.max(1, Integer.parseInt(v.trim())); } catch (NumberFormatException e) { return 10; }
    }

    // --- sync-kafka: [Kafka] section (falls back to [EndpointClass.Kafka] / first [Endpoint.*] with class=Kafka) ---

    public String getKafkaBootstrapServers() {
        String v = IniReader.get(ini, "Kafka", "bootstrap_servers", "");
        if (v != null && !v.trim().isEmpty()) return v.trim();
        return IniReader.get(ini, "EndpointClass.Kafka", "bootstrap_servers", "localhost:9092");
    }

    public String getKafkaUser() {
        String v = IniReader.get(ini, "Kafka", "user", "");
        if (v != null && !v.trim().isEmpty()) return v.trim();
        return IniReader.get(ini, "EndpointClass.Kafka", "user", "");
    }

    public String getKafkaPassword() {
        String v = IniReader.get(ini, "Kafka", "password", "");
        if (v != null && !v.trim().isEmpty()) return v.trim();
        return IniReader.get(ini, "EndpointClass.Kafka", "password", "");
    }

    public int getKafkaTimeoutMs() {
        String v = IniReader.get(ini, "Kafka", "timeout_ms", "");
        if (v != null && !v.trim().isEmpty()) {
            try { return Math.max(100, Integer.parseInt(v.trim())); } catch (NumberFormatException e) { }
        }
        String classVal = IniReader.get(ini, "EndpointClass.Kafka", "timeout_ms", "5000");
        try { return Math.max(100, Integer.parseInt(classVal.trim())); } catch (NumberFormatException e) { return 5000; }
    }

    /** State directory for sync-kafka pause / last-seq (default state/kafka). */
    public String getKafkaStateDir() {
        String v = IniReader.get(ini, "Kafka", "state_dir", "");
        return (v != null && !v.trim().isEmpty()) ? v.trim() : "state/kafka";
    }

    /** Kafka topic for a source table: [Table] Dest_kafka, else DestTable, else [Tables] RHS. */
    public String getTableKafkaTopic(String sourceTable) {
        String v = IniReader.get(ini, sourceTable, "Dest_kafka", "");
        if (v != null && !v.trim().isEmpty()) return v.trim();
        String destTable = getTableDestTableOverride(sourceTable);
        if (!destTable.isEmpty()) return destTable;
        return getTableDestTable(sourceTable);
    }
}
