package sync;

/**
 * Map Informix syscolumns coltype/collength to DDL type string.
 * Base coltype = coltype & 0xFF (strip NOT NULL etc).
 */
public final class ColtypeToDdl {

    public static int baseColtype(int coltype) {
        return coltype & 0xFF;
    }

    public static String toDdl(int coltype, int collength) {
        int base = baseColtype(coltype);
        int len = collength;
        switch (base) {
            case 0:   return len > 0 ? "CHAR(" + len + ")" : "CHAR(1)";
            case 1:   return "SMALLINT";
            case 2:   return "INTEGER";
            case 3:   return "FLOAT";
            case 4:   return "SMALLFLOAT";
            case 5:
                if (len >= 256) {
                    int p = len >> 8, s = len & 0xFF;
                    if (s > 0 && s <= 32 && p > 0 && p <= 32) return "DECIMAL(" + p + "," + s + ")";
                }
                return "DECIMAL(16,2)";
            case 6:   return "SERIAL";
            case 7:   return "DATE";
            case 8:   return "MONEY";
            case 9:   return "NULL";
            case 10:  return "DATETIME YEAR TO FRACTION(3)";
            case 11:  return "BYTE";
            case 12:  return "TEXT";
            case 13:  return len > 0 ? "VARCHAR(" + len + ")" : "VARCHAR(255)";
            case 14:  return "INTERVAL";
            case 15:  return len > 0 ? "NCHAR(" + len + ")" : "NCHAR(1)";
            case 16:  return len > 0 ? "NVARCHAR(" + len + ")" : "NVARCHAR(255)";
            case 17:  return "INT8";
            case 18:  return "SERIAL8";
            case 40:
            case 43:  return len > 0 ? "LVARCHAR(" + len + ")" : "LVARCHAR(255)";
            case 45:  return "BOOLEAN";
            case 52:  return "BIGINT";
            case 53:  return "BIGSERIAL";
            default:  return len > 0 ? "VARCHAR(" + len + ")" : "VARCHAR(255)";
        }
    }

    /** For delta table: no auto-increment (SERIAL -> INTEGER, SERIAL8/BIGSERIAL -> INT8). */
    public static String toDeltaDdl(String ddlType) {
        String u = ddlType.toUpperCase();
        if ("SERIAL".equals(u)) return "INTEGER";
        if ("SERIAL8".equals(u) || "BIGSERIAL".equals(u)) return "INT8";
        return ddlType;
    }
}
