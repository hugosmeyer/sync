# usp_Import_Static vs Informix–MS SQL delta sync

This project (delta sync from Informix to MS SQL) will replace **doc/usp_Import_Static.sql**, which does a full refresh (TRUNCATE + INSERT via OPENQUERY). Below: what the SP does that we do not, and other important differences.

---

## 1. Transformations in the SP we are **not** doing

### 1.1 String trim (LTRIM/RTRIM)

The SP applies `LTRIM(RTRIM(...))` to almost every string column on insert. Our sync **does not trim**; we write values as read from Informix.

- **Impact:** Target may have leading/trailing spaces that the old refresh did not.
- **Options:** Add optional per-column or global “trim strings” in the applier; or configure null default `''` and rely on DB/application to trim where needed.

### 1.2 NULL → default (ISNULL(..., ''))

The SP uses `ISNULL(col, '')` (or similar) on many columns so NULLs become empty string (or another literal). We support this only where configured: **static.ini** per-table `Column = type:literal` (e.g. `chg_netid = char:''`).

- **Impact:** Any column that the SP turned from NULL to `''` (or other default) but we did not configure will stay NULL in the target.
- **Options:** Audit SP for every `ISNULL(..., '')` and add matching entries in static.ini under the right table (e.g. `col = varchar:''`).

### 1.3 Column name mapping (source → different target name)

The SP sometimes inserts into **different column names** on MS SQL than on Informix:

| Table           | Source (Informix)   | Target (MS SQL)   |
|----------------|---------------------|-------------------|
| **chg_charges** | chg_code, chg_description, chg_value, chg_vat_code, chg_ncode, chg_netid, chg_chargef, chg_period, chg_frequency, chg_effective_date, chg_class_id | code, description, value, vat_code, ncode, netid, chargef, charge_period, charge_frequency, effective_date, class_id |
| **cenacodem**   | type, code, description (likely) | [Type], [Code], [Description] (PascalCase / reserved word) |

Our sync uses the **same** column names as the delta (source); we have **no** source→target column rename.

- **Impact:** For **chg_charges**, our sync would try to write into columns named chg_code, chg_description, etc. If the MS SQL table still has code, description, etc., inserts/updates will fail or go to wrong columns unless the target schema is changed to match Informix names.
- **Options:** Either (a) add a column mapping layer in config (e.g. `chg_charges`: source_col → dest_col) and use it in the applier, or (b) change MS SQL tables to use Informix-style names so no mapping is needed.

### 1.4 Column order / mapping (sysdirm)

The SP does:

```sql
INSERT INTO sysdirm SELECT
  LTRIM(RTRIM(ISNULL([key_value], ''))),
  LTRIM(RTRIM(ISNULL([description], ''))),
  LTRIM(RTRIM([system_key]))
FROM OPENQUERY(mtnx87, 'SELECT * FROM sysdirm');
```

So the **target** table has column order: 1 = key_value, 2 = description, 3 = system_key. Informix (and our delta) likely have system_key, key_value, description. So the SP is **reordering** (and renaming if needed) to match a specific MS SQL layout.

- **Impact:** We insert by **name** (INSERT INTO t (col1, col2, col3) VALUES (?,?,?)), so we don’t depend on physical order. If the target table has the same three column **names** as the source, we’re fine. If the target has different names or a different logical order that the SP enforced by position, we need the same column mapping as for chg_charges/cenacodem.

### 1.5 Subset of columns (opcosm)

The SP inserts into **opcosm** only 8 columns: cost_of_sales, description, sales_account, stock_account, cost_of_sales_acc, uplift_account, uplift, spare. The delta (and our DDL) may have more columns. So the SP is **not** copying every column.

- **Impact:** We sync all data columns from the delta. If the MS SQL table has only those 8 columns, we must either sync only those columns (e.g. by config “data columns” list) or the target table must be extended; otherwise we may try to insert into non-existent columns.
- **Options:** Support an explicit “target columns” or “sync columns” list per table so we only apply those (and optionally map names).

---

## 2. Other differences (not just transformations)

### 2.1 Load model

| Aspect        | usp_Import_Static                         | This project (delta sync)                    |
|---------------|-------------------------------------------|----------------------------------------------|
| **Model**     | Full refresh: TRUNCATE + INSERT per table | Incremental: apply I/U/D from delta in order |
| **Source**    | OPENQUERY(mtnx87, 'SELECT * FROM …')     | JDBC to Informix; read from delta tables    |
| **When**      | One batch run (e.g. nightly)              | Continuous or frequent (catch up in sequence) |

So we do **not** truncate; we apply changes. That’s intentional (faster, less downtime). Initial load can be done by a one-off full refresh or by backfilling from Informix once and then switching to delta.

### 2.2 Tables in scope

- The SP truncates and loads **only** the set of tables listed in steps 10–67 (our [Tables] list is aligned with that).
- Steps 68–85 run **UPDATE** on **other** tables: e.g. cesettm, currency_configuration, dcy_dealer_cycle, dpk_dealer_package, dsr_dealer_service, dtproperties, dus_dealer_user, mc_mask_character, Paste Errors, scripts, stkwhm, SystemIcons, test, test1, as_arabic, as_french, as_german, man_mandatory_fields. These are **not** loaded from Informix in the SP; they appear to be MS SQL–side or from another source. Our sync does **not** touch them.

- **Action:** Confirm whether those UPDATE-only tables need to be part of the replacement (e.g. trimmed/normalized after some other process). If yes, they’re out of scope for the current delta sync and would need a separate job or step.

### 2.3 Index management

The SP **drops** several indexes before the bulk load (steps 1–9) and **recreates** them after (steps 86–94) to speed up TRUNCATE/INSERT. Our sync does row-by-row (or batched) I/U/D and does **not** drop or create indexes.

- No change needed for delta sync; index strategy stays as-is on MS SQL.

### 2.4 Operational behaviour

The SP also:

- Sends **email** at start and end (DB mail).
- Writes each step to a **step_info** table (audit/timing).
- Uses **DBCC TRACEON(610)** for minimal logging and **TABLOCK** / **MAXDOP 16** for bulk insert.

We don’t implement any of that. If you need the same “refresh started / refresh finished” and audit trail, that would be a separate job (e.g. wrapper script or agent job) around the sync or a separate “full refresh” path.

---

## 3. Summary: what to add or decide

| Item | Recommendation |
|------|-----------------|
| **Trim (LTRIM/RTRIM)** | Decide: add optional trim in applier (per column or global) or handle elsewhere. |
| **NULL → default** | Fill static.ini with `col = type:''` (or other literal) for every column the SP used with ISNULL(..., ''). |
| **Column renames (chg_charges, cenacodem, etc.)** | Either add source→target column mapping in config and applier, or align MS SQL column names with Informix. |
| **Column subset (e.g. opcosm)** | Ensure we only sync columns that exist on the target (config-driven list or schema check); or extend target schema. |
| **Tables only updated in SP (68–85)** | Decide if they stay as a separate post-step or need to be part of this project. |
| **Email / step_info / TRACEON** | Handle outside the sync (wrapper job or separate “full refresh” procedure) if still required. |

Once these are decided, we can add config options and applier logic (trim, column map, column filter) so the delta sync matches the intended behaviour of the current usp_Import_Static where it matters.
