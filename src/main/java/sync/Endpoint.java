package sync;

/**
 * One destination for delta rows: MS SQL, Kafka, or future type.
 * Each endpoint has an id (config name), optional timeout, and applies one row at a time.
 */
public interface Endpoint {

    /** Unique id (e.g. config section name like "prod-mssql"). */
    String getId();

    /**
     * Apply one delta row. Keys and row are already in destination shape (transformations applied).
     * Caller is responsible for retries and backoff; this is one attempt.
     */
    ApplyResult apply(ApplyRequest request);

    /** Check connectivity (e.g. DB ping, Kafka metadata). Used for connection state. */
    boolean isHealthy();

    /** Human-readable name for logs and alerts. */
    default String getDisplayName() {
        return getId();
    }

    /** Release resources (e.g. connection, producer). No-op if nothing to close. */
    default void close() {}
}
