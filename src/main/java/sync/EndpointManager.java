package sync;

import java.io.IOException;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.TimeZone;

/**
 * Multi-endpoint orchestration: apply to endpoints for a table, state, backoff, trip switch, purge rules, alerts.
 */
public final class EndpointManager {

    private final SyncConfig cfg;
    private final Map<String, Endpoint> endpoints;
    private final EndpointStateStore stateStore;
    private final AlertRunner alertRunner;
    private final int tripSwitchThreshold;
    private final int backoffThresholdFailures;
    private final int backoffInitialMs;
    private final int backoffMaxMs;
    private final double backoffMultiplier;

    /** Per-endpoint backoff state. */
    private final Map<String, Integer> consecutiveFailures = new HashMap<>();
    private final Map<String, Long> currentBackoffMs = new HashMap<>();

    public EndpointManager(SyncConfig cfg, Map<String, Endpoint> endpoints, EndpointStateStore stateStore, AlertRunner alertRunner) {
        this.cfg = cfg;
        this.endpoints = endpoints;
        this.stateStore = stateStore;
        this.alertRunner = alertRunner;
        this.tripSwitchThreshold = cfg.getTripSwitchThreshold();
        this.backoffThresholdFailures = cfg.getBackoffThresholdConsecutiveFailures();
        this.backoffInitialMs = cfg.getBackoffInitialMs();
        this.backoffMaxMs = cfg.getBackoffMaxMs();
        this.backoffMultiplier = cfg.getBackoffMultiplier();
    }

    /** Apply to all endpoints configured for this table. Uses per-endpoint dest name (table/topic) from [TableName] Dest_<endpointId> or default from [Tables]. */
    public Set<String> applyToEndpointsForTable(String sourceTable, String op, List<Object> keyVals, Map<String, Object> dataRow, TableMeta meta, long sequence, Object eppixTimestamp) {
        List<String> endpointIds = cfg.getTableEndpoints(sourceTable);
        Set<String> succeeded = new HashSet<>();
        for (String eid : endpointIds) {
            Endpoint ep = endpoints.get(eid);
            if (ep == null) continue;
            try {
                EndpointState state = stateStore.load(eid);
                if (!state.shouldSend()) continue;
                String destName = cfg.getTableDestNameForEndpoint(sourceTable, eid);
                ApplyRequest request = new ApplyRequest(destName, op, keyVals, dataRow, meta, sequence, eppixTimestamp);
                ApplyResult result = ep.apply(request);
                if (result.success) {
                    state.lastSuccessfulSequence = sequence;
                    state.connectionState = EndpointState.CONNECTION_UP;
                    state.connectionStateTimestamp = isoNow();
                    stateStore.save(eid, state);
                    consecutiveFailures.put(eid, 0);
                    currentBackoffMs.remove(eid);
                    succeeded.add(eid);
                } else {
                    System.err.println("[sync] endpoint " + eid + " apply failed: " + (result.errorMessage != null ? result.errorMessage : "unknown"));
                    onApplyFailure(eid, state, result.errorMessage);
                }
            } catch (IOException e) {
                System.err.println("[sync] endpoint " + eid + " state load/save failed: " + e.getMessage());
            }
        }
        return succeeded;
    }

    private void onApplyFailure(String endpointId, EndpointState state, String errorMessage) throws IOException {
        int failures = consecutiveFailures.getOrDefault(endpointId, 0) + 1;
        consecutiveFailures.put(endpointId, failures);
        long backoff = currentBackoffMs.getOrDefault(endpointId, (long) backoffInitialMs);
        currentBackoffMs.put(endpointId, Math.min((long) (backoff * backoffMultiplier), backoffMaxMs));
        state.connectionState = EndpointState.CONNECTION_DOWN;
        state.connectionStateTimestamp = isoNow();
        stateStore.save(endpointId, state);
        if (failures >= backoffThresholdFailures) {
            state.adminState = EndpointState.ADMIN_PAUSED;
            state.adminStateTimestamp = isoNow();
            stateStore.save(endpointId, state);
            consecutiveFailures.put(endpointId, 0);
            alertRunner.alert("Endpoint " + endpointId + " moved to paused (backoff threshold) at " + isoNow());
        }
    }

    /** Print to stderr why we're stuck: endpoints for this table that are not sending (paused or out of service). Call once when waiting so user knows why no apply is attempted. */
    public void printStuckReasons(String sourceTable) {
        try {
            List<String> endpointIds = cfg.getTableEndpoints(sourceTable);
            for (String eid : endpointIds) {
                EndpointState state = stateStore.load(eid);
                if (state.shouldSend()) continue;
                String reason = state.isPaused() ? "paused" : (state.isInService() ? "admin?" : "out_of_service");
                System.err.println("[sync] endpoint " + eid + " is not sending (" + reason + "). Unpause or set in service to proceed (e.g. endpoint-cli).");
            }
        } catch (IOException e) {
            System.err.println("[sync] could not load endpoint state: " + e.getMessage());
        }
    }

    /** Can we purge this sequence for this table? (All endpoints for table that block purge have last_successful_sequence >= sequence.) */
    public boolean canPurgeSequence(String sourceTable, long sequence) throws IOException {
        List<String> endpointIds = cfg.getTableEndpoints(sourceTable);
        for (String eid : endpointIds) {
            EndpointState state = stateStore.load(eid);
            if (state.blocksPurge() && state.lastSuccessfulSequence < sequence)
                return false;
        }
        return true;
    }

    /** True if all endpoints configured for this table are out of service. */
    public boolean allEndpointsOutOfServiceForTable(String sourceTable) throws IOException {
        List<String> endpointIds = cfg.getTableEndpoints(sourceTable);
        if (endpointIds.isEmpty()) return true;
        for (String eid : endpointIds) {
            EndpointState state = stateStore.load(eid);
            if (state.isInService()) return false;
        }
        return true;
    }

    /** When all endpoints for table are out of service: keep sequences > (currentMax - N). So we can purge sequence S when S <= currentMax - N. */
    public boolean canPurgeSequenceWhenAllOutOfService(long sequence, long currentMaxSeq) {
        return sequence <= currentMaxSeq - tripSwitchThreshold;
    }

    /** Check trip switch: for each paused endpoint, if unprocessed count > threshold, set out of service and alert. */
    public void checkTripSwitch(Connection connIfx, Map<String, TableMeta> tableMeta,
            String seqCol, String statusCol, String deltaSuffix) throws Exception {
        for (String eid : endpoints.keySet()) {
            try {
                EndpointState state = stateStore.load(eid);
                if (!state.isPaused()) continue;
                List<String> tables = cfg.getTablesForEndpoint(eid);
                long unprocessed = 0;
                for (String src : tables) {
                    if (!tableMeta.containsKey(src)) continue;
                    String deltaTable = tableMeta.get(src).deltaTableName;
                    String sql = "SELECT COUNT(*) FROM " + deltaTable + " WHERE " + statusCol + " = 'N' AND " + seqCol + " > ?";
                    PreparedStatement ps = connIfx.prepareStatement(sql);
                    ps.setLong(1, state.lastSuccessfulSequence);
                    ResultSet rs = ps.executeQuery();
                    if (rs.next()) unprocessed += rs.getLong(1);
                    rs.close();
                    ps.close();
                }
                if (unprocessed > tripSwitchThreshold) {
                    state.serviceState = EndpointState.SERVICE_OUT_OF_SERVICE;
                    state.serviceStateTimestamp = isoNow();
                    stateStore.save(eid, state);
                    alertRunner.alert("Endpoint " + eid + " moved to out of service (trip switch, unprocessed=" + unprocessed + ") at " + isoNow());
                }
            } catch (IOException e) {
                System.err.println("[sync] trip switch check failed for " + eid + ": " + e.getMessage());
            }
        }
    }

    private static String isoNow() {
        java.text.SimpleDateFormat f = new java.text.SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss.SSS'Z'");
        f.setTimeZone(TimeZone.getTimeZone("UTC"));
        return f.format(new java.util.Date(System.currentTimeMillis()));
    }
}
