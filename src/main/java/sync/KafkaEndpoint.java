package sync;

import com.google.gson.Gson;
import org.apache.kafka.clients.producer.KafkaProducer;
import org.apache.kafka.clients.producer.ProducerRecord;
import org.apache.kafka.clients.producer.RecordMetadata;
import org.apache.kafka.common.serialization.StringSerializer;

import java.util.LinkedHashMap;
import java.util.Map;
import java.util.Properties;
import java.time.Duration;
import java.util.concurrent.Future;
import java.util.concurrent.TimeUnit;

/**
 * Kafka endpoint: one topic per table. Key = primary key (JSON array), value = JSON { "op": "I"|"U"|"D", "row": { ... } }.
 */
public final class KafkaEndpoint implements Endpoint {

    private static final Gson GSON = new Gson();

    private final String id;
    private final KafkaProducer<String, String> producer;
    private final int timeoutMs;

    public KafkaEndpoint(String id, String bootstrapServers, int timeoutMs) {
        this(id, bootstrapServers, null, null, timeoutMs);
    }

    public KafkaEndpoint(String id, String bootstrapServers, String user, String password, int timeoutMs) {
        this.id = id;
        this.timeoutMs = timeoutMs > 0 ? timeoutMs : 5000;
        Properties props = new Properties();
        props.put("bootstrap.servers", bootstrapServers);
        props.put("key.serializer", StringSerializer.class.getName());
        props.put("value.serializer", StringSerializer.class.getName());
        props.put("acks", "all");
        if (user != null && !user.isEmpty()) {
            props.put("security.protocol", "SASL_SSL");
            props.put("sasl.mechanism", "PLAIN");
            String escapedUser = user.replace("\\", "\\\\").replace("\"", "\\\"");
            String escapedPassword = (password != null ? password : "").replace("\\", "\\\\").replace("\"", "\\\"");
            props.put("sasl.jaas.config",
                "org.apache.kafka.common.security.plain.PlainLoginModule required username=\"" + escapedUser + "\" password=\"" + escapedPassword + "\";");
            System.err.println("[sync] [kafka] endpoint=" + id + " bootstrap=" + bootstrapServers + " security=SASL_SSL user=" + user + " timeoutMs=" + this.timeoutMs);
        } else {
            System.err.println("[sync] [kafka] endpoint=" + id + " bootstrap=" + bootstrapServers + " security=PLAINTEXT (no auth) timeoutMs=" + this.timeoutMs);
        }
        this.producer = new KafkaProducer<>(props);
    }

    @Override
    public String getId() {
        return id;
    }

    private static final int DEBUG_KEY_MAX_LEN = 300;
    private static final int DEBUG_VALUE_PREVIEW_LEN = 200;

    @Override
    public ApplyResult apply(ApplyRequest request) {
        String topic = request.tableName;
        String key = GSON.toJson(request.keyValues);
        // eppix_sequence: partition/order for point-in-time; eppix_timestamp: cutoff for point-in-time reporting
        Map<String, Object> rowWithMeta = new LinkedHashMap<>(request.row);
        rowWithMeta.put("eppix_sequence", request.sequence);
        rowWithMeta.put("eppix_timestamp", request.eppixTimestamp != null ? request.eppixTimestamp.toString() : null);
        Map<String, Object> value = new LinkedHashMap<>();
        value.put("op", request.op);
        value.put("row", rowWithMeta);
        String valueJson = GSON.toJson(value);
        ProducerRecord<String, String> record = new ProducerRecord<>(topic, key, valueJson);

        long startNs = System.nanoTime();
        String keyPreview = key.length() <= DEBUG_KEY_MAX_LEN ? key : key.substring(0, DEBUG_KEY_MAX_LEN) + "...";
        String valuePreview = valueJson.length() <= DEBUG_VALUE_PREVIEW_LEN ? valueJson : valueJson.substring(0, DEBUG_VALUE_PREVIEW_LEN) + "...";

        System.err.println("[sync] [kafka] send start endpoint=" + id + " topic=" + topic + " op=" + request.op + " key=" + keyPreview + " valueLen=" + valueJson.length() + " timeoutMs=" + timeoutMs);
        System.err.println("[sync] [kafka] value_preview " + valuePreview);

        try {
            Future<RecordMetadata> future = producer.send(record);
            RecordMetadata meta = future.get(timeoutMs, TimeUnit.MILLISECONDS);
            long elapsedMs = (System.nanoTime() - startNs) / 1_000_000;
            System.err.println("[sync] [kafka] send ok endpoint=" + id + " topic=" + topic + " partition=" + meta.partition() + " offset=" + meta.offset() + " elapsedMs=" + elapsedMs);
            return ApplyResult.ok();
        } catch (Exception e) {
            long elapsedMs = (System.nanoTime() - startNs) / 1_000_000;
            System.err.println("[sync] [kafka] send failed endpoint=" + id + " topic=" + topic + " op=" + request.op + " elapsedMs=" + elapsedMs + " error=" + e.getClass().getName() + ": " + e.getMessage());
            if (e.getCause() != null) {
                System.err.println("[sync] [kafka] cause " + e.getCause().getClass().getName() + ": " + e.getCause().getMessage());
            }
            e.printStackTrace(System.err);
            return ApplyResult.fail(e.getMessage());
        }
    }

    @Override
    public boolean isHealthy() {
        try {
            producer.metrics();
            return true;
        } catch (Exception e) {
            return false;
        }
    }

    @Override
    public void close() {
        producer.close(Duration.ofSeconds(5));
    }
}
