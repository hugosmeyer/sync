# Columns inferred as NOT NULL from usp_Import_Static.sql

The stored procedure uses `ISNULL(column, '')` (or `''`-equivalent) in the SELECT for columns that the MS SQL table does not allow to be NULL. Use these in sync config as `column = column NULL:' '` (or `NULL:''`) so sync never sends NULL for them.

**Tables that use `SELECT *` with no ISNULL** (e.g. pcd_hlr_postcode, act_acc_types, dot_doc_type, rc_reason_code, pt_pay_type, …) are not listed here—the SP does not define which of their columns are NOT NULL. For those, either use the actual MS SQL table definition or add NULL defaults when sync reports "column does not allow nulls".

---

## From ISNULL in the SP (use NULL:' ' in [TableName] for sync)

### ts_tariff_service
ts_internal_tariff, ts_net_serv_code, ts_act_charge, ts_tdeact_charge, ts_react_charge, ts_pdeact_charge, ts_sub_charge1, ts_sub_charge2, ts_sub_charge3, ts_discount_ref

### tt_type_text
tt_text

### as_message
mcode, mmess

### chg_charges
chg_netid, chg_period

### cr_credit_category
cr_severity_days1–6, cr_interest_rate, cr_admin_fee, cr_ledger, cr_settlement_code, cr_discount_code, cr_price_list, cr_special_price

### vst_service_types
vst_params_level

### histdesc
dflag

### opservm
unit_of_sale, vat_category, prod_disc_code, nominal_category, product_group_a, product_group_b, product_group_c, unit_group, vat_inclusive_flag, unit_qty_per_price, Vat_type, stage_category

### plsuppm
name, address1–5, currency, letter_code, pay_indicator, pay_terms, pay_type, bank_account, bank_code, bank_name, bank_branch, date_last_sale, date_created, analysis_codes1–3, balance_fwd_ind, ytd_sales, cumulative_sales, payment_reference, analysis_codes_21–23, vat_type, vat_reg_number, address6, fax, telex, btx, price_list, special_price_list, pop_discount_cat, spare, supplier_category, edi_supplier, account_type, sett_category, cit_supplier

### dealers
pl_acc_no, last_comm, dealer_nl, date_created, epos_flag

### sysdirm
key_value, description

---

## Not derivable from this file (SELECT * with no ISNULL)

These tables are loaded with `INSERT INTO table SELECT * FROM OPENQUERY(...)` so the SP does not indicate which columns are NOT NULL. Add NULL defaults when sync fails on them.

Examples: **pcd_hlr_postcode** (pcd_postcode, pct_postcode, etc.), act_acc_types, atv_crd_limit_step, dot_doc_type, ei_eppix_isis, hcd_hier_cfg_dets, ht_hierarchy_type, ntt_ntwrk_trf_type, pcd_hlr_postcode, rc_reason_code, pcs_postcode_style, pt_pay_type, sdl_serial_dealer, sks_key_setting, sortcodes, spc_param_config, spp_param_package, spv_param_values, ur_user_restrict, ura_right_attrb, uri_right, urr_role_right, us_user_def, uur_user_role, uut_user_right, slp_salesperson, hh_hierarchy_head.
