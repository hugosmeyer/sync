package sync;

/**
 * Sync Informix delta tables to Kafka only (one topic per table).
 * Usage: java sync.KafkaSync [--once] [--config path] [--database path] [--bootstrap-min-seq N]
 *
 * Configure [Kafka] bootstrap_servers, user, password; per-table topic via Dest_kafka or [Tables] RHS.
 * Pause/unpause: bin/endpoint-cli --config ... set-admin kafka normal|paused
 */
public final class KafkaSync {

    public static void main(String[] args) throws Exception {
        SyncCliArgs cli = SyncCliArgs.parse(args);
        SyncConfig cfg = cli.loadConfig();
        System.err.println("[sync-kafka] Kafka destination sync (bootstrap=" + cfg.getKafkaBootstrapServers() + ")");

        KafkaRowApplier applier = new KafkaRowApplier(cfg);
        new DeltaSyncRunner().run(cfg, applier, cli.once, cli.bootstrapMinSeqOverride);
    }
}
