package sync;

import java.io.IOException;
import java.util.List;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;

/**
 * Run alert command once per MSISDN, substituting {msisdn} and {message}.
 * Runs in a background thread so sync loop is not blocked.
 */
public final class AlertRunner {

    private final List<String> msisdns;
    private final String commandTemplate;
    private final ExecutorService executor = Executors.newSingleThreadExecutor(r -> {
        Thread t = new Thread(r, "alert-runner");
        t.setDaemon(true);
        return t;
    });

    public AlertRunner(List<String> msisdns, String commandTemplate) {
        this.msisdns = msisdns;
        this.commandTemplate = commandTemplate;
    }

    /** Fire alert (system-driven pause or out of service). Replaces {msisdn} and {message} in command. */
    public void alert(String message) {
        if (msisdns == null || msisdns.isEmpty() || commandTemplate == null || commandTemplate.isEmpty())
            return;
        String msg = message != null ? message : "";
        for (String msisdn : msisdns) {
            String cmd = commandTemplate
                    .replace("{msisdn}", msisdn)
                    .replace("{message}", msg);
            executor.submit(() -> runCommand(cmd));
        }
    }

    private void runCommand(String command) {
        if (command == null || command.trim().isEmpty()) return;
        try {
            ProcessBuilder pb = new ProcessBuilder("/bin/sh", "-c", command);
            pb.redirectErrorStream(true);
            Process p = pb.start();
            byte[] buf = new byte[4096];
            int n;
            while ((n = p.getInputStream().read(buf)) >= 0)
                System.out.write(buf, 0, n);
            p.waitFor();
        } catch (IOException | InterruptedException e) {
            System.err.println("[sync] alert command failed: " + e.getMessage());
        }
    }
}
