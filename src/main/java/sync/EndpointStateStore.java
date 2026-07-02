package sync;

import java.io.BufferedWriter;
import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.StandardOpenOption;
import java.util.Properties;

/**
 * Local file store for per-endpoint state. One file per endpoint: stateDir/{endpointId}.properties.
 * Atomic write: write to .tmp then rename.
 */
public final class EndpointStateStore {

    private final Path stateDir;

    public EndpointStateStore(Path stateDir) {
        this.stateDir = stateDir;
    }

    public EndpointState load(String endpointId) throws IOException {
        Path f = stateDir.resolve(endpointId + ".properties");
        if (!Files.isRegularFile(f)) {
            return new EndpointState();
        }
        Properties p = new Properties();
        try (java.io.Reader r = Files.newBufferedReader(f, StandardCharsets.UTF_8)) {
            p.load(r);
        }
        EndpointState s = new EndpointState();
        s.connectionState = p.getProperty("connectionState", EndpointState.CONNECTION_UP);
        s.connectionStateTimestamp = p.getProperty("connectionStateTimestamp", "");
        s.serviceState = p.getProperty("serviceState", EndpointState.SERVICE_IN_SERVICE);
        s.serviceStateTimestamp = p.getProperty("serviceStateTimestamp", "");
        s.adminState = p.getProperty("adminState", EndpointState.ADMIN_NORMAL);
        s.adminStateTimestamp = p.getProperty("adminStateTimestamp", "");
        String seq = p.getProperty("lastSuccessfulSequence", "0");
        try {
            s.lastSuccessfulSequence = Long.parseLong(seq.trim());
        } catch (NumberFormatException e) {
            s.lastSuccessfulSequence = 0;
        }
        return s;
    }

    public void save(String endpointId, EndpointState state) throws IOException {
        if (!Files.exists(stateDir)) {
            Files.createDirectories(stateDir);
        }
        Path f = stateDir.resolve(endpointId + ".properties");
        Path tmp = stateDir.resolve(endpointId + ".properties.tmp");
        Properties p = new Properties();
        p.setProperty("connectionState", state.connectionState);
        p.setProperty("connectionStateTimestamp", state.connectionStateTimestamp != null ? state.connectionStateTimestamp : "");
        p.setProperty("serviceState", state.serviceState);
        p.setProperty("serviceStateTimestamp", state.serviceStateTimestamp != null ? state.serviceStateTimestamp : "");
        p.setProperty("adminState", state.adminState);
        p.setProperty("adminStateTimestamp", state.adminStateTimestamp != null ? state.adminStateTimestamp : "");
        p.setProperty("lastSuccessfulSequence", String.valueOf(state.lastSuccessfulSequence));
        try (BufferedWriter w = Files.newBufferedWriter(tmp, StandardCharsets.UTF_8, StandardOpenOption.CREATE, StandardOpenOption.TRUNCATE_EXISTING)) {
            p.store(w, " endpoint " + endpointId);
        }
        Files.move(tmp, f, java.nio.file.StandardCopyOption.REPLACE_EXISTING, java.nio.file.StandardCopyOption.ATOMIC_MOVE);
    }

    /** List endpoint ids that have a state file. */
    public java.util.Set<String> listEndpointIds() throws IOException {
        java.util.Set<String> out = new java.util.HashSet<>();
        if (!Files.isDirectory(stateDir)) return out;
        try (java.util.stream.Stream<Path> stream = Files.list(stateDir)) {
            stream.filter(p -> p.getFileName().toString().endsWith(".properties") && !p.getFileName().toString().endsWith(".tmp"))
                    .forEach(p -> {
                        String name = p.getFileName().toString();
                        out.add(name.substring(0, name.length() - ".properties".length()));
                    });
        }
        return out;
    }
}
