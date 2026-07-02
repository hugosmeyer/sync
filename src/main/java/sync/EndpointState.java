package sync;

/**
 * Per-endpoint state stored locally.
 * - connectionState: observable (up/down)
 * - serviceState: in_service | out_of_service (operator or system)
 * - adminState: normal | paused (operator or system)
 * - lastSuccessfulSequence: last seq successfully applied
 * Timestamps are ISO-8601 strings (e.g. from System.currentTimeMillis()).
 */
public final class EndpointState {
    public static final String CONNECTION_UP = "up";
    public static final String CONNECTION_DOWN = "down";
    public static final String SERVICE_IN_SERVICE = "in_service";
    public static final String SERVICE_OUT_OF_SERVICE = "out_of_service";
    public static final String ADMIN_NORMAL = "normal";
    public static final String ADMIN_PAUSED = "paused";

    public String connectionState;
    public String connectionStateTimestamp;
    public String serviceState;
    public String serviceStateTimestamp;
    public String adminState;
    public String adminStateTimestamp;
    public long lastSuccessfulSequence;

    public EndpointState() {
        this.connectionState = CONNECTION_UP;
        this.connectionStateTimestamp = "";
        this.serviceState = SERVICE_IN_SERVICE;
        this.serviceStateTimestamp = "";
        this.adminState = ADMIN_NORMAL;
        this.adminStateTimestamp = "";
        this.lastSuccessfulSequence = 0;
    }

    public EndpointState(String connectionState, String connectionStateTimestamp,
            String serviceState, String serviceStateTimestamp,
            String adminState, String adminStateTimestamp,
            long lastSuccessfulSequence) {
        this.connectionState = connectionState;
        this.connectionStateTimestamp = connectionStateTimestamp;
        this.serviceState = serviceState;
        this.serviceStateTimestamp = serviceStateTimestamp;
        this.adminState = adminState;
        this.adminStateTimestamp = adminStateTimestamp;
        this.lastSuccessfulSequence = lastSuccessfulSequence;
    }

    public boolean isInService() {
        return SERVICE_IN_SERVICE.equals(serviceState);
    }

    public boolean isPaused() {
        return ADMIN_PAUSED.equals(adminState);
    }

    /** True if we should send updates: in service and not paused. */
    public boolean shouldSend() {
        return isInService() && !isPaused();
    }

    /** True if this endpoint blocks purge (paused = block; out of service = do not block). */
    public boolean blocksPurge() {
        return isPaused();
    }
}
