package sync;

import java.io.IOException;
import java.nio.file.Paths;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

/** Applies delta rows to Kafka (one topic per table). Honors pause via state file. */
public final class KafkaRowApplier implements RowApplier {

    private static final String STATE_ID = "kafka";

    private final SyncConfig cfg;
    private final KafkaEndpoint endpoint;
    private final EndpointStateStore stateStore;

    public KafkaRowApplier(SyncConfig cfg) {
        this.cfg = cfg;
        this.endpoint = new KafkaEndpoint(STATE_ID, cfg.getKafkaBootstrapServers(),
                cfg.getKafkaUser(), cfg.getKafkaPassword(), cfg.getKafkaTimeoutMs());
        this.stateStore = new EndpointStateStore(Paths.get(cfg.getKafkaStateDir()));
    }

    @Override
    public String destinationLabel() {
        return "kafka";
    }

    @Override
    public boolean apply(String sourceTable, long seq, String op, Map<String, Object> fullRow, TableMeta meta, Object createdTs) throws IOException {
        EndpointState state = stateStore.load(STATE_ID);
        if (!state.shouldSend()) {
            System.err.println("[sync-kafka] not sending (admin=" + state.adminState + ", service=" + state.serviceState + "). Use endpoint-cli set-admin kafka normal");
            return false;
        }

        Map<String, Object> dataRow = dataColumns(fullRow, meta);
        String topic = cfg.getTableKafkaTopic(sourceTable);

        if ("U".equals(op) && DeltaKeyChange.keysChanged(meta, fullRow)) {
            System.err.println("[sync-kafka] key change seq=" + seq + " table=" + sourceTable + " — delete old key, insert new key");
            Map<String, Object> oldFull = DeltaKeyChange.rowWithOldKeyValues(meta, fullRow);
            if (!publish(topic, "D", oldFull, dataColumns(oldFull, meta), meta, seq, createdTs)) {
                state.connectionState = EndpointState.CONNECTION_DOWN;
                stateStore.save(STATE_ID, state);
                return false;
            }
            if (!publish(topic, "I", fullRow, dataRow, meta, seq, createdTs)) {
                state.connectionState = EndpointState.CONNECTION_DOWN;
                stateStore.save(STATE_ID, state);
                return false;
            }
            state.lastSuccessfulSequence = seq;
            state.connectionState = EndpointState.CONNECTION_UP;
            stateStore.save(STATE_ID, state);
            return true;
        }

        if (!publish(topic, op, fullRow, dataRow, meta, seq, createdTs)) {
            System.err.println("[sync-kafka] apply failed " + sourceTable + " seq=" + seq);
            state.connectionState = EndpointState.CONNECTION_DOWN;
            stateStore.save(STATE_ID, state);
            return false;
        }
        state.lastSuccessfulSequence = seq;
        state.connectionState = EndpointState.CONNECTION_UP;
        stateStore.save(STATE_ID, state);
        return true;
    }

    private boolean publish(String topic, String op, Map<String, Object> fullRow, Map<String, Object> dataRow,
            TableMeta meta, long seq, Object createdTs) {
        ApplyRequest request = new ApplyRequest(topic, op, keyValues(meta, fullRow), dataRow, meta, seq, createdTs);
        ApplyResult result = endpoint.apply(request);
        if (!result.success) {
            System.err.println("[sync-kafka] apply failed op=" + op + " seq=" + seq + ": " + result.errorMessage);
        }
        return result.success;
    }

    private static Map<String, Object> dataColumns(Map<String, Object> fullRow, TableMeta meta) {
        Map<String, Object> dataRow = new HashMap<String, Object>();
        for (String c : meta.dataColumnNames) {
            dataRow.put(c, fullRow.get(c));
        }
        return dataRow;
    }

    private static List<Object> keyValues(TableMeta meta, Map<String, Object> row) {
        List<Object> keyVals = new ArrayList<Object>();
        for (String k : meta.keys) {
            Object v = row.get(k);
            if (v instanceof String) v = ((String) v).trim();
            keyVals.add(v);
        }
        return keyVals;
    }

    @Override
    public void close() {
        endpoint.close();
    }
}
