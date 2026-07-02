package sync;

import java.sql.Connection;
import java.sql.SQLException;

/**
 * MS SQL endpoint: applies delta rows via JDBC using MssqlApplier.
 * Uses per-endpoint connection (from [Endpoint.id] or [Destination]) and optional query timeout.
 */
public final class MssqlEndpoint implements Endpoint {

    private final String id;
    private final Connection conn;
    private final String schema;
    private final int timeoutMs;

    public MssqlEndpoint(String id, Connection conn, String schema, int timeoutMs) {
        this.id = id;
        this.conn = conn;
        this.schema = schema != null ? schema : "dbo";
        this.timeoutMs = timeoutMs;
    }

    @Override
    public String getId() {
        return id;
    }

    @Override
    public ApplyResult apply(ApplyRequest request) {
        if (request.tableMeta == null) {
            return ApplyResult.fail("missing tableMeta for MS SQL");
        }
        int timeoutSec = timeoutMs > 0 ? Math.max(1, timeoutMs / 1000) : 0;
        try {
            conn.setAutoCommit(false);
            try {
                MssqlApplier.apply(conn, schema, request.tableName, request.op,
                        request.tableMeta.dataColumnNames, request.tableMeta.destDataColumnNames,
                        request.tableMeta.keys, request.tableMeta.destKeys,
                        request.row, request.tableMeta.nullDefaults, timeoutSec);
                conn.commit();
                return ApplyResult.ok();
            } catch (SQLException e) {
                conn.rollback();
                return ApplyResult.fail(e.getMessage());
            }
        } catch (SQLException e) {
            return ApplyResult.fail(e.getMessage());
        }
    }

    @Override
    public boolean isHealthy() {
        try {
            return conn != null && !conn.isClosed() && conn.isValid(3);
        } catch (SQLException e) {
            return false;
        }
    }

    @Override
    public void close() {
        if (conn != null) {
            try { conn.close(); } catch (SQLException ignored) {}
        }
    }
}
