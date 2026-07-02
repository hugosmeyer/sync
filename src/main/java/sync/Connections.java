package sync;

import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.SQLException;

/** Build JDBC connections from SyncConfig. */
public final class Connections {

    public static Connection openInformix(SyncConfig cfg) throws SQLException {
        String host = cfg.getSourceHost();
        String port = cfg.getSourcePort();
        String database = cfg.getSourceDatabase();
        String server = cfg.getSourceServer();
        String user = cfg.getSourceUser();
        String password = cfg.getSourcePassword();

        StringBuilder url = new StringBuilder("jdbc:informix-sqli://")
            .append(host).append(":").append(port).append("/").append(database)
            .append(":INFORMIXSERVER=").append(server);
        if (user != null && !user.isEmpty()) url.append(";user=").append(user);
        if (password != null && !password.isEmpty()) url.append(";password=").append(password);

        return DriverManager.getConnection(url.toString());
    }

    public static Connection openMssql(SyncConfig cfg) throws SQLException {
        return openMssql(cfg, null);
    }

    /** Open MS SQL connection. When endpointId is null, use [Destination]; else use [Endpoint.endpointId] overrides. */
    public static Connection openMssql(SyncConfig cfg, String endpointId) throws SQLException {
        String host = endpointId != null ? cfg.getEndpointHost(endpointId) : cfg.getDestHost();
        String port = endpointId != null ? cfg.getEndpointPort(endpointId) : cfg.getDestPort();
        String database = endpointId != null ? cfg.getEndpointDatabase(endpointId) : cfg.getDestDatabase();
        String user = endpointId != null ? cfg.getEndpointUser(endpointId) : cfg.getDestUser();
        String password = endpointId != null ? cfg.getEndpointPassword(endpointId) : cfg.getDestPassword();

        String url = "jdbc:sqlserver://" + host + ":" + port
            + ";databaseName=" + database
            + ";encrypt=true;trustServerCertificate=true";

        if (user != null && !user.isEmpty() && password != null && !password.isEmpty()) {
            return DriverManager.getConnection(url, user, password);
        }
        return DriverManager.getConnection(url);
    }
}
