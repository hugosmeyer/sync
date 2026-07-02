package sync;

import com.google.gson.annotations.SerializedName;

import java.util.Map;

/**
 * One test case in the journal file (JSON Lines).
 * - I: key + row (inserted row).
 * - D: key + row (deleted row, for re-insert on reverse).
 * - U: key + old + new (updated row; "new" is the state after update).
 */
public final class TestCaseRecord {

    public String table;   // source table name
    public String op;      // I | D | U
    public Map<String, Object> key;
    public Map<String, Object> row;   // for I and D: full row
    public Map<String, Object> old;   // for U: row before update
    @SerializedName("new")
    public Map<String, Object> new_;  // for U: row after update

    public TestCaseRecord() {}

    public TestCaseRecord(String table, String op, Map<String, Object> key, Map<String, Object> row,
            Map<String, Object> old, Map<String, Object> newRow) {
        this.table = table;
        this.op = (op != null ? op : "I").trim().toUpperCase();
        if (this.op.isEmpty()) this.op = "I";
        this.key = key;
        this.row = row;
        this.old = old;
        this.new_ = newRow;
    }

    /** Expected row on target for verify: for I/U it's the "after" state; for D we expect absence. */
    public Map<String, Object> getExpectedRowForVerify() {
        if ("D".equals(op)) return null;  // row must be absent
        if ("U".equals(op)) return new_;
        return row;
    }

    public boolean isInsert() { return "I".equals(op); }
    public boolean isDelete() { return "D".equals(op); }
    public boolean isUpdate() { return "U".equals(op); }
}
