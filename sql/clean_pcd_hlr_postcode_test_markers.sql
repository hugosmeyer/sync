-- =============================================================================
-- DESTINATION (MS SQL) ONLY — DO NOT RUN ON INFORMIX (SOURCE).
-- =============================================================================
-- If you run this on Informix, every UPDATE will fire triggers and fill the
-- delta tables with one row per updated row, and sync will replay them.
-- Run only against the MS SQL destination database.
-- =============================================================================
-- Clean test markers (empty, u_%, H_%) from pcd_hlr_postcode.
-- Syntax: SET col = null (not "is null").

UPDATE pcd_hlr_postcode SET pcd_address_1 = NULL WHERE LEN(ISNULL(pcd_address_1,'')) = 0 OR pcd_address_1 LIKE 'u_%' OR pcd_address_1 LIKE 'H_%';
UPDATE pcd_hlr_postcode SET pcd_address_2 = NULL WHERE LEN(ISNULL(pcd_address_2,'')) = 0 OR pcd_address_2 LIKE 'u_%' OR pcd_address_2 LIKE 'H_%';
UPDATE pcd_hlr_postcode SET pcd_address_3 = NULL WHERE LEN(ISNULL(pcd_address_3,'')) = 0 OR pcd_address_3 LIKE 'u_%' OR pcd_address_3 LIKE 'H_%';
UPDATE pcd_hlr_postcode SET pcd_address_4 = NULL WHERE LEN(ISNULL(pcd_address_4,'')) = 0 OR pcd_address_4 LIKE 'u_%' OR pcd_address_4 LIKE 'H_%';
UPDATE pcd_hlr_postcode SET pcd_address_5 = NULL WHERE LEN(ISNULL(pcd_address_5,'')) = 0 OR pcd_address_5 LIKE 'u_%' OR pcd_address_5 LIKE 'H_%';
UPDATE pcd_hlr_postcode SET pcd_address_6 = NULL WHERE LEN(ISNULL(pcd_address_6,'')) = 0 OR pcd_address_6 LIKE 'u_%' OR pcd_address_6 LIKE 'H_%';
