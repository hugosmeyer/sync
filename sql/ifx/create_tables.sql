CREATE TABLE tpa_tariff_aux_trgdlt
(
  tpa_tariff CHAR(20),
  tpa_audience CHAR(30),
  tpa_promo_sub MONEY,
  tpa_normal_sub MONEY,
  delta_seq INTEGER,
  delta_created DATETIME YEAR TO FRACTION(3),
  delta_status CHAR(1),
  delta_attempted DATETIME YEAR TO FRACTION(3),
  delta_op CHAR(1)
) in aux6dbs;

-- Catch-up index: speeds up MIN(delta_seq) WHERE delta_status <> 'Y' when table is large (e.g. after a pause).
CREATE INDEX tpa_tariff_aux_trgdlt_catchup ON tpa_tariff_aux_trgdlt (delta_status, delta_seq) in aux6dbs;

CREATE TABLE vpn_provider_netwk_trgdlt
(
  vpn_provider_id CHAR(5),
  vpn_network_prefix CHAR(5),
  vpn_msisdn_mask CHAR(15),
  vpn_sim_mask CHAR(14),
  delta_seq INTEGER,
  delta_created DATETIME YEAR TO FRACTION(3),
  delta_status CHAR(1),
  delta_attempted DATETIME YEAR TO FRACTION(3),
  delta_op CHAR(1)
) in aux6dbs;

-- Catch-up index: speeds up MIN(delta_seq) WHERE delta_status <> 'Y' when table is large (e.g. after a pause).
CREATE INDEX vpn_provider_netwk_trgdlt_catchup ON vpn_provider_netwk_trgdlt (delta_status, delta_seq) in aux6dbs;

CREATE TABLE histdesc_trgdlt
(
  dcode CHAR(10),
  ddesc CHAR(32),
  dflag CHAR(1),
  delta_seq INTEGER,
  delta_created DATETIME YEAR TO FRACTION(3),
  delta_status CHAR(1),
  delta_attempted DATETIME YEAR TO FRACTION(3),
  delta_op CHAR(1)
) in aux6dbs;

-- Catch-up index: speeds up MIN(delta_seq) WHERE delta_status <> 'Y' when table is large (e.g. after a pause).
CREATE INDEX histdesc_trgdlt_catchup ON histdesc_trgdlt (delta_status, delta_seq) in aux6dbs;

CREATE TABLE uri_right_trgdlt
(
  uri_right_id CHAR(8),
  uri_right_name CHAR(32),
  uri_group CHAR(10),
  delta_seq INTEGER,
  delta_created DATETIME YEAR TO FRACTION(3),
  delta_status CHAR(1),
  delta_attempted DATETIME YEAR TO FRACTION(3),
  delta_op CHAR(1)
) in aux6dbs;

-- Catch-up index: speeds up MIN(delta_seq) WHERE delta_status <> 'Y' when table is large (e.g. after a pause).
CREATE INDEX uri_right_trgdlt_catchup ON uri_right_trgdlt (delta_status, delta_seq) in aux6dbs;

CREATE TABLE cut_cust_type_trgdlt
(
  cut_cust_type CHAR(1),
  cut_description CHAR(30),
  delta_seq INTEGER,
  delta_created DATETIME YEAR TO FRACTION(3),
  delta_status CHAR(1),
  delta_attempted DATETIME YEAR TO FRACTION(3),
  delta_op CHAR(1)
) in aux6dbs;

-- Catch-up index: speeds up MIN(delta_seq) WHERE delta_status <> 'Y' when table is large (e.g. after a pause).
CREATE INDEX cut_cust_type_trgdlt_catchup ON cut_cust_type_trgdlt (delta_status, delta_seq) in aux6dbs;

CREATE TABLE svr_serv_rule_trgdlt
(
  svr_primary_serv CHAR(4),
  svr_serv_type CHAR(1),
  svr_target_serv CHAR(4),
  svr_serv_hierarchy CHAR(1),
  svr_net_tar CHAR(5),
  delta_seq INTEGER,
  delta_created DATETIME YEAR TO FRACTION(3),
  delta_status CHAR(1),
  delta_attempted DATETIME YEAR TO FRACTION(3),
  delta_op CHAR(1)
) in aux6dbs;

-- Catch-up index: speeds up MIN(delta_seq) WHERE delta_status <> 'Y' when table is large (e.g. after a pause).
CREATE INDEX svr_serv_rule_trgdlt_catchup ON svr_serv_rule_trgdlt (delta_status, delta_seq) in aux6dbs;

CREATE TABLE hh_hierarchy_head_trgdlt
(
  hh_type CHAR(10),
  hh_serial INTEGER,
  hh_name CHAR(50),
  hh_active_date DATE,
  hh_deactive_date DATE,
  delta_seq INTEGER,
  delta_created DATETIME YEAR TO FRACTION(3),
  delta_status CHAR(1),
  delta_attempted DATETIME YEAR TO FRACTION(3),
  delta_op CHAR(1)
) in aux6dbs;

-- Catch-up index: speeds up MIN(delta_seq) WHERE delta_status <> 'Y' when table is large (e.g. after a pause).
CREATE INDEX hh_hierarchy_head_trgdlt_catchup ON hh_hierarchy_head_trgdlt (delta_status, delta_seq) in aux6dbs;

CREATE TABLE ts_tariff_service_trgdlt
(
  ts_package_code CHAR(5),
  ts_internal_tariff CHAR(20),
  ts_service_code CHAR(4),
  ts_net_serv_code CHAR(15),
  ts_act_charge CHAR(5),
  ts_tdeact_charge CHAR(5),
  ts_react_charge CHAR(5),
  ts_pdeact_charge CHAR(5),
  ts_sub_charge1 CHAR(5),
  ts_sub_charge2 CHAR(5),
  ts_sub_charge3 CHAR(5),
  ts_charge_period CHAR(1),
  ts_charge_freq SMALLINT,
  ts_discount_ref CHAR(4),
  ts_act_inclusive CHAR(1),
  delta_seq INTEGER,
  delta_created DATETIME YEAR TO FRACTION(3),
  delta_status CHAR(1),
  delta_attempted DATETIME YEAR TO FRACTION(3),
  delta_op CHAR(1)
) in aux6dbs;

-- Catch-up index: speeds up MIN(delta_seq) WHERE delta_status <> 'Y' when table is large (e.g. after a pause).
CREATE INDEX ts_tariff_service_trgdlt_catchup ON ts_tariff_service_trgdlt (delta_status, delta_seq) in aux6dbs;

CREATE TABLE sdl_serial_dealer_trgdlt
(
  sdl_serial INTEGER,
  sdl_dealer_id CHAR(8),
  delta_seq INTEGER,
  delta_created DATETIME YEAR TO FRACTION(3),
  delta_status CHAR(1),
  delta_attempted DATETIME YEAR TO FRACTION(3),
  delta_op CHAR(1)
) in aux6dbs;

-- Catch-up index: speeds up MIN(delta_seq) WHERE delta_status <> 'Y' when table is large (e.g. after a pause).
CREATE INDEX sdl_serial_dealer_trgdlt_catchup ON sdl_serial_dealer_trgdlt (delta_status, delta_seq) in aux6dbs;

CREATE TABLE atv_crd_limit_step_trgdlt
(
  atv_acc_type_id CHAR(5),
  atv_downgrade_val FLOAT,
  atv_upgrade_val FLOAT,
  atv_dn_step_allow INTEGER,
  atv_up_step_allow INTEGER,
  atv_lmt_min FLOAT,
  atv_lmt_max FLOAT,
  atv_lmt_mech CHAR(1),
  delta_seq INTEGER,
  delta_created DATETIME YEAR TO FRACTION(3),
  delta_status CHAR(1),
  delta_attempted DATETIME YEAR TO FRACTION(3),
  delta_op CHAR(1)
) in aux6dbs;

-- Catch-up index: speeds up MIN(delta_seq) WHERE delta_status <> 'Y' when table is large (e.g. after a pause).
CREATE INDEX atv_crd_limit_step_trgdlt_catchup ON atv_crd_limit_step_trgdlt (delta_status, delta_seq) in aux6dbs;

CREATE TABLE nm_netmat_trgdlt
(
  nm_internal_tariff CHAR(20),
  nm_network_tariff CHAR(5),
  nm_contract_period CHAR(2),
  nm_ntwrk_contr_per CHAR(2),
  nm_min_canc_period CHAR(2),
  nm_higher_mig_type CHAR(1),
  nm_lower_mig_type CHAR(1),
  nm_same_mig_type CHAR(1),
  nm_network_id CHAR(5),
  nm_net_type CHAR(5),
  delta_seq INTEGER,
  delta_created DATETIME YEAR TO FRACTION(3),
  delta_status CHAR(1),
  delta_attempted DATETIME YEAR TO FRACTION(3),
  delta_op CHAR(1)
) in aux6dbs;

-- Catch-up index: speeds up MIN(delta_seq) WHERE delta_status <> 'Y' when table is large (e.g. after a pause).
CREATE INDEX nm_netmat_trgdlt_catchup ON nm_netmat_trgdlt (delta_status, delta_seq) in aux6dbs;

CREATE TABLE us_user_def_trgdlt
(
  us_login CHAR(20),
  us_name CHAR(32),
  us_department CHAR(4),
  us_password CHAR(20),
  us_email CHAR(50),
  us_diary_suspended CHAR(1),
  us_standin CHAR(20),
  us_standin_as_mgr CHAR(1),
  us_external_type CHAR(20),
  us_external_code CHAR(10),
  delta_seq INTEGER,
  delta_created DATETIME YEAR TO FRACTION(3),
  delta_status CHAR(1),
  delta_attempted DATETIME YEAR TO FRACTION(3),
  delta_op CHAR(1)
) in aux6dbs;

-- Catch-up index: speeds up MIN(delta_seq) WHERE delta_status <> 'Y' when table is large (e.g. after a pause).
CREATE INDEX us_user_def_trgdlt_catchup ON us_user_def_trgdlt (delta_status, delta_seq) in aux6dbs;

CREATE TABLE hcd_hier_cfg_dets_trgdlt
(
  hcd_hch_id INTEGER,
  hcd_value CHAR(32),
  delta_seq INTEGER,
  delta_created DATETIME YEAR TO FRACTION(3),
  delta_status CHAR(1),
  delta_attempted DATETIME YEAR TO FRACTION(3),
  delta_op CHAR(1)
) in aux6dbs;

-- Catch-up index: speeds up MIN(delta_seq) WHERE delta_status <> 'Y' when table is large (e.g. after a pause).
CREATE INDEX hcd_hier_cfg_dets_trgdlt_catchup ON hcd_hier_cfg_dets_trgdlt (delta_status, delta_seq) in aux6dbs;

CREATE TABLE opservm_trgdlt
(
  product CHAR(20),
  description CHAR(20),
  long_description CHAR(40),
  unit_of_sale CHAR(10),
  vat_category CHAR(1),
  prod_disc_code CHAR(4),
  nominal_category CHAR(3),
  product_group_a CHAR(10),
  product_group_b CHAR(10),
  product_group_c CHAR(10),
  list_price FLOAT,
  cost FLOAT,
  weight FLOAT,
  unit_group CHAR(1),
  vat_inclusive_flag CHAR(1),
  unit_qty_per_price FLOAT,
  vat_type CHAR(10),
  stage_category CHAR(10),
  delta_seq INTEGER,
  delta_created DATETIME YEAR TO FRACTION(3),
  delta_status CHAR(1),
  delta_attempted DATETIME YEAR TO FRACTION(3),
  delta_op CHAR(1)
) in aux6dbs;

-- Catch-up index: speeds up MIN(delta_seq) WHERE delta_status <> 'Y' when table is large (e.g. after a pause).
CREATE INDEX opservm_trgdlt_catchup ON opservm_trgdlt (delta_status, delta_seq) in aux6dbs;

CREATE TABLE sysdirm_trgdlt
(
  system_key CHAR(10),
  key_value CHAR(30),
  description CHAR(50),
  delta_seq INTEGER,
  delta_created DATETIME YEAR TO FRACTION(3),
  delta_status CHAR(1),
  delta_attempted DATETIME YEAR TO FRACTION(3),
  delta_op CHAR(1)
) in aux6dbs;

-- Catch-up index: speeds up MIN(delta_seq) WHERE delta_status <> 'Y' when table is large (e.g. after a pause).
CREATE INDEX sysdirm_trgdlt_catchup ON sysdirm_trgdlt (delta_status, delta_seq) in aux6dbs;

CREATE TABLE dealers_trgdlt
(
  dealer_id CHAR(8),
  pl_acc_no CHAR(8),
  comm_plan CHAR(3),
  deal_type CHAR(5),
  activ_mtd INTEGER,
  deact_mtd INTEGER,
  reven_mtd FLOAT,
  activ_ytd INTEGER,
  deact_ytd INTEGER,
  itemi_ytd INTEGER,
  reven_ytd FLOAT,
  commi_ytd FLOAT,
  activ_cum INTEGER,
  deact_cum INTEGER,
  itemi_cum INTEGER,
  reven_cum FLOAT,
  commi_cum FLOAT,
  last_comm DATE,
  barr_indi CHAR(1),
  claw_bac1 FLOAT,
  claw_bac2 FLOAT,
  dealer_nl CHAR(3),
  qual_period SMALLINT,
  qbonusytd FLOAT,
  date_created DATE,
  claw_int1 INTEGER,
  claw_val1 FLOAT,
  claw_int2 INTEGER,
  claw_val2 FLOAT,
  epos_flag CHAR(1),
  acc_min_qty INTEGER,
  acc_curr_qty INTEGER,
  acc_ship_qty INTEGER,
  region CHAR(6),
  dealer_group CHAR(8),
  dealer_direct CHAR(1),
  dealer_active DATE,
  dealer_inactive DATE,
  delta_seq INTEGER,
  delta_created DATETIME YEAR TO FRACTION(3),
  delta_status CHAR(1),
  delta_attempted DATETIME YEAR TO FRACTION(3),
  delta_op CHAR(1)
) in aux6dbs;

-- Catch-up index: speeds up MIN(delta_seq) WHERE delta_status <> 'Y' when table is large (e.g. after a pause).
CREATE INDEX dealers_trgdlt_catchup ON dealers_trgdlt (delta_status, delta_seq) in aux6dbs;

CREATE TABLE pt_pay_type_trgdlt
(
  pt_pay_ref CHAR(5),
  pt_desc CHAR(30),
  pt_collection CHAR(1),
  pt_coll_type CHAR(1),
  pt_output CHAR(2),
  delta_seq INTEGER,
  delta_created DATETIME YEAR TO FRACTION(3),
  delta_status CHAR(1),
  delta_attempted DATETIME YEAR TO FRACTION(3),
  delta_op CHAR(1)
) in aux6dbs;

-- Catch-up index: speeds up MIN(delta_seq) WHERE delta_status <> 'Y' when table is large (e.g. after a pause).
CREATE INDEX pt_pay_type_trgdlt_catchup ON pt_pay_type_trgdlt (delta_status, delta_seq) in aux6dbs;

CREATE TABLE sks_key_setting_trgdlt
(
  sks_key_code CHAR(10),
  sks_value CHAR(100),
  sks_comment CHAR(240),
  sks_timestamp DATETIME YEAR TO FRACTION(3),
  delta_seq INTEGER,
  delta_created DATETIME YEAR TO FRACTION(3),
  delta_status CHAR(1),
  delta_attempted DATETIME YEAR TO FRACTION(3),
  delta_op CHAR(1)
) in aux6dbs;

-- Catch-up index: speeds up MIN(delta_seq) WHERE delta_status <> 'Y' when table is large (e.g. after a pause).
CREATE INDEX sks_key_setting_trgdlt_catchup ON sks_key_setting_trgdlt (delta_status, delta_seq) in aux6dbs;

CREATE TABLE ur_user_restrict_trgdlt
(
  ur_right_id CHAR(8),
  ur_type CHAR(2),
  ur_group_id SMALLINT,
  ur_code VARCHAR(20),
  ur_add CHAR(1),
  ur_remove CHAR(1),
  delta_seq INTEGER,
  delta_created DATETIME YEAR TO FRACTION(3),
  delta_status CHAR(1),
  delta_attempted DATETIME YEAR TO FRACTION(3),
  delta_op CHAR(1)
) in aux6dbs;

-- Catch-up index: speeds up MIN(delta_seq) WHERE delta_status <> 'Y' when table is large (e.g. after a pause).
CREATE INDEX ur_user_restrict_trgdlt_catchup ON ur_user_restrict_trgdlt (delta_status, delta_seq) in aux6dbs;

CREATE TABLE uut_user_right_trgdlt
(
  uut_login CHAR(20),
  uut_right_id CHAR(8),
  uut_attrib_id INTEGER,
  uut_add_remove CHAR(1),
  delta_seq INTEGER,
  delta_created DATETIME YEAR TO FRACTION(3),
  delta_status CHAR(1),
  delta_attempted DATETIME YEAR TO FRACTION(3),
  delta_op CHAR(1)
) in aux6dbs;

-- Catch-up index: speeds up MIN(delta_seq) WHERE delta_status <> 'Y' when table is large (e.g. after a pause).
CREATE INDEX uut_user_right_trgdlt_catchup ON uut_user_right_trgdlt (delta_status, delta_seq) in aux6dbs;

CREATE TABLE slp_salesperson_trgdlt
(
  slp_salesperson_id CHAR(10),
  slp_name CHAR(40),
  slp_dealer_id CHAR(8),
  slp_active_date DATE,
  slp_inactive_date DATE,
  slp_mtn_no INTEGER,
  slp_region CHAR(5),
  slp_department CHAR(5),
  slp_ind_manager CHAR(40),
  delta_seq INTEGER,
  delta_created DATETIME YEAR TO FRACTION(3),
  delta_status CHAR(1),
  delta_attempted DATETIME YEAR TO FRACTION(3),
  delta_op CHAR(1)
) in aux6dbs;

-- Catch-up index: speeds up MIN(delta_seq) WHERE delta_status <> 'Y' when table is large (e.g. after a pause).
CREATE INDEX slp_salesperson_trgdlt_catchup ON slp_salesperson_trgdlt (delta_status, delta_seq) in aux6dbs;

CREATE TABLE act_acc_types_trgdlt
(
  act_acc_id CHAR(5),
  act_acc_type CHAR(1),
  act_mnp_type CHAR(1),
  act_use_le CHAR(1),
  act_segment CHAR(1),
  delta_seq INTEGER,
  delta_created DATETIME YEAR TO FRACTION(3),
  delta_status CHAR(1),
  delta_attempted DATETIME YEAR TO FRACTION(3),
  delta_op CHAR(1)
) in aux6dbs;

-- Catch-up index: speeds up MIN(delta_seq) WHERE delta_status <> 'Y' when table is large (e.g. after a pause).
CREATE INDEX act_acc_types_trgdlt_catchup ON act_acc_types_trgdlt (delta_status, delta_seq) in aux6dbs;

CREATE TABLE ht_hierarchy_type_trgdlt
(
  ht_type CHAR(10),
  ht_desc CHAR(50),
  ht_service_code CHAR(4),
  ht_multi SMALLINT,
  ht_view CHAR(8),
  ht_modify CHAR(8),
  delta_seq INTEGER,
  delta_created DATETIME YEAR TO FRACTION(3),
  delta_status CHAR(1),
  delta_attempted DATETIME YEAR TO FRACTION(3),
  delta_op CHAR(1)
) in aux6dbs;

-- Catch-up index: speeds up MIN(delta_seq) WHERE delta_status <> 'Y' when table is large (e.g. after a pause).
CREATE INDEX ht_hierarchy_type_trgdlt_catchup ON ht_hierarchy_type_trgdlt (delta_status, delta_seq) in aux6dbs;

CREATE TABLE sortcodes_trgdlt
(
  sortcode CHAR(10),
  bank_name CHAR(50),
  town CHAR(50),
  postcode CHAR(15),
  delta_seq INTEGER,
  delta_created DATETIME YEAR TO FRACTION(3),
  delta_status CHAR(1),
  delta_attempted DATETIME YEAR TO FRACTION(3),
  delta_op CHAR(1)
) in aux6dbs;

-- Catch-up index: speeds up MIN(delta_seq) WHERE delta_status <> 'Y' when table is large (e.g. after a pause).
CREATE INDEX sortcodes_trgdlt_catchup ON sortcodes_trgdlt (delta_status, delta_seq) in aux6dbs;

CREATE TABLE pcd_hlr_postcode_trgdlt
(
  pcd_id INTEGER,
  pcd_postcode CHAR(15),
  pcd_country_code CHAR(3),
  pcd_postcode_style CHAR(1),
  pcd_hlr CHAR(2),
  pcd_address_1 CHAR(40),
  pcd_address_2 CHAR(40),
  pcd_address_3 CHAR(40),
  pcd_address_4 CHAR(40),
  pcd_address_5 CHAR(40),
  pcd_address_6 CHAR(40),
  pcd_general_1 CHAR(30),
  pcd_general_2 CHAR(30),
  pcd_general_3 CHAR(30),
  delta_seq INTEGER,
  delta_created DATETIME YEAR TO FRACTION(3),
  delta_status CHAR(1),
  delta_attempted DATETIME YEAR TO FRACTION(3),
  delta_op CHAR(1)
) in aux6dbs;

-- Catch-up index: speeds up MIN(delta_seq) WHERE delta_status <> 'Y' when table is large (e.g. after a pause).
CREATE INDEX pcd_hlr_postcode_trgdlt_catchup ON pcd_hlr_postcode_trgdlt (delta_status, delta_seq) in aux6dbs;

CREATE TABLE ura_right_attrb_trgdlt
(
  ura_right_id CHAR(8),
  ura_attrib_id INTEGER,
  ura_attrib_val CHAR(20),
  delta_seq INTEGER,
  delta_created DATETIME YEAR TO FRACTION(3),
  delta_status CHAR(1),
  delta_attempted DATETIME YEAR TO FRACTION(3),
  delta_op CHAR(1)
) in aux6dbs;

-- Catch-up index: speeds up MIN(delta_seq) WHERE delta_status <> 'Y' when table is large (e.g. after a pause).
CREATE INDEX ura_right_attrb_trgdlt_catchup ON ura_right_attrb_trgdlt (delta_status, delta_seq) in aux6dbs;

CREATE TABLE cenacodem_trgdlt
(
  type CHAR(3),
  code CHAR(10),
  description CHAR(60),
  delta_seq INTEGER,
  delta_created DATETIME YEAR TO FRACTION(3),
  delta_status CHAR(1),
  delta_attempted DATETIME YEAR TO FRACTION(3),
  delta_op CHAR(1)
) in aux6dbs;

-- Catch-up index: speeds up MIN(delta_seq) WHERE delta_status <> 'Y' when table is large (e.g. after a pause).
CREATE INDEX cenacodem_trgdlt_catchup ON cenacodem_trgdlt (delta_status, delta_seq) in aux6dbs;

CREATE TABLE tt_type_text_trgdlt
(
  tt_group CHAR(10),
  tt_lang CHAR(3),
  tt_type CHAR(20),
  tt_text CHAR(50),
  tt_config CHAR(1),
  delta_seq INTEGER,
  delta_created DATETIME YEAR TO FRACTION(3),
  delta_status CHAR(1),
  delta_attempted DATETIME YEAR TO FRACTION(3),
  delta_op CHAR(1)
) in aux6dbs;

-- Catch-up index: speeds up MIN(delta_seq) WHERE delta_status <> 'Y' when table is large (e.g. after a pause).
CREATE INDEX tt_type_text_trgdlt_catchup ON tt_type_text_trgdlt (delta_status, delta_seq) in aux6dbs;

CREATE TABLE bcd_bill_cycle_def_trgdlt
(
  bcd_payment_type CHAR(1),
  bcd_account_type CHAR(5),
  bcd_bill_cycle CHAR(5),
  delta_seq INTEGER,
  delta_created DATETIME YEAR TO FRACTION(3),
  delta_status CHAR(1),
  delta_attempted DATETIME YEAR TO FRACTION(3),
  delta_op CHAR(1)
) in aux6dbs;

-- Catch-up index: speeds up MIN(delta_seq) WHERE delta_status <> 'Y' when table is large (e.g. after a pause).
CREATE INDEX bcd_bill_cycle_def_trgdlt_catchup ON bcd_bill_cycle_def_trgdlt (delta_status, delta_seq) in aux6dbs;

CREATE TABLE lt_letter_types_trgdlt
(
  lt_letter_type CHAR(5),
  lt_letter_desc CHAR(32),
  delta_seq INTEGER,
  delta_created DATETIME YEAR TO FRACTION(3),
  delta_status CHAR(1),
  delta_attempted DATETIME YEAR TO FRACTION(3),
  delta_op CHAR(1)
) in aux6dbs;

-- Catch-up index: speeds up MIN(delta_seq) WHERE delta_status <> 'Y' when table is large (e.g. after a pause).
CREATE INDEX lt_letter_types_trgdlt_catchup ON lt_letter_types_trgdlt (delta_status, delta_seq) in aux6dbs;

CREATE TABLE spv_param_values_trgdlt
(
  spv_param_id INTEGER,
  spv_param_value CHAR(20),
  spv_act_charge CHAR(5),
  spv_charge_code CHAR(5),
  spv_default_value CHAR(1),
  spv_netwrk_code CHAR(15),
  delta_seq INTEGER,
  delta_created DATETIME YEAR TO FRACTION(3),
  delta_status CHAR(1),
  delta_attempted DATETIME YEAR TO FRACTION(3),
  delta_op CHAR(1)
) in aux6dbs;

-- Catch-up index: speeds up MIN(delta_seq) WHERE delta_status <> 'Y' when table is large (e.g. after a pause).
CREATE INDEX spv_param_values_trgdlt_catchup ON spv_param_values_trgdlt (delta_status, delta_seq) in aux6dbs;

CREATE TABLE chg_charges_trgdlt
(
  chg_code CHAR(5),
  chg_description CHAR(32),
  chg_value FLOAT,
  chg_vat_code CHAR(1),
  chg_ncode CHAR(20),
  chg_netid CHAR(5),
  chg_chargef CHAR(1),
  chg_period CHAR(1),
  chg_frequency SMALLINT,
  chg_effective_date DATE,
  chg_class_id INTEGER,
  delta_seq INTEGER,
  delta_created DATETIME YEAR TO FRACTION(3),
  delta_status CHAR(1),
  delta_attempted DATETIME YEAR TO FRACTION(3),
  delta_op CHAR(1)
) in aux6dbs;

-- Catch-up index: speeds up MIN(delta_seq) WHERE delta_status <> 'Y' when table is large (e.g. after a pause).
CREATE INDEX chg_charges_trgdlt_catchup ON chg_charges_trgdlt (delta_status, delta_seq) in aux6dbs;

CREATE TABLE rc_reason_code_trgdlt
(
  rc_code CHAR(4),
  rc_type CHAR(15),
  rc_desc CHAR(32),
  delta_seq INTEGER,
  delta_created DATETIME YEAR TO FRACTION(3),
  delta_status CHAR(1),
  delta_attempted DATETIME YEAR TO FRACTION(3),
  delta_op CHAR(1)
) in aux6dbs;

-- Catch-up index: speeds up MIN(delta_seq) WHERE delta_status <> 'Y' when table is large (e.g. after a pause).
CREATE INDEX rc_reason_code_trgdlt_catchup ON rc_reason_code_trgdlt (delta_status, delta_seq) in aux6dbs;

CREATE TABLE vsr2_service_aux_trgdlt
(
  vsr2_service_code CHAR(4),
  vsr2_service_order SMALLINT,
  vsr2_sim_related SMALLINT,
  vsr2_entry_type CHAR(1),
  vsr2_technology CHAR(15),
  delta_seq INTEGER,
  delta_created DATETIME YEAR TO FRACTION(3),
  delta_status CHAR(1),
  delta_attempted DATETIME YEAR TO FRACTION(3),
  delta_op CHAR(1)
) in aux6dbs;

-- Catch-up index: speeds up MIN(delta_seq) WHERE delta_status <> 'Y' when table is large (e.g. after a pause).
CREATE INDEX vsr2_service_aux_trgdlt_catchup ON vsr2_service_aux_trgdlt (delta_status, delta_seq) in aux6dbs;

CREATE TABLE cr_credit_category_trgdlt
(
  cr_credit_category CHAR(1),
  cr_description CHAR(30),
  cr_remind_letters CHAR(1),
  cr_severity_days1 SMALLINT,
  cr_severity_days2 SMALLINT,
  cr_severity_days3 SMALLINT,
  cr_severity_days4 SMALLINT,
  cr_severity_days5 SMALLINT,
  cr_severity_days6 SMALLINT,
  cr_interest_rate CHAR(20),
  cr_admin_fee CHAR(20),
  cr_balance_method CHAR(1),
  cr_ledger CHAR(3),
  cr_settlement_code CHAR(2),
  cr_discount_code CHAR(4),
  cr_price_list CHAR(3),
  cr_special_price CHAR(3),
  delta_seq INTEGER,
  delta_created DATETIME YEAR TO FRACTION(3),
  delta_status CHAR(1),
  delta_attempted DATETIME YEAR TO FRACTION(3),
  delta_op CHAR(1)
) in aux6dbs;

-- Catch-up index: speeds up MIN(delta_seq) WHERE delta_status <> 'Y' when table is large (e.g. after a pause).
CREATE INDEX cr_credit_category_trgdlt_catchup ON cr_credit_category_trgdlt (delta_status, delta_seq) in aux6dbs;

CREATE TABLE dp_department_def_trgdlt
(
  dp_department CHAR(4),
  dp_name CHAR(32),
  delta_seq INTEGER,
  delta_created DATETIME YEAR TO FRACTION(3),
  delta_status CHAR(1),
  delta_attempted DATETIME YEAR TO FRACTION(3),
  delta_op CHAR(1)
) in aux6dbs;

-- Catch-up index: speeds up MIN(delta_seq) WHERE delta_status <> 'Y' when table is large (e.g. after a pause).
CREATE INDEX dp_department_def_trgdlt_catchup ON dp_department_def_trgdlt (delta_status, delta_seq) in aux6dbs;

CREATE TABLE spc_param_config_trgdlt
(
  spc_param_id INTEGER,
  spc_param_name CHAR(20),
  spc_service_code CHAR(4),
  spc_service_type CHAR(5),
  spc_lock_to_tariff CHAR(1),
  spc_lock_to_pack CHAR(1),
  spc_value_type CHAR(1),
  spc_exclusion_rule CHAR(1),
  spc_legal_entity CHAR(1),
  spc_contr_period INTEGER,
  spc_can_term CHAR(1),
  spc_tax_inv CHAR(1),
  spc_param_prorata CHAR(1),
  spc_node_string CHAR(1),
  delta_seq INTEGER,
  delta_created DATETIME YEAR TO FRACTION(3),
  delta_status CHAR(1),
  delta_attempted DATETIME YEAR TO FRACTION(3),
  delta_op CHAR(1)
) in aux6dbs;

-- Catch-up index: speeds up MIN(delta_seq) WHERE delta_status <> 'Y' when table is large (e.g. after a pause).
CREATE INDEX spc_param_config_trgdlt_catchup ON spc_param_config_trgdlt (delta_status, delta_seq) in aux6dbs;

CREATE TABLE spp_param_package_trgdlt
(
  spp_param_id INTEGER,
  spp_package_code CHAR(5),
  delta_seq INTEGER,
  delta_created DATETIME YEAR TO FRACTION(3),
  delta_status CHAR(1),
  delta_attempted DATETIME YEAR TO FRACTION(3),
  delta_op CHAR(1)
) in aux6dbs;

-- Catch-up index: speeds up MIN(delta_seq) WHERE delta_status <> 'Y' when table is large (e.g. after a pause).
CREATE INDEX spp_param_package_trgdlt_catchup ON spp_param_package_trgdlt (delta_status, delta_seq) in aux6dbs;

CREATE TABLE uur_user_role_trgdlt
(
  uur_login CHAR(20),
  uur_role_id CHAR(8),
  delta_seq INTEGER,
  delta_created DATETIME YEAR TO FRACTION(3),
  delta_status CHAR(1),
  delta_attempted DATETIME YEAR TO FRACTION(3),
  delta_op CHAR(1)
) in aux6dbs;

-- Catch-up index: speeds up MIN(delta_seq) WHERE delta_status <> 'Y' when table is large (e.g. after a pause).
CREATE INDEX uur_user_role_trgdlt_catchup ON uur_user_role_trgdlt (delta_status, delta_seq) in aux6dbs;

CREATE TABLE plsuppm_trgdlt
(
  supplier CHAR(8),
  alpha CHAR(8),
  name CHAR(32),
  address1 CHAR(32),
  address2 CHAR(32),
  address3 CHAR(32),
  address4 CHAR(32),
  address5 CHAR(32),
  currency CHAR(3),
  letter_code CHAR(3),
  pay_indicator CHAR(1),
  pay_terms CHAR(10),
  pay_type CHAR(1),
  bank_account CHAR(20),
  bank_code CHAR(20),
  bank_name CHAR(30),
  bank_branch CHAR(30),
  date_last_sale DATE,
  date_created DATE,
  analysis_codes1 CHAR(10),
  analysis_codes2 CHAR(10),
  analysis_codes3 CHAR(10),
  balance_fwd_ind CHAR(1),
  ytd_sales FLOAT,
  cumulative_sales FLOAT,
  payment_reference CHAR(8),
  analysis_codes_21 CHAR(10),
  analysis_codes_22 CHAR(10),
  analysis_codes_23 CHAR(10),
  vat_type CHAR(10),
  vat_reg_number CHAR(16),
  address6 CHAR(32),
  fax CHAR(30),
  telex CHAR(30),
  btx CHAR(30),
  price_list CHAR(3),
  special_price_list CHAR(3),
  pop_discount_cat CHAR(4),
  spare CHAR(1),
  supplier_category CHAR(3),
  edi_supplier CHAR(1),
  account_type CHAR(3),
  sett_category CHAR(2),
  cit_supplier CHAR(1),
  delta_seq INTEGER,
  delta_created DATETIME YEAR TO FRACTION(3),
  delta_status CHAR(1),
  delta_attempted DATETIME YEAR TO FRACTION(3),
  delta_op CHAR(1)
) in aux6dbs;

-- Catch-up index: speeds up MIN(delta_seq) WHERE delta_status <> 'Y' when table is large (e.g. after a pause).
CREATE INDEX plsuppm_trgdlt_catchup ON plsuppm_trgdlt (delta_status, delta_seq) in aux6dbs;

CREATE TABLE tp_tariff_plan_trgdlt
(
  tp_tarplan_ref CHAR(20),
  tp_tarplan_text CHAR(30),
  tp_currncy_ref CHAR(3),
  tp_suspend_ind CHAR(1),
  tp_incomming CHAR(1),
  tp_international CHAR(1),
  tp_local CHAR(1),
  tp_off_peak CHAR(1),
  tp_high_spend CHAR(1),
  tp_timestamp DATETIME YEAR TO FRACTION(3),
  delta_seq INTEGER,
  delta_created DATETIME YEAR TO FRACTION(3),
  delta_status CHAR(1),
  delta_attempted DATETIME YEAR TO FRACTION(3),
  delta_op CHAR(1)
) in aux6dbs;

-- Catch-up index: speeds up MIN(delta_seq) WHERE delta_status <> 'Y' when table is large (e.g. after a pause).
CREATE INDEX tp_tariff_plan_trgdlt_catchup ON tp_tariff_plan_trgdlt (delta_status, delta_seq) in aux6dbs;

CREATE TABLE ei_eppix_isis_trgdlt
(
  ei_bill_cycle CHAR(5),
  ei_serv_prov INTEGER,
  ei_max_subs INTEGER,
  ei_subs_count INTEGER,
  delta_seq INTEGER,
  delta_created DATETIME YEAR TO FRACTION(3),
  delta_status CHAR(1),
  delta_attempted DATETIME YEAR TO FRACTION(3),
  delta_op CHAR(1)
) in aux6dbs;

-- Catch-up index: speeds up MIN(delta_seq) WHERE delta_status <> 'Y' when table is large (e.g. after a pause).
CREATE INDEX ei_eppix_isis_trgdlt_catchup ON ei_eppix_isis_trgdlt (delta_status, delta_seq) in aux6dbs;

CREATE TABLE vpk_package_trgdlt
(
  vpk_package_code CHAR(5),
  vpk_package_desc CHAR(32),
  vpk_tarplan_ref CHAR(20),
  vpk_change_tariff CHAR(1),
  vpk_suspend CHAR(1),
  delta_seq INTEGER,
  delta_created DATETIME YEAR TO FRACTION(3),
  delta_status CHAR(1),
  delta_attempted DATETIME YEAR TO FRACTION(3),
  delta_op CHAR(1)
) in aux6dbs;

-- Catch-up index: speeds up MIN(delta_seq) WHERE delta_status <> 'Y' when table is large (e.g. after a pause).
CREATE INDEX vpk_package_trgdlt_catchup ON vpk_package_trgdlt (delta_status, delta_seq) in aux6dbs;

CREATE TABLE vst_service_types_trgdlt
(
  vst_service_type CHAR(5),
  vst_service_desc CHAR(32),
  vst_multi_charge CHAR(1),
  vst_service_class CHAR(1),
  vst_auto_connect CHAR(1),
  vst_originator CHAR(1),
  vst_tariff_related CHAR(1),
  vst_parameterised CHAR(1),
  vst_params_level CHAR(1),
  vst_archive_months SMALLINT,
  vst_future_act CHAR(1),
  vst_node_level CHAR(5),
  delta_seq INTEGER,
  delta_created DATETIME YEAR TO FRACTION(3),
  delta_status CHAR(1),
  delta_attempted DATETIME YEAR TO FRACTION(3),
  delta_op CHAR(1)
) in aux6dbs;

-- Catch-up index: speeds up MIN(delta_seq) WHERE delta_status <> 'Y' when table is large (e.g. after a pause).
CREATE INDEX vst_service_types_trgdlt_catchup ON vst_service_types_trgdlt (delta_status, delta_seq) in aux6dbs;

CREATE TABLE urr_role_right_trgdlt
(
  urr_role_id CHAR(8),
  urr_right_id CHAR(8),
  urr_attrib_id INTEGER,
  delta_seq INTEGER,
  delta_created DATETIME YEAR TO FRACTION(3),
  delta_status CHAR(1),
  delta_attempted DATETIME YEAR TO FRACTION(3),
  delta_op CHAR(1)
) in aux6dbs;

-- Catch-up index: speeds up MIN(delta_seq) WHERE delta_status <> 'Y' when table is large (e.g. after a pause).
CREATE INDEX urr_role_right_trgdlt_catchup ON urr_role_right_trgdlt (delta_status, delta_seq) in aux6dbs;

CREATE TABLE opcosm_trgdlt
(
  cost_of_sales CHAR(6),
  description CHAR(30),
  sales_account CHAR(16),
  stock_account CHAR(16),
  cost_of_sales_acc CHAR(16),
  uplift_account CHAR(16),
  uplift FLOAT,
  spare CHAR(32),
  delta_seq INTEGER,
  delta_created DATETIME YEAR TO FRACTION(3),
  delta_status CHAR(1),
  delta_attempted DATETIME YEAR TO FRACTION(3),
  delta_op CHAR(1)
) in aux6dbs;

-- Catch-up index: speeds up MIN(delta_seq) WHERE delta_status <> 'Y' when table is large (e.g. after a pause).
CREATE INDEX opcosm_trgdlt_catchup ON opcosm_trgdlt (delta_status, delta_seq) in aux6dbs;

CREATE TABLE fc_field_criteria_trgdlt
(
  fc_table CHAR(17),
  fc_field CHAR(20),
  fc_label CHAR(20),
  fc_mandatory CHAR(1),
  fc_mask CHAR(10),
  fc_mask_override CHAR(1),
  fc_default CHAR(10),
  fc_override CHAR(1),
  delta_seq INTEGER,
  delta_created DATETIME YEAR TO FRACTION(3),
  delta_status CHAR(1),
  delta_attempted DATETIME YEAR TO FRACTION(3),
  delta_op CHAR(1)
) in aux6dbs;

-- Catch-up index: speeds up MIN(delta_seq) WHERE delta_status <> 'Y' when table is large (e.g. after a pause).
CREATE INDEX fc_field_criteria_trgdlt_catchup ON fc_field_criteria_trgdlt (delta_status, delta_seq) in aux6dbs;

CREATE TABLE spt_serv_para_tar_trgdlt
(
  spt_param_id INTEGER,
  spt_tariff_code CHAR(20),
  spt_service_code CHAR(4),
  spt_service_type CHAR(5),
  spt_net_serv_code CHAR(15),
  spt_act_charge CHAR(5),
  spt_deact_charge CHAR(5),
  spt_act_inclusive CHAR(1),
  spt_package_code CHAR(5),
  delta_seq INTEGER,
  delta_created DATETIME YEAR TO FRACTION(3),
  delta_status CHAR(1),
  delta_attempted DATETIME YEAR TO FRACTION(3),
  delta_op CHAR(1)
) in aux6dbs;

-- Catch-up index: speeds up MIN(delta_seq) WHERE delta_status <> 'Y' when table is large (e.g. after a pause).
CREATE INDEX spt_serv_para_tar_trgdlt_catchup ON spt_serv_para_tar_trgdlt (delta_status, delta_seq) in aux6dbs;

CREATE TABLE hlr_home_loc_reg_trgdlt
(
  hlr_network_id CHAR(5),
  hlr_register_no CHAR(2),
  hlr_description CHAR(30),
  delta_seq INTEGER,
  delta_created DATETIME YEAR TO FRACTION(3),
  delta_status CHAR(1),
  delta_attempted DATETIME YEAR TO FRACTION(3),
  delta_op CHAR(1)
) in aux6dbs;

-- Catch-up index: speeds up MIN(delta_seq) WHERE delta_status <> 'Y' when table is large (e.g. after a pause).
CREATE INDEX hlr_home_loc_reg_trgdlt_catchup ON hlr_home_loc_reg_trgdlt (delta_status, delta_seq) in aux6dbs;

CREATE TABLE vps_package_serv_trgdlt
(
  vps_package_code CHAR(5),
  vps_service_code CHAR(4),
  vps_alter_charge CHAR(1),
  vps_multi_charge CHAR(1),
  vps_change_multi CHAR(1),
  vps_price_by_tarif CHAR(1),
  vps_auto_connect CHAR(1),
  delta_seq INTEGER,
  delta_created DATETIME YEAR TO FRACTION(3),
  delta_status CHAR(1),
  delta_attempted DATETIME YEAR TO FRACTION(3),
  delta_op CHAR(1)
) in aux6dbs;

-- Catch-up index: speeds up MIN(delta_seq) WHERE delta_status <> 'Y' when table is large (e.g. after a pause).
CREATE INDEX vps_package_serv_trgdlt_catchup ON vps_package_serv_trgdlt (delta_status, delta_seq) in aux6dbs;

CREATE TABLE dot_doc_type_trgdlt
(
  dot_type_code CHAR(10),
  dot_relation CHAR(1),
  dot_subsystem CHAR(5),
  dot_engine CHAR(1),
  dot_type_folder CHAR(70),
  dot_filename_start CHAR(40),
  dot_def_delivery CHAR(5),
  dot_def_format CHAR(5),
  dot_acc_reqd CHAR(1),
  dot_sub_reqd CHAR(1),
  dot_inv_reqd CHAR(1),
  dot_reason_type CHAR(15),
  dot_reason_code CHAR(4),
  dot_manipulate CHAR(1),
  delta_seq INTEGER,
  delta_created DATETIME YEAR TO FRACTION(3),
  delta_status CHAR(1),
  delta_attempted DATETIME YEAR TO FRACTION(3),
  delta_op CHAR(1)
) in aux6dbs;

-- Catch-up index: speeds up MIN(delta_seq) WHERE delta_status <> 'Y' when table is large (e.g. after a pause).
CREATE INDEX dot_doc_type_trgdlt_catchup ON dot_doc_type_trgdlt (delta_status, delta_seq) in aux6dbs;

CREATE TABLE mgr_mig_rule_trgdlt
(
  mgr_primary_serv CHAR(4),
  mgr_provider_id CHAR(5),
  mgr_target_serv CHAR(4),
  delta_seq INTEGER,
  delta_created DATETIME YEAR TO FRACTION(3),
  delta_status CHAR(1),
  delta_attempted DATETIME YEAR TO FRACTION(3),
  delta_op CHAR(1)
) in aux6dbs;

-- Catch-up index: speeds up MIN(delta_seq) WHERE delta_status <> 'Y' when table is large (e.g. after a pause).
CREATE INDEX mgr_mig_rule_trgdlt_catchup ON mgr_mig_rule_trgdlt (delta_status, delta_seq) in aux6dbs;

CREATE TABLE vpr_provider_trgdlt
(
  vpr_provider_id CHAR(5),
  vpr_provider_name CHAR(32),
  vpr_network CHAR(1),
  delta_seq INTEGER,
  delta_created DATETIME YEAR TO FRACTION(3),
  delta_status CHAR(1),
  delta_attempted DATETIME YEAR TO FRACTION(3),
  delta_op CHAR(1)
) in aux6dbs;

-- Catch-up index: speeds up MIN(delta_seq) WHERE delta_status <> 'Y' when table is large (e.g. after a pause).
CREATE INDEX vpr_provider_trgdlt_catchup ON vpr_provider_trgdlt (delta_status, delta_seq) in aux6dbs;

CREATE TABLE as_message_trgdlt
(
  mcode INTEGER,
  mmess CHAR(76),
  delta_seq INTEGER,
  delta_created DATETIME YEAR TO FRACTION(3),
  delta_status CHAR(1),
  delta_attempted DATETIME YEAR TO FRACTION(3),
  delta_op CHAR(1)
) in aux6dbs;

-- Catch-up index: speeds up MIN(delta_seq) WHERE delta_status <> 'Y' when table is large (e.g. after a pause).
CREATE INDEX as_message_trgdlt_catchup ON as_message_trgdlt (delta_status, delta_seq) in aux6dbs;

CREATE TABLE reg_region_trgdlt
(
  reg_region CHAR(6),
  reg_description CHAR(30),
  delta_seq INTEGER,
  delta_created DATETIME YEAR TO FRACTION(3),
  delta_status CHAR(1),
  delta_attempted DATETIME YEAR TO FRACTION(3),
  delta_op CHAR(1)
) in aux6dbs;

-- Catch-up index: speeds up MIN(delta_seq) WHERE delta_status <> 'Y' when table is large (e.g. after a pause).
CREATE INDEX reg_region_trgdlt_catchup ON reg_region_trgdlt (delta_status, delta_seq) in aux6dbs;

CREATE TABLE pcs_postcode_style_trgdlt
(
  pcs_country_code CHAR(3),
  pcs_style CHAR(1),
  pcs_addr_line_1 CHAR(1),
  pcs_addr_label_1 INTEGER,
  pcs_addr_line_2 CHAR(1),
  pcs_addr_label_2 INTEGER,
  pcs_addr_line_3 CHAR(1),
  pcs_addr_label_3 INTEGER,
  pcs_addr_line_4 CHAR(1),
  pcs_addr_label_4 INTEGER,
  pcs_addr_line_5 CHAR(1),
  pcs_addr_label_5 INTEGER,
  pcs_addr_line_6 CHAR(1),
  pcs_addr_label_6 INTEGER,
  pcs_general_1 CHAR(1),
  pcs_gen_label_1 INTEGER,
  pcs_general_2 CHAR(1),
  pcs_gen_label_2 INTEGER,
  pcs_general_3 CHAR(1),
  pcs_gen_label_3 INTEGER,
  delta_seq INTEGER,
  delta_created DATETIME YEAR TO FRACTION(3),
  delta_status CHAR(1),
  delta_attempted DATETIME YEAR TO FRACTION(3),
  delta_op CHAR(1)
) in aux6dbs;

-- Catch-up index: speeds up MIN(delta_seq) WHERE delta_status <> 'Y' when table is large (e.g. after a pause).
CREATE INDEX pcs_postcode_style_trgdlt_catchup ON pcs_postcode_style_trgdlt (delta_status, delta_seq) in aux6dbs;

CREATE TABLE ntt_ntwrk_trf_type_trgdlt
(
  ntt_ntwrk_tariff CHAR(5),
  ntt_start_date DATE,
  ntt_end_date DATE,
  ntt_contract_per SMALLINT,
  ntt_allow_sp_migr CHAR(1),
  ntt_allow_msi_swap CHAR(1),
  delta_seq INTEGER,
  delta_created DATETIME YEAR TO FRACTION(3),
  delta_status CHAR(1),
  delta_attempted DATETIME YEAR TO FRACTION(3),
  delta_op CHAR(1)
) in aux6dbs;

-- Catch-up index: speeds up MIN(delta_seq) WHERE delta_status <> 'Y' when table is large (e.g. after a pause).
CREATE INDEX ntt_ntwrk_trf_type_trgdlt_catchup ON ntt_ntwrk_trf_type_trgdlt (delta_status, delta_seq) in aux6dbs;

CREATE TABLE vsr_service_trgdlt
(
  vsr_service_code CHAR(4),
  vsr_service_type CHAR(5),
  vsr_service_desc CHAR(32),
  vsr_originator CHAR(1),
  vsr_service_class CHAR(1),
  vsr_temp_deact CHAR(1),
  vsr_prorata CHAR(1),
  vsr_provider_id CHAR(5),
  vsr_short_desc CHAR(8),
  vsr_suspend CHAR(1),
  delta_seq INTEGER,
  delta_created DATETIME YEAR TO FRACTION(3),
  delta_status CHAR(1),
  delta_attempted DATETIME YEAR TO FRACTION(3),
  delta_op CHAR(1)
) in aux6dbs;

-- Catch-up index: speeds up MIN(delta_seq) WHERE delta_status <> 'Y' when table is large (e.g. after a pause).
CREATE INDEX vsr_service_trgdlt_catchup ON vsr_service_trgdlt (delta_status, delta_seq) in aux6dbs;

