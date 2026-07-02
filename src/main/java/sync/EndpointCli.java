package sync;

import java.io.File;
import java.nio.file.Paths;
import java.util.List;
import java.util.TimeZone;

/**
 * CLI to view and alter endpoint state.
 * Usage:
 *   EndpointCli --config etc/static.ini [--database etc/database.ini] view [endpointId]
 *   EndpointCli --config ... set-service <endpointId> in_service|out_of_service
 *   EndpointCli --config ... set-admin <endpointId> normal|paused
 *   EndpointCli --config ... set-last-seq <endpointId> <sequence>
 */
public final class EndpointCli {

    public static void main(String[] args) throws Exception {
        String configPath = null;
        String databasePath = null;
        int i = 0;
        for (; i < args.length; i++) {
            if ("--config".equals(args[i]) && i + 1 < args.length) {
                configPath = args[++i];
            } else if ("--database".equals(args[i]) && i + 1 < args.length) {
                databasePath = args[++i];
            } else break;
        }
        if (configPath == null) {
            System.err.println("Usage: EndpointCli --config <path> [--database <path>] <command> ...");
            System.exit(1);
        }
        File f = new File(configPath);
        if (!f.exists()) f = new File("etc/static.ini");
        if (!f.exists()) {
            System.err.println("Config not found: " + configPath);
            System.exit(1);
        }
        SyncConfig cfg = databasePath != null && new File(databasePath).exists()
                ? new SyncConfig(f.toPath(), new File(databasePath).toPath())
                : new SyncConfig(f.toPath());

        if (i >= args.length) {
            System.err.println("Missing command: view | set-service | set-admin | set-last-seq");
            System.exit(1);
        }
        String cmd = args[i++];
        if ("view".equals(cmd)) {
            String oneId = i < args.length ? args[i] : null;
            List<String> ids = cfg.getEndpointIds();
            if (ids.isEmpty()) {
                System.out.println("No endpoints configured. Add [Endpoint.<id>] sections.");
                return;
            }
            if (oneId != null && !ids.contains(oneId)) {
                System.err.println("Unknown endpoint: " + oneId);
                System.exit(1);
            }
            for (String id : ids) {
                if (oneId != null && !oneId.equals(id)) continue;
                EndpointStateStore store = stateStoreFor(cfg, id);
                EndpointState s = store.load(id);
                System.out.println("--- " + id + " ---");
                System.out.println("connection_state=" + s.connectionState + " at " + s.connectionStateTimestamp);
                System.out.println("service_state=" + s.serviceState + " at " + s.serviceStateTimestamp);
                System.out.println("admin_state=" + s.adminState + " at " + s.adminStateTimestamp);
                System.out.println("last_successful_sequence=" + s.lastSuccessfulSequence);
            }
            return;
        }
        if ("set-service".equals(cmd) || "set-admin".equals(cmd) || "set-last-seq".equals(cmd)) {
            if (i + 1 > args.length) {
                System.err.println("Usage: EndpointCli ... " + cmd + " <endpointId> [value]");
                System.exit(1);
            }
            String id = args[i++];
            if (!cfg.getEndpointIds().contains(id)) {
                System.err.println("Unknown endpoint: " + id);
                System.exit(1);
            }
            EndpointStateStore store = stateStoreFor(cfg, id);
            EndpointState s = store.load(id);
            java.text.SimpleDateFormat dateFmt = new java.text.SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss.SSS'Z'");
            dateFmt.setTimeZone(TimeZone.getTimeZone("UTC"));
            String ts = dateFmt.format(new java.util.Date(System.currentTimeMillis()));
            if ("set-service".equals(cmd)) {
                if (i >= args.length) {
                    System.err.println("Expected: in_service | out_of_service");
                    System.exit(1);
                }
                String v = args[i].toLowerCase();
                if ("in_service".equals(v)) s.serviceState = EndpointState.SERVICE_IN_SERVICE;
                else if ("out_of_service".equals(v)) s.serviceState = EndpointState.SERVICE_OUT_OF_SERVICE;
                else { System.err.println("Expected in_service or out_of_service"); System.exit(1); }
                s.serviceStateTimestamp = ts;
            } else if ("set-admin".equals(cmd)) {
                if (i >= args.length) {
                    System.err.println("Expected: normal | paused");
                    System.exit(1);
                }
                String v = args[i].toLowerCase();
                if ("normal".equals(v)) s.adminState = EndpointState.ADMIN_NORMAL;
                else if ("paused".equals(v)) s.adminState = EndpointState.ADMIN_PAUSED;
                else { System.err.println("Expected normal or paused"); System.exit(1); }
                s.adminStateTimestamp = ts;
            } else {
                if (i >= args.length) {
                    System.err.println("Expected: <sequence number>");
                    System.exit(1);
                }
                try {
                    s.lastSuccessfulSequence = Long.parseLong(args[i].trim());
                } catch (NumberFormatException e) {
                    System.err.println("Invalid sequence: " + args[i]);
                    System.exit(1);
                }
            }
            store.save(id, s);
            System.out.println("Updated " + id);
            return;
        }
        System.err.println("Unknown command: " + cmd);
        System.exit(1);
    }

    private static EndpointStateStore stateStoreFor(SyncConfig cfg, String endpointId) {
        String dir = "kafka".equals(endpointId) ? cfg.getKafkaStateDir() : cfg.getEndpointStateDir();
        return new EndpointStateStore(Paths.get(dir));
    }
}
