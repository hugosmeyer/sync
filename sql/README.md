# SQL

- **check_keys.sql** — Diagnostic: run in Informix to inspect key discovery (tabid, PK, unique index). Replace `&tabname`, `&tabid`, `&idxname` as needed.
- **clean_pcd_hlr_postcode_test_markers.sql** — Run on **MS SQL (destination) only**. Cleans test markers (u_%, H_%) that cause verify failures. Do not run on Informix or delta tables will flood. If you already ran it on Informix: run sync repeatedly until it reports "Processed 0 rows" to drain the deltas (those updates will then apply on the destination and clear the markers there).
- **delta_ddl.sql**, **triggers.sql** — Generate into this folder and run on Informix:
  - `../bin/gen-ddl -o sql/delta_ddl.sql`
  - `../bin/gen-triggers -o sql/triggers.sql`
