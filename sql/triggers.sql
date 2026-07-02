-- Shared sequence for global order across all delta tables (create once, then create triggers).
CREATE SEQUENCE static_sync_seq;
-- If NEXTVAL in trigger fails (some Informix versions), use an SPL function that returns static_sync_seq.NEXTVAL and call it from the trigger.

-- Migration: drop queue triggers first (they reference the registry table), then drop registry table.
DROP TRIGGER IF EXISTS tr_tpa_tariff_aux_trgdlt_queue;
DROP TRIGGER IF EXISTS tr_vpn_provider_netwk_trgdlt_queue;
DROP TRIGGER IF EXISTS tr_histdesc_trgdlt_queue;
DROP TRIGGER IF EXISTS tr_uri_right_trgdlt_queue;
DROP TRIGGER IF EXISTS tr_cut_cust_type_trgdlt_queue;
DROP TRIGGER IF EXISTS tr_svr_serv_rule_trgdlt_queue;
DROP TRIGGER IF EXISTS tr_hh_hierarchy_head_trgdlt_queue;
DROP TRIGGER IF EXISTS tr_ts_tariff_service_trgdlt_queue;
DROP TRIGGER IF EXISTS tr_sdl_serial_dealer_trgdlt_queue;
DROP TRIGGER IF EXISTS tr_atv_crd_limit_step_trgdlt_queue;
DROP TRIGGER IF EXISTS tr_nm_netmat_trgdlt_queue;
DROP TRIGGER IF EXISTS tr_us_user_def_trgdlt_queue;
DROP TRIGGER IF EXISTS tr_hcd_hier_cfg_dets_trgdlt_queue;
DROP TRIGGER IF EXISTS tr_opservm_trgdlt_queue;
DROP TRIGGER IF EXISTS tr_sysdirm_trgdlt_queue;
DROP TRIGGER IF EXISTS tr_dealers_trgdlt_queue;
DROP TRIGGER IF EXISTS tr_pt_pay_type_trgdlt_queue;
DROP TRIGGER IF EXISTS tr_sks_key_setting_trgdlt_queue;
DROP TRIGGER IF EXISTS tr_ur_user_restrict_trgdlt_queue;
DROP TRIGGER IF EXISTS tr_uut_user_right_trgdlt_queue;
DROP TRIGGER IF EXISTS tr_slp_salesperson_trgdlt_queue;
DROP TRIGGER IF EXISTS tr_act_acc_types_trgdlt_queue;
DROP TRIGGER IF EXISTS tr_ht_hierarchy_type_trgdlt_queue;
DROP TRIGGER IF EXISTS tr_sortcodes_trgdlt_queue;
DROP TRIGGER IF EXISTS tr_pcd_hlr_postcode_trgdlt_queue;
DROP TRIGGER IF EXISTS tr_ura_right_attrb_trgdlt_queue;
DROP TRIGGER IF EXISTS tr_cenacodem_trgdlt_queue;
DROP TRIGGER IF EXISTS tr_tt_type_text_trgdlt_queue;
DROP TRIGGER IF EXISTS tr_bcd_bill_cycle_def_trgdlt_queue;
DROP TRIGGER IF EXISTS tr_lt_letter_types_trgdlt_queue;
DROP TRIGGER IF EXISTS tr_spv_param_values_trgdlt_queue;
DROP TRIGGER IF EXISTS tr_chg_charges_trgdlt_queue;
DROP TRIGGER IF EXISTS tr_rc_reason_code_trgdlt_queue;
DROP TRIGGER IF EXISTS tr_vsr2_service_aux_trgdlt_queue;
DROP TRIGGER IF EXISTS tr_cr_credit_category_trgdlt_queue;
DROP TRIGGER IF EXISTS tr_dp_department_def_trgdlt_queue;
DROP TRIGGER IF EXISTS tr_spc_param_config_trgdlt_queue;
DROP TRIGGER IF EXISTS tr_spp_param_package_trgdlt_queue;
DROP TRIGGER IF EXISTS tr_uur_user_role_trgdlt_queue;
DROP TRIGGER IF EXISTS tr_plsuppm_trgdlt_queue;
DROP TRIGGER IF EXISTS tr_tp_tariff_plan_trgdlt_queue;
DROP TRIGGER IF EXISTS tr_ei_eppix_isis_trgdlt_queue;
DROP TRIGGER IF EXISTS tr_vpk_package_trgdlt_queue;
DROP TRIGGER IF EXISTS tr_vst_service_types_trgdlt_queue;
DROP TRIGGER IF EXISTS tr_urr_role_right_trgdlt_queue;
DROP TRIGGER IF EXISTS tr_opcosm_trgdlt_queue;
DROP TRIGGER IF EXISTS tr_fc_field_criteria_trgdlt_queue;
DROP TRIGGER IF EXISTS tr_spt_serv_para_tar_trgdlt_queue;
DROP TRIGGER IF EXISTS tr_hlr_home_loc_reg_trgdlt_queue;
DROP TRIGGER IF EXISTS tr_vps_package_serv_trgdlt_queue;
DROP TRIGGER IF EXISTS tr_dot_doc_type_trgdlt_queue;
DROP TRIGGER IF EXISTS tr_mgr_mig_rule_trgdlt_queue;
DROP TRIGGER IF EXISTS tr_vpr_provider_trgdlt_queue;
DROP TRIGGER IF EXISTS tr_as_message_trgdlt_queue;
DROP TRIGGER IF EXISTS tr_reg_region_trgdlt_queue;
DROP TRIGGER IF EXISTS tr_pcs_postcode_style_trgdlt_queue;
DROP TRIGGER IF EXISTS tr_ntt_ntwrk_trf_type_trgdlt_queue;
DROP TRIGGER IF EXISTS tr_vsr_service_trgdlt_queue;
DROP TABLE IF EXISTS dtt_delta_triggered_tables;  -- Informix 12.10+; else use DROP TABLE dtt_delta_triggered_tables (fails if table absent).

-- Registry (dirty style): one row per table, has_updates flag. Sync only scans tables with has_updates='Y'.
CREATE TABLE dtt_delta_triggered_tables (
  source_table VARCHAR(128) NOT NULL PRIMARY KEY,
  has_updates CHAR(1) NOT NULL DEFAULT 'N'
) in caux6dbs;

DROP TRIGGER IF EXISTS tr_tpa_tariff_aux_trgdlt_ins;
CREATE TRIGGER tr_tpa_tariff_aux_trgdlt_ins
  INSERT ON tpa_tariff_aux REFERENCING NEW AS new_ins
  FOR EACH ROW
  (
    INSERT INTO tpa_tariff_aux_trgdlt (tpa_tariff, tpa_audience, tpa_promo_sub, tpa_normal_sub, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_ins.tpa_tariff, new_ins.tpa_audience, new_ins.tpa_promo_sub, new_ins.tpa_normal_sub, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'I')
  );

DROP TRIGGER IF EXISTS tr_tpa_tariff_aux_trgdlt_upd;
CREATE TRIGGER tr_tpa_tariff_aux_trgdlt_upd
  UPDATE ON tpa_tariff_aux REFERENCING NEW AS new_upd
  FOR EACH ROW
  (
    INSERT INTO tpa_tariff_aux_trgdlt (tpa_tariff, tpa_audience, tpa_promo_sub, tpa_normal_sub, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_upd.tpa_tariff, new_upd.tpa_audience, new_upd.tpa_promo_sub, new_upd.tpa_normal_sub, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'U')
  );

DROP TRIGGER IF EXISTS tr_tpa_tariff_aux_trgdlt_del;
CREATE TRIGGER tr_tpa_tariff_aux_trgdlt_del
  DELETE ON tpa_tariff_aux REFERENCING OLD AS old_del
  FOR EACH ROW
  (
    INSERT INTO tpa_tariff_aux_trgdlt (tpa_tariff, tpa_audience, tpa_promo_sub, tpa_normal_sub, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (old_del.tpa_tariff, old_del.tpa_audience, old_del.tpa_promo_sub, old_del.tpa_normal_sub, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'D')
  );

-- Trigger on delta table: notify registry.
DROP TRIGGER IF EXISTS tr_tpa_tariff_aux_trgdlt_queue;
CREATE TRIGGER tr_tpa_tariff_aux_trgdlt_queue
  INSERT ON tpa_tariff_aux_trgdlt REFERENCING NEW AS n
  FOR EACH ROW
  (
    UPDATE dtt_delta_triggered_tables SET has_updates = 'Y' WHERE source_table = 'tpa_tariff_aux'
  );

DROP TRIGGER IF EXISTS tr_vpn_provider_netwk_trgdlt_ins;
CREATE TRIGGER tr_vpn_provider_netwk_trgdlt_ins
  INSERT ON vpn_provider_netwk REFERENCING NEW AS new_ins
  FOR EACH ROW
  (
    INSERT INTO vpn_provider_netwk_trgdlt (vpn_provider_id, vpn_network_prefix, vpn_msisdn_mask, vpn_sim_mask, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_ins.vpn_provider_id, new_ins.vpn_network_prefix, new_ins.vpn_msisdn_mask, new_ins.vpn_sim_mask, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'I')
  );

DROP TRIGGER IF EXISTS tr_vpn_provider_netwk_trgdlt_upd;
CREATE TRIGGER tr_vpn_provider_netwk_trgdlt_upd
  UPDATE ON vpn_provider_netwk REFERENCING NEW AS new_upd
  FOR EACH ROW
  (
    INSERT INTO vpn_provider_netwk_trgdlt (vpn_provider_id, vpn_network_prefix, vpn_msisdn_mask, vpn_sim_mask, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_upd.vpn_provider_id, new_upd.vpn_network_prefix, new_upd.vpn_msisdn_mask, new_upd.vpn_sim_mask, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'U')
  );

DROP TRIGGER IF EXISTS tr_vpn_provider_netwk_trgdlt_del;
CREATE TRIGGER tr_vpn_provider_netwk_trgdlt_del
  DELETE ON vpn_provider_netwk REFERENCING OLD AS old_del
  FOR EACH ROW
  (
    INSERT INTO vpn_provider_netwk_trgdlt (vpn_provider_id, vpn_network_prefix, vpn_msisdn_mask, vpn_sim_mask, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (old_del.vpn_provider_id, old_del.vpn_network_prefix, old_del.vpn_msisdn_mask, old_del.vpn_sim_mask, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'D')
  );

-- Trigger on delta table: notify registry.
DROP TRIGGER IF EXISTS tr_vpn_provider_netwk_trgdlt_queue;
CREATE TRIGGER tr_vpn_provider_netwk_trgdlt_queue
  INSERT ON vpn_provider_netwk_trgdlt REFERENCING NEW AS n
  FOR EACH ROW
  (
    UPDATE dtt_delta_triggered_tables SET has_updates = 'Y' WHERE source_table = 'vpn_provider_netwk'
  );

DROP TRIGGER IF EXISTS tr_histdesc_trgdlt_ins;
CREATE TRIGGER tr_histdesc_trgdlt_ins
  INSERT ON histdesc REFERENCING NEW AS new_ins
  FOR EACH ROW
  (
    INSERT INTO histdesc_trgdlt (dcode, ddesc, dflag, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_ins.dcode, new_ins.ddesc, new_ins.dflag, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'I')
  );

DROP TRIGGER IF EXISTS tr_histdesc_trgdlt_upd;
CREATE TRIGGER tr_histdesc_trgdlt_upd
  UPDATE ON histdesc REFERENCING NEW AS new_upd
  FOR EACH ROW
  (
    INSERT INTO histdesc_trgdlt (dcode, ddesc, dflag, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_upd.dcode, new_upd.ddesc, new_upd.dflag, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'U')
  );

DROP TRIGGER IF EXISTS tr_histdesc_trgdlt_del;
CREATE TRIGGER tr_histdesc_trgdlt_del
  DELETE ON histdesc REFERENCING OLD AS old_del
  FOR EACH ROW
  (
    INSERT INTO histdesc_trgdlt (dcode, ddesc, dflag, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (old_del.dcode, old_del.ddesc, old_del.dflag, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'D')
  );

-- Trigger on delta table: notify registry.
DROP TRIGGER IF EXISTS tr_histdesc_trgdlt_queue;
CREATE TRIGGER tr_histdesc_trgdlt_queue
  INSERT ON histdesc_trgdlt REFERENCING NEW AS n
  FOR EACH ROW
  (
    UPDATE dtt_delta_triggered_tables SET has_updates = 'Y' WHERE source_table = 'histdesc'
  );

DROP TRIGGER IF EXISTS tr_uri_right_trgdlt_ins;
CREATE TRIGGER tr_uri_right_trgdlt_ins
  INSERT ON uri_right REFERENCING NEW AS new_ins
  FOR EACH ROW
  (
    INSERT INTO uri_right_trgdlt (uri_right_id, uri_right_name, uri_group, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_ins.uri_right_id, new_ins.uri_right_name, new_ins.uri_group, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'I')
  );

DROP TRIGGER IF EXISTS tr_uri_right_trgdlt_upd;
CREATE TRIGGER tr_uri_right_trgdlt_upd
  UPDATE ON uri_right REFERENCING NEW AS new_upd
  FOR EACH ROW
  (
    INSERT INTO uri_right_trgdlt (uri_right_id, uri_right_name, uri_group, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_upd.uri_right_id, new_upd.uri_right_name, new_upd.uri_group, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'U')
  );

DROP TRIGGER IF EXISTS tr_uri_right_trgdlt_del;
CREATE TRIGGER tr_uri_right_trgdlt_del
  DELETE ON uri_right REFERENCING OLD AS old_del
  FOR EACH ROW
  (
    INSERT INTO uri_right_trgdlt (uri_right_id, uri_right_name, uri_group, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (old_del.uri_right_id, old_del.uri_right_name, old_del.uri_group, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'D')
  );

-- Trigger on delta table: notify registry.
DROP TRIGGER IF EXISTS tr_uri_right_trgdlt_queue;
CREATE TRIGGER tr_uri_right_trgdlt_queue
  INSERT ON uri_right_trgdlt REFERENCING NEW AS n
  FOR EACH ROW
  (
    UPDATE dtt_delta_triggered_tables SET has_updates = 'Y' WHERE source_table = 'uri_right'
  );

DROP TRIGGER IF EXISTS tr_cut_cust_type_trgdlt_ins;
CREATE TRIGGER tr_cut_cust_type_trgdlt_ins
  INSERT ON cut_cust_type REFERENCING NEW AS new_ins
  FOR EACH ROW
  (
    INSERT INTO cut_cust_type_trgdlt (cut_cust_type, cut_description, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_ins.cut_cust_type, new_ins.cut_description, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'I')
  );

DROP TRIGGER IF EXISTS tr_cut_cust_type_trgdlt_upd;
CREATE TRIGGER tr_cut_cust_type_trgdlt_upd
  UPDATE ON cut_cust_type REFERENCING NEW AS new_upd
  FOR EACH ROW
  (
    INSERT INTO cut_cust_type_trgdlt (cut_cust_type, cut_description, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_upd.cut_cust_type, new_upd.cut_description, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'U')
  );

DROP TRIGGER IF EXISTS tr_cut_cust_type_trgdlt_del;
CREATE TRIGGER tr_cut_cust_type_trgdlt_del
  DELETE ON cut_cust_type REFERENCING OLD AS old_del
  FOR EACH ROW
  (
    INSERT INTO cut_cust_type_trgdlt (cut_cust_type, cut_description, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (old_del.cut_cust_type, old_del.cut_description, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'D')
  );

-- Trigger on delta table: notify registry.
DROP TRIGGER IF EXISTS tr_cut_cust_type_trgdlt_queue;
CREATE TRIGGER tr_cut_cust_type_trgdlt_queue
  INSERT ON cut_cust_type_trgdlt REFERENCING NEW AS n
  FOR EACH ROW
  (
    UPDATE dtt_delta_triggered_tables SET has_updates = 'Y' WHERE source_table = 'cut_cust_type'
  );

DROP TRIGGER IF EXISTS tr_svr_serv_rule_trgdlt_ins;
CREATE TRIGGER tr_svr_serv_rule_trgdlt_ins
  INSERT ON svr_serv_rule REFERENCING NEW AS new_ins
  FOR EACH ROW
  (
    INSERT INTO svr_serv_rule_trgdlt (svr_primary_serv, svr_serv_type, svr_target_serv, svr_serv_hierarchy, svr_net_tar, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_ins.svr_primary_serv, new_ins.svr_serv_type, new_ins.svr_target_serv, new_ins.svr_serv_hierarchy, new_ins.svr_net_tar, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'I')
  );

DROP TRIGGER IF EXISTS tr_svr_serv_rule_trgdlt_upd;
CREATE TRIGGER tr_svr_serv_rule_trgdlt_upd
  UPDATE ON svr_serv_rule REFERENCING NEW AS new_upd
  FOR EACH ROW
  (
    INSERT INTO svr_serv_rule_trgdlt (svr_primary_serv, svr_serv_type, svr_target_serv, svr_serv_hierarchy, svr_net_tar, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_upd.svr_primary_serv, new_upd.svr_serv_type, new_upd.svr_target_serv, new_upd.svr_serv_hierarchy, new_upd.svr_net_tar, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'U')
  );

DROP TRIGGER IF EXISTS tr_svr_serv_rule_trgdlt_del;
CREATE TRIGGER tr_svr_serv_rule_trgdlt_del
  DELETE ON svr_serv_rule REFERENCING OLD AS old_del
  FOR EACH ROW
  (
    INSERT INTO svr_serv_rule_trgdlt (svr_primary_serv, svr_serv_type, svr_target_serv, svr_serv_hierarchy, svr_net_tar, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (old_del.svr_primary_serv, old_del.svr_serv_type, old_del.svr_target_serv, old_del.svr_serv_hierarchy, old_del.svr_net_tar, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'D')
  );

-- Trigger on delta table: notify registry.
DROP TRIGGER IF EXISTS tr_svr_serv_rule_trgdlt_queue;
CREATE TRIGGER tr_svr_serv_rule_trgdlt_queue
  INSERT ON svr_serv_rule_trgdlt REFERENCING NEW AS n
  FOR EACH ROW
  (
    UPDATE dtt_delta_triggered_tables SET has_updates = 'Y' WHERE source_table = 'svr_serv_rule'
  );

DROP TRIGGER IF EXISTS tr_hh_hierarchy_head_trgdlt_ins;
CREATE TRIGGER tr_hh_hierarchy_head_trgdlt_ins
  INSERT ON hh_hierarchy_head REFERENCING NEW AS new_ins
  FOR EACH ROW
  (
    INSERT INTO hh_hierarchy_head_trgdlt (hh_type, hh_serial, hh_name, hh_active_date, hh_deactive_date, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_ins.hh_type, new_ins.hh_serial, new_ins.hh_name, new_ins.hh_active_date, new_ins.hh_deactive_date, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'I')
  );

DROP TRIGGER IF EXISTS tr_hh_hierarchy_head_trgdlt_upd;
CREATE TRIGGER tr_hh_hierarchy_head_trgdlt_upd
  UPDATE ON hh_hierarchy_head REFERENCING NEW AS new_upd
  FOR EACH ROW
  (
    INSERT INTO hh_hierarchy_head_trgdlt (hh_type, hh_serial, hh_name, hh_active_date, hh_deactive_date, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_upd.hh_type, new_upd.hh_serial, new_upd.hh_name, new_upd.hh_active_date, new_upd.hh_deactive_date, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'U')
  );

DROP TRIGGER IF EXISTS tr_hh_hierarchy_head_trgdlt_del;
CREATE TRIGGER tr_hh_hierarchy_head_trgdlt_del
  DELETE ON hh_hierarchy_head REFERENCING OLD AS old_del
  FOR EACH ROW
  (
    INSERT INTO hh_hierarchy_head_trgdlt (hh_type, hh_serial, hh_name, hh_active_date, hh_deactive_date, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (old_del.hh_type, old_del.hh_serial, old_del.hh_name, old_del.hh_active_date, old_del.hh_deactive_date, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'D')
  );

-- Trigger on delta table: notify registry.
DROP TRIGGER IF EXISTS tr_hh_hierarchy_head_trgdlt_queue;
CREATE TRIGGER tr_hh_hierarchy_head_trgdlt_queue
  INSERT ON hh_hierarchy_head_trgdlt REFERENCING NEW AS n
  FOR EACH ROW
  (
    UPDATE dtt_delta_triggered_tables SET has_updates = 'Y' WHERE source_table = 'hh_hierarchy_head'
  );

DROP TRIGGER IF EXISTS tr_ts_tariff_service_trgdlt_ins;
CREATE TRIGGER tr_ts_tariff_service_trgdlt_ins
  INSERT ON ts_tariff_service REFERENCING NEW AS new_ins
  FOR EACH ROW
  (
    INSERT INTO ts_tariff_service_trgdlt (ts_package_code, ts_internal_tariff, ts_service_code, ts_net_serv_code, ts_act_charge, ts_tdeact_charge, ts_react_charge, ts_pdeact_charge, ts_sub_charge1, ts_sub_charge2, ts_sub_charge3, ts_charge_period, ts_charge_freq, ts_discount_ref, ts_act_inclusive, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_ins.ts_package_code, new_ins.ts_internal_tariff, new_ins.ts_service_code, new_ins.ts_net_serv_code, new_ins.ts_act_charge, new_ins.ts_tdeact_charge, new_ins.ts_react_charge, new_ins.ts_pdeact_charge, new_ins.ts_sub_charge1, new_ins.ts_sub_charge2, new_ins.ts_sub_charge3, new_ins.ts_charge_period, new_ins.ts_charge_freq, new_ins.ts_discount_ref, new_ins.ts_act_inclusive, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'I')
  );

DROP TRIGGER IF EXISTS tr_ts_tariff_service_trgdlt_upd;
CREATE TRIGGER tr_ts_tariff_service_trgdlt_upd
  UPDATE ON ts_tariff_service REFERENCING NEW AS new_upd
  FOR EACH ROW
  (
    INSERT INTO ts_tariff_service_trgdlt (ts_package_code, ts_internal_tariff, ts_service_code, ts_net_serv_code, ts_act_charge, ts_tdeact_charge, ts_react_charge, ts_pdeact_charge, ts_sub_charge1, ts_sub_charge2, ts_sub_charge3, ts_charge_period, ts_charge_freq, ts_discount_ref, ts_act_inclusive, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_upd.ts_package_code, new_upd.ts_internal_tariff, new_upd.ts_service_code, new_upd.ts_net_serv_code, new_upd.ts_act_charge, new_upd.ts_tdeact_charge, new_upd.ts_react_charge, new_upd.ts_pdeact_charge, new_upd.ts_sub_charge1, new_upd.ts_sub_charge2, new_upd.ts_sub_charge3, new_upd.ts_charge_period, new_upd.ts_charge_freq, new_upd.ts_discount_ref, new_upd.ts_act_inclusive, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'U')
  );

DROP TRIGGER IF EXISTS tr_ts_tariff_service_trgdlt_del;
CREATE TRIGGER tr_ts_tariff_service_trgdlt_del
  DELETE ON ts_tariff_service REFERENCING OLD AS old_del
  FOR EACH ROW
  (
    INSERT INTO ts_tariff_service_trgdlt (ts_package_code, ts_internal_tariff, ts_service_code, ts_net_serv_code, ts_act_charge, ts_tdeact_charge, ts_react_charge, ts_pdeact_charge, ts_sub_charge1, ts_sub_charge2, ts_sub_charge3, ts_charge_period, ts_charge_freq, ts_discount_ref, ts_act_inclusive, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (old_del.ts_package_code, old_del.ts_internal_tariff, old_del.ts_service_code, old_del.ts_net_serv_code, old_del.ts_act_charge, old_del.ts_tdeact_charge, old_del.ts_react_charge, old_del.ts_pdeact_charge, old_del.ts_sub_charge1, old_del.ts_sub_charge2, old_del.ts_sub_charge3, old_del.ts_charge_period, old_del.ts_charge_freq, old_del.ts_discount_ref, old_del.ts_act_inclusive, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'D')
  );

-- Trigger on delta table: notify registry.
DROP TRIGGER IF EXISTS tr_ts_tariff_service_trgdlt_queue;
CREATE TRIGGER tr_ts_tariff_service_trgdlt_queue
  INSERT ON ts_tariff_service_trgdlt REFERENCING NEW AS n
  FOR EACH ROW
  (
    UPDATE dtt_delta_triggered_tables SET has_updates = 'Y' WHERE source_table = 'ts_tariff_service'
  );

DROP TRIGGER IF EXISTS tr_sdl_serial_dealer_trgdlt_ins;
CREATE TRIGGER tr_sdl_serial_dealer_trgdlt_ins
  INSERT ON sdl_serial_dealer REFERENCING NEW AS new_ins
  FOR EACH ROW
  (
    INSERT INTO sdl_serial_dealer_trgdlt (sdl_serial, sdl_dealer_id, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_ins.sdl_serial, new_ins.sdl_dealer_id, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'I')
  );

DROP TRIGGER IF EXISTS tr_sdl_serial_dealer_trgdlt_upd;
CREATE TRIGGER tr_sdl_serial_dealer_trgdlt_upd
  UPDATE ON sdl_serial_dealer REFERENCING NEW AS new_upd
  FOR EACH ROW
  (
    INSERT INTO sdl_serial_dealer_trgdlt (sdl_serial, sdl_dealer_id, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_upd.sdl_serial, new_upd.sdl_dealer_id, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'U')
  );

DROP TRIGGER IF EXISTS tr_sdl_serial_dealer_trgdlt_del;
CREATE TRIGGER tr_sdl_serial_dealer_trgdlt_del
  DELETE ON sdl_serial_dealer REFERENCING OLD AS old_del
  FOR EACH ROW
  (
    INSERT INTO sdl_serial_dealer_trgdlt (sdl_serial, sdl_dealer_id, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (old_del.sdl_serial, old_del.sdl_dealer_id, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'D')
  );

-- Trigger on delta table: notify registry.
DROP TRIGGER IF EXISTS tr_sdl_serial_dealer_trgdlt_queue;
CREATE TRIGGER tr_sdl_serial_dealer_trgdlt_queue
  INSERT ON sdl_serial_dealer_trgdlt REFERENCING NEW AS n
  FOR EACH ROW
  (
    UPDATE dtt_delta_triggered_tables SET has_updates = 'Y' WHERE source_table = 'sdl_serial_dealer'
  );

DROP TRIGGER IF EXISTS tr_atv_crd_limit_step_trgdlt_ins;
CREATE TRIGGER tr_atv_crd_limit_step_trgdlt_ins
  INSERT ON atv_crd_limit_step REFERENCING NEW AS new_ins
  FOR EACH ROW
  (
    INSERT INTO atv_crd_limit_step_trgdlt (atv_acc_type_id, atv_downgrade_val, atv_upgrade_val, atv_dn_step_allow, atv_up_step_allow, atv_lmt_min, atv_lmt_max, atv_lmt_mech, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_ins.atv_acc_type_id, new_ins.atv_downgrade_val, new_ins.atv_upgrade_val, new_ins.atv_dn_step_allow, new_ins.atv_up_step_allow, new_ins.atv_lmt_min, new_ins.atv_lmt_max, new_ins.atv_lmt_mech, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'I')
  );

DROP TRIGGER IF EXISTS tr_atv_crd_limit_step_trgdlt_upd;
CREATE TRIGGER tr_atv_crd_limit_step_trgdlt_upd
  UPDATE ON atv_crd_limit_step REFERENCING NEW AS new_upd
  FOR EACH ROW
  (
    INSERT INTO atv_crd_limit_step_trgdlt (atv_acc_type_id, atv_downgrade_val, atv_upgrade_val, atv_dn_step_allow, atv_up_step_allow, atv_lmt_min, atv_lmt_max, atv_lmt_mech, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_upd.atv_acc_type_id, new_upd.atv_downgrade_val, new_upd.atv_upgrade_val, new_upd.atv_dn_step_allow, new_upd.atv_up_step_allow, new_upd.atv_lmt_min, new_upd.atv_lmt_max, new_upd.atv_lmt_mech, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'U')
  );

DROP TRIGGER IF EXISTS tr_atv_crd_limit_step_trgdlt_del;
CREATE TRIGGER tr_atv_crd_limit_step_trgdlt_del
  DELETE ON atv_crd_limit_step REFERENCING OLD AS old_del
  FOR EACH ROW
  (
    INSERT INTO atv_crd_limit_step_trgdlt (atv_acc_type_id, atv_downgrade_val, atv_upgrade_val, atv_dn_step_allow, atv_up_step_allow, atv_lmt_min, atv_lmt_max, atv_lmt_mech, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (old_del.atv_acc_type_id, old_del.atv_downgrade_val, old_del.atv_upgrade_val, old_del.atv_dn_step_allow, old_del.atv_up_step_allow, old_del.atv_lmt_min, old_del.atv_lmt_max, old_del.atv_lmt_mech, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'D')
  );

-- Trigger on delta table: notify registry.
DROP TRIGGER IF EXISTS tr_atv_crd_limit_step_trgdlt_queue;
CREATE TRIGGER tr_atv_crd_limit_step_trgdlt_queue
  INSERT ON atv_crd_limit_step_trgdlt REFERENCING NEW AS n
  FOR EACH ROW
  (
    UPDATE dtt_delta_triggered_tables SET has_updates = 'Y' WHERE source_table = 'atv_crd_limit_step'
  );

DROP TRIGGER IF EXISTS tr_nm_netmat_trgdlt_ins;
CREATE TRIGGER tr_nm_netmat_trgdlt_ins
  INSERT ON nm_netmat REFERENCING NEW AS new_ins
  FOR EACH ROW
  (
    INSERT INTO nm_netmat_trgdlt (nm_internal_tariff, nm_network_tariff, nm_contract_period, nm_ntwrk_contr_per, nm_min_canc_period, nm_higher_mig_type, nm_lower_mig_type, nm_same_mig_type, nm_network_id, nm_net_type, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_ins.nm_internal_tariff, new_ins.nm_network_tariff, new_ins.nm_contract_period, new_ins.nm_ntwrk_contr_per, new_ins.nm_min_canc_period, new_ins.nm_higher_mig_type, new_ins.nm_lower_mig_type, new_ins.nm_same_mig_type, new_ins.nm_network_id, new_ins.nm_net_type, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'I')
  );

DROP TRIGGER IF EXISTS tr_nm_netmat_trgdlt_upd;
CREATE TRIGGER tr_nm_netmat_trgdlt_upd
  UPDATE ON nm_netmat REFERENCING NEW AS new_upd
  FOR EACH ROW
  (
    INSERT INTO nm_netmat_trgdlt (nm_internal_tariff, nm_network_tariff, nm_contract_period, nm_ntwrk_contr_per, nm_min_canc_period, nm_higher_mig_type, nm_lower_mig_type, nm_same_mig_type, nm_network_id, nm_net_type, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_upd.nm_internal_tariff, new_upd.nm_network_tariff, new_upd.nm_contract_period, new_upd.nm_ntwrk_contr_per, new_upd.nm_min_canc_period, new_upd.nm_higher_mig_type, new_upd.nm_lower_mig_type, new_upd.nm_same_mig_type, new_upd.nm_network_id, new_upd.nm_net_type, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'U')
  );

DROP TRIGGER IF EXISTS tr_nm_netmat_trgdlt_del;
CREATE TRIGGER tr_nm_netmat_trgdlt_del
  DELETE ON nm_netmat REFERENCING OLD AS old_del
  FOR EACH ROW
  (
    INSERT INTO nm_netmat_trgdlt (nm_internal_tariff, nm_network_tariff, nm_contract_period, nm_ntwrk_contr_per, nm_min_canc_period, nm_higher_mig_type, nm_lower_mig_type, nm_same_mig_type, nm_network_id, nm_net_type, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (old_del.nm_internal_tariff, old_del.nm_network_tariff, old_del.nm_contract_period, old_del.nm_ntwrk_contr_per, old_del.nm_min_canc_period, old_del.nm_higher_mig_type, old_del.nm_lower_mig_type, old_del.nm_same_mig_type, old_del.nm_network_id, old_del.nm_net_type, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'D')
  );

-- Trigger on delta table: notify registry.
DROP TRIGGER IF EXISTS tr_nm_netmat_trgdlt_queue;
CREATE TRIGGER tr_nm_netmat_trgdlt_queue
  INSERT ON nm_netmat_trgdlt REFERENCING NEW AS n
  FOR EACH ROW
  (
    UPDATE dtt_delta_triggered_tables SET has_updates = 'Y' WHERE source_table = 'nm_netmat'
  );

DROP TRIGGER IF EXISTS tr_us_user_def_trgdlt_ins;
CREATE TRIGGER tr_us_user_def_trgdlt_ins
  INSERT ON us_user_def REFERENCING NEW AS new_ins
  FOR EACH ROW
  (
    INSERT INTO us_user_def_trgdlt (us_login, us_name, us_department, us_password, us_email, us_diary_suspended, us_standin, us_standin_as_mgr, us_external_type, us_external_code, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_ins.us_login, new_ins.us_name, new_ins.us_department, new_ins.us_password, new_ins.us_email, new_ins.us_diary_suspended, new_ins.us_standin, new_ins.us_standin_as_mgr, new_ins.us_external_type, new_ins.us_external_code, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'I')
  );

DROP TRIGGER IF EXISTS tr_us_user_def_trgdlt_upd;
CREATE TRIGGER tr_us_user_def_trgdlt_upd
  UPDATE ON us_user_def REFERENCING NEW AS new_upd
  FOR EACH ROW
  (
    INSERT INTO us_user_def_trgdlt (us_login, us_name, us_department, us_password, us_email, us_diary_suspended, us_standin, us_standin_as_mgr, us_external_type, us_external_code, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_upd.us_login, new_upd.us_name, new_upd.us_department, new_upd.us_password, new_upd.us_email, new_upd.us_diary_suspended, new_upd.us_standin, new_upd.us_standin_as_mgr, new_upd.us_external_type, new_upd.us_external_code, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'U')
  );

DROP TRIGGER IF EXISTS tr_us_user_def_trgdlt_del;
CREATE TRIGGER tr_us_user_def_trgdlt_del
  DELETE ON us_user_def REFERENCING OLD AS old_del
  FOR EACH ROW
  (
    INSERT INTO us_user_def_trgdlt (us_login, us_name, us_department, us_password, us_email, us_diary_suspended, us_standin, us_standin_as_mgr, us_external_type, us_external_code, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (old_del.us_login, old_del.us_name, old_del.us_department, old_del.us_password, old_del.us_email, old_del.us_diary_suspended, old_del.us_standin, old_del.us_standin_as_mgr, old_del.us_external_type, old_del.us_external_code, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'D')
  );

-- Trigger on delta table: notify registry.
DROP TRIGGER IF EXISTS tr_us_user_def_trgdlt_queue;
CREATE TRIGGER tr_us_user_def_trgdlt_queue
  INSERT ON us_user_def_trgdlt REFERENCING NEW AS n
  FOR EACH ROW
  (
    UPDATE dtt_delta_triggered_tables SET has_updates = 'Y' WHERE source_table = 'us_user_def'
  );

DROP TRIGGER IF EXISTS tr_hcd_hier_cfg_dets_trgdlt_ins;
CREATE TRIGGER tr_hcd_hier_cfg_dets_trgdlt_ins
  INSERT ON hcd_hier_cfg_dets REFERENCING NEW AS new_ins
  FOR EACH ROW
  (
    INSERT INTO hcd_hier_cfg_dets_trgdlt (hcd_hch_id, hcd_value, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_ins.hcd_hch_id, new_ins.hcd_value, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'I')
  );

DROP TRIGGER IF EXISTS tr_hcd_hier_cfg_dets_trgdlt_upd;
CREATE TRIGGER tr_hcd_hier_cfg_dets_trgdlt_upd
  UPDATE ON hcd_hier_cfg_dets REFERENCING NEW AS new_upd
  FOR EACH ROW
  (
    INSERT INTO hcd_hier_cfg_dets_trgdlt (hcd_hch_id, hcd_value, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_upd.hcd_hch_id, new_upd.hcd_value, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'U')
  );

DROP TRIGGER IF EXISTS tr_hcd_hier_cfg_dets_trgdlt_del;
CREATE TRIGGER tr_hcd_hier_cfg_dets_trgdlt_del
  DELETE ON hcd_hier_cfg_dets REFERENCING OLD AS old_del
  FOR EACH ROW
  (
    INSERT INTO hcd_hier_cfg_dets_trgdlt (hcd_hch_id, hcd_value, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (old_del.hcd_hch_id, old_del.hcd_value, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'D')
  );

-- Trigger on delta table: notify registry.
DROP TRIGGER IF EXISTS tr_hcd_hier_cfg_dets_trgdlt_queue;
CREATE TRIGGER tr_hcd_hier_cfg_dets_trgdlt_queue
  INSERT ON hcd_hier_cfg_dets_trgdlt REFERENCING NEW AS n
  FOR EACH ROW
  (
    UPDATE dtt_delta_triggered_tables SET has_updates = 'Y' WHERE source_table = 'hcd_hier_cfg_dets'
  );

DROP TRIGGER IF EXISTS tr_opservm_trgdlt_ins;
CREATE TRIGGER tr_opservm_trgdlt_ins
  INSERT ON opservm REFERENCING NEW AS new_ins
  FOR EACH ROW
  (
    INSERT INTO opservm_trgdlt (product, description, long_description, unit_of_sale, vat_category, prod_disc_code, nominal_category, product_group_a, product_group_b, product_group_c, list_price, cost, weight, unit_group, vat_inclusive_flag, unit_qty_per_price, vat_type, stage_category, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_ins.product, new_ins.description, new_ins.long_description, new_ins.unit_of_sale, new_ins.vat_category, new_ins.prod_disc_code, new_ins.nominal_category, new_ins.product_group_a, new_ins.product_group_b, new_ins.product_group_c, new_ins.list_price, new_ins.cost, new_ins.weight, new_ins.unit_group, new_ins.vat_inclusive_flag, new_ins.unit_qty_per_price, new_ins.vat_type, new_ins.stage_category, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'I')
  );

DROP TRIGGER IF EXISTS tr_opservm_trgdlt_upd;
CREATE TRIGGER tr_opservm_trgdlt_upd
  UPDATE ON opservm REFERENCING NEW AS new_upd
  FOR EACH ROW
  (
    INSERT INTO opservm_trgdlt (product, description, long_description, unit_of_sale, vat_category, prod_disc_code, nominal_category, product_group_a, product_group_b, product_group_c, list_price, cost, weight, unit_group, vat_inclusive_flag, unit_qty_per_price, vat_type, stage_category, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_upd.product, new_upd.description, new_upd.long_description, new_upd.unit_of_sale, new_upd.vat_category, new_upd.prod_disc_code, new_upd.nominal_category, new_upd.product_group_a, new_upd.product_group_b, new_upd.product_group_c, new_upd.list_price, new_upd.cost, new_upd.weight, new_upd.unit_group, new_upd.vat_inclusive_flag, new_upd.unit_qty_per_price, new_upd.vat_type, new_upd.stage_category, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'U')
  );

DROP TRIGGER IF EXISTS tr_opservm_trgdlt_del;
CREATE TRIGGER tr_opservm_trgdlt_del
  DELETE ON opservm REFERENCING OLD AS old_del
  FOR EACH ROW
  (
    INSERT INTO opservm_trgdlt (product, description, long_description, unit_of_sale, vat_category, prod_disc_code, nominal_category, product_group_a, product_group_b, product_group_c, list_price, cost, weight, unit_group, vat_inclusive_flag, unit_qty_per_price, vat_type, stage_category, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (old_del.product, old_del.description, old_del.long_description, old_del.unit_of_sale, old_del.vat_category, old_del.prod_disc_code, old_del.nominal_category, old_del.product_group_a, old_del.product_group_b, old_del.product_group_c, old_del.list_price, old_del.cost, old_del.weight, old_del.unit_group, old_del.vat_inclusive_flag, old_del.unit_qty_per_price, old_del.vat_type, old_del.stage_category, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'D')
  );

-- Trigger on delta table: notify registry.
DROP TRIGGER IF EXISTS tr_opservm_trgdlt_queue;
CREATE TRIGGER tr_opservm_trgdlt_queue
  INSERT ON opservm_trgdlt REFERENCING NEW AS n
  FOR EACH ROW
  (
    UPDATE dtt_delta_triggered_tables SET has_updates = 'Y' WHERE source_table = 'opservm'
  );

DROP TRIGGER IF EXISTS tr_sysdirm_trgdlt_ins;
CREATE TRIGGER tr_sysdirm_trgdlt_ins
  INSERT ON sysdirm REFERENCING NEW AS new_ins
  FOR EACH ROW
  (
    INSERT INTO sysdirm_trgdlt (system_key, key_value, description, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_ins.system_key, new_ins.key_value, new_ins.description, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'I')
  );

DROP TRIGGER IF EXISTS tr_sysdirm_trgdlt_upd;
CREATE TRIGGER tr_sysdirm_trgdlt_upd
  UPDATE ON sysdirm REFERENCING NEW AS new_upd
  FOR EACH ROW
  (
    INSERT INTO sysdirm_trgdlt (system_key, key_value, description, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_upd.system_key, new_upd.key_value, new_upd.description, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'U')
  );

DROP TRIGGER IF EXISTS tr_sysdirm_trgdlt_del;
CREATE TRIGGER tr_sysdirm_trgdlt_del
  DELETE ON sysdirm REFERENCING OLD AS old_del
  FOR EACH ROW
  (
    INSERT INTO sysdirm_trgdlt (system_key, key_value, description, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (old_del.system_key, old_del.key_value, old_del.description, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'D')
  );

-- Trigger on delta table: notify registry.
DROP TRIGGER IF EXISTS tr_sysdirm_trgdlt_queue;
CREATE TRIGGER tr_sysdirm_trgdlt_queue
  INSERT ON sysdirm_trgdlt REFERENCING NEW AS n
  FOR EACH ROW
  (
    UPDATE dtt_delta_triggered_tables SET has_updates = 'Y' WHERE source_table = 'sysdirm'
  );

DROP TRIGGER IF EXISTS tr_dealers_trgdlt_ins;
CREATE TRIGGER tr_dealers_trgdlt_ins
  INSERT ON dealers REFERENCING NEW AS new_ins
  FOR EACH ROW
  (
    INSERT INTO dealers_trgdlt (dealer_id, pl_acc_no, comm_plan, deal_type, activ_mtd, deact_mtd, reven_mtd, activ_ytd, deact_ytd, itemi_ytd, reven_ytd, commi_ytd, activ_cum, deact_cum, itemi_cum, reven_cum, commi_cum, last_comm, barr_indi, claw_bac1, claw_bac2, dealer_nl, qual_period, qbonusytd, date_created, claw_int1, claw_val1, claw_int2, claw_val2, epos_flag, acc_min_qty, acc_curr_qty, acc_ship_qty, region, dealer_group, dealer_direct, dealer_active, dealer_inactive, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_ins.dealer_id, new_ins.pl_acc_no, new_ins.comm_plan, new_ins.deal_type, new_ins.activ_mtd, new_ins.deact_mtd, new_ins.reven_mtd, new_ins.activ_ytd, new_ins.deact_ytd, new_ins.itemi_ytd, new_ins.reven_ytd, new_ins.commi_ytd, new_ins.activ_cum, new_ins.deact_cum, new_ins.itemi_cum, new_ins.reven_cum, new_ins.commi_cum, new_ins.last_comm, new_ins.barr_indi, new_ins.claw_bac1, new_ins.claw_bac2, new_ins.dealer_nl, new_ins.qual_period, new_ins.qbonusytd, new_ins.date_created, new_ins.claw_int1, new_ins.claw_val1, new_ins.claw_int2, new_ins.claw_val2, new_ins.epos_flag, new_ins.acc_min_qty, new_ins.acc_curr_qty, new_ins.acc_ship_qty, new_ins.region, new_ins.dealer_group, new_ins.dealer_direct, new_ins.dealer_active, new_ins.dealer_inactive, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'I')
  );

DROP TRIGGER IF EXISTS tr_dealers_trgdlt_upd;
CREATE TRIGGER tr_dealers_trgdlt_upd
  UPDATE ON dealers REFERENCING NEW AS new_upd
  FOR EACH ROW
  (
    INSERT INTO dealers_trgdlt (dealer_id, pl_acc_no, comm_plan, deal_type, activ_mtd, deact_mtd, reven_mtd, activ_ytd, deact_ytd, itemi_ytd, reven_ytd, commi_ytd, activ_cum, deact_cum, itemi_cum, reven_cum, commi_cum, last_comm, barr_indi, claw_bac1, claw_bac2, dealer_nl, qual_period, qbonusytd, date_created, claw_int1, claw_val1, claw_int2, claw_val2, epos_flag, acc_min_qty, acc_curr_qty, acc_ship_qty, region, dealer_group, dealer_direct, dealer_active, dealer_inactive, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_upd.dealer_id, new_upd.pl_acc_no, new_upd.comm_plan, new_upd.deal_type, new_upd.activ_mtd, new_upd.deact_mtd, new_upd.reven_mtd, new_upd.activ_ytd, new_upd.deact_ytd, new_upd.itemi_ytd, new_upd.reven_ytd, new_upd.commi_ytd, new_upd.activ_cum, new_upd.deact_cum, new_upd.itemi_cum, new_upd.reven_cum, new_upd.commi_cum, new_upd.last_comm, new_upd.barr_indi, new_upd.claw_bac1, new_upd.claw_bac2, new_upd.dealer_nl, new_upd.qual_period, new_upd.qbonusytd, new_upd.date_created, new_upd.claw_int1, new_upd.claw_val1, new_upd.claw_int2, new_upd.claw_val2, new_upd.epos_flag, new_upd.acc_min_qty, new_upd.acc_curr_qty, new_upd.acc_ship_qty, new_upd.region, new_upd.dealer_group, new_upd.dealer_direct, new_upd.dealer_active, new_upd.dealer_inactive, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'U')
  );

DROP TRIGGER IF EXISTS tr_dealers_trgdlt_del;
CREATE TRIGGER tr_dealers_trgdlt_del
  DELETE ON dealers REFERENCING OLD AS old_del
  FOR EACH ROW
  (
    INSERT INTO dealers_trgdlt (dealer_id, pl_acc_no, comm_plan, deal_type, activ_mtd, deact_mtd, reven_mtd, activ_ytd, deact_ytd, itemi_ytd, reven_ytd, commi_ytd, activ_cum, deact_cum, itemi_cum, reven_cum, commi_cum, last_comm, barr_indi, claw_bac1, claw_bac2, dealer_nl, qual_period, qbonusytd, date_created, claw_int1, claw_val1, claw_int2, claw_val2, epos_flag, acc_min_qty, acc_curr_qty, acc_ship_qty, region, dealer_group, dealer_direct, dealer_active, dealer_inactive, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (old_del.dealer_id, old_del.pl_acc_no, old_del.comm_plan, old_del.deal_type, old_del.activ_mtd, old_del.deact_mtd, old_del.reven_mtd, old_del.activ_ytd, old_del.deact_ytd, old_del.itemi_ytd, old_del.reven_ytd, old_del.commi_ytd, old_del.activ_cum, old_del.deact_cum, old_del.itemi_cum, old_del.reven_cum, old_del.commi_cum, old_del.last_comm, old_del.barr_indi, old_del.claw_bac1, old_del.claw_bac2, old_del.dealer_nl, old_del.qual_period, old_del.qbonusytd, old_del.date_created, old_del.claw_int1, old_del.claw_val1, old_del.claw_int2, old_del.claw_val2, old_del.epos_flag, old_del.acc_min_qty, old_del.acc_curr_qty, old_del.acc_ship_qty, old_del.region, old_del.dealer_group, old_del.dealer_direct, old_del.dealer_active, old_del.dealer_inactive, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'D')
  );

-- Trigger on delta table: notify registry.
DROP TRIGGER IF EXISTS tr_dealers_trgdlt_queue;
CREATE TRIGGER tr_dealers_trgdlt_queue
  INSERT ON dealers_trgdlt REFERENCING NEW AS n
  FOR EACH ROW
  (
    UPDATE dtt_delta_triggered_tables SET has_updates = 'Y' WHERE source_table = 'dealers'
  );

DROP TRIGGER IF EXISTS tr_pt_pay_type_trgdlt_ins;
CREATE TRIGGER tr_pt_pay_type_trgdlt_ins
  INSERT ON pt_pay_type REFERENCING NEW AS new_ins
  FOR EACH ROW
  (
    INSERT INTO pt_pay_type_trgdlt (pt_pay_ref, pt_desc, pt_collection, pt_coll_type, pt_output, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_ins.pt_pay_ref, new_ins.pt_desc, new_ins.pt_collection, new_ins.pt_coll_type, new_ins.pt_output, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'I')
  );

DROP TRIGGER IF EXISTS tr_pt_pay_type_trgdlt_upd;
CREATE TRIGGER tr_pt_pay_type_trgdlt_upd
  UPDATE ON pt_pay_type REFERENCING NEW AS new_upd
  FOR EACH ROW
  (
    INSERT INTO pt_pay_type_trgdlt (pt_pay_ref, pt_desc, pt_collection, pt_coll_type, pt_output, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_upd.pt_pay_ref, new_upd.pt_desc, new_upd.pt_collection, new_upd.pt_coll_type, new_upd.pt_output, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'U')
  );

DROP TRIGGER IF EXISTS tr_pt_pay_type_trgdlt_del;
CREATE TRIGGER tr_pt_pay_type_trgdlt_del
  DELETE ON pt_pay_type REFERENCING OLD AS old_del
  FOR EACH ROW
  (
    INSERT INTO pt_pay_type_trgdlt (pt_pay_ref, pt_desc, pt_collection, pt_coll_type, pt_output, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (old_del.pt_pay_ref, old_del.pt_desc, old_del.pt_collection, old_del.pt_coll_type, old_del.pt_output, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'D')
  );

-- Trigger on delta table: notify registry.
DROP TRIGGER IF EXISTS tr_pt_pay_type_trgdlt_queue;
CREATE TRIGGER tr_pt_pay_type_trgdlt_queue
  INSERT ON pt_pay_type_trgdlt REFERENCING NEW AS n
  FOR EACH ROW
  (
    UPDATE dtt_delta_triggered_tables SET has_updates = 'Y' WHERE source_table = 'pt_pay_type'
  );

DROP TRIGGER IF EXISTS tr_sks_key_setting_trgdlt_ins;
CREATE TRIGGER tr_sks_key_setting_trgdlt_ins
  INSERT ON sks_key_setting REFERENCING NEW AS new_ins
  FOR EACH ROW
  (
    INSERT INTO sks_key_setting_trgdlt (sks_key_code, sks_value, sks_comment, sks_timestamp, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_ins.sks_key_code, new_ins.sks_value, new_ins.sks_comment, new_ins.sks_timestamp, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'I')
  );

DROP TRIGGER IF EXISTS tr_sks_key_setting_trgdlt_upd;
CREATE TRIGGER tr_sks_key_setting_trgdlt_upd
  UPDATE ON sks_key_setting REFERENCING NEW AS new_upd
  FOR EACH ROW
  (
    INSERT INTO sks_key_setting_trgdlt (sks_key_code, sks_value, sks_comment, sks_timestamp, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_upd.sks_key_code, new_upd.sks_value, new_upd.sks_comment, new_upd.sks_timestamp, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'U')
  );

DROP TRIGGER IF EXISTS tr_sks_key_setting_trgdlt_del;
CREATE TRIGGER tr_sks_key_setting_trgdlt_del
  DELETE ON sks_key_setting REFERENCING OLD AS old_del
  FOR EACH ROW
  (
    INSERT INTO sks_key_setting_trgdlt (sks_key_code, sks_value, sks_comment, sks_timestamp, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (old_del.sks_key_code, old_del.sks_value, old_del.sks_comment, old_del.sks_timestamp, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'D')
  );

-- Trigger on delta table: notify registry.
DROP TRIGGER IF EXISTS tr_sks_key_setting_trgdlt_queue;
CREATE TRIGGER tr_sks_key_setting_trgdlt_queue
  INSERT ON sks_key_setting_trgdlt REFERENCING NEW AS n
  FOR EACH ROW
  (
    UPDATE dtt_delta_triggered_tables SET has_updates = 'Y' WHERE source_table = 'sks_key_setting'
  );

DROP TRIGGER IF EXISTS tr_ur_user_restrict_trgdlt_ins;
CREATE TRIGGER tr_ur_user_restrict_trgdlt_ins
  INSERT ON ur_user_restrict REFERENCING NEW AS new_ins
  FOR EACH ROW
  (
    INSERT INTO ur_user_restrict_trgdlt (ur_right_id, ur_type, ur_group_id, ur_code, ur_add, ur_remove, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_ins.ur_right_id, new_ins.ur_type, new_ins.ur_group_id, new_ins.ur_code, new_ins.ur_add, new_ins.ur_remove, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'I')
  );

DROP TRIGGER IF EXISTS tr_ur_user_restrict_trgdlt_upd;
CREATE TRIGGER tr_ur_user_restrict_trgdlt_upd
  UPDATE ON ur_user_restrict REFERENCING NEW AS new_upd
  FOR EACH ROW
  (
    INSERT INTO ur_user_restrict_trgdlt (ur_right_id, ur_type, ur_group_id, ur_code, ur_add, ur_remove, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_upd.ur_right_id, new_upd.ur_type, new_upd.ur_group_id, new_upd.ur_code, new_upd.ur_add, new_upd.ur_remove, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'U')
  );

DROP TRIGGER IF EXISTS tr_ur_user_restrict_trgdlt_del;
CREATE TRIGGER tr_ur_user_restrict_trgdlt_del
  DELETE ON ur_user_restrict REFERENCING OLD AS old_del
  FOR EACH ROW
  (
    INSERT INTO ur_user_restrict_trgdlt (ur_right_id, ur_type, ur_group_id, ur_code, ur_add, ur_remove, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (old_del.ur_right_id, old_del.ur_type, old_del.ur_group_id, old_del.ur_code, old_del.ur_add, old_del.ur_remove, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'D')
  );

-- Trigger on delta table: notify registry.
DROP TRIGGER IF EXISTS tr_ur_user_restrict_trgdlt_queue;
CREATE TRIGGER tr_ur_user_restrict_trgdlt_queue
  INSERT ON ur_user_restrict_trgdlt REFERENCING NEW AS n
  FOR EACH ROW
  (
    UPDATE dtt_delta_triggered_tables SET has_updates = 'Y' WHERE source_table = 'ur_user_restrict'
  );

DROP TRIGGER IF EXISTS tr_uut_user_right_trgdlt_ins;
CREATE TRIGGER tr_uut_user_right_trgdlt_ins
  INSERT ON uut_user_right REFERENCING NEW AS new_ins
  FOR EACH ROW
  (
    INSERT INTO uut_user_right_trgdlt (uut_login, uut_right_id, uut_attrib_id, uut_add_remove, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_ins.uut_login, new_ins.uut_right_id, new_ins.uut_attrib_id, new_ins.uut_add_remove, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'I')
  );

DROP TRIGGER IF EXISTS tr_uut_user_right_trgdlt_upd;
CREATE TRIGGER tr_uut_user_right_trgdlt_upd
  UPDATE ON uut_user_right REFERENCING NEW AS new_upd
  FOR EACH ROW
  (
    INSERT INTO uut_user_right_trgdlt (uut_login, uut_right_id, uut_attrib_id, uut_add_remove, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_upd.uut_login, new_upd.uut_right_id, new_upd.uut_attrib_id, new_upd.uut_add_remove, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'U')
  );

DROP TRIGGER IF EXISTS tr_uut_user_right_trgdlt_del;
CREATE TRIGGER tr_uut_user_right_trgdlt_del
  DELETE ON uut_user_right REFERENCING OLD AS old_del
  FOR EACH ROW
  (
    INSERT INTO uut_user_right_trgdlt (uut_login, uut_right_id, uut_attrib_id, uut_add_remove, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (old_del.uut_login, old_del.uut_right_id, old_del.uut_attrib_id, old_del.uut_add_remove, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'D')
  );

-- Trigger on delta table: notify registry.
DROP TRIGGER IF EXISTS tr_uut_user_right_trgdlt_queue;
CREATE TRIGGER tr_uut_user_right_trgdlt_queue
  INSERT ON uut_user_right_trgdlt REFERENCING NEW AS n
  FOR EACH ROW
  (
    UPDATE dtt_delta_triggered_tables SET has_updates = 'Y' WHERE source_table = 'uut_user_right'
  );

DROP TRIGGER IF EXISTS tr_slp_salesperson_trgdlt_ins;
CREATE TRIGGER tr_slp_salesperson_trgdlt_ins
  INSERT ON slp_salesperson REFERENCING NEW AS new_ins
  FOR EACH ROW
  (
    INSERT INTO slp_salesperson_trgdlt (slp_salesperson_id, slp_name, slp_dealer_id, slp_active_date, slp_inactive_date, slp_mtn_no, slp_region, slp_department, slp_ind_manager, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_ins.slp_salesperson_id, new_ins.slp_name, new_ins.slp_dealer_id, new_ins.slp_active_date, new_ins.slp_inactive_date, new_ins.slp_mtn_no, new_ins.slp_region, new_ins.slp_department, new_ins.slp_ind_manager, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'I')
  );

DROP TRIGGER IF EXISTS tr_slp_salesperson_trgdlt_upd;
CREATE TRIGGER tr_slp_salesperson_trgdlt_upd
  UPDATE ON slp_salesperson REFERENCING NEW AS new_upd
  FOR EACH ROW
  (
    INSERT INTO slp_salesperson_trgdlt (slp_salesperson_id, slp_name, slp_dealer_id, slp_active_date, slp_inactive_date, slp_mtn_no, slp_region, slp_department, slp_ind_manager, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_upd.slp_salesperson_id, new_upd.slp_name, new_upd.slp_dealer_id, new_upd.slp_active_date, new_upd.slp_inactive_date, new_upd.slp_mtn_no, new_upd.slp_region, new_upd.slp_department, new_upd.slp_ind_manager, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'U')
  );

DROP TRIGGER IF EXISTS tr_slp_salesperson_trgdlt_del;
CREATE TRIGGER tr_slp_salesperson_trgdlt_del
  DELETE ON slp_salesperson REFERENCING OLD AS old_del
  FOR EACH ROW
  (
    INSERT INTO slp_salesperson_trgdlt (slp_salesperson_id, slp_name, slp_dealer_id, slp_active_date, slp_inactive_date, slp_mtn_no, slp_region, slp_department, slp_ind_manager, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (old_del.slp_salesperson_id, old_del.slp_name, old_del.slp_dealer_id, old_del.slp_active_date, old_del.slp_inactive_date, old_del.slp_mtn_no, old_del.slp_region, old_del.slp_department, old_del.slp_ind_manager, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'D')
  );

-- Trigger on delta table: notify registry.
DROP TRIGGER IF EXISTS tr_slp_salesperson_trgdlt_queue;
CREATE TRIGGER tr_slp_salesperson_trgdlt_queue
  INSERT ON slp_salesperson_trgdlt REFERENCING NEW AS n
  FOR EACH ROW
  (
    UPDATE dtt_delta_triggered_tables SET has_updates = 'Y' WHERE source_table = 'slp_salesperson'
  );

DROP TRIGGER IF EXISTS tr_act_acc_types_trgdlt_ins;
CREATE TRIGGER tr_act_acc_types_trgdlt_ins
  INSERT ON act_acc_types REFERENCING NEW AS new_ins
  FOR EACH ROW
  (
    INSERT INTO act_acc_types_trgdlt (act_acc_id, act_acc_type, act_mnp_type, act_use_le, act_segment, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_ins.act_acc_id, new_ins.act_acc_type, new_ins.act_mnp_type, new_ins.act_use_le, new_ins.act_segment, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'I')
  );

DROP TRIGGER IF EXISTS tr_act_acc_types_trgdlt_upd;
CREATE TRIGGER tr_act_acc_types_trgdlt_upd
  UPDATE ON act_acc_types REFERENCING NEW AS new_upd
  FOR EACH ROW
  (
    INSERT INTO act_acc_types_trgdlt (act_acc_id, act_acc_type, act_mnp_type, act_use_le, act_segment, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_upd.act_acc_id, new_upd.act_acc_type, new_upd.act_mnp_type, new_upd.act_use_le, new_upd.act_segment, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'U')
  );

DROP TRIGGER IF EXISTS tr_act_acc_types_trgdlt_del;
CREATE TRIGGER tr_act_acc_types_trgdlt_del
  DELETE ON act_acc_types REFERENCING OLD AS old_del
  FOR EACH ROW
  (
    INSERT INTO act_acc_types_trgdlt (act_acc_id, act_acc_type, act_mnp_type, act_use_le, act_segment, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (old_del.act_acc_id, old_del.act_acc_type, old_del.act_mnp_type, old_del.act_use_le, old_del.act_segment, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'D')
  );

-- Trigger on delta table: notify registry.
DROP TRIGGER IF EXISTS tr_act_acc_types_trgdlt_queue;
CREATE TRIGGER tr_act_acc_types_trgdlt_queue
  INSERT ON act_acc_types_trgdlt REFERENCING NEW AS n
  FOR EACH ROW
  (
    UPDATE dtt_delta_triggered_tables SET has_updates = 'Y' WHERE source_table = 'act_acc_types'
  );

DROP TRIGGER IF EXISTS tr_ht_hierarchy_type_trgdlt_ins;
CREATE TRIGGER tr_ht_hierarchy_type_trgdlt_ins
  INSERT ON ht_hierarchy_type REFERENCING NEW AS new_ins
  FOR EACH ROW
  (
    INSERT INTO ht_hierarchy_type_trgdlt (ht_type, ht_desc, ht_service_code, ht_multi, ht_view, ht_modify, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_ins.ht_type, new_ins.ht_desc, new_ins.ht_service_code, new_ins.ht_multi, new_ins.ht_view, new_ins.ht_modify, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'I')
  );

DROP TRIGGER IF EXISTS tr_ht_hierarchy_type_trgdlt_upd;
CREATE TRIGGER tr_ht_hierarchy_type_trgdlt_upd
  UPDATE ON ht_hierarchy_type REFERENCING NEW AS new_upd
  FOR EACH ROW
  (
    INSERT INTO ht_hierarchy_type_trgdlt (ht_type, ht_desc, ht_service_code, ht_multi, ht_view, ht_modify, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_upd.ht_type, new_upd.ht_desc, new_upd.ht_service_code, new_upd.ht_multi, new_upd.ht_view, new_upd.ht_modify, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'U')
  );

DROP TRIGGER IF EXISTS tr_ht_hierarchy_type_trgdlt_del;
CREATE TRIGGER tr_ht_hierarchy_type_trgdlt_del
  DELETE ON ht_hierarchy_type REFERENCING OLD AS old_del
  FOR EACH ROW
  (
    INSERT INTO ht_hierarchy_type_trgdlt (ht_type, ht_desc, ht_service_code, ht_multi, ht_view, ht_modify, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (old_del.ht_type, old_del.ht_desc, old_del.ht_service_code, old_del.ht_multi, old_del.ht_view, old_del.ht_modify, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'D')
  );

-- Trigger on delta table: notify registry.
DROP TRIGGER IF EXISTS tr_ht_hierarchy_type_trgdlt_queue;
CREATE TRIGGER tr_ht_hierarchy_type_trgdlt_queue
  INSERT ON ht_hierarchy_type_trgdlt REFERENCING NEW AS n
  FOR EACH ROW
  (
    UPDATE dtt_delta_triggered_tables SET has_updates = 'Y' WHERE source_table = 'ht_hierarchy_type'
  );

DROP TRIGGER IF EXISTS tr_sortcodes_trgdlt_ins;
CREATE TRIGGER tr_sortcodes_trgdlt_ins
  INSERT ON sortcodes REFERENCING NEW AS new_ins
  FOR EACH ROW
  (
    INSERT INTO sortcodes_trgdlt (sortcode, bank_name, town, postcode, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_ins.sortcode, new_ins.bank_name, new_ins.town, new_ins.postcode, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'I')
  );

DROP TRIGGER IF EXISTS tr_sortcodes_trgdlt_upd;
CREATE TRIGGER tr_sortcodes_trgdlt_upd
  UPDATE ON sortcodes REFERENCING NEW AS new_upd
  FOR EACH ROW
  (
    INSERT INTO sortcodes_trgdlt (sortcode, bank_name, town, postcode, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_upd.sortcode, new_upd.bank_name, new_upd.town, new_upd.postcode, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'U')
  );

DROP TRIGGER IF EXISTS tr_sortcodes_trgdlt_del;
CREATE TRIGGER tr_sortcodes_trgdlt_del
  DELETE ON sortcodes REFERENCING OLD AS old_del
  FOR EACH ROW
  (
    INSERT INTO sortcodes_trgdlt (sortcode, bank_name, town, postcode, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (old_del.sortcode, old_del.bank_name, old_del.town, old_del.postcode, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'D')
  );

-- Trigger on delta table: notify registry.
DROP TRIGGER IF EXISTS tr_sortcodes_trgdlt_queue;
CREATE TRIGGER tr_sortcodes_trgdlt_queue
  INSERT ON sortcodes_trgdlt REFERENCING NEW AS n
  FOR EACH ROW
  (
    UPDATE dtt_delta_triggered_tables SET has_updates = 'Y' WHERE source_table = 'sortcodes'
  );

DROP TRIGGER IF EXISTS tr_pcd_hlr_postcode_trgdlt_ins;
CREATE TRIGGER tr_pcd_hlr_postcode_trgdlt_ins
  INSERT ON pcd_hlr_postcode REFERENCING NEW AS new_ins
  FOR EACH ROW
  (
    INSERT INTO pcd_hlr_postcode_trgdlt (pcd_id, pcd_postcode, pcd_country_code, pcd_postcode_style, pcd_hlr, pcd_address_1, pcd_address_2, pcd_address_3, pcd_address_4, pcd_address_5, pcd_address_6, pcd_general_1, pcd_general_2, pcd_general_3, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_ins.pcd_id, new_ins.pcd_postcode, new_ins.pcd_country_code, new_ins.pcd_postcode_style, new_ins.pcd_hlr, new_ins.pcd_address_1, new_ins.pcd_address_2, new_ins.pcd_address_3, new_ins.pcd_address_4, new_ins.pcd_address_5, new_ins.pcd_address_6, new_ins.pcd_general_1, new_ins.pcd_general_2, new_ins.pcd_general_3, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'I')
  );

DROP TRIGGER IF EXISTS tr_pcd_hlr_postcode_trgdlt_upd;
CREATE TRIGGER tr_pcd_hlr_postcode_trgdlt_upd
  UPDATE ON pcd_hlr_postcode REFERENCING NEW AS new_upd
  FOR EACH ROW
  (
    INSERT INTO pcd_hlr_postcode_trgdlt (pcd_id, pcd_postcode, pcd_country_code, pcd_postcode_style, pcd_hlr, pcd_address_1, pcd_address_2, pcd_address_3, pcd_address_4, pcd_address_5, pcd_address_6, pcd_general_1, pcd_general_2, pcd_general_3, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_upd.pcd_id, new_upd.pcd_postcode, new_upd.pcd_country_code, new_upd.pcd_postcode_style, new_upd.pcd_hlr, new_upd.pcd_address_1, new_upd.pcd_address_2, new_upd.pcd_address_3, new_upd.pcd_address_4, new_upd.pcd_address_5, new_upd.pcd_address_6, new_upd.pcd_general_1, new_upd.pcd_general_2, new_upd.pcd_general_3, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'U')
  );

DROP TRIGGER IF EXISTS tr_pcd_hlr_postcode_trgdlt_del;
CREATE TRIGGER tr_pcd_hlr_postcode_trgdlt_del
  DELETE ON pcd_hlr_postcode REFERENCING OLD AS old_del
  FOR EACH ROW
  (
    INSERT INTO pcd_hlr_postcode_trgdlt (pcd_id, pcd_postcode, pcd_country_code, pcd_postcode_style, pcd_hlr, pcd_address_1, pcd_address_2, pcd_address_3, pcd_address_4, pcd_address_5, pcd_address_6, pcd_general_1, pcd_general_2, pcd_general_3, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (old_del.pcd_id, old_del.pcd_postcode, old_del.pcd_country_code, old_del.pcd_postcode_style, old_del.pcd_hlr, old_del.pcd_address_1, old_del.pcd_address_2, old_del.pcd_address_3, old_del.pcd_address_4, old_del.pcd_address_5, old_del.pcd_address_6, old_del.pcd_general_1, old_del.pcd_general_2, old_del.pcd_general_3, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'D')
  );

-- Trigger on delta table: notify registry.
DROP TRIGGER IF EXISTS tr_pcd_hlr_postcode_trgdlt_queue;
CREATE TRIGGER tr_pcd_hlr_postcode_trgdlt_queue
  INSERT ON pcd_hlr_postcode_trgdlt REFERENCING NEW AS n
  FOR EACH ROW
  (
    UPDATE dtt_delta_triggered_tables SET has_updates = 'Y' WHERE source_table = 'pcd_hlr_postcode'
  );

DROP TRIGGER IF EXISTS tr_ura_right_attrb_trgdlt_ins;
CREATE TRIGGER tr_ura_right_attrb_trgdlt_ins
  INSERT ON ura_right_attrb REFERENCING NEW AS new_ins
  FOR EACH ROW
  (
    INSERT INTO ura_right_attrb_trgdlt (ura_right_id, ura_attrib_id, ura_attrib_val, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_ins.ura_right_id, new_ins.ura_attrib_id, new_ins.ura_attrib_val, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'I')
  );

DROP TRIGGER IF EXISTS tr_ura_right_attrb_trgdlt_upd;
CREATE TRIGGER tr_ura_right_attrb_trgdlt_upd
  UPDATE ON ura_right_attrb REFERENCING NEW AS new_upd
  FOR EACH ROW
  (
    INSERT INTO ura_right_attrb_trgdlt (ura_right_id, ura_attrib_id, ura_attrib_val, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_upd.ura_right_id, new_upd.ura_attrib_id, new_upd.ura_attrib_val, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'U')
  );

DROP TRIGGER IF EXISTS tr_ura_right_attrb_trgdlt_del;
CREATE TRIGGER tr_ura_right_attrb_trgdlt_del
  DELETE ON ura_right_attrb REFERENCING OLD AS old_del
  FOR EACH ROW
  (
    INSERT INTO ura_right_attrb_trgdlt (ura_right_id, ura_attrib_id, ura_attrib_val, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (old_del.ura_right_id, old_del.ura_attrib_id, old_del.ura_attrib_val, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'D')
  );

-- Trigger on delta table: notify registry.
DROP TRIGGER IF EXISTS tr_ura_right_attrb_trgdlt_queue;
CREATE TRIGGER tr_ura_right_attrb_trgdlt_queue
  INSERT ON ura_right_attrb_trgdlt REFERENCING NEW AS n
  FOR EACH ROW
  (
    UPDATE dtt_delta_triggered_tables SET has_updates = 'Y' WHERE source_table = 'ura_right_attrb'
  );

DROP TRIGGER IF EXISTS tr_cenacodem_trgdlt_ins;
CREATE TRIGGER tr_cenacodem_trgdlt_ins
  INSERT ON cenacodem REFERENCING NEW AS new_ins
  FOR EACH ROW
  (
    INSERT INTO cenacodem_trgdlt (type, code, description, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_ins.type, new_ins.code, new_ins.description, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'I')
  );

DROP TRIGGER IF EXISTS tr_cenacodem_trgdlt_upd;
CREATE TRIGGER tr_cenacodem_trgdlt_upd
  UPDATE ON cenacodem REFERENCING NEW AS new_upd
  FOR EACH ROW
  (
    INSERT INTO cenacodem_trgdlt (type, code, description, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_upd.type, new_upd.code, new_upd.description, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'U')
  );

DROP TRIGGER IF EXISTS tr_cenacodem_trgdlt_del;
CREATE TRIGGER tr_cenacodem_trgdlt_del
  DELETE ON cenacodem REFERENCING OLD AS old_del
  FOR EACH ROW
  (
    INSERT INTO cenacodem_trgdlt (type, code, description, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (old_del.type, old_del.code, old_del.description, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'D')
  );

-- Trigger on delta table: notify registry.
DROP TRIGGER IF EXISTS tr_cenacodem_trgdlt_queue;
CREATE TRIGGER tr_cenacodem_trgdlt_queue
  INSERT ON cenacodem_trgdlt REFERENCING NEW AS n
  FOR EACH ROW
  (
    UPDATE dtt_delta_triggered_tables SET has_updates = 'Y' WHERE source_table = 'cenacodem'
  );

DROP TRIGGER IF EXISTS tr_tt_type_text_trgdlt_ins;
CREATE TRIGGER tr_tt_type_text_trgdlt_ins
  INSERT ON tt_type_text REFERENCING NEW AS new_ins
  FOR EACH ROW
  (
    INSERT INTO tt_type_text_trgdlt (tt_group, tt_lang, tt_type, tt_text, tt_config, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_ins.tt_group, new_ins.tt_lang, new_ins.tt_type, new_ins.tt_text, new_ins.tt_config, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'I')
  );

DROP TRIGGER IF EXISTS tr_tt_type_text_trgdlt_upd;
CREATE TRIGGER tr_tt_type_text_trgdlt_upd
  UPDATE ON tt_type_text REFERENCING NEW AS new_upd
  FOR EACH ROW
  (
    INSERT INTO tt_type_text_trgdlt (tt_group, tt_lang, tt_type, tt_text, tt_config, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_upd.tt_group, new_upd.tt_lang, new_upd.tt_type, new_upd.tt_text, new_upd.tt_config, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'U')
  );

DROP TRIGGER IF EXISTS tr_tt_type_text_trgdlt_del;
CREATE TRIGGER tr_tt_type_text_trgdlt_del
  DELETE ON tt_type_text REFERENCING OLD AS old_del
  FOR EACH ROW
  (
    INSERT INTO tt_type_text_trgdlt (tt_group, tt_lang, tt_type, tt_text, tt_config, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (old_del.tt_group, old_del.tt_lang, old_del.tt_type, old_del.tt_text, old_del.tt_config, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'D')
  );

-- Trigger on delta table: notify registry.
DROP TRIGGER IF EXISTS tr_tt_type_text_trgdlt_queue;
CREATE TRIGGER tr_tt_type_text_trgdlt_queue
  INSERT ON tt_type_text_trgdlt REFERENCING NEW AS n
  FOR EACH ROW
  (
    UPDATE dtt_delta_triggered_tables SET has_updates = 'Y' WHERE source_table = 'tt_type_text'
  );

DROP TRIGGER IF EXISTS tr_bcd_bill_cycle_def_trgdlt_ins;
CREATE TRIGGER tr_bcd_bill_cycle_def_trgdlt_ins
  INSERT ON bcd_bill_cycle_def REFERENCING NEW AS new_ins
  FOR EACH ROW
  (
    INSERT INTO bcd_bill_cycle_def_trgdlt (bcd_payment_type, bcd_account_type, bcd_bill_cycle, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_ins.bcd_payment_type, new_ins.bcd_account_type, new_ins.bcd_bill_cycle, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'I')
  );

DROP TRIGGER IF EXISTS tr_bcd_bill_cycle_def_trgdlt_upd;
CREATE TRIGGER tr_bcd_bill_cycle_def_trgdlt_upd
  UPDATE ON bcd_bill_cycle_def REFERENCING NEW AS new_upd
  FOR EACH ROW
  (
    INSERT INTO bcd_bill_cycle_def_trgdlt (bcd_payment_type, bcd_account_type, bcd_bill_cycle, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_upd.bcd_payment_type, new_upd.bcd_account_type, new_upd.bcd_bill_cycle, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'U')
  );

DROP TRIGGER IF EXISTS tr_bcd_bill_cycle_def_trgdlt_del;
CREATE TRIGGER tr_bcd_bill_cycle_def_trgdlt_del
  DELETE ON bcd_bill_cycle_def REFERENCING OLD AS old_del
  FOR EACH ROW
  (
    INSERT INTO bcd_bill_cycle_def_trgdlt (bcd_payment_type, bcd_account_type, bcd_bill_cycle, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (old_del.bcd_payment_type, old_del.bcd_account_type, old_del.bcd_bill_cycle, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'D')
  );

-- Trigger on delta table: notify registry.
DROP TRIGGER IF EXISTS tr_bcd_bill_cycle_def_trgdlt_queue;
CREATE TRIGGER tr_bcd_bill_cycle_def_trgdlt_queue
  INSERT ON bcd_bill_cycle_def_trgdlt REFERENCING NEW AS n
  FOR EACH ROW
  (
    UPDATE dtt_delta_triggered_tables SET has_updates = 'Y' WHERE source_table = 'bcd_bill_cycle_def'
  );

DROP TRIGGER IF EXISTS tr_lt_letter_types_trgdlt_ins;
CREATE TRIGGER tr_lt_letter_types_trgdlt_ins
  INSERT ON lt_letter_types REFERENCING NEW AS new_ins
  FOR EACH ROW
  (
    INSERT INTO lt_letter_types_trgdlt (lt_letter_type, lt_letter_desc, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_ins.lt_letter_type, new_ins.lt_letter_desc, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'I')
  );

DROP TRIGGER IF EXISTS tr_lt_letter_types_trgdlt_upd;
CREATE TRIGGER tr_lt_letter_types_trgdlt_upd
  UPDATE ON lt_letter_types REFERENCING NEW AS new_upd
  FOR EACH ROW
  (
    INSERT INTO lt_letter_types_trgdlt (lt_letter_type, lt_letter_desc, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_upd.lt_letter_type, new_upd.lt_letter_desc, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'U')
  );

DROP TRIGGER IF EXISTS tr_lt_letter_types_trgdlt_del;
CREATE TRIGGER tr_lt_letter_types_trgdlt_del
  DELETE ON lt_letter_types REFERENCING OLD AS old_del
  FOR EACH ROW
  (
    INSERT INTO lt_letter_types_trgdlt (lt_letter_type, lt_letter_desc, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (old_del.lt_letter_type, old_del.lt_letter_desc, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'D')
  );

-- Trigger on delta table: notify registry.
DROP TRIGGER IF EXISTS tr_lt_letter_types_trgdlt_queue;
CREATE TRIGGER tr_lt_letter_types_trgdlt_queue
  INSERT ON lt_letter_types_trgdlt REFERENCING NEW AS n
  FOR EACH ROW
  (
    UPDATE dtt_delta_triggered_tables SET has_updates = 'Y' WHERE source_table = 'lt_letter_types'
  );

DROP TRIGGER IF EXISTS tr_spv_param_values_trgdlt_ins;
CREATE TRIGGER tr_spv_param_values_trgdlt_ins
  INSERT ON spv_param_values REFERENCING NEW AS new_ins
  FOR EACH ROW
  (
    INSERT INTO spv_param_values_trgdlt (spv_param_id, spv_param_value, spv_act_charge, spv_charge_code, spv_default_value, spv_netwrk_code, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_ins.spv_param_id, new_ins.spv_param_value, new_ins.spv_act_charge, new_ins.spv_charge_code, new_ins.spv_default_value, new_ins.spv_netwrk_code, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'I')
  );

DROP TRIGGER IF EXISTS tr_spv_param_values_trgdlt_upd;
CREATE TRIGGER tr_spv_param_values_trgdlt_upd
  UPDATE ON spv_param_values REFERENCING NEW AS new_upd
  FOR EACH ROW
  (
    INSERT INTO spv_param_values_trgdlt (spv_param_id, spv_param_value, spv_act_charge, spv_charge_code, spv_default_value, spv_netwrk_code, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_upd.spv_param_id, new_upd.spv_param_value, new_upd.spv_act_charge, new_upd.spv_charge_code, new_upd.spv_default_value, new_upd.spv_netwrk_code, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'U')
  );

DROP TRIGGER IF EXISTS tr_spv_param_values_trgdlt_del;
CREATE TRIGGER tr_spv_param_values_trgdlt_del
  DELETE ON spv_param_values REFERENCING OLD AS old_del
  FOR EACH ROW
  (
    INSERT INTO spv_param_values_trgdlt (spv_param_id, spv_param_value, spv_act_charge, spv_charge_code, spv_default_value, spv_netwrk_code, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (old_del.spv_param_id, old_del.spv_param_value, old_del.spv_act_charge, old_del.spv_charge_code, old_del.spv_default_value, old_del.spv_netwrk_code, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'D')
  );

-- Trigger on delta table: notify registry.
DROP TRIGGER IF EXISTS tr_spv_param_values_trgdlt_queue;
CREATE TRIGGER tr_spv_param_values_trgdlt_queue
  INSERT ON spv_param_values_trgdlt REFERENCING NEW AS n
  FOR EACH ROW
  (
    UPDATE dtt_delta_triggered_tables SET has_updates = 'Y' WHERE source_table = 'spv_param_values'
  );

DROP TRIGGER IF EXISTS tr_chg_charges_trgdlt_ins;
CREATE TRIGGER tr_chg_charges_trgdlt_ins
  INSERT ON chg_charges REFERENCING NEW AS new_ins
  FOR EACH ROW
  (
    INSERT INTO chg_charges_trgdlt (chg_code, chg_description, chg_value, chg_vat_code, chg_ncode, chg_netid, chg_chargef, chg_period, chg_frequency, chg_effective_date, chg_class_id, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_ins.chg_code, new_ins.chg_description, new_ins.chg_value, new_ins.chg_vat_code, new_ins.chg_ncode, new_ins.chg_netid, new_ins.chg_chargef, new_ins.chg_period, new_ins.chg_frequency, new_ins.chg_effective_date, new_ins.chg_class_id, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'I')
  );

DROP TRIGGER IF EXISTS tr_chg_charges_trgdlt_upd;
CREATE TRIGGER tr_chg_charges_trgdlt_upd
  UPDATE ON chg_charges REFERENCING NEW AS new_upd
  FOR EACH ROW
  (
    INSERT INTO chg_charges_trgdlt (chg_code, chg_description, chg_value, chg_vat_code, chg_ncode, chg_netid, chg_chargef, chg_period, chg_frequency, chg_effective_date, chg_class_id, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_upd.chg_code, new_upd.chg_description, new_upd.chg_value, new_upd.chg_vat_code, new_upd.chg_ncode, new_upd.chg_netid, new_upd.chg_chargef, new_upd.chg_period, new_upd.chg_frequency, new_upd.chg_effective_date, new_upd.chg_class_id, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'U')
  );

DROP TRIGGER IF EXISTS tr_chg_charges_trgdlt_del;
CREATE TRIGGER tr_chg_charges_trgdlt_del
  DELETE ON chg_charges REFERENCING OLD AS old_del
  FOR EACH ROW
  (
    INSERT INTO chg_charges_trgdlt (chg_code, chg_description, chg_value, chg_vat_code, chg_ncode, chg_netid, chg_chargef, chg_period, chg_frequency, chg_effective_date, chg_class_id, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (old_del.chg_code, old_del.chg_description, old_del.chg_value, old_del.chg_vat_code, old_del.chg_ncode, old_del.chg_netid, old_del.chg_chargef, old_del.chg_period, old_del.chg_frequency, old_del.chg_effective_date, old_del.chg_class_id, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'D')
  );

-- Trigger on delta table: notify registry.
DROP TRIGGER IF EXISTS tr_chg_charges_trgdlt_queue;
CREATE TRIGGER tr_chg_charges_trgdlt_queue
  INSERT ON chg_charges_trgdlt REFERENCING NEW AS n
  FOR EACH ROW
  (
    UPDATE dtt_delta_triggered_tables SET has_updates = 'Y' WHERE source_table = 'chg_charges'
  );

DROP TRIGGER IF EXISTS tr_rc_reason_code_trgdlt_ins;
CREATE TRIGGER tr_rc_reason_code_trgdlt_ins
  INSERT ON rc_reason_code REFERENCING NEW AS new_ins
  FOR EACH ROW
  (
    INSERT INTO rc_reason_code_trgdlt (rc_code, rc_type, rc_desc, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_ins.rc_code, new_ins.rc_type, new_ins.rc_desc, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'I')
  );

DROP TRIGGER IF EXISTS tr_rc_reason_code_trgdlt_upd;
CREATE TRIGGER tr_rc_reason_code_trgdlt_upd
  UPDATE ON rc_reason_code REFERENCING NEW AS new_upd
  FOR EACH ROW
  (
    INSERT INTO rc_reason_code_trgdlt (rc_code, rc_type, rc_desc, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_upd.rc_code, new_upd.rc_type, new_upd.rc_desc, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'U')
  );

DROP TRIGGER IF EXISTS tr_rc_reason_code_trgdlt_del;
CREATE TRIGGER tr_rc_reason_code_trgdlt_del
  DELETE ON rc_reason_code REFERENCING OLD AS old_del
  FOR EACH ROW
  (
    INSERT INTO rc_reason_code_trgdlt (rc_code, rc_type, rc_desc, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (old_del.rc_code, old_del.rc_type, old_del.rc_desc, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'D')
  );

-- Trigger on delta table: notify registry.
DROP TRIGGER IF EXISTS tr_rc_reason_code_trgdlt_queue;
CREATE TRIGGER tr_rc_reason_code_trgdlt_queue
  INSERT ON rc_reason_code_trgdlt REFERENCING NEW AS n
  FOR EACH ROW
  (
    UPDATE dtt_delta_triggered_tables SET has_updates = 'Y' WHERE source_table = 'rc_reason_code'
  );

DROP TRIGGER IF EXISTS tr_vsr2_service_aux_trgdlt_ins;
CREATE TRIGGER tr_vsr2_service_aux_trgdlt_ins
  INSERT ON vsr2_service_aux REFERENCING NEW AS new_ins
  FOR EACH ROW
  (
    INSERT INTO vsr2_service_aux_trgdlt (vsr2_service_code, vsr2_service_order, vsr2_sim_related, vsr2_entry_type, vsr2_technology, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_ins.vsr2_service_code, new_ins.vsr2_service_order, new_ins.vsr2_sim_related, new_ins.vsr2_entry_type, new_ins.vsr2_technology, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'I')
  );

DROP TRIGGER IF EXISTS tr_vsr2_service_aux_trgdlt_upd;
CREATE TRIGGER tr_vsr2_service_aux_trgdlt_upd
  UPDATE ON vsr2_service_aux REFERENCING NEW AS new_upd
  FOR EACH ROW
  (
    INSERT INTO vsr2_service_aux_trgdlt (vsr2_service_code, vsr2_service_order, vsr2_sim_related, vsr2_entry_type, vsr2_technology, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_upd.vsr2_service_code, new_upd.vsr2_service_order, new_upd.vsr2_sim_related, new_upd.vsr2_entry_type, new_upd.vsr2_technology, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'U')
  );

DROP TRIGGER IF EXISTS tr_vsr2_service_aux_trgdlt_del;
CREATE TRIGGER tr_vsr2_service_aux_trgdlt_del
  DELETE ON vsr2_service_aux REFERENCING OLD AS old_del
  FOR EACH ROW
  (
    INSERT INTO vsr2_service_aux_trgdlt (vsr2_service_code, vsr2_service_order, vsr2_sim_related, vsr2_entry_type, vsr2_technology, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (old_del.vsr2_service_code, old_del.vsr2_service_order, old_del.vsr2_sim_related, old_del.vsr2_entry_type, old_del.vsr2_technology, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'D')
  );

-- Trigger on delta table: notify registry.
DROP TRIGGER IF EXISTS tr_vsr2_service_aux_trgdlt_queue;
CREATE TRIGGER tr_vsr2_service_aux_trgdlt_queue
  INSERT ON vsr2_service_aux_trgdlt REFERENCING NEW AS n
  FOR EACH ROW
  (
    UPDATE dtt_delta_triggered_tables SET has_updates = 'Y' WHERE source_table = 'vsr2_service_aux'
  );

DROP TRIGGER IF EXISTS tr_cr_credit_category_trgdlt_ins;
CREATE TRIGGER tr_cr_credit_category_trgdlt_ins
  INSERT ON cr_credit_category REFERENCING NEW AS new_ins
  FOR EACH ROW
  (
    INSERT INTO cr_credit_category_trgdlt (cr_credit_category, cr_description, cr_remind_letters, cr_severity_days1, cr_severity_days2, cr_severity_days3, cr_severity_days4, cr_severity_days5, cr_severity_days6, cr_interest_rate, cr_admin_fee, cr_balance_method, cr_ledger, cr_settlement_code, cr_discount_code, cr_price_list, cr_special_price, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_ins.cr_credit_category, new_ins.cr_description, new_ins.cr_remind_letters, new_ins.cr_severity_days1, new_ins.cr_severity_days2, new_ins.cr_severity_days3, new_ins.cr_severity_days4, new_ins.cr_severity_days5, new_ins.cr_severity_days6, new_ins.cr_interest_rate, new_ins.cr_admin_fee, new_ins.cr_balance_method, new_ins.cr_ledger, new_ins.cr_settlement_code, new_ins.cr_discount_code, new_ins.cr_price_list, new_ins.cr_special_price, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'I')
  );

DROP TRIGGER IF EXISTS tr_cr_credit_category_trgdlt_upd;
CREATE TRIGGER tr_cr_credit_category_trgdlt_upd
  UPDATE ON cr_credit_category REFERENCING NEW AS new_upd
  FOR EACH ROW
  (
    INSERT INTO cr_credit_category_trgdlt (cr_credit_category, cr_description, cr_remind_letters, cr_severity_days1, cr_severity_days2, cr_severity_days3, cr_severity_days4, cr_severity_days5, cr_severity_days6, cr_interest_rate, cr_admin_fee, cr_balance_method, cr_ledger, cr_settlement_code, cr_discount_code, cr_price_list, cr_special_price, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_upd.cr_credit_category, new_upd.cr_description, new_upd.cr_remind_letters, new_upd.cr_severity_days1, new_upd.cr_severity_days2, new_upd.cr_severity_days3, new_upd.cr_severity_days4, new_upd.cr_severity_days5, new_upd.cr_severity_days6, new_upd.cr_interest_rate, new_upd.cr_admin_fee, new_upd.cr_balance_method, new_upd.cr_ledger, new_upd.cr_settlement_code, new_upd.cr_discount_code, new_upd.cr_price_list, new_upd.cr_special_price, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'U')
  );

DROP TRIGGER IF EXISTS tr_cr_credit_category_trgdlt_del;
CREATE TRIGGER tr_cr_credit_category_trgdlt_del
  DELETE ON cr_credit_category REFERENCING OLD AS old_del
  FOR EACH ROW
  (
    INSERT INTO cr_credit_category_trgdlt (cr_credit_category, cr_description, cr_remind_letters, cr_severity_days1, cr_severity_days2, cr_severity_days3, cr_severity_days4, cr_severity_days5, cr_severity_days6, cr_interest_rate, cr_admin_fee, cr_balance_method, cr_ledger, cr_settlement_code, cr_discount_code, cr_price_list, cr_special_price, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (old_del.cr_credit_category, old_del.cr_description, old_del.cr_remind_letters, old_del.cr_severity_days1, old_del.cr_severity_days2, old_del.cr_severity_days3, old_del.cr_severity_days4, old_del.cr_severity_days5, old_del.cr_severity_days6, old_del.cr_interest_rate, old_del.cr_admin_fee, old_del.cr_balance_method, old_del.cr_ledger, old_del.cr_settlement_code, old_del.cr_discount_code, old_del.cr_price_list, old_del.cr_special_price, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'D')
  );

-- Trigger on delta table: notify registry.
DROP TRIGGER IF EXISTS tr_cr_credit_category_trgdlt_queue;
CREATE TRIGGER tr_cr_credit_category_trgdlt_queue
  INSERT ON cr_credit_category_trgdlt REFERENCING NEW AS n
  FOR EACH ROW
  (
    UPDATE dtt_delta_triggered_tables SET has_updates = 'Y' WHERE source_table = 'cr_credit_category'
  );

DROP TRIGGER IF EXISTS tr_dp_department_def_trgdlt_ins;
CREATE TRIGGER tr_dp_department_def_trgdlt_ins
  INSERT ON dp_department_def REFERENCING NEW AS new_ins
  FOR EACH ROW
  (
    INSERT INTO dp_department_def_trgdlt (dp_department, dp_name, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_ins.dp_department, new_ins.dp_name, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'I')
  );

DROP TRIGGER IF EXISTS tr_dp_department_def_trgdlt_upd;
CREATE TRIGGER tr_dp_department_def_trgdlt_upd
  UPDATE ON dp_department_def REFERENCING NEW AS new_upd
  FOR EACH ROW
  (
    INSERT INTO dp_department_def_trgdlt (dp_department, dp_name, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_upd.dp_department, new_upd.dp_name, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'U')
  );

DROP TRIGGER IF EXISTS tr_dp_department_def_trgdlt_del;
CREATE TRIGGER tr_dp_department_def_trgdlt_del
  DELETE ON dp_department_def REFERENCING OLD AS old_del
  FOR EACH ROW
  (
    INSERT INTO dp_department_def_trgdlt (dp_department, dp_name, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (old_del.dp_department, old_del.dp_name, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'D')
  );

-- Trigger on delta table: notify registry.
DROP TRIGGER IF EXISTS tr_dp_department_def_trgdlt_queue;
CREATE TRIGGER tr_dp_department_def_trgdlt_queue
  INSERT ON dp_department_def_trgdlt REFERENCING NEW AS n
  FOR EACH ROW
  (
    UPDATE dtt_delta_triggered_tables SET has_updates = 'Y' WHERE source_table = 'dp_department_def'
  );

DROP TRIGGER IF EXISTS tr_spc_param_config_trgdlt_ins;
CREATE TRIGGER tr_spc_param_config_trgdlt_ins
  INSERT ON spc_param_config REFERENCING NEW AS new_ins
  FOR EACH ROW
  (
    INSERT INTO spc_param_config_trgdlt (spc_param_id, spc_param_name, spc_service_code, spc_service_type, spc_lock_to_tariff, spc_lock_to_pack, spc_value_type, spc_exclusion_rule, spc_legal_entity, spc_contr_period, spc_can_term, spc_tax_inv, spc_param_prorata, spc_node_string, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_ins.spc_param_id, new_ins.spc_param_name, new_ins.spc_service_code, new_ins.spc_service_type, new_ins.spc_lock_to_tariff, new_ins.spc_lock_to_pack, new_ins.spc_value_type, new_ins.spc_exclusion_rule, new_ins.spc_legal_entity, new_ins.spc_contr_period, new_ins.spc_can_term, new_ins.spc_tax_inv, new_ins.spc_param_prorata, new_ins.spc_node_string, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'I')
  );

DROP TRIGGER IF EXISTS tr_spc_param_config_trgdlt_upd;
CREATE TRIGGER tr_spc_param_config_trgdlt_upd
  UPDATE ON spc_param_config REFERENCING NEW AS new_upd
  FOR EACH ROW
  (
    INSERT INTO spc_param_config_trgdlt (spc_param_id, spc_param_name, spc_service_code, spc_service_type, spc_lock_to_tariff, spc_lock_to_pack, spc_value_type, spc_exclusion_rule, spc_legal_entity, spc_contr_period, spc_can_term, spc_tax_inv, spc_param_prorata, spc_node_string, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_upd.spc_param_id, new_upd.spc_param_name, new_upd.spc_service_code, new_upd.spc_service_type, new_upd.spc_lock_to_tariff, new_upd.spc_lock_to_pack, new_upd.spc_value_type, new_upd.spc_exclusion_rule, new_upd.spc_legal_entity, new_upd.spc_contr_period, new_upd.spc_can_term, new_upd.spc_tax_inv, new_upd.spc_param_prorata, new_upd.spc_node_string, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'U')
  );

DROP TRIGGER IF EXISTS tr_spc_param_config_trgdlt_del;
CREATE TRIGGER tr_spc_param_config_trgdlt_del
  DELETE ON spc_param_config REFERENCING OLD AS old_del
  FOR EACH ROW
  (
    INSERT INTO spc_param_config_trgdlt (spc_param_id, spc_param_name, spc_service_code, spc_service_type, spc_lock_to_tariff, spc_lock_to_pack, spc_value_type, spc_exclusion_rule, spc_legal_entity, spc_contr_period, spc_can_term, spc_tax_inv, spc_param_prorata, spc_node_string, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (old_del.spc_param_id, old_del.spc_param_name, old_del.spc_service_code, old_del.spc_service_type, old_del.spc_lock_to_tariff, old_del.spc_lock_to_pack, old_del.spc_value_type, old_del.spc_exclusion_rule, old_del.spc_legal_entity, old_del.spc_contr_period, old_del.spc_can_term, old_del.spc_tax_inv, old_del.spc_param_prorata, old_del.spc_node_string, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'D')
  );

-- Trigger on delta table: notify registry.
DROP TRIGGER IF EXISTS tr_spc_param_config_trgdlt_queue;
CREATE TRIGGER tr_spc_param_config_trgdlt_queue
  INSERT ON spc_param_config_trgdlt REFERENCING NEW AS n
  FOR EACH ROW
  (
    UPDATE dtt_delta_triggered_tables SET has_updates = 'Y' WHERE source_table = 'spc_param_config'
  );

DROP TRIGGER IF EXISTS tr_spp_param_package_trgdlt_ins;
CREATE TRIGGER tr_spp_param_package_trgdlt_ins
  INSERT ON spp_param_package REFERENCING NEW AS new_ins
  FOR EACH ROW
  (
    INSERT INTO spp_param_package_trgdlt (spp_param_id, spp_package_code, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_ins.spp_param_id, new_ins.spp_package_code, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'I')
  );

DROP TRIGGER IF EXISTS tr_spp_param_package_trgdlt_upd;
CREATE TRIGGER tr_spp_param_package_trgdlt_upd
  UPDATE ON spp_param_package REFERENCING NEW AS new_upd
  FOR EACH ROW
  (
    INSERT INTO spp_param_package_trgdlt (spp_param_id, spp_package_code, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_upd.spp_param_id, new_upd.spp_package_code, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'U')
  );

DROP TRIGGER IF EXISTS tr_spp_param_package_trgdlt_del;
CREATE TRIGGER tr_spp_param_package_trgdlt_del
  DELETE ON spp_param_package REFERENCING OLD AS old_del
  FOR EACH ROW
  (
    INSERT INTO spp_param_package_trgdlt (spp_param_id, spp_package_code, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (old_del.spp_param_id, old_del.spp_package_code, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'D')
  );

-- Trigger on delta table: notify registry.
DROP TRIGGER IF EXISTS tr_spp_param_package_trgdlt_queue;
CREATE TRIGGER tr_spp_param_package_trgdlt_queue
  INSERT ON spp_param_package_trgdlt REFERENCING NEW AS n
  FOR EACH ROW
  (
    UPDATE dtt_delta_triggered_tables SET has_updates = 'Y' WHERE source_table = 'spp_param_package'
  );

DROP TRIGGER IF EXISTS tr_uur_user_role_trgdlt_ins;
CREATE TRIGGER tr_uur_user_role_trgdlt_ins
  INSERT ON uur_user_role REFERENCING NEW AS new_ins
  FOR EACH ROW
  (
    INSERT INTO uur_user_role_trgdlt (uur_login, uur_role_id, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_ins.uur_login, new_ins.uur_role_id, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'I')
  );

DROP TRIGGER IF EXISTS tr_uur_user_role_trgdlt_upd;
CREATE TRIGGER tr_uur_user_role_trgdlt_upd
  UPDATE ON uur_user_role REFERENCING NEW AS new_upd
  FOR EACH ROW
  (
    INSERT INTO uur_user_role_trgdlt (uur_login, uur_role_id, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_upd.uur_login, new_upd.uur_role_id, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'U')
  );

DROP TRIGGER IF EXISTS tr_uur_user_role_trgdlt_del;
CREATE TRIGGER tr_uur_user_role_trgdlt_del
  DELETE ON uur_user_role REFERENCING OLD AS old_del
  FOR EACH ROW
  (
    INSERT INTO uur_user_role_trgdlt (uur_login, uur_role_id, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (old_del.uur_login, old_del.uur_role_id, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'D')
  );

-- Trigger on delta table: notify registry.
DROP TRIGGER IF EXISTS tr_uur_user_role_trgdlt_queue;
CREATE TRIGGER tr_uur_user_role_trgdlt_queue
  INSERT ON uur_user_role_trgdlt REFERENCING NEW AS n
  FOR EACH ROW
  (
    UPDATE dtt_delta_triggered_tables SET has_updates = 'Y' WHERE source_table = 'uur_user_role'
  );

DROP TRIGGER IF EXISTS tr_plsuppm_trgdlt_ins;
CREATE TRIGGER tr_plsuppm_trgdlt_ins
  INSERT ON plsuppm REFERENCING NEW AS new_ins
  FOR EACH ROW
  (
    INSERT INTO plsuppm_trgdlt (supplier, alpha, name, address1, address2, address3, address4, address5, currency, letter_code, pay_indicator, pay_terms, pay_type, bank_account, bank_code, bank_name, bank_branch, date_last_sale, date_created, analysis_codes1, analysis_codes2, analysis_codes3, balance_fwd_ind, ytd_sales, cumulative_sales, payment_reference, analysis_codes_21, analysis_codes_22, analysis_codes_23, vat_type, vat_reg_number, address6, fax, telex, btx, price_list, special_price_list, pop_discount_cat, spare, supplier_category, edi_supplier, account_type, sett_category, cit_supplier, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_ins.supplier, new_ins.alpha, new_ins.name, new_ins.address1, new_ins.address2, new_ins.address3, new_ins.address4, new_ins.address5, new_ins.currency, new_ins.letter_code, new_ins.pay_indicator, new_ins.pay_terms, new_ins.pay_type, new_ins.bank_account, new_ins.bank_code, new_ins.bank_name, new_ins.bank_branch, new_ins.date_last_sale, new_ins.date_created, new_ins.analysis_codes1, new_ins.analysis_codes2, new_ins.analysis_codes3, new_ins.balance_fwd_ind, new_ins.ytd_sales, new_ins.cumulative_sales, new_ins.payment_reference, new_ins.analysis_codes_21, new_ins.analysis_codes_22, new_ins.analysis_codes_23, new_ins.vat_type, new_ins.vat_reg_number, new_ins.address6, new_ins.fax, new_ins.telex, new_ins.btx, new_ins.price_list, new_ins.special_price_list, new_ins.pop_discount_cat, new_ins.spare, new_ins.supplier_category, new_ins.edi_supplier, new_ins.account_type, new_ins.sett_category, new_ins.cit_supplier, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'I')
  );

DROP TRIGGER IF EXISTS tr_plsuppm_trgdlt_upd;
CREATE TRIGGER tr_plsuppm_trgdlt_upd
  UPDATE ON plsuppm REFERENCING NEW AS new_upd
  FOR EACH ROW
  (
    INSERT INTO plsuppm_trgdlt (supplier, alpha, name, address1, address2, address3, address4, address5, currency, letter_code, pay_indicator, pay_terms, pay_type, bank_account, bank_code, bank_name, bank_branch, date_last_sale, date_created, analysis_codes1, analysis_codes2, analysis_codes3, balance_fwd_ind, ytd_sales, cumulative_sales, payment_reference, analysis_codes_21, analysis_codes_22, analysis_codes_23, vat_type, vat_reg_number, address6, fax, telex, btx, price_list, special_price_list, pop_discount_cat, spare, supplier_category, edi_supplier, account_type, sett_category, cit_supplier, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_upd.supplier, new_upd.alpha, new_upd.name, new_upd.address1, new_upd.address2, new_upd.address3, new_upd.address4, new_upd.address5, new_upd.currency, new_upd.letter_code, new_upd.pay_indicator, new_upd.pay_terms, new_upd.pay_type, new_upd.bank_account, new_upd.bank_code, new_upd.bank_name, new_upd.bank_branch, new_upd.date_last_sale, new_upd.date_created, new_upd.analysis_codes1, new_upd.analysis_codes2, new_upd.analysis_codes3, new_upd.balance_fwd_ind, new_upd.ytd_sales, new_upd.cumulative_sales, new_upd.payment_reference, new_upd.analysis_codes_21, new_upd.analysis_codes_22, new_upd.analysis_codes_23, new_upd.vat_type, new_upd.vat_reg_number, new_upd.address6, new_upd.fax, new_upd.telex, new_upd.btx, new_upd.price_list, new_upd.special_price_list, new_upd.pop_discount_cat, new_upd.spare, new_upd.supplier_category, new_upd.edi_supplier, new_upd.account_type, new_upd.sett_category, new_upd.cit_supplier, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'U')
  );

DROP TRIGGER IF EXISTS tr_plsuppm_trgdlt_del;
CREATE TRIGGER tr_plsuppm_trgdlt_del
  DELETE ON plsuppm REFERENCING OLD AS old_del
  FOR EACH ROW
  (
    INSERT INTO plsuppm_trgdlt (supplier, alpha, name, address1, address2, address3, address4, address5, currency, letter_code, pay_indicator, pay_terms, pay_type, bank_account, bank_code, bank_name, bank_branch, date_last_sale, date_created, analysis_codes1, analysis_codes2, analysis_codes3, balance_fwd_ind, ytd_sales, cumulative_sales, payment_reference, analysis_codes_21, analysis_codes_22, analysis_codes_23, vat_type, vat_reg_number, address6, fax, telex, btx, price_list, special_price_list, pop_discount_cat, spare, supplier_category, edi_supplier, account_type, sett_category, cit_supplier, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (old_del.supplier, old_del.alpha, old_del.name, old_del.address1, old_del.address2, old_del.address3, old_del.address4, old_del.address5, old_del.currency, old_del.letter_code, old_del.pay_indicator, old_del.pay_terms, old_del.pay_type, old_del.bank_account, old_del.bank_code, old_del.bank_name, old_del.bank_branch, old_del.date_last_sale, old_del.date_created, old_del.analysis_codes1, old_del.analysis_codes2, old_del.analysis_codes3, old_del.balance_fwd_ind, old_del.ytd_sales, old_del.cumulative_sales, old_del.payment_reference, old_del.analysis_codes_21, old_del.analysis_codes_22, old_del.analysis_codes_23, old_del.vat_type, old_del.vat_reg_number, old_del.address6, old_del.fax, old_del.telex, old_del.btx, old_del.price_list, old_del.special_price_list, old_del.pop_discount_cat, old_del.spare, old_del.supplier_category, old_del.edi_supplier, old_del.account_type, old_del.sett_category, old_del.cit_supplier, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'D')
  );

-- Trigger on delta table: notify registry.
DROP TRIGGER IF EXISTS tr_plsuppm_trgdlt_queue;
CREATE TRIGGER tr_plsuppm_trgdlt_queue
  INSERT ON plsuppm_trgdlt REFERENCING NEW AS n
  FOR EACH ROW
  (
    UPDATE dtt_delta_triggered_tables SET has_updates = 'Y' WHERE source_table = 'plsuppm'
  );

DROP TRIGGER IF EXISTS tr_tp_tariff_plan_trgdlt_ins;
CREATE TRIGGER tr_tp_tariff_plan_trgdlt_ins
  INSERT ON tp_tariff_plan REFERENCING NEW AS new_ins
  FOR EACH ROW
  (
    INSERT INTO tp_tariff_plan_trgdlt (tp_tarplan_ref, tp_tarplan_text, tp_currncy_ref, tp_suspend_ind, tp_incomming, tp_international, tp_local, tp_off_peak, tp_high_spend, tp_timestamp, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_ins.tp_tarplan_ref, new_ins.tp_tarplan_text, new_ins.tp_currncy_ref, new_ins.tp_suspend_ind, new_ins.tp_incomming, new_ins.tp_international, new_ins.tp_local, new_ins.tp_off_peak, new_ins.tp_high_spend, new_ins.tp_timestamp, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'I')
  );

DROP TRIGGER IF EXISTS tr_tp_tariff_plan_trgdlt_upd;
CREATE TRIGGER tr_tp_tariff_plan_trgdlt_upd
  UPDATE ON tp_tariff_plan REFERENCING NEW AS new_upd
  FOR EACH ROW
  (
    INSERT INTO tp_tariff_plan_trgdlt (tp_tarplan_ref, tp_tarplan_text, tp_currncy_ref, tp_suspend_ind, tp_incomming, tp_international, tp_local, tp_off_peak, tp_high_spend, tp_timestamp, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_upd.tp_tarplan_ref, new_upd.tp_tarplan_text, new_upd.tp_currncy_ref, new_upd.tp_suspend_ind, new_upd.tp_incomming, new_upd.tp_international, new_upd.tp_local, new_upd.tp_off_peak, new_upd.tp_high_spend, new_upd.tp_timestamp, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'U')
  );

DROP TRIGGER IF EXISTS tr_tp_tariff_plan_trgdlt_del;
CREATE TRIGGER tr_tp_tariff_plan_trgdlt_del
  DELETE ON tp_tariff_plan REFERENCING OLD AS old_del
  FOR EACH ROW
  (
    INSERT INTO tp_tariff_plan_trgdlt (tp_tarplan_ref, tp_tarplan_text, tp_currncy_ref, tp_suspend_ind, tp_incomming, tp_international, tp_local, tp_off_peak, tp_high_spend, tp_timestamp, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (old_del.tp_tarplan_ref, old_del.tp_tarplan_text, old_del.tp_currncy_ref, old_del.tp_suspend_ind, old_del.tp_incomming, old_del.tp_international, old_del.tp_local, old_del.tp_off_peak, old_del.tp_high_spend, old_del.tp_timestamp, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'D')
  );

-- Trigger on delta table: notify registry.
DROP TRIGGER IF EXISTS tr_tp_tariff_plan_trgdlt_queue;
CREATE TRIGGER tr_tp_tariff_plan_trgdlt_queue
  INSERT ON tp_tariff_plan_trgdlt REFERENCING NEW AS n
  FOR EACH ROW
  (
    UPDATE dtt_delta_triggered_tables SET has_updates = 'Y' WHERE source_table = 'tp_tariff_plan'
  );

DROP TRIGGER IF EXISTS tr_ei_eppix_isis_trgdlt_ins;
CREATE TRIGGER tr_ei_eppix_isis_trgdlt_ins
  INSERT ON ei_eppix_isis REFERENCING NEW AS new_ins
  FOR EACH ROW
  (
    INSERT INTO ei_eppix_isis_trgdlt (ei_bill_cycle, ei_serv_prov, ei_max_subs, ei_subs_count, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_ins.ei_bill_cycle, new_ins.ei_serv_prov, new_ins.ei_max_subs, new_ins.ei_subs_count, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'I')
  );

DROP TRIGGER IF EXISTS tr_ei_eppix_isis_trgdlt_upd;
CREATE TRIGGER tr_ei_eppix_isis_trgdlt_upd
  UPDATE ON ei_eppix_isis REFERENCING NEW AS new_upd
  FOR EACH ROW
  (
    INSERT INTO ei_eppix_isis_trgdlt (ei_bill_cycle, ei_serv_prov, ei_max_subs, ei_subs_count, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_upd.ei_bill_cycle, new_upd.ei_serv_prov, new_upd.ei_max_subs, new_upd.ei_subs_count, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'U')
  );

DROP TRIGGER IF EXISTS tr_ei_eppix_isis_trgdlt_del;
CREATE TRIGGER tr_ei_eppix_isis_trgdlt_del
  DELETE ON ei_eppix_isis REFERENCING OLD AS old_del
  FOR EACH ROW
  (
    INSERT INTO ei_eppix_isis_trgdlt (ei_bill_cycle, ei_serv_prov, ei_max_subs, ei_subs_count, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (old_del.ei_bill_cycle, old_del.ei_serv_prov, old_del.ei_max_subs, old_del.ei_subs_count, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'D')
  );

-- Trigger on delta table: notify registry.
DROP TRIGGER IF EXISTS tr_ei_eppix_isis_trgdlt_queue;
CREATE TRIGGER tr_ei_eppix_isis_trgdlt_queue
  INSERT ON ei_eppix_isis_trgdlt REFERENCING NEW AS n
  FOR EACH ROW
  (
    UPDATE dtt_delta_triggered_tables SET has_updates = 'Y' WHERE source_table = 'ei_eppix_isis'
  );

DROP TRIGGER IF EXISTS tr_vpk_package_trgdlt_ins;
CREATE TRIGGER tr_vpk_package_trgdlt_ins
  INSERT ON vpk_package REFERENCING NEW AS new_ins
  FOR EACH ROW
  (
    INSERT INTO vpk_package_trgdlt (vpk_package_code, vpk_package_desc, vpk_tarplan_ref, vpk_change_tariff, vpk_suspend, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_ins.vpk_package_code, new_ins.vpk_package_desc, new_ins.vpk_tarplan_ref, new_ins.vpk_change_tariff, new_ins.vpk_suspend, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'I')
  );

DROP TRIGGER IF EXISTS tr_vpk_package_trgdlt_upd;
CREATE TRIGGER tr_vpk_package_trgdlt_upd
  UPDATE ON vpk_package REFERENCING NEW AS new_upd
  FOR EACH ROW
  (
    INSERT INTO vpk_package_trgdlt (vpk_package_code, vpk_package_desc, vpk_tarplan_ref, vpk_change_tariff, vpk_suspend, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_upd.vpk_package_code, new_upd.vpk_package_desc, new_upd.vpk_tarplan_ref, new_upd.vpk_change_tariff, new_upd.vpk_suspend, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'U')
  );

DROP TRIGGER IF EXISTS tr_vpk_package_trgdlt_del;
CREATE TRIGGER tr_vpk_package_trgdlt_del
  DELETE ON vpk_package REFERENCING OLD AS old_del
  FOR EACH ROW
  (
    INSERT INTO vpk_package_trgdlt (vpk_package_code, vpk_package_desc, vpk_tarplan_ref, vpk_change_tariff, vpk_suspend, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (old_del.vpk_package_code, old_del.vpk_package_desc, old_del.vpk_tarplan_ref, old_del.vpk_change_tariff, old_del.vpk_suspend, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'D')
  );

-- Trigger on delta table: notify registry.
DROP TRIGGER IF EXISTS tr_vpk_package_trgdlt_queue;
CREATE TRIGGER tr_vpk_package_trgdlt_queue
  INSERT ON vpk_package_trgdlt REFERENCING NEW AS n
  FOR EACH ROW
  (
    UPDATE dtt_delta_triggered_tables SET has_updates = 'Y' WHERE source_table = 'vpk_package'
  );

DROP TRIGGER IF EXISTS tr_vst_service_types_trgdlt_ins;
CREATE TRIGGER tr_vst_service_types_trgdlt_ins
  INSERT ON vst_service_types REFERENCING NEW AS new_ins
  FOR EACH ROW
  (
    INSERT INTO vst_service_types_trgdlt (vst_service_type, vst_service_desc, vst_multi_charge, vst_service_class, vst_auto_connect, vst_originator, vst_tariff_related, vst_parameterised, vst_params_level, vst_archive_months, vst_future_act, vst_node_level, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_ins.vst_service_type, new_ins.vst_service_desc, new_ins.vst_multi_charge, new_ins.vst_service_class, new_ins.vst_auto_connect, new_ins.vst_originator, new_ins.vst_tariff_related, new_ins.vst_parameterised, new_ins.vst_params_level, new_ins.vst_archive_months, new_ins.vst_future_act, new_ins.vst_node_level, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'I')
  );

DROP TRIGGER IF EXISTS tr_vst_service_types_trgdlt_upd;
CREATE TRIGGER tr_vst_service_types_trgdlt_upd
  UPDATE ON vst_service_types REFERENCING NEW AS new_upd
  FOR EACH ROW
  (
    INSERT INTO vst_service_types_trgdlt (vst_service_type, vst_service_desc, vst_multi_charge, vst_service_class, vst_auto_connect, vst_originator, vst_tariff_related, vst_parameterised, vst_params_level, vst_archive_months, vst_future_act, vst_node_level, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_upd.vst_service_type, new_upd.vst_service_desc, new_upd.vst_multi_charge, new_upd.vst_service_class, new_upd.vst_auto_connect, new_upd.vst_originator, new_upd.vst_tariff_related, new_upd.vst_parameterised, new_upd.vst_params_level, new_upd.vst_archive_months, new_upd.vst_future_act, new_upd.vst_node_level, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'U')
  );

DROP TRIGGER IF EXISTS tr_vst_service_types_trgdlt_del;
CREATE TRIGGER tr_vst_service_types_trgdlt_del
  DELETE ON vst_service_types REFERENCING OLD AS old_del
  FOR EACH ROW
  (
    INSERT INTO vst_service_types_trgdlt (vst_service_type, vst_service_desc, vst_multi_charge, vst_service_class, vst_auto_connect, vst_originator, vst_tariff_related, vst_parameterised, vst_params_level, vst_archive_months, vst_future_act, vst_node_level, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (old_del.vst_service_type, old_del.vst_service_desc, old_del.vst_multi_charge, old_del.vst_service_class, old_del.vst_auto_connect, old_del.vst_originator, old_del.vst_tariff_related, old_del.vst_parameterised, old_del.vst_params_level, old_del.vst_archive_months, old_del.vst_future_act, old_del.vst_node_level, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'D')
  );

-- Trigger on delta table: notify registry.
DROP TRIGGER IF EXISTS tr_vst_service_types_trgdlt_queue;
CREATE TRIGGER tr_vst_service_types_trgdlt_queue
  INSERT ON vst_service_types_trgdlt REFERENCING NEW AS n
  FOR EACH ROW
  (
    UPDATE dtt_delta_triggered_tables SET has_updates = 'Y' WHERE source_table = 'vst_service_types'
  );

DROP TRIGGER IF EXISTS tr_urr_role_right_trgdlt_ins;
CREATE TRIGGER tr_urr_role_right_trgdlt_ins
  INSERT ON urr_role_right REFERENCING NEW AS new_ins
  FOR EACH ROW
  (
    INSERT INTO urr_role_right_trgdlt (urr_role_id, urr_right_id, urr_attrib_id, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_ins.urr_role_id, new_ins.urr_right_id, new_ins.urr_attrib_id, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'I')
  );

DROP TRIGGER IF EXISTS tr_urr_role_right_trgdlt_upd;
CREATE TRIGGER tr_urr_role_right_trgdlt_upd
  UPDATE ON urr_role_right REFERENCING NEW AS new_upd
  FOR EACH ROW
  (
    INSERT INTO urr_role_right_trgdlt (urr_role_id, urr_right_id, urr_attrib_id, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_upd.urr_role_id, new_upd.urr_right_id, new_upd.urr_attrib_id, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'U')
  );

DROP TRIGGER IF EXISTS tr_urr_role_right_trgdlt_del;
CREATE TRIGGER tr_urr_role_right_trgdlt_del
  DELETE ON urr_role_right REFERENCING OLD AS old_del
  FOR EACH ROW
  (
    INSERT INTO urr_role_right_trgdlt (urr_role_id, urr_right_id, urr_attrib_id, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (old_del.urr_role_id, old_del.urr_right_id, old_del.urr_attrib_id, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'D')
  );

-- Trigger on delta table: notify registry.
DROP TRIGGER IF EXISTS tr_urr_role_right_trgdlt_queue;
CREATE TRIGGER tr_urr_role_right_trgdlt_queue
  INSERT ON urr_role_right_trgdlt REFERENCING NEW AS n
  FOR EACH ROW
  (
    UPDATE dtt_delta_triggered_tables SET has_updates = 'Y' WHERE source_table = 'urr_role_right'
  );

DROP TRIGGER IF EXISTS tr_opcosm_trgdlt_ins;
CREATE TRIGGER tr_opcosm_trgdlt_ins
  INSERT ON opcosm REFERENCING NEW AS new_ins
  FOR EACH ROW
  (
    INSERT INTO opcosm_trgdlt (cost_of_sales, description, sales_account, stock_account, cost_of_sales_acc, uplift_account, uplift, spare, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_ins.cost_of_sales, new_ins.description, new_ins.sales_account, new_ins.stock_account, new_ins.cost_of_sales_acc, new_ins.uplift_account, new_ins.uplift, new_ins.spare, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'I')
  );

DROP TRIGGER IF EXISTS tr_opcosm_trgdlt_upd;
CREATE TRIGGER tr_opcosm_trgdlt_upd
  UPDATE ON opcosm REFERENCING NEW AS new_upd
  FOR EACH ROW
  (
    INSERT INTO opcosm_trgdlt (cost_of_sales, description, sales_account, stock_account, cost_of_sales_acc, uplift_account, uplift, spare, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_upd.cost_of_sales, new_upd.description, new_upd.sales_account, new_upd.stock_account, new_upd.cost_of_sales_acc, new_upd.uplift_account, new_upd.uplift, new_upd.spare, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'U')
  );

DROP TRIGGER IF EXISTS tr_opcosm_trgdlt_del;
CREATE TRIGGER tr_opcosm_trgdlt_del
  DELETE ON opcosm REFERENCING OLD AS old_del
  FOR EACH ROW
  (
    INSERT INTO opcosm_trgdlt (cost_of_sales, description, sales_account, stock_account, cost_of_sales_acc, uplift_account, uplift, spare, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (old_del.cost_of_sales, old_del.description, old_del.sales_account, old_del.stock_account, old_del.cost_of_sales_acc, old_del.uplift_account, old_del.uplift, old_del.spare, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'D')
  );

-- Trigger on delta table: notify registry.
DROP TRIGGER IF EXISTS tr_opcosm_trgdlt_queue;
CREATE TRIGGER tr_opcosm_trgdlt_queue
  INSERT ON opcosm_trgdlt REFERENCING NEW AS n
  FOR EACH ROW
  (
    UPDATE dtt_delta_triggered_tables SET has_updates = 'Y' WHERE source_table = 'opcosm'
  );

DROP TRIGGER IF EXISTS tr_fc_field_criteria_trgdlt_ins;
CREATE TRIGGER tr_fc_field_criteria_trgdlt_ins
  INSERT ON fc_field_criteria REFERENCING NEW AS new_ins
  FOR EACH ROW
  (
    INSERT INTO fc_field_criteria_trgdlt (fc_table, fc_field, fc_label, fc_mandatory, fc_mask, fc_mask_override, fc_default, fc_override, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_ins.fc_table, new_ins.fc_field, new_ins.fc_label, new_ins.fc_mandatory, new_ins.fc_mask, new_ins.fc_mask_override, new_ins.fc_default, new_ins.fc_override, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'I')
  );

DROP TRIGGER IF EXISTS tr_fc_field_criteria_trgdlt_upd;
CREATE TRIGGER tr_fc_field_criteria_trgdlt_upd
  UPDATE ON fc_field_criteria REFERENCING NEW AS new_upd
  FOR EACH ROW
  (
    INSERT INTO fc_field_criteria_trgdlt (fc_table, fc_field, fc_label, fc_mandatory, fc_mask, fc_mask_override, fc_default, fc_override, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_upd.fc_table, new_upd.fc_field, new_upd.fc_label, new_upd.fc_mandatory, new_upd.fc_mask, new_upd.fc_mask_override, new_upd.fc_default, new_upd.fc_override, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'U')
  );

DROP TRIGGER IF EXISTS tr_fc_field_criteria_trgdlt_del;
CREATE TRIGGER tr_fc_field_criteria_trgdlt_del
  DELETE ON fc_field_criteria REFERENCING OLD AS old_del
  FOR EACH ROW
  (
    INSERT INTO fc_field_criteria_trgdlt (fc_table, fc_field, fc_label, fc_mandatory, fc_mask, fc_mask_override, fc_default, fc_override, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (old_del.fc_table, old_del.fc_field, old_del.fc_label, old_del.fc_mandatory, old_del.fc_mask, old_del.fc_mask_override, old_del.fc_default, old_del.fc_override, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'D')
  );

-- Trigger on delta table: notify registry.
DROP TRIGGER IF EXISTS tr_fc_field_criteria_trgdlt_queue;
CREATE TRIGGER tr_fc_field_criteria_trgdlt_queue
  INSERT ON fc_field_criteria_trgdlt REFERENCING NEW AS n
  FOR EACH ROW
  (
    UPDATE dtt_delta_triggered_tables SET has_updates = 'Y' WHERE source_table = 'fc_field_criteria'
  );

DROP TRIGGER IF EXISTS tr_spt_serv_para_tar_trgdlt_ins;
CREATE TRIGGER tr_spt_serv_para_tar_trgdlt_ins
  INSERT ON spt_serv_para_tar REFERENCING NEW AS new_ins
  FOR EACH ROW
  (
    INSERT INTO spt_serv_para_tar_trgdlt (spt_param_id, spt_tariff_code, spt_service_code, spt_service_type, spt_net_serv_code, spt_act_charge, spt_deact_charge, spt_act_inclusive, spt_package_code, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_ins.spt_param_id, new_ins.spt_tariff_code, new_ins.spt_service_code, new_ins.spt_service_type, new_ins.spt_net_serv_code, new_ins.spt_act_charge, new_ins.spt_deact_charge, new_ins.spt_act_inclusive, new_ins.spt_package_code, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'I')
  );

DROP TRIGGER IF EXISTS tr_spt_serv_para_tar_trgdlt_upd;
CREATE TRIGGER tr_spt_serv_para_tar_trgdlt_upd
  UPDATE ON spt_serv_para_tar REFERENCING NEW AS new_upd
  FOR EACH ROW
  (
    INSERT INTO spt_serv_para_tar_trgdlt (spt_param_id, spt_tariff_code, spt_service_code, spt_service_type, spt_net_serv_code, spt_act_charge, spt_deact_charge, spt_act_inclusive, spt_package_code, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_upd.spt_param_id, new_upd.spt_tariff_code, new_upd.spt_service_code, new_upd.spt_service_type, new_upd.spt_net_serv_code, new_upd.spt_act_charge, new_upd.spt_deact_charge, new_upd.spt_act_inclusive, new_upd.spt_package_code, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'U')
  );

DROP TRIGGER IF EXISTS tr_spt_serv_para_tar_trgdlt_del;
CREATE TRIGGER tr_spt_serv_para_tar_trgdlt_del
  DELETE ON spt_serv_para_tar REFERENCING OLD AS old_del
  FOR EACH ROW
  (
    INSERT INTO spt_serv_para_tar_trgdlt (spt_param_id, spt_tariff_code, spt_service_code, spt_service_type, spt_net_serv_code, spt_act_charge, spt_deact_charge, spt_act_inclusive, spt_package_code, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (old_del.spt_param_id, old_del.spt_tariff_code, old_del.spt_service_code, old_del.spt_service_type, old_del.spt_net_serv_code, old_del.spt_act_charge, old_del.spt_deact_charge, old_del.spt_act_inclusive, old_del.spt_package_code, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'D')
  );

-- Trigger on delta table: notify registry.
DROP TRIGGER IF EXISTS tr_spt_serv_para_tar_trgdlt_queue;
CREATE TRIGGER tr_spt_serv_para_tar_trgdlt_queue
  INSERT ON spt_serv_para_tar_trgdlt REFERENCING NEW AS n
  FOR EACH ROW
  (
    UPDATE dtt_delta_triggered_tables SET has_updates = 'Y' WHERE source_table = 'spt_serv_para_tar'
  );

DROP TRIGGER IF EXISTS tr_hlr_home_loc_reg_trgdlt_ins;
CREATE TRIGGER tr_hlr_home_loc_reg_trgdlt_ins
  INSERT ON hlr_home_loc_reg REFERENCING NEW AS new_ins
  FOR EACH ROW
  (
    INSERT INTO hlr_home_loc_reg_trgdlt (hlr_network_id, hlr_register_no, hlr_description, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_ins.hlr_network_id, new_ins.hlr_register_no, new_ins.hlr_description, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'I')
  );

DROP TRIGGER IF EXISTS tr_hlr_home_loc_reg_trgdlt_upd;
CREATE TRIGGER tr_hlr_home_loc_reg_trgdlt_upd
  UPDATE ON hlr_home_loc_reg REFERENCING NEW AS new_upd
  FOR EACH ROW
  (
    INSERT INTO hlr_home_loc_reg_trgdlt (hlr_network_id, hlr_register_no, hlr_description, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_upd.hlr_network_id, new_upd.hlr_register_no, new_upd.hlr_description, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'U')
  );

DROP TRIGGER IF EXISTS tr_hlr_home_loc_reg_trgdlt_del;
CREATE TRIGGER tr_hlr_home_loc_reg_trgdlt_del
  DELETE ON hlr_home_loc_reg REFERENCING OLD AS old_del
  FOR EACH ROW
  (
    INSERT INTO hlr_home_loc_reg_trgdlt (hlr_network_id, hlr_register_no, hlr_description, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (old_del.hlr_network_id, old_del.hlr_register_no, old_del.hlr_description, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'D')
  );

-- Trigger on delta table: notify registry.
DROP TRIGGER IF EXISTS tr_hlr_home_loc_reg_trgdlt_queue;
CREATE TRIGGER tr_hlr_home_loc_reg_trgdlt_queue
  INSERT ON hlr_home_loc_reg_trgdlt REFERENCING NEW AS n
  FOR EACH ROW
  (
    UPDATE dtt_delta_triggered_tables SET has_updates = 'Y' WHERE source_table = 'hlr_home_loc_reg'
  );

DROP TRIGGER IF EXISTS tr_vps_package_serv_trgdlt_ins;
CREATE TRIGGER tr_vps_package_serv_trgdlt_ins
  INSERT ON vps_package_serv REFERENCING NEW AS new_ins
  FOR EACH ROW
  (
    INSERT INTO vps_package_serv_trgdlt (vps_package_code, vps_service_code, vps_alter_charge, vps_multi_charge, vps_change_multi, vps_price_by_tarif, vps_auto_connect, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_ins.vps_package_code, new_ins.vps_service_code, new_ins.vps_alter_charge, new_ins.vps_multi_charge, new_ins.vps_change_multi, new_ins.vps_price_by_tarif, new_ins.vps_auto_connect, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'I')
  );

DROP TRIGGER IF EXISTS tr_vps_package_serv_trgdlt_upd;
CREATE TRIGGER tr_vps_package_serv_trgdlt_upd
  UPDATE ON vps_package_serv REFERENCING NEW AS new_upd
  FOR EACH ROW
  (
    INSERT INTO vps_package_serv_trgdlt (vps_package_code, vps_service_code, vps_alter_charge, vps_multi_charge, vps_change_multi, vps_price_by_tarif, vps_auto_connect, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_upd.vps_package_code, new_upd.vps_service_code, new_upd.vps_alter_charge, new_upd.vps_multi_charge, new_upd.vps_change_multi, new_upd.vps_price_by_tarif, new_upd.vps_auto_connect, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'U')
  );

DROP TRIGGER IF EXISTS tr_vps_package_serv_trgdlt_del;
CREATE TRIGGER tr_vps_package_serv_trgdlt_del
  DELETE ON vps_package_serv REFERENCING OLD AS old_del
  FOR EACH ROW
  (
    INSERT INTO vps_package_serv_trgdlt (vps_package_code, vps_service_code, vps_alter_charge, vps_multi_charge, vps_change_multi, vps_price_by_tarif, vps_auto_connect, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (old_del.vps_package_code, old_del.vps_service_code, old_del.vps_alter_charge, old_del.vps_multi_charge, old_del.vps_change_multi, old_del.vps_price_by_tarif, old_del.vps_auto_connect, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'D')
  );

-- Trigger on delta table: notify registry.
DROP TRIGGER IF EXISTS tr_vps_package_serv_trgdlt_queue;
CREATE TRIGGER tr_vps_package_serv_trgdlt_queue
  INSERT ON vps_package_serv_trgdlt REFERENCING NEW AS n
  FOR EACH ROW
  (
    UPDATE dtt_delta_triggered_tables SET has_updates = 'Y' WHERE source_table = 'vps_package_serv'
  );

DROP TRIGGER IF EXISTS tr_dot_doc_type_trgdlt_ins;
CREATE TRIGGER tr_dot_doc_type_trgdlt_ins
  INSERT ON dot_doc_type REFERENCING NEW AS new_ins
  FOR EACH ROW
  (
    INSERT INTO dot_doc_type_trgdlt (dot_type_code, dot_relation, dot_subsystem, dot_engine, dot_type_folder, dot_filename_start, dot_def_delivery, dot_def_format, dot_acc_reqd, dot_sub_reqd, dot_inv_reqd, dot_reason_type, dot_reason_code, dot_manipulate, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_ins.dot_type_code, new_ins.dot_relation, new_ins.dot_subsystem, new_ins.dot_engine, new_ins.dot_type_folder, new_ins.dot_filename_start, new_ins.dot_def_delivery, new_ins.dot_def_format, new_ins.dot_acc_reqd, new_ins.dot_sub_reqd, new_ins.dot_inv_reqd, new_ins.dot_reason_type, new_ins.dot_reason_code, new_ins.dot_manipulate, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'I')
  );

DROP TRIGGER IF EXISTS tr_dot_doc_type_trgdlt_upd;
CREATE TRIGGER tr_dot_doc_type_trgdlt_upd
  UPDATE ON dot_doc_type REFERENCING NEW AS new_upd
  FOR EACH ROW
  (
    INSERT INTO dot_doc_type_trgdlt (dot_type_code, dot_relation, dot_subsystem, dot_engine, dot_type_folder, dot_filename_start, dot_def_delivery, dot_def_format, dot_acc_reqd, dot_sub_reqd, dot_inv_reqd, dot_reason_type, dot_reason_code, dot_manipulate, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_upd.dot_type_code, new_upd.dot_relation, new_upd.dot_subsystem, new_upd.dot_engine, new_upd.dot_type_folder, new_upd.dot_filename_start, new_upd.dot_def_delivery, new_upd.dot_def_format, new_upd.dot_acc_reqd, new_upd.dot_sub_reqd, new_upd.dot_inv_reqd, new_upd.dot_reason_type, new_upd.dot_reason_code, new_upd.dot_manipulate, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'U')
  );

DROP TRIGGER IF EXISTS tr_dot_doc_type_trgdlt_del;
CREATE TRIGGER tr_dot_doc_type_trgdlt_del
  DELETE ON dot_doc_type REFERENCING OLD AS old_del
  FOR EACH ROW
  (
    INSERT INTO dot_doc_type_trgdlt (dot_type_code, dot_relation, dot_subsystem, dot_engine, dot_type_folder, dot_filename_start, dot_def_delivery, dot_def_format, dot_acc_reqd, dot_sub_reqd, dot_inv_reqd, dot_reason_type, dot_reason_code, dot_manipulate, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (old_del.dot_type_code, old_del.dot_relation, old_del.dot_subsystem, old_del.dot_engine, old_del.dot_type_folder, old_del.dot_filename_start, old_del.dot_def_delivery, old_del.dot_def_format, old_del.dot_acc_reqd, old_del.dot_sub_reqd, old_del.dot_inv_reqd, old_del.dot_reason_type, old_del.dot_reason_code, old_del.dot_manipulate, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'D')
  );

-- Trigger on delta table: notify registry.
DROP TRIGGER IF EXISTS tr_dot_doc_type_trgdlt_queue;
CREATE TRIGGER tr_dot_doc_type_trgdlt_queue
  INSERT ON dot_doc_type_trgdlt REFERENCING NEW AS n
  FOR EACH ROW
  (
    UPDATE dtt_delta_triggered_tables SET has_updates = 'Y' WHERE source_table = 'dot_doc_type'
  );

DROP TRIGGER IF EXISTS tr_mgr_mig_rule_trgdlt_ins;
CREATE TRIGGER tr_mgr_mig_rule_trgdlt_ins
  INSERT ON mgr_mig_rule REFERENCING NEW AS new_ins
  FOR EACH ROW
  (
    INSERT INTO mgr_mig_rule_trgdlt (mgr_primary_serv, mgr_provider_id, mgr_target_serv, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_ins.mgr_primary_serv, new_ins.mgr_provider_id, new_ins.mgr_target_serv, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'I')
  );

DROP TRIGGER IF EXISTS tr_mgr_mig_rule_trgdlt_upd;
CREATE TRIGGER tr_mgr_mig_rule_trgdlt_upd
  UPDATE ON mgr_mig_rule REFERENCING NEW AS new_upd
  FOR EACH ROW
  (
    INSERT INTO mgr_mig_rule_trgdlt (mgr_primary_serv, mgr_provider_id, mgr_target_serv, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_upd.mgr_primary_serv, new_upd.mgr_provider_id, new_upd.mgr_target_serv, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'U')
  );

DROP TRIGGER IF EXISTS tr_mgr_mig_rule_trgdlt_del;
CREATE TRIGGER tr_mgr_mig_rule_trgdlt_del
  DELETE ON mgr_mig_rule REFERENCING OLD AS old_del
  FOR EACH ROW
  (
    INSERT INTO mgr_mig_rule_trgdlt (mgr_primary_serv, mgr_provider_id, mgr_target_serv, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (old_del.mgr_primary_serv, old_del.mgr_provider_id, old_del.mgr_target_serv, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'D')
  );

-- Trigger on delta table: notify registry.
DROP TRIGGER IF EXISTS tr_mgr_mig_rule_trgdlt_queue;
CREATE TRIGGER tr_mgr_mig_rule_trgdlt_queue
  INSERT ON mgr_mig_rule_trgdlt REFERENCING NEW AS n
  FOR EACH ROW
  (
    UPDATE dtt_delta_triggered_tables SET has_updates = 'Y' WHERE source_table = 'mgr_mig_rule'
  );

DROP TRIGGER IF EXISTS tr_vpr_provider_trgdlt_ins;
CREATE TRIGGER tr_vpr_provider_trgdlt_ins
  INSERT ON vpr_provider REFERENCING NEW AS new_ins
  FOR EACH ROW
  (
    INSERT INTO vpr_provider_trgdlt (vpr_provider_id, vpr_provider_name, vpr_network, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_ins.vpr_provider_id, new_ins.vpr_provider_name, new_ins.vpr_network, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'I')
  );

DROP TRIGGER IF EXISTS tr_vpr_provider_trgdlt_upd;
CREATE TRIGGER tr_vpr_provider_trgdlt_upd
  UPDATE ON vpr_provider REFERENCING NEW AS new_upd
  FOR EACH ROW
  (
    INSERT INTO vpr_provider_trgdlt (vpr_provider_id, vpr_provider_name, vpr_network, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_upd.vpr_provider_id, new_upd.vpr_provider_name, new_upd.vpr_network, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'U')
  );

DROP TRIGGER IF EXISTS tr_vpr_provider_trgdlt_del;
CREATE TRIGGER tr_vpr_provider_trgdlt_del
  DELETE ON vpr_provider REFERENCING OLD AS old_del
  FOR EACH ROW
  (
    INSERT INTO vpr_provider_trgdlt (vpr_provider_id, vpr_provider_name, vpr_network, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (old_del.vpr_provider_id, old_del.vpr_provider_name, old_del.vpr_network, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'D')
  );

-- Trigger on delta table: notify registry.
DROP TRIGGER IF EXISTS tr_vpr_provider_trgdlt_queue;
CREATE TRIGGER tr_vpr_provider_trgdlt_queue
  INSERT ON vpr_provider_trgdlt REFERENCING NEW AS n
  FOR EACH ROW
  (
    UPDATE dtt_delta_triggered_tables SET has_updates = 'Y' WHERE source_table = 'vpr_provider'
  );

DROP TRIGGER IF EXISTS tr_as_message_trgdlt_ins;
CREATE TRIGGER tr_as_message_trgdlt_ins
  INSERT ON as_message REFERENCING NEW AS new_ins
  FOR EACH ROW
  (
    INSERT INTO as_message_trgdlt (mcode, mmess, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_ins.mcode, new_ins.mmess, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'I')
  );

DROP TRIGGER IF EXISTS tr_as_message_trgdlt_upd;
CREATE TRIGGER tr_as_message_trgdlt_upd
  UPDATE ON as_message REFERENCING NEW AS new_upd
  FOR EACH ROW
  (
    INSERT INTO as_message_trgdlt (mcode, mmess, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_upd.mcode, new_upd.mmess, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'U')
  );

DROP TRIGGER IF EXISTS tr_as_message_trgdlt_del;
CREATE TRIGGER tr_as_message_trgdlt_del
  DELETE ON as_message REFERENCING OLD AS old_del
  FOR EACH ROW
  (
    INSERT INTO as_message_trgdlt (mcode, mmess, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (old_del.mcode, old_del.mmess, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'D')
  );

-- Trigger on delta table: notify registry.
DROP TRIGGER IF EXISTS tr_as_message_trgdlt_queue;
CREATE TRIGGER tr_as_message_trgdlt_queue
  INSERT ON as_message_trgdlt REFERENCING NEW AS n
  FOR EACH ROW
  (
    UPDATE dtt_delta_triggered_tables SET has_updates = 'Y' WHERE source_table = 'as_message'
  );

DROP TRIGGER IF EXISTS tr_reg_region_trgdlt_ins;
CREATE TRIGGER tr_reg_region_trgdlt_ins
  INSERT ON reg_region REFERENCING NEW AS new_ins
  FOR EACH ROW
  (
    INSERT INTO reg_region_trgdlt (reg_region, reg_description, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_ins.reg_region, new_ins.reg_description, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'I')
  );

DROP TRIGGER IF EXISTS tr_reg_region_trgdlt_upd;
CREATE TRIGGER tr_reg_region_trgdlt_upd
  UPDATE ON reg_region REFERENCING NEW AS new_upd
  FOR EACH ROW
  (
    INSERT INTO reg_region_trgdlt (reg_region, reg_description, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_upd.reg_region, new_upd.reg_description, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'U')
  );

DROP TRIGGER IF EXISTS tr_reg_region_trgdlt_del;
CREATE TRIGGER tr_reg_region_trgdlt_del
  DELETE ON reg_region REFERENCING OLD AS old_del
  FOR EACH ROW
  (
    INSERT INTO reg_region_trgdlt (reg_region, reg_description, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (old_del.reg_region, old_del.reg_description, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'D')
  );

-- Trigger on delta table: notify registry.
DROP TRIGGER IF EXISTS tr_reg_region_trgdlt_queue;
CREATE TRIGGER tr_reg_region_trgdlt_queue
  INSERT ON reg_region_trgdlt REFERENCING NEW AS n
  FOR EACH ROW
  (
    UPDATE dtt_delta_triggered_tables SET has_updates = 'Y' WHERE source_table = 'reg_region'
  );

DROP TRIGGER IF EXISTS tr_pcs_postcode_style_trgdlt_ins;
CREATE TRIGGER tr_pcs_postcode_style_trgdlt_ins
  INSERT ON pcs_postcode_style REFERENCING NEW AS new_ins
  FOR EACH ROW
  (
    INSERT INTO pcs_postcode_style_trgdlt (pcs_country_code, pcs_style, pcs_addr_line_1, pcs_addr_label_1, pcs_addr_line_2, pcs_addr_label_2, pcs_addr_line_3, pcs_addr_label_3, pcs_addr_line_4, pcs_addr_label_4, pcs_addr_line_5, pcs_addr_label_5, pcs_addr_line_6, pcs_addr_label_6, pcs_general_1, pcs_gen_label_1, pcs_general_2, pcs_gen_label_2, pcs_general_3, pcs_gen_label_3, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_ins.pcs_country_code, new_ins.pcs_style, new_ins.pcs_addr_line_1, new_ins.pcs_addr_label_1, new_ins.pcs_addr_line_2, new_ins.pcs_addr_label_2, new_ins.pcs_addr_line_3, new_ins.pcs_addr_label_3, new_ins.pcs_addr_line_4, new_ins.pcs_addr_label_4, new_ins.pcs_addr_line_5, new_ins.pcs_addr_label_5, new_ins.pcs_addr_line_6, new_ins.pcs_addr_label_6, new_ins.pcs_general_1, new_ins.pcs_gen_label_1, new_ins.pcs_general_2, new_ins.pcs_gen_label_2, new_ins.pcs_general_3, new_ins.pcs_gen_label_3, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'I')
  );

DROP TRIGGER IF EXISTS tr_pcs_postcode_style_trgdlt_upd;
CREATE TRIGGER tr_pcs_postcode_style_trgdlt_upd
  UPDATE ON pcs_postcode_style REFERENCING NEW AS new_upd
  FOR EACH ROW
  (
    INSERT INTO pcs_postcode_style_trgdlt (pcs_country_code, pcs_style, pcs_addr_line_1, pcs_addr_label_1, pcs_addr_line_2, pcs_addr_label_2, pcs_addr_line_3, pcs_addr_label_3, pcs_addr_line_4, pcs_addr_label_4, pcs_addr_line_5, pcs_addr_label_5, pcs_addr_line_6, pcs_addr_label_6, pcs_general_1, pcs_gen_label_1, pcs_general_2, pcs_gen_label_2, pcs_general_3, pcs_gen_label_3, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_upd.pcs_country_code, new_upd.pcs_style, new_upd.pcs_addr_line_1, new_upd.pcs_addr_label_1, new_upd.pcs_addr_line_2, new_upd.pcs_addr_label_2, new_upd.pcs_addr_line_3, new_upd.pcs_addr_label_3, new_upd.pcs_addr_line_4, new_upd.pcs_addr_label_4, new_upd.pcs_addr_line_5, new_upd.pcs_addr_label_5, new_upd.pcs_addr_line_6, new_upd.pcs_addr_label_6, new_upd.pcs_general_1, new_upd.pcs_gen_label_1, new_upd.pcs_general_2, new_upd.pcs_gen_label_2, new_upd.pcs_general_3, new_upd.pcs_gen_label_3, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'U')
  );

DROP TRIGGER IF EXISTS tr_pcs_postcode_style_trgdlt_del;
CREATE TRIGGER tr_pcs_postcode_style_trgdlt_del
  DELETE ON pcs_postcode_style REFERENCING OLD AS old_del
  FOR EACH ROW
  (
    INSERT INTO pcs_postcode_style_trgdlt (pcs_country_code, pcs_style, pcs_addr_line_1, pcs_addr_label_1, pcs_addr_line_2, pcs_addr_label_2, pcs_addr_line_3, pcs_addr_label_3, pcs_addr_line_4, pcs_addr_label_4, pcs_addr_line_5, pcs_addr_label_5, pcs_addr_line_6, pcs_addr_label_6, pcs_general_1, pcs_gen_label_1, pcs_general_2, pcs_gen_label_2, pcs_general_3, pcs_gen_label_3, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (old_del.pcs_country_code, old_del.pcs_style, old_del.pcs_addr_line_1, old_del.pcs_addr_label_1, old_del.pcs_addr_line_2, old_del.pcs_addr_label_2, old_del.pcs_addr_line_3, old_del.pcs_addr_label_3, old_del.pcs_addr_line_4, old_del.pcs_addr_label_4, old_del.pcs_addr_line_5, old_del.pcs_addr_label_5, old_del.pcs_addr_line_6, old_del.pcs_addr_label_6, old_del.pcs_general_1, old_del.pcs_gen_label_1, old_del.pcs_general_2, old_del.pcs_gen_label_2, old_del.pcs_general_3, old_del.pcs_gen_label_3, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'D')
  );

-- Trigger on delta table: notify registry.
DROP TRIGGER IF EXISTS tr_pcs_postcode_style_trgdlt_queue;
CREATE TRIGGER tr_pcs_postcode_style_trgdlt_queue
  INSERT ON pcs_postcode_style_trgdlt REFERENCING NEW AS n
  FOR EACH ROW
  (
    UPDATE dtt_delta_triggered_tables SET has_updates = 'Y' WHERE source_table = 'pcs_postcode_style'
  );

DROP TRIGGER IF EXISTS tr_ntt_ntwrk_trf_type_trgdlt_ins;
CREATE TRIGGER tr_ntt_ntwrk_trf_type_trgdlt_ins
  INSERT ON ntt_ntwrk_trf_type REFERENCING NEW AS new_ins
  FOR EACH ROW
  (
    INSERT INTO ntt_ntwrk_trf_type_trgdlt (ntt_ntwrk_tariff, ntt_start_date, ntt_end_date, ntt_contract_per, ntt_allow_sp_migr, ntt_allow_msi_swap, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_ins.ntt_ntwrk_tariff, new_ins.ntt_start_date, new_ins.ntt_end_date, new_ins.ntt_contract_per, new_ins.ntt_allow_sp_migr, new_ins.ntt_allow_msi_swap, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'I')
  );

DROP TRIGGER IF EXISTS tr_ntt_ntwrk_trf_type_trgdlt_upd;
CREATE TRIGGER tr_ntt_ntwrk_trf_type_trgdlt_upd
  UPDATE ON ntt_ntwrk_trf_type REFERENCING NEW AS new_upd
  FOR EACH ROW
  (
    INSERT INTO ntt_ntwrk_trf_type_trgdlt (ntt_ntwrk_tariff, ntt_start_date, ntt_end_date, ntt_contract_per, ntt_allow_sp_migr, ntt_allow_msi_swap, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_upd.ntt_ntwrk_tariff, new_upd.ntt_start_date, new_upd.ntt_end_date, new_upd.ntt_contract_per, new_upd.ntt_allow_sp_migr, new_upd.ntt_allow_msi_swap, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'U')
  );

DROP TRIGGER IF EXISTS tr_ntt_ntwrk_trf_type_trgdlt_del;
CREATE TRIGGER tr_ntt_ntwrk_trf_type_trgdlt_del
  DELETE ON ntt_ntwrk_trf_type REFERENCING OLD AS old_del
  FOR EACH ROW
  (
    INSERT INTO ntt_ntwrk_trf_type_trgdlt (ntt_ntwrk_tariff, ntt_start_date, ntt_end_date, ntt_contract_per, ntt_allow_sp_migr, ntt_allow_msi_swap, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (old_del.ntt_ntwrk_tariff, old_del.ntt_start_date, old_del.ntt_end_date, old_del.ntt_contract_per, old_del.ntt_allow_sp_migr, old_del.ntt_allow_msi_swap, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'D')
  );

-- Trigger on delta table: notify registry.
DROP TRIGGER IF EXISTS tr_ntt_ntwrk_trf_type_trgdlt_queue;
CREATE TRIGGER tr_ntt_ntwrk_trf_type_trgdlt_queue
  INSERT ON ntt_ntwrk_trf_type_trgdlt REFERENCING NEW AS n
  FOR EACH ROW
  (
    UPDATE dtt_delta_triggered_tables SET has_updates = 'Y' WHERE source_table = 'ntt_ntwrk_trf_type'
  );

DROP TRIGGER IF EXISTS tr_vsr_service_trgdlt_ins;
CREATE TRIGGER tr_vsr_service_trgdlt_ins
  INSERT ON vsr_service REFERENCING NEW AS new_ins
  FOR EACH ROW
  (
    INSERT INTO vsr_service_trgdlt (vsr_service_code, vsr_service_type, vsr_service_desc, vsr_originator, vsr_service_class, vsr_temp_deact, vsr_prorata, vsr_provider_id, vsr_short_desc, vsr_suspend, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_ins.vsr_service_code, new_ins.vsr_service_type, new_ins.vsr_service_desc, new_ins.vsr_originator, new_ins.vsr_service_class, new_ins.vsr_temp_deact, new_ins.vsr_prorata, new_ins.vsr_provider_id, new_ins.vsr_short_desc, new_ins.vsr_suspend, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'I')
  );

DROP TRIGGER IF EXISTS tr_vsr_service_trgdlt_upd;
CREATE TRIGGER tr_vsr_service_trgdlt_upd
  UPDATE ON vsr_service REFERENCING NEW AS new_upd
  FOR EACH ROW
  (
    INSERT INTO vsr_service_trgdlt (vsr_service_code, vsr_service_type, vsr_service_desc, vsr_originator, vsr_service_class, vsr_temp_deact, vsr_prorata, vsr_provider_id, vsr_short_desc, vsr_suspend, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (new_upd.vsr_service_code, new_upd.vsr_service_type, new_upd.vsr_service_desc, new_upd.vsr_originator, new_upd.vsr_service_class, new_upd.vsr_temp_deact, new_upd.vsr_prorata, new_upd.vsr_provider_id, new_upd.vsr_short_desc, new_upd.vsr_suspend, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'U')
  );

DROP TRIGGER IF EXISTS tr_vsr_service_trgdlt_del;
CREATE TRIGGER tr_vsr_service_trgdlt_del
  DELETE ON vsr_service REFERENCING OLD AS old_del
  FOR EACH ROW
  (
    INSERT INTO vsr_service_trgdlt (vsr_service_code, vsr_service_type, vsr_service_desc, vsr_originator, vsr_service_class, vsr_temp_deact, vsr_prorata, vsr_provider_id, vsr_short_desc, vsr_suspend, delta_seq, delta_created, delta_status, delta_attempted, delta_op)
    VALUES (old_del.vsr_service_code, old_del.vsr_service_type, old_del.vsr_service_desc, old_del.vsr_originator, old_del.vsr_service_class, old_del.vsr_temp_deact, old_del.vsr_prorata, old_del.vsr_provider_id, old_del.vsr_short_desc, old_del.vsr_suspend, static_sync_seq.NEXTVAL, CURRENT, 'N', NULL, 'D')
  );

-- Trigger on delta table: notify registry.
DROP TRIGGER IF EXISTS tr_vsr_service_trgdlt_queue;
CREATE TRIGGER tr_vsr_service_trgdlt_queue
  INSERT ON vsr_service_trgdlt REFERENCING NEW AS n
  FOR EACH ROW
  (
    UPDATE dtt_delta_triggered_tables SET has_updates = 'Y' WHERE source_table = 'vsr_service'
  );

-- Pre-populate registry: one row per table with has_updates='N'.
INSERT INTO dtt_delta_triggered_tables (source_table, has_updates) VALUES ('tpa_tariff_aux', 'N');
INSERT INTO dtt_delta_triggered_tables (source_table, has_updates) VALUES ('vpn_provider_netwk', 'N');
INSERT INTO dtt_delta_triggered_tables (source_table, has_updates) VALUES ('histdesc', 'N');
INSERT INTO dtt_delta_triggered_tables (source_table, has_updates) VALUES ('uri_right', 'N');
INSERT INTO dtt_delta_triggered_tables (source_table, has_updates) VALUES ('cut_cust_type', 'N');
INSERT INTO dtt_delta_triggered_tables (source_table, has_updates) VALUES ('svr_serv_rule', 'N');
INSERT INTO dtt_delta_triggered_tables (source_table, has_updates) VALUES ('hh_hierarchy_head', 'N');
INSERT INTO dtt_delta_triggered_tables (source_table, has_updates) VALUES ('ts_tariff_service', 'N');
INSERT INTO dtt_delta_triggered_tables (source_table, has_updates) VALUES ('sdl_serial_dealer', 'N');
INSERT INTO dtt_delta_triggered_tables (source_table, has_updates) VALUES ('atv_crd_limit_step', 'N');
INSERT INTO dtt_delta_triggered_tables (source_table, has_updates) VALUES ('nm_netmat', 'N');
INSERT INTO dtt_delta_triggered_tables (source_table, has_updates) VALUES ('us_user_def', 'N');
INSERT INTO dtt_delta_triggered_tables (source_table, has_updates) VALUES ('hcd_hier_cfg_dets', 'N');
INSERT INTO dtt_delta_triggered_tables (source_table, has_updates) VALUES ('opservm', 'N');
INSERT INTO dtt_delta_triggered_tables (source_table, has_updates) VALUES ('sysdirm', 'N');
INSERT INTO dtt_delta_triggered_tables (source_table, has_updates) VALUES ('dealers', 'N');
INSERT INTO dtt_delta_triggered_tables (source_table, has_updates) VALUES ('pt_pay_type', 'N');
INSERT INTO dtt_delta_triggered_tables (source_table, has_updates) VALUES ('sks_key_setting', 'N');
INSERT INTO dtt_delta_triggered_tables (source_table, has_updates) VALUES ('ur_user_restrict', 'N');
INSERT INTO dtt_delta_triggered_tables (source_table, has_updates) VALUES ('uut_user_right', 'N');
INSERT INTO dtt_delta_triggered_tables (source_table, has_updates) VALUES ('slp_salesperson', 'N');
INSERT INTO dtt_delta_triggered_tables (source_table, has_updates) VALUES ('act_acc_types', 'N');
INSERT INTO dtt_delta_triggered_tables (source_table, has_updates) VALUES ('ht_hierarchy_type', 'N');
INSERT INTO dtt_delta_triggered_tables (source_table, has_updates) VALUES ('sortcodes', 'N');
INSERT INTO dtt_delta_triggered_tables (source_table, has_updates) VALUES ('pcd_hlr_postcode', 'N');
INSERT INTO dtt_delta_triggered_tables (source_table, has_updates) VALUES ('ura_right_attrb', 'N');
INSERT INTO dtt_delta_triggered_tables (source_table, has_updates) VALUES ('cenacodem', 'N');
INSERT INTO dtt_delta_triggered_tables (source_table, has_updates) VALUES ('tt_type_text', 'N');
INSERT INTO dtt_delta_triggered_tables (source_table, has_updates) VALUES ('bcd_bill_cycle_def', 'N');
INSERT INTO dtt_delta_triggered_tables (source_table, has_updates) VALUES ('lt_letter_types', 'N');
INSERT INTO dtt_delta_triggered_tables (source_table, has_updates) VALUES ('spv_param_values', 'N');
INSERT INTO dtt_delta_triggered_tables (source_table, has_updates) VALUES ('chg_charges', 'N');
INSERT INTO dtt_delta_triggered_tables (source_table, has_updates) VALUES ('rc_reason_code', 'N');
INSERT INTO dtt_delta_triggered_tables (source_table, has_updates) VALUES ('vsr2_service_aux', 'N');
INSERT INTO dtt_delta_triggered_tables (source_table, has_updates) VALUES ('cr_credit_category', 'N');
INSERT INTO dtt_delta_triggered_tables (source_table, has_updates) VALUES ('dp_department_def', 'N');
INSERT INTO dtt_delta_triggered_tables (source_table, has_updates) VALUES ('spc_param_config', 'N');
INSERT INTO dtt_delta_triggered_tables (source_table, has_updates) VALUES ('spp_param_package', 'N');
INSERT INTO dtt_delta_triggered_tables (source_table, has_updates) VALUES ('uur_user_role', 'N');
INSERT INTO dtt_delta_triggered_tables (source_table, has_updates) VALUES ('plsuppm', 'N');
INSERT INTO dtt_delta_triggered_tables (source_table, has_updates) VALUES ('tp_tariff_plan', 'N');
INSERT INTO dtt_delta_triggered_tables (source_table, has_updates) VALUES ('ei_eppix_isis', 'N');
INSERT INTO dtt_delta_triggered_tables (source_table, has_updates) VALUES ('vpk_package', 'N');
INSERT INTO dtt_delta_triggered_tables (source_table, has_updates) VALUES ('vst_service_types', 'N');
INSERT INTO dtt_delta_triggered_tables (source_table, has_updates) VALUES ('urr_role_right', 'N');
INSERT INTO dtt_delta_triggered_tables (source_table, has_updates) VALUES ('opcosm', 'N');
INSERT INTO dtt_delta_triggered_tables (source_table, has_updates) VALUES ('fc_field_criteria', 'N');
INSERT INTO dtt_delta_triggered_tables (source_table, has_updates) VALUES ('spt_serv_para_tar', 'N');
INSERT INTO dtt_delta_triggered_tables (source_table, has_updates) VALUES ('hlr_home_loc_reg', 'N');
INSERT INTO dtt_delta_triggered_tables (source_table, has_updates) VALUES ('vps_package_serv', 'N');
INSERT INTO dtt_delta_triggered_tables (source_table, has_updates) VALUES ('dot_doc_type', 'N');
INSERT INTO dtt_delta_triggered_tables (source_table, has_updates) VALUES ('mgr_mig_rule', 'N');
INSERT INTO dtt_delta_triggered_tables (source_table, has_updates) VALUES ('vpr_provider', 'N');
INSERT INTO dtt_delta_triggered_tables (source_table, has_updates) VALUES ('as_message', 'N');
INSERT INTO dtt_delta_triggered_tables (source_table, has_updates) VALUES ('reg_region', 'N');
INSERT INTO dtt_delta_triggered_tables (source_table, has_updates) VALUES ('pcs_postcode_style', 'N');
INSERT INTO dtt_delta_triggered_tables (source_table, has_updates) VALUES ('ntt_ntwrk_trf_type', 'N');
INSERT INTO dtt_delta_triggered_tables (source_table, has_updates) VALUES ('vsr_service', 'N');

