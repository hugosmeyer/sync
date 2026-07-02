package sync;

import java.io.BufferedReader;
import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

/**
 * Simple INI parser. Sections [Name], key = value. Comments # or ; at line start.
 */
public final class IniReader {

    public static Map<String, Map<String, String>> load(Path path) throws IOException {
        Map<String, Map<String, String>> ini = new HashMap<String, Map<String, String>>();
        String section = "";
        Map<String, String> current = new HashMap<String, String>();
        ini.put("", current);

        BufferedReader r = Files.newBufferedReader(path, StandardCharsets.UTF_8);
        try {
            String line;
            while ((line = r.readLine()) != null) {
                line = line.trim();
                if (line.isEmpty() || line.startsWith("#") || line.startsWith(";")) continue;
                if (line.startsWith("[")) {
                    int end = line.indexOf(']');
                    if (end > 0) {
                        section = line.substring(1, end).trim();
                        current = ini.get(section);
                        if (current == null) {
                            current = new HashMap<String, String>();
                            ini.put(section, current);
                        }
                    }
                    continue;
                }
                int eq = line.indexOf('=');
                if (eq <= 0) continue;
                String key = line.substring(0, eq).trim();
                String value = line.substring(eq + 1).trim();
                if (key.isEmpty()) continue;
                current.put(key, value);
            }
        } finally {
            r.close();
        }
        return ini;
    }

    /** Merge overlay into base (overlay wins). Modifies base and returns it. */
    public static Map<String, Map<String, String>> merge(Map<String, Map<String, String>> base, Map<String, Map<String, String>> overlay) {
        for (Map.Entry<String, Map<String, String>> e : overlay.entrySet()) {
            String secName = e.getKey();
            Map<String, String> sec = base.get(secName);
            if (sec == null) {
                sec = new HashMap<String, String>(e.getValue());
                base.put(secName, sec);
            } else {
                sec.putAll(e.getValue());
            }
        }
        return base;
    }

    public static String get(Map<String, Map<String, String>> ini, String section, String key, String def) {
        Map<String, String> sec = ini.get(section);
        if (sec == null) return def;
        String v = sec.get(key);
        return (v != null && !v.trim().isEmpty()) ? v.trim() : def;
    }

    /** Tables: section "Tables", each key = source table, value = dest table. */
    public static List<TableMapping> getTables(Map<String, Map<String, String>> ini) {
        List<TableMapping> out = new ArrayList<TableMapping>();
        Map<String, String> sec = ini.get("Tables");
        if (sec == null) return out;
        for (Map.Entry<String, String> e : sec.entrySet()) {
            String src = e.getKey().trim();
            String dest = e.getValue().trim();
            if (src.isEmpty() || dest.isEmpty()) continue;
            out.add(new TableMapping(src, dest));
        }
        return out;
    }

    public static class TableMapping {
        public final String sourceTable;
        public final String destTable;
        public TableMapping(String sourceTable, String destTable) {
            this.sourceTable = sourceTable;
            this.destTable = destTable;
        }
    }
}
