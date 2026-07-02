package sync;

/**
 * Sync Informix delta tables to MS SQL Server only.
 * Usage: java sync.SqlSync [--once] [--config path] [--database path] [--bootstrap-min-seq N]
 */
public final class SqlSync {

    public static void main(String[] args) throws Exception {
        SyncCliArgs cli = SyncCliArgs.parse(args);
        SyncConfig cfg = cli.loadConfig();
        System.err.println("[sync-sql] MS SQL destination sync");

        java.sql.Connection connMs = Connections.openMssql(cfg);
        connMs.setAutoCommit(false);
        MssqlRowApplier applier = new MssqlRowApplier(cfg, connMs);
        new DeltaSyncRunner().run(cfg, applier, cli.once, cli.bootstrapMinSeqOverride);
    }
}
