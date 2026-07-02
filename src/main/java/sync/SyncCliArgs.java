package sync;

import java.io.File;
import java.nio.file.Path;

/** Shared CLI flags for sync-sql and sync-kafka. */
public final class SyncCliArgs {
    public String configPath = "etc/static.ini";
    public String databasePath;
    public boolean once;
    public Long bootstrapMinSeqOverride;
    public boolean debug;

    public static SyncCliArgs parse(String[] args) {
        SyncCliArgs a = new SyncCliArgs();
        for (int i = 0; i < args.length; i++) {
            if ("--config".equals(args[i]) && i + 1 < args.length) {
                a.configPath = args[++i];
            } else if ("--database".equals(args[i]) && i + 1 < args.length) {
                a.databasePath = args[++i];
            } else if ("--once".equals(args[i])) {
                a.once = true;
            } else if ("--debug".equals(args[i])) {
                a.debug = true;
            } else if ("--bootstrap-min-seq".equals(args[i]) && i + 1 < args.length) {
                try {
                    a.bootstrapMinSeqOverride = Long.parseLong(args[++i].trim());
                } catch (NumberFormatException e) {
                    System.err.println("Invalid --bootstrap-min-seq: " + args[i]);
                    System.exit(1);
                }
            }
        }
        return a;
    }

    public SyncConfig loadConfig() throws java.io.IOException {
        File f = resolveConfig(configPath);
        if (databasePath != null) {
            File dbFile = new File(databasePath);
            if (!dbFile.exists()) dbFile = new File("etc/" + databasePath);
            if (!dbFile.exists()) {
                System.err.println("Database config not found: " + databasePath);
                System.exit(1);
            }
            return new SyncConfig(f.toPath(), dbFile.toPath());
        }
        return new SyncConfig(f.toPath());
    }

    private static File resolveConfig(String configPath) {
        File f = new File(configPath);
        if (!f.exists()) f = new File("etc/sync.ini");
        if (!f.exists()) f = new File("sync.ini");
        if (!f.exists()) f = new File("../etc/static.ini");
        if (!f.exists()) {
            System.err.println("Config not found: " + configPath + " (try etc/static.ini or --config path)");
            System.exit(1);
        }
        return f;
    }
}
