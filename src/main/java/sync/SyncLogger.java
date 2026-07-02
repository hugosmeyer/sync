package sync;

import java.io.Closeable;
import java.io.File;
import java.io.FileOutputStream;
import java.io.IOException;
import java.io.OutputStreamWriter;
import java.io.PrintWriter;
import java.nio.charset.StandardCharsets;
import java.text.SimpleDateFormat;
import java.util.Date;
import java.util.List;
import java.util.TimeZone;

/**
 * Logging and status file for sync: updates (fixed-interval summary), errors (timestamped),
 * debug (ms timestamp + elapsed ms + milestone). Status file for watgaanaan (agreed layout).
 * Call init(cfg) at start; debug/error/updatesSummary/statusFile at appropriate points; close() on shutdown.
 */
public final class SyncLogger implements Closeable {

    private final String updatesPath;
    private final String errorsPath;
    private final String debugPath;
    private final int updatesIntervalSeconds;
    private final String statusFilePath;
    private final int statusIntervalSeconds;
    private final String quarantinePath;

    private PrintWriter updatesWriter;
    private PrintWriter errorsWriter;
    private PrintWriter debugWriter;

    private long lastUpdatesWriteMs;
    private long lastStatusWriteMs;
    private long lastDebugMs = 0;
    private volatile String lastErrorAndTime;

    private static volatile SyncLogger INSTANCE;

    public static void init(SyncConfig cfg) throws IOException {
        if (INSTANCE != null) {
            try { INSTANCE.close(); } catch (IOException ignored) {}
        }
        INSTANCE = new SyncLogger(
                cfg.getLogUpdates(),
                cfg.getLogErrors(),
                cfg.getLogDebug(),
                cfg.getLogUpdatesIntervalSeconds(),
                cfg.getStatusFile(),
                cfg.getStatusIntervalSeconds(),
                cfg.getQuarantineFile());
    }

    public static SyncLogger get() { return INSTANCE; }

    public SyncLogger(String updatesPath, String errorsPath, String debugPath,
                      int updatesIntervalSeconds, String statusFilePath, int statusIntervalSeconds,
                      String quarantinePath) throws IOException {
        this.updatesPath = updatesPath != null ? updatesPath.trim() : "";
        this.errorsPath = errorsPath != null ? errorsPath.trim() : "";
        this.debugPath = debugPath != null ? debugPath.trim() : "";
        this.updatesIntervalSeconds = Math.max(1, updatesIntervalSeconds);
        this.statusFilePath = statusFilePath != null ? statusFilePath.trim() : "";
        this.statusIntervalSeconds = Math.max(1, statusIntervalSeconds);
        this.quarantinePath = quarantinePath != null ? quarantinePath.trim() : "";
        this.lastUpdatesWriteMs = 0;
        this.lastStatusWriteMs = 0;

        if (!this.updatesPath.isEmpty()) {
            updatesWriter = openAppend(this.updatesPath);
        }
        if (!this.errorsPath.isEmpty()) {
            errorsWriter = openAppend(this.errorsPath);
        }
        if (!this.debugPath.isEmpty()) {
            debugWriter = openAppend(this.debugPath);
        }
    }

    private static PrintWriter openAppend(String path) throws IOException {
        File f = new File(path);
        File parent = f.getParentFile();
        if (parent != null && !parent.exists()) parent.mkdirs();
        return new PrintWriter(new OutputStreamWriter(new FileOutputStream(f, true), StandardCharsets.UTF_8), true);
    }

    /** Write a debug line: timestamp_ms (13 chars), elapsed_ms since previous (8 chars), milestone. */
    public void debug(String milestone) {
        if (debugWriter == null) return;
        long now = System.currentTimeMillis();
        long elapsed = lastDebugMs == 0 ? 0 : (now - lastDebugMs);
        lastDebugMs = now;
        debugWriter.println(String.format("%13d %8d %s", now, elapsed, milestone));
    }

    /** Write error with timestamp (ISO8601 with ms). Also stores for status file. */
    public void error(String message, Throwable t) {
        String ts = isoMs();
        String line = ts + " " + (message != null ? message : "") + (t != null ? " " + t.getMessage() : "");
        lastErrorAndTime = line;
        if (errorsWriter != null) {
            errorsWriter.println(line);
            if (t != null) t.printStackTrace(errorsWriter);
        }
        System.err.println(line);
        if (t != null) t.printStackTrace(System.err);
    }

    /** True if updates summary interval has elapsed (caller can then gather newestSeq and call updatesSummary). */
    public boolean shouldWriteUpdates() {
        if (updatesWriter == null) return false;
        long now = System.currentTimeMillis();
        return (now - lastUpdatesWriteMs) >= updatesIntervalSeconds * 1000L;
    }

    /** Write updates summary (call when shouldWriteUpdates() was true and you have newestSeq). */
    public void updatesSummary(long processed, long lastSeq, long newestSeq, double ratePerSec, long etaMs) {
        if (updatesWriter == null) return;
        lastUpdatesWriteMs = System.currentTimeMillis();
        long backlog = newestSeq > lastSeq ? newestSeq - lastSeq : 0;
        updatesWriter.println(String.format("%s processed=%d last_seq=%d newest_seq=%d backlog=%d rate=%.1f eta_ms=%d",
                isoMs(), processed, lastSeq, newestSeq, backlog, ratePerSec, etaMs));
    }

    /** True if status file interval has elapsed. */
    public boolean shouldWriteStatus() {
        if (statusFilePath == null || statusFilePath.isEmpty()) return false;
        long now = System.currentTimeMillis();
        return (now - lastStatusWriteMs) >= statusIntervalSeconds * 1000L;
    }

    /** Write status file for watgaanaan. Call when shouldWriteStatus() is true. Uses stored lastErrorAndTime from error(). */
    public void statusFile(String status, String since,
                           long lastSeq, long newestSeq, long backlog,
                           double ratePerSec, long etaMs,
                           List<TableStatusRow> tableRows) {
        if (statusFilePath == null || statusFilePath.isEmpty()) return;
        long now = System.currentTimeMillis();
        if (now - lastStatusWriteMs < statusIntervalSeconds * 1000L) return;
        lastStatusWriteMs = now;
        try {
            PrintWriter w = new PrintWriter(new OutputStreamWriter(new FileOutputStream(statusFilePath), StandardCharsets.UTF_8), true);
            w.println("status\t" + (status != null ? status : ""));
            w.println("since\t" + (since != null ? since : ""));
            w.println("last_error\t" + (lastErrorAndTime != null ? lastErrorAndTime : ""));
            w.println("last_processed_seq\t" + lastSeq);
            w.println("newest_seq\t" + newestSeq);
            w.println("backlog\t" + backlog);
            w.println("rate_per_sec\t" + String.format("%.2f", ratePerSec));
            w.println("eta_ms\t" + etaMs);
            w.println("table_name\toldest_unprocessed_datetime\tnewest_unprocessed_datetime\tlast_completed_datetime\tcount_unprocessed");
            if (tableRows != null) {
                for (TableStatusRow r : tableRows) {
                    w.println(r.tableName + "\t" + nullToEmpty(r.oldestUnprocessed) + "\t" + nullToEmpty(r.newestUnprocessed) + "\t" + nullToEmpty(r.lastCompleted) + "\t" + r.countUnprocessed);
                }
            }
            w.close();
        } catch (IOException e) {
            if (errorsWriter != null) error("Failed to write status file: " + e.getMessage(), e);
        }
    }

    private static String nullToEmpty(String s) { return s == null ? "" : s; }

    /** Append a quarantined row (defensive delete: count != 0 and != 1). One line: timestamp, table, keySummary, reason. */
    public void appendQuarantine(String table, String keySummary, String reason) {
        if (quarantinePath == null || quarantinePath.isEmpty()) return;
        try {
            PrintWriter w = new PrintWriter(new OutputStreamWriter(new FileOutputStream(quarantinePath, true), StandardCharsets.UTF_8), true);
            w.println(isoMs() + "\t" + table + "\t" + (keySummary != null ? keySummary : "") + "\t" + (reason != null ? reason : ""));
            w.close();
        } catch (IOException e) {
            if (errorsWriter != null) error("Failed to append quarantine: " + e.getMessage(), e);
        }
    }

    public static class TableStatusRow {
        public final String tableName;
        public final String oldestUnprocessed;
        public final String newestUnprocessed;
        public final String lastCompleted;
        public final long countUnprocessed;
        public TableStatusRow(String tableName, String oldestUnprocessed, String newestUnprocessed, String lastCompleted, long countUnprocessed) {
            this.tableName = tableName;
            this.oldestUnprocessed = oldestUnprocessed;
            this.newestUnprocessed = newestUnprocessed;
            this.lastCompleted = lastCompleted;
            this.countUnprocessed = countUnprocessed;
        }
    }

    private static String isoMs() {
        SimpleDateFormat f = new SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss.SSS'Z'");
        f.setTimeZone(TimeZone.getTimeZone("UTC"));
        return f.format(new Date());
    }

    @Override
    public void close() throws IOException {
        if (updatesWriter != null) { updatesWriter.close(); updatesWriter = null; }
        if (errorsWriter != null) { errorsWriter.close(); errorsWriter = null; }
        if (debugWriter != null) { debugWriter.close(); debugWriter = null; }
        if (INSTANCE == this) INSTANCE = null;
    }
}
