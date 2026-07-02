package sync;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.ArrayList;
import java.util.List;
import java.util.Set;

/**
 * Informix metadata: delta table columns (from systables/syscolumns), primary key (sysconstraints/sysindexes).
 */
public final class InformixMeta {

    /**
     * Get all column names and data-only column names (excluding delta_*) for a delta table.
     * Returns { allColumns (order), dataColumns }.
     */
    public static ColumnMeta getDeltaTableColumns(Connection conn, String deltaTable, Set<String> deltaColumns) throws SQLException {
        int tabid = getTabid(conn, deltaTable);

        List<String> allCols = new ArrayList<String>();
        List<String> dataCols = new ArrayList<String>();
        String sql = "SELECT colno, colname FROM syscolumns WHERE tabid = ? ORDER BY colno";
        PreparedStatement ps = conn.prepareStatement(sql);
        try {
            ps.setInt(1, tabid);
            ResultSet rs = ps.executeQuery();
            try {
                while (rs.next()) {
                    String name = rs.getString(2);
                    if (name == null) continue;
                    name = name.trim().toLowerCase();
                    allCols.add(name);
                    if (!deltaColumns.contains(name)) dataCols.add(name);
                }
            } finally {
                rs.close();
            }
        } finally {
            ps.close();
        }
        return new ColumnMeta(allCols, dataCols);
    }

    public static class ColumnMeta {
        public final List<String> allColumnNames;
        public final List<String> dataColumnNames;
        public ColumnMeta(List<String> allColumnNames, List<String> dataColumnNames) {
            this.allColumnNames = allColumnNames;
            this.dataColumnNames = dataColumnNames;
        }
    }

    static int getTabid(Connection conn, String tableName) throws SQLException {
        String sql = "SELECT tabid FROM systables WHERE tabname = ?";
        PreparedStatement ps = conn.prepareStatement(sql);
        try {
            ps.setString(1, tableName);
            ResultSet rs = ps.executeQuery();
            try {
                if (!rs.next()) throw new SQLException("Table not found: " + tableName);
                return rs.getInt(1);
            } finally {
                rs.close();
            }
        } finally {
            ps.close();
        }
    }

    /** Get primary key column names for a table (from sysconstraints + sysindexes). */
    public static List<String> getPrimaryKeyColumns(Connection conn, String tableName) throws SQLException {
        int tabid = getTabid(conn, tableName);
        String idxname = getPkIdxname(conn, tabid);
        if (idxname == null) return new ArrayList<String>();

        List<Integer> colnos = getIndexPartColnos(conn, tabid, idxname);
        if (colnos.isEmpty()) return new ArrayList<String>();

        return colnosToNames(conn, tabid, colnos);
    }

    /** Get first unique constraint/index column names when table has no primary key. */
    public static List<String> getFirstUniqueKeyColumns(Connection conn, String tableName) throws SQLException {
        int tabid = getTabid(conn, tableName);
        String idxname = getUniqueIdxname(conn, tabid);
        if (idxname == null) idxname = getUniqueIdxnameFromSysindexes(conn, tabid);
        if (idxname == null) return new ArrayList<String>();

        List<Integer> colnos = getIndexPartColnos(conn, tabid, idxname);
        if (colnos.isEmpty()) return new ArrayList<String>();

        return colnosToNames(conn, tabid, colnos);
    }

    static String getPkIdxname(Connection conn, int tabid) throws SQLException {
        String sql = "SELECT idxname FROM sysconstraints WHERE tabid = ? AND constrtype = 'P'";
        PreparedStatement ps = conn.prepareStatement(sql);
        try {
            ps.setInt(1, tabid);
            ResultSet rs = ps.executeQuery();
            try {
                if (!rs.next()) return null;
                return rs.getString(1);
            } finally {
                rs.close();
            }
        } finally {
            ps.close();
        }
    }

    /** Unique constraint from sysconstraints (named UNIQUE constraint). */
    static String getUniqueIdxname(Connection conn, int tabid) throws SQLException {
        String sql = "SELECT idxname FROM sysconstraints WHERE tabid = ? AND constrtype = 'U'";
        PreparedStatement ps = conn.prepareStatement(sql);
        try {
            ps.setInt(1, tabid);
            ResultSet rs = ps.executeQuery();
            try {
                if (!rs.next()) return null;
                return rs.getString(1);
            } finally {
                rs.close();
            }
        } finally {
            ps.close();
        }
    }

    /** Fallback: first unique index from sysindexes (e.g. CREATE UNIQUE INDEX without constraint). */
    static String getUniqueIdxnameFromSysindexes(Connection conn, int tabid) throws SQLException {
        String sql = "SELECT idxname FROM sysindexes WHERE tabid = ? AND (idxtype = 'U' OR idxtype = 'u')";
        PreparedStatement ps = conn.prepareStatement(sql);
        try {
            ps.setInt(1, tabid);
            ResultSet rs = ps.executeQuery();
            try {
                if (!rs.next()) return null;
                return rs.getString(1);
            } finally {
                rs.close();
            }
        } finally {
            ps.close();
        }
    }

    static List<Integer> getIndexPartColnos(Connection conn, int tabid, String idxname) throws SQLException {
        List<Integer> out = new ArrayList<Integer>();
        StringBuilder sb = new StringBuilder("SELECT ");
        for (int i = 1; i <= 16; i++) {
            if (i > 1) sb.append(", ");
            sb.append("part").append(i);
        }
        sb.append(" FROM sysindexes WHERE tabid = ? AND idxname = ?");
        PreparedStatement ps = conn.prepareStatement(sb.toString());
        try {
            ps.setInt(1, tabid);
            ps.setString(2, idxname);
            ResultSet rs = ps.executeQuery();
            try {
                if (!rs.next()) return out;
                for (int i = 1; i <= 16; i++) {
                    int v = rs.getInt(i);
                    if (rs.wasNull() || v == 0) continue;
                    out.add(Math.abs(v));
                }
            } finally {
                rs.close();
            }
        } finally {
            ps.close();
        }
        return out;
    }

    /**
     * Get (colname, ddl_type) for the base table in column order (for generating DDL).
     * Uses systables + syscolumns (colno, colname, coltype, collength).
     */
    public static List<ColDdl> getTableColumnsDdl(Connection conn, String tableName) throws SQLException {
        int tabid = getTabid(conn, tableName);
        String sql = "SELECT colno, colname, coltype, collength FROM syscolumns WHERE tabid = ? ORDER BY colno";
        PreparedStatement ps = conn.prepareStatement(sql);
        try {
            ps.setInt(1, tabid);
            ResultSet rs = ps.executeQuery();
            try {
                List<ColDdl> out = new ArrayList<ColDdl>();
                while (rs.next()) {
                    String name = rs.getString(2);
                    if (name == null) continue;
                    name = name.trim();
                    int ctype = rs.getInt(3);
                    if (rs.wasNull()) ctype = 0;
                    int clen = rs.getInt(4);
                    if (rs.wasNull()) clen = 0;
                    String ddl = ColtypeToDdl.toDdl(ctype, clen);
                    out.add(new ColDdl(name, ddl));
                }
                return out;
            } finally {
                rs.close();
            }
        } finally {
            ps.close();
        }
    }

    public static class ColDdl {
        public final String colname;
        public final String ddlType;
        public ColDdl(String colname, String ddlType) {
            this.colname = colname;
            this.ddlType = ddlType;
        }
    }

    static List<String> colnosToNames(Connection conn, int tabid, List<Integer> colnos) throws SQLException {
        String sql = "SELECT colno, colname FROM syscolumns WHERE tabid = ?";
        PreparedStatement ps = conn.prepareStatement(sql);
        try {
            ps.setInt(1, tabid);
            ResultSet rs = ps.executeQuery();
            try {
                java.util.Map<Integer, String> map = new java.util.HashMap<Integer, String>();
                while (rs.next()) {
                    int colno = rs.getInt(1);
                    String name = rs.getString(2);
                    if (name != null) map.put(colno, name.trim().toLowerCase());
                }
                List<String> out = new ArrayList<String>();
                for (Integer c : colnos) {
                    String n = map.get(c);
                    if (n != null) out.add(n);
                }
                return out;
            } finally {
                rs.close();
            }
        } finally {
            ps.close();
        }
    }
}
