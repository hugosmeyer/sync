USE [Eppix_Static_CVE_Dev1]
GO

/****** Object:  StoredProcedure [dbo].[usp_Import_Static_Refresh_Data]    Script Date: 2026/02/09 10:24:53 ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE PROCEDURE [dbo].[usp_Import_Static_Refresh_Data]
AS
BEGIN
    SET NOCOUNT ON;

    /*
    MTN SQL Import Static Refresh - Consolidated Stored Procedure
    Updated: 2026-02-06
    Steps: 94 Total
    */

    -- 1. Initial Notification
    EXEC msdb.dbo.sp_send_dbmail
        @recipients=N'cobus.robinson@mtn.com; Lindelani.Moledi@mtn.com; pieter.myburgh@mtn.com',
        @body_format = 'HTML',
        @body= 'DEV (Non Prod) MTN SQL Import Static Refresh - Step 1 Started',
        @subject = 'DEV (Non Prod) MTN SQL FULL Eppix_Helios Static Refresh - Step 1 Beginning',
        @profile_name = 'SQLDBA';

    -- 2. Performance Optimizations
    DBCC TRACEON (610);

    -----------------------------------------------------------
    -- INDEX DROPS (Steps 1 - 9)
    -----------------------------------------------------------

    -- spt_serv_para_tar
    IF EXISTS (SELECT * FROM sys.indexes WHERE name = 'idx2' AND object_id = OBJECT_ID('spt_serv_para_tar'))
        DROP INDEX [idx2] ON [dbo].[spt_serv_para_tar];
    INSERT INTO step_info VALUES('Drop Index idx2 step 1 of 94', GETDATE());

    IF EXISTS (SELECT * FROM sys.indexes WHERE name = 'idx3' AND object_id = OBJECT_ID('spt_serv_para_tar'))
        DROP INDEX [idx3] ON [dbo].[spt_serv_para_tar];
    INSERT INTO step_info VALUES('Drop Index idx3 step 2 of 94', GETDATE());

    -- ts_tariff_service
    IF EXISTS (SELECT * FROM sys.indexes WHERE name = 'ncix_ts_internal_tariff_ts_service_code' AND object_id = OBJECT_ID('ts_tariff_service'))
        DROP INDEX [ncix_ts_internal_tariff_ts_service_code] ON [dbo].[ts_tariff_service];
    INSERT INTO step_info VALUES('Drop Index ncix_ts_internal_tariff_ts_service_code step 3 of 94', GETDATE());

    IF EXISTS (SELECT * FROM sys.indexes WHERE name = 'Ix_ts_tariff_servicets_internal_tariff' AND object_id = OBJECT_ID('ts_tariff_service'))
        DROP INDEX [Ix_ts_tariff_servicets_internal_tariff] ON [dbo].[ts_tariff_service];
    INSERT INTO step_info VALUES('Drop Index Ix_ts_tariff_servicets_internal_tariff step 4 of 94', GETDATE());

    IF EXISTS (SELECT * FROM sys.indexes WHERE name = 'idx_ts_tariff_service_Includes2' AND object_id = OBJECT_ID('ts_tariff_service'))
        DROP INDEX [idx_ts_tariff_service_Includes2] ON [dbo].[ts_tariff_service];
    INSERT INTO step_info VALUES('Drop Index idx_ts_tariff_service_Includes2 step 5 of 94', GETDATE());

    IF EXISTS (SELECT * FROM sys.indexes WHERE name = 'idx_ts_tariff_service_includes1' AND object_id = OBJECT_ID('ts_tariff_service'))
        DROP INDEX [idx_ts_tariff_service_includes1] ON [dbo].[ts_tariff_service];
    INSERT INTO step_info VALUES('Drop Index idx_ts_tariff_service_includes1 step 6 of 94', GETDATE());

    IF EXISTS (SELECT * FROM sys.indexes WHERE name = 'idx_ts_tariff_service_includes' AND object_id = OBJECT_ID('ts_tariff_service'))
        DROP INDEX [idx_ts_tariff_service_includes] ON [dbo].[ts_tariff_service];
    INSERT INTO step_info VALUES('Drop Index idx_ts_tariff_service_includes step 7 of 94', GETDATE());

    IF EXISTS (SELECT * FROM sys.indexes WHERE name = 'icTariffService' AND object_id = OBJECT_ID('ts_tariff_service'))
        DROP INDEX [icTariffService] ON [dbo].[ts_tariff_service];
    INSERT INTO step_info VALUES('Drop Index icTariffService step 8 of 94', GETDATE());

    -- vps_package_serv
    IF EXISTS (SELECT * FROM sys.indexes WHERE name = 'vps_udx1' AND object_id = OBJECT_ID('vps_package_serv'))
        DROP INDEX [vps_udx1] ON [dbo].[vps_package_serv];
    INSERT INTO step_info VALUES('Drop Index vps_udx1 step 9 of 94', GETDATE());

    -----------------------------------------------------------
    -- OPTIMIZED TABLE LOADS (Steps 10 - 67)
    -----------------------------------------------------------

    -- tp_tariff_plan
    TRUNCATE TABLE tp_tariff_plan;
    INSERT INTO tp_tariff_plan WITH (TABLOCK) (tp_tarplan_ref, tp_tarplan_text, tp_currncy_ref, tp_suspend_ind, tp_incomming, tp_international, tp_local, tp_off_peak, tp_high_spend, tp_timestamp)
    SELECT LTRIM(RTRIM(tp_tarplan_ref)), LTRIM(RTRIM(tp_tarplan_text)), LTRIM(RTRIM(tp_currncy_ref)), LTRIM(RTRIM(tp_suspend_ind)), LTRIM(RTRIM(tp_incomming)), LTRIM(RTRIM(tp_international)), LTRIM(RTRIM(tp_local)), LTRIM(RTRIM(tp_off_peak)), LTRIM(RTRIM(tp_high_spend)), tp_timestamp
    FROM OPENQUERY(mtnx87, 'SELECT * FROM tp_tariff_plan') OPTION (MAXDOP 16);
    INSERT INTO step_info VALUES('Completed tp_tariff_plan step 10 of 94', GETDATE());

    -- ts_tariff_service
    TRUNCATE TABLE ts_tariff_service;
    INSERT INTO ts_tariff_service WITH (TABLOCK) (ts_package_code, ts_internal_tariff, ts_service_code, ts_net_serv_code, ts_act_charge, ts_tdeact_charge, ts_react_charge, ts_pdeact_charge, ts_sub_charge1, ts_sub_charge2, ts_sub_charge3, ts_charge_period, ts_charge_freq, ts_discount_ref, ts_act_inclusive)
    SELECT ts_package_code, LTRIM(RTRIM(ISNULL(ts_internal_tariff,''))), ts_service_code, ISNULL(ts_net_serv_code,''), ISNULL(ts_act_charge,''), ISNULL(ts_tdeact_charge,''), ISNULL(ts_react_charge,''), ISNULL(ts_pdeact_charge,''), ISNULL(ts_sub_charge1,''), ISNULL(ts_sub_charge2,''), ISNULL(ts_sub_charge3,''), ts_charge_period, ts_charge_freq, ISNULL(ts_discount_ref,''), ts_act_inclusive 
    FROM OPENQUERY(mtnx87, 'SELECT * FROM ts_tariff_service') OPTION (MAXDOP 16);
    INSERT INTO step_info VALUES('Completed ts_tariff_service step 11 of 94', GETDATE());

    -- tt_type_text
    TRUNCATE TABLE tt_type_text;
    INSERT INTO tt_type_text WITH (TABLOCK) (tt_group, tt_lang, tt_type, tt_text, tt_config)
    SELECT LTRIM(RTRIM(tt_group)), LTRIM(RTRIM(tt_lang)), LTRIM(RTRIM(tt_type)), LTRIM(RTRIM(ISNULL(tt_text, ''))), LTRIM(RTRIM(tt_config))
    FROM OPENQUERY(mtnx87, 'SELECT * FROM tt_type_text') OPTION (MAXDOP 16);
    INSERT INTO step_info VALUES('Completed tt_type_text step 12 of 94', GETDATE());

    -- vpk_package
    TRUNCATE TABLE vpk_package;
    INSERT INTO vpk_package WITH (TABLOCK) (vpk_package_code, vpk_package_desc, vpk_tarplan_ref, vpk_change_tariff, vpk_suspend)
    SELECT LTRIM(RTRIM(vpk_package_code)), LTRIM(RTRIM(vpk_package_desc)), LTRIM(RTRIM(vpk_tarplan_ref)), LTRIM(RTRIM(vpk_change_tariff)), LTRIM(RTRIM(vpk_suspend))
    FROM OPENQUERY(mtnx87, 'SELECT * FROM vpk_package') OPTION (MAXDOP 16);
    INSERT INTO step_info VALUES('Completed vpk_package step 13 of 94', GETDATE());

    -- vpn_provider_netwk
    TRUNCATE TABLE vpn_provider_netwk;
    INSERT INTO vpn_provider_netwk WITH (TABLOCK) (vpn_provider_id, vpn_network_prefix, vpn_msisdn_mask, vpn_sim_mask)
    SELECT LTRIM(RTRIM(vpn_provider_id)), LTRIM(RTRIM(vpn_network_prefix)), LTRIM(RTRIM(vpn_msisdn_mask)), LTRIM(RTRIM(vpn_sim_mask))
    FROM OPENQUERY(mtnx87, 'SELECT * FROM vpn_provider_netwk') OPTION (MAXDOP 16);
    INSERT INTO step_info VALUES('Completed vpn_provider_netwk step 14 of 94', GETDATE());

    -- vpr_provider
    TRUNCATE TABLE vpr_provider;
    INSERT INTO vpr_provider WITH (TABLOCK) (vpr_provider_id, vpr_provider_Name, vpr_network)
    SELECT LTRIM(RTRIM(vpr_provider_id)), LTRIM(RTRIM(vpr_provider_Name)), LTRIM(RTRIM(vpr_network))
    FROM OPENQUERY(mtnx87, 'SELECT * FROM vpr_provider') OPTION (MAXDOP 16);
    INSERT INTO step_info VALUES('Completed vpr_provider step 15 of 94', GETDATE());

    -- vps_package_serv
    TRUNCATE TABLE vps_package_serv;
    INSERT INTO vps_package_serv (vps_package_code, vps_service_code, vps_alter_charge, vps_multi_charge, vps_change_multi, vps_price_by_tarif, vps_auto_connect) 
    SELECT LTRIM(RTRIM(vps_package_code)), LTRIM(RTRIM(vps_service_code)), LTRIM(RTRIM(vps_alter_charge)), LTRIM(RTRIM(vps_multi_charge)), LTRIM(RTRIM(vps_change_multi)), LTRIM(RTRIM(vps_price_by_tarif)), LTRIM(RTRIM(vps_auto_connect)) 
    FROM OPENQUERY(mtnx87, 'SELECT * FROM vps_package_serv');
    INSERT INTO step_info VALUES('Completed vps_package_serv step 16 of 94', GETDATE());

    -- vsr2_service_aux
    TRUNCATE TABLE vsr2_service_aux;
    INSERT INTO vsr2_service_aux WITH (TABLOCK) (vsr2_service_code, vsr2_service_order, vsr2_sim_related, vsr2_entry_type, vsr2_technology)
    SELECT LTRIM(RTRIM(vsr2_service_code)), vsr2_service_order, vsr2_sim_related, LTRIM(RTRIM(vsr2_entry_type)), LTRIM(RTRIM(vsr2_technology))
    FROM OPENQUERY(mtnx87, 'SELECT * FROM vsr2_service_aux') OPTION (MAXDOP 16);
    INSERT INTO step_info VALUES('Completed vsr2_service_aux step 17 of 94', GETDATE());

    -- vst_service_types
    TRUNCATE TABLE vst_service_types;
    INSERT INTO vst_service_types WITH (TABLOCK) (vst_service_type, vst_service_desc, vst_multi_charge, vst_service_class, vst_auto_connect, vst_originator, vst_tariff_related, vst_parameterised, vst_params_level, vst_archive_months, vst_future_act, vst_node_level)
    SELECT LTRIM(RTRIM(vst_service_type)), LTRIM(RTRIM(vst_service_desc)), LTRIM(RTRIM(vst_multi_charge)), LTRIM(RTRIM(vst_service_class)), LTRIM(RTRIM(vst_auto_connect)), LTRIM(RTRIM(vst_originator)), LTRIM(RTRIM(vst_tariff_related)), LTRIM(RTRIM(vst_parameterised)), ISNULL(vst_params_level, ''), vst_archive_months, LTRIM(RTRIM(vst_future_act)), LTRIM(RTRIM(vst_node_level))
    FROM OPENQUERY(mtnx87, 'SELECT * FROM vst_service_types') OPTION (MAXDOP 16);
    INSERT INTO step_info VALUES('Completed vst_service_types step 18 of 94', GETDATE());

    -- as_message
    TRUNCATE TABLE as_message;
    INSERT INTO as_message WITH (TABLOCK) (mcode, mmess)
    SELECT ISNULL(mcode, ''), LTRIM(RTRIM(ISNULL(mmess, '')))
    FROM OPENQUERY(mtnx87, 'SELECT * FROM as_message') OPTION (MAXDOP 16);
    INSERT INTO step_info VALUES('Completed as_message step 19 of 94', GETDATE());

    -- bcd_bill_cycle_def
    TRUNCATE TABLE bcd_bill_cycle_def;
    INSERT INTO bcd_bill_cycle_def WITH (TABLOCK) (bcd_payment_type, bcd_account_type, bcd_bill_cycle)
    SELECT LTRIM(RTRIM(bcd_payment_type)), LTRIM(RTRIM(bcd_account_type)), LTRIM(RTRIM(bcd_bill_cycle))
    FROM OPENQUERY(mtnx87, 'SELECT * FROM bcd_bill_cycle_def') OPTION (MAXDOP 16);
    INSERT INTO step_info VALUES('Completed bcd_bill_cycle_def step 20 of 94', GETDATE());

    -- cenacodem
    TRUNCATE TABLE cenacodem;
    INSERT INTO cenacodem WITH (TABLOCK) ([Type], [Code], [Description])
    SELECT LTRIM(RTRIM([Type])), LTRIM(RTRIM([Code])), LTRIM(RTRIM([Description]))
    FROM OPENQUERY(mtnx87, 'SELECT * FROM cenacodem') OPTION (MAXDOP 16);
    INSERT INTO step_info VALUES('Completed cenacodem step 21 of 94', GETDATE());


    -- chg_charges
    TRUNCATE TABLE chg_charges; 
    INSERT INTO chg_charges WITH (TABLOCK) (code,description,value,vat_code,ncode,netid,chargef,charge_period,charge_frequency,effective_date,class_id)
    SELECT LTRIM(RTRIM([chg_code])), LTRIM(RTRIM([chg_description])), chg_value, LTRIM(RTRIM([chg_vat_code])), LTRIM(RTRIM([chg_ncode])), ISNULL([chg_netid], ''),LTRIM(RTRIM([chg_chargef])), ISNULL([chg_period], ''), chg_frequency, chg_effective_date, chg_class_id
	FROM OPENQUERY(mtnx87, 'SELECT * FROM chg_charges');
	INSERT INTO step_info VALUES('Completed chg_charges step 22 of 94', GETDATE());

    -- cr_credit_category
    TRUNCATE TABLE cr_credit_category;
    INSERT INTO cr_credit_category WITH (TABLOCK) (cr_credit_category, cr_description, cr_remind_letters, cr_severity_days1, cr_severity_days2, cr_severity_days3, cr_severity_days4, cr_severity_days5, cr_severity_days6, cr_interest_rate, cr_admin_fee, cr_balance_method, cr_ledger, cr_settlement_code, cr_discount_code, cr_price_list, cr_special_price)
    SELECT LTRIM(RTRIM(cr_credit_category)), LTRIM(RTRIM(cr_description)), LTRIM(RTRIM(cr_remind_letters)), ISNULL(cr_severity_days1, ''), ISNULL(cr_severity_days2, ''), ISNULL(cr_severity_days3, ''), ISNULL(cr_severity_days4, ''), ISNULL(cr_severity_days5, ''), ISNULL(cr_severity_days6, ''), LTRIM(RTRIM(ISNULL(cr_interest_rate, ''))), LTRIM(RTRIM(ISNULL(cr_admin_fee, ''))), LTRIM(RTRIM(cr_balance_method)), LTRIM(RTRIM(ISNULL(cr_ledger, ''))), LTRIM(RTRIM(ISNULL(cr_settlement_code, ''))), LTRIM(RTRIM(ISNULL(cr_discount_code, ''))), LTRIM(RTRIM(ISNULL(cr_price_list, ''))), LTRIM(RTRIM(ISNULL(cr_special_price, '')))
    FROM OPENQUERY(mtnx87, 'SELECT * FROM cr_credit_category') OPTION (MAXDOP 16);
    INSERT INTO step_info VALUES('Completed cr_credit_category step 23 of 94', GETDATE());

    -- cut_cust_type
    TRUNCATE TABLE cut_cust_type;
    INSERT INTO cut_cust_type WITH (TABLOCK) (cut_cust_type, cut_description)
    SELECT LTRIM(RTRIM(cut_cust_type)), LTRIM(RTRIM(cut_description))
    FROM OPENQUERY(mtnx87, 'SELECT * FROM cut_cust_type') OPTION (MAXDOP 16);
    INSERT INTO step_info VALUES('Completed cut_cust_type step 24 of 94', GETDATE());

    -- dp_department_def
    TRUNCATE TABLE dp_department_def;
    INSERT INTO dp_department_def WITH (TABLOCK) (dp_department, dp_name)
    SELECT LTRIM(RTRIM(dp_department)), LTRIM(RTRIM(dp_name))
    FROM OPENQUERY(mtnx87, 'SELECT * FROM dp_department_def') OPTION (MAXDOP 16);
    INSERT INTO step_info VALUES('Completed dp_department_def step 25 of 94', GETDATE());

    -- fc_field_criteria
    TRUNCATE TABLE fc_field_criteria;
    INSERT INTO fc_field_criteria WITH (TABLOCK) (fc_table, fc_field, fc_label, fc_mandatory, fc_mask, fc_mask_override, fc_default, fc_override)
    SELECT LTRIM(RTRIM(fc_table)), LTRIM(RTRIM(fc_field)), LTRIM(RTRIM(fc_label)), LTRIM(RTRIM(fc_mandatory)), LTRIM(RTRIM(fc_mask)), LTRIM(RTRIM(fc_mask_override)), LTRIM(RTRIM(fc_default)), LTRIM(RTRIM(fc_override))
    FROM OPENQUERY(mtnx87, 'SELECT * FROM fc_field_criteria') OPTION (MAXDOP 16);
    INSERT INTO step_info VALUES('Completed fc_field_criteria step 26 of 94', GETDATE());

    -- histdesc
    TRUNCATE TABLE histdesc;
    INSERT INTO histdesc WITH (TABLOCK) (dcode, ddesc, dflag)
    SELECT LTRIM(RTRIM(dcode)), LTRIM(RTRIM(ddesc)), ISNULL(dflag, '')
    FROM OPENQUERY(mtnx87, 'SELECT * FROM histdesc') OPTION (MAXDOP 16);
    INSERT INTO step_info VALUES('Completed histdesc step 27 of 94', GETDATE());

    -- hlr_home_loc_reg
    TRUNCATE TABLE hlr_home_loc_reg;
    INSERT INTO hlr_home_loc_reg WITH (TABLOCK) (hlr_network_id, hlr_register_no, hlr_description)
    SELECT LTRIM(RTRIM(hlr_network_id)), LTRIM(RTRIM(hlr_register_no)), LTRIM(RTRIM(hlr_description))
    FROM OPENQUERY(mtnx87, 'SELECT * FROM hlr_home_loc_reg') OPTION (MAXDOP 16);
    INSERT INTO step_info VALUES('Completed hlr_home_loc_reg step 28 of 94', GETDATE());

    -- act_acc_types
    TRUNCATE TABLE act_acc_types;
    INSERT INTO act_acc_types SELECT * FROM OPENQUERY(mtnx87, 'SELECT * FROM act_acc_types');
    INSERT INTO step_info VALUES('Completed act_acc_types step 29 of 94', GETDATE());

    -- lt_letter_types
    TRUNCATE TABLE lt_letter_types;
    INSERT INTO lt_letter_types WITH (TABLOCK) (lt_letter_type, lt_letter_desc)
    SELECT LTRIM(RTRIM(lt_letter_type)), LTRIM(RTRIM(lt_letter_desc))
    FROM OPENQUERY(mtnx87, 'SELECT * FROM lt_letter_types') OPTION (MAXDOP 16);
    INSERT INTO step_info VALUES('Completed lt_letter_types step 30 of 94', GETDATE());

    -- atv_crd_limit_step
    TRUNCATE TABLE atv_crd_limit_step;
    INSERT INTO atv_crd_limit_step SELECT * FROM OPENQUERY(mtnx87, 'SELECT * FROM atv_crd_limit_step');
    INSERT INTO step_info VALUES('Completed atv_crd_limit_step step 31 of 94', GETDATE());

    -- dot_doc_type
    TRUNCATE TABLE dot_doc_type;
    INSERT INTO dot_doc_type SELECT * FROM OPENQUERY(mtnx87, 'SELECT * FROM dot_doc_type');
    INSERT INTO step_info VALUES('Completed dot_doc_type step 32 of 94', GETDATE());

    -- ei_eppix_isis
    TRUNCATE TABLE ei_eppix_isis;
    INSERT INTO ei_eppix_isis SELECT * FROM OPENQUERY(mtnx87, 'SELECT * FROM ei_eppix_isis');
    INSERT INTO step_info VALUES('Completed ei_eppix_isis step 33 of 94', GETDATE());

    -- hcd_hier_cfg_dets
    TRUNCATE TABLE hcd_hier_cfg_dets;
    INSERT INTO hcd_hier_cfg_dets SELECT * FROM OPENQUERY(mtnx87, 'SELECT * FROM hcd_hier_cfg_dets');
    INSERT INTO step_info VALUES('Completed hcd_hier_cfg_dets step 34 of 94', GETDATE());

    -- mgr_mig_rule
    TRUNCATE TABLE mgr_mig_rule;
    INSERT INTO mgr_mig_rule WITH (TABLOCK) (mgr_primary_serv, mgr_provider_id, mgr_target_serv)
    SELECT LTRIM(RTRIM(mgr_primary_serv)), LTRIM(RTRIM(mgr_provider_id)), LTRIM(RTRIM(mgr_target_serv))
    FROM OPENQUERY(mtnx87, 'SELECT * FROM mgr_mig_rule') OPTION (MAXDOP 16);
    INSERT INTO step_info VALUES('Completed mgr_mig_rule step 35 of 94', GETDATE());

    -- opservm
    TRUNCATE TABLE opservm;
    INSERT INTO opservm WITH (TABLOCK) (product, description, long_description, unit_of_sale, vat_category, prod_disc_code, nominal_category, product_group_a, product_group_b, product_group_c, list_price, cost, weight, unit_group, vat_inclusive_flag, unit_qty_per_price, vat_type, stage_category)
    SELECT LTRIM(RTRIM(product)), description, LTRIM(RTRIM(long_description)), ISNULL(unit_of_sale, ''), ISNULL(vat_category, ''), ISNULL(prod_disc_code, ''), ISNULL(nominal_category, ''), ISNULL(product_group_a, ''), ISNULL(product_group_b, ''), ISNULL(product_group_c, ''), list_price, cost, weight, ISNULL(unit_group, ''), ISNULL(vat_inclusive_flag, ''), ISNULL(unit_qty_per_price, ''), ISNULL(Vat_type, ''), ISNULL(stage_category, '')
    FROM OPENQUERY(mtnx87, 'SELECT * FROM opservm') OPTION (MAXDOP 16);
    INSERT INTO step_info VALUES('Completed opservm step 36 of 94', GETDATE());

    -- ht_hierarchy_type
    TRUNCATE TABLE ht_hierarchy_type;
    INSERT INTO ht_hierarchy_type SELECT * FROM OPENQUERY(mtnx87, 'SELECT * FROM ht_hierarchy_type');
    INSERT INTO step_info VALUES('Completed ht_hierarchy_type step 37 of 94', GETDATE());

    -- ntt_ntwrk_trf_type
    TRUNCATE TABLE ntt_ntwrk_trf_type;
    INSERT INTO ntt_ntwrk_trf_type SELECT * FROM OPENQUERY(mtnx87, 'SELECT * FROM ntt_ntwrk_trf_type');
    INSERT INTO step_info VALUES('Completed ntt_ntwrk_trf_type step 38 of 94', GETDATE());

    -- plsuppm
    TRUNCATE TABLE plsuppm;
    INSERT INTO plsuppm WITH (TABLOCK) (supplier, alpha, name, address1, address2, address3, address4, address5, currency, letter_code, pay_indicator, pay_terms, pay_type, bank_account, bank_code, bank_name, bank_branch, date_last_sale, date_created, analysis_codes1, analysis_codes2, analysis_codes3, balance_fwd_ind, ytd_sales, cumulative_sales, payment_reference, analysis_codes_21, analysis_codes_22, analysis_codes_23, vat_type, vat_reg_number, address6, fax, telex, btx, price_list, special_price_list, pop_discount_cat, spare, supplier_category, edi_supplier, account_type, sett_category, cit_supplier)
    SELECT LTRIM(RTRIM(supplier)), LTRIM(RTRIM(alpha)), LTRIM(RTRIM(ISNULL(name, ''))), ISNULL(address1, ''), ISNULL(address2, ''), ISNULL(address3, ''), ISNULL(address4, ''), ISNULL(address5, ''), LTRIM(RTRIM(ISNULL(currency, ''))), LTRIM(RTRIM(ISNULL(letter_code, ''))), LTRIM(RTRIM(ISNULL(pay_indicator, ''))), LTRIM(RTRIM(ISNULL(pay_terms, ''))), LTRIM(RTRIM(ISNULL(pay_type, ''))), LTRIM(RTRIM(ISNULL(bank_account, ''))), LTRIM(RTRIM(ISNULL(bank_code, ''))), LTRIM(RTRIM(ISNULL(bank_name, ''))), LTRIM(RTRIM(ISNULL(bank_branch, ''))), ISNULL(date_last_sale, ''), ISNULL(date_created, ''), LTRIM(RTRIM(ISNULL(analysis_codes1, ''))), LTRIM(RTRIM(ISNULL(analysis_codes2, ''))), LTRIM(RTRIM(ISNULL(analysis_codes3, ''))), LTRIM(RTRIM(ISNULL(balance_fwd_ind, ''))), ISNULL(ytd_sales, ''), ISNULL(cumulative_sales, ''), LTRIM(RTRIM(ISNULL(payment_reference, ''))), LTRIM(RTRIM(ISNULL(analysis_codes_21, ''))), LTRIM(RTRIM(ISNULL(analysis_codes_22, ''))), LTRIM(RTRIM(ISNULL(analysis_codes_23, ''))), LTRIM(RTRIM(ISNULL(vat_type, ''))), LTRIM(RTRIM(ISNULL(vat_reg_number, ''))), LTRIM(RTRIM(ISNULL(address6, ''))), LTRIM(RTRIM(ISNULL(fax, ''))), LTRIM(RTRIM(ISNULL(telex, ''))), LTRIM(RTRIM(ISNULL(btx, ''))), LTRIM(RTRIM(ISNULL(price_list, ''))), LTRIM(RTRIM(ISNULL(special_price_list, ''))), LTRIM(RTRIM(ISNULL(pop_discount_cat, ''))), LTRIM(RTRIM(ISNULL(spare, ''))), LTRIM(RTRIM(ISNULL(supplier_category, ''))), LTRIM(RTRIM(ISNULL(edi_supplier, ''))), LTRIM(RTRIM(ISNULL(account_type, ''))), LTRIM(RTRIM(ISNULL(sett_category, ''))), LTRIM(RTRIM(ISNULL(cit_supplier, '')))
    FROM OPENQUERY(mtnx87, 'SELECT * FROM plsuppm') OPTION (MAXDOP 16);
    INSERT INTO step_info VALUES('Completed plsuppm step 39 of 94', GETDATE());

    -- pcd_hlr_postcode
    TRUNCATE TABLE pcd_hlr_postcode;
    INSERT INTO pcd_hlr_postcode SELECT * FROM OPENQUERY(mtnx87, 'SELECT * FROM pcd_hlr_postcode');
    INSERT INTO step_info VALUES('Completed pcd_hlr_postcode step 40 of 94', GETDATE());

    -- rc_reason_code
    TRUNCATE TABLE rc_reason_code;
    INSERT INTO rc_reason_code SELECT * FROM OPENQUERY(mtnx87, 'SELECT * FROM rc_reason_code');
    INSERT INTO step_info VALUES('Completed rc_reason_code step 41 of 94', GETDATE());

    -- pcs_postcode_style
    TRUNCATE TABLE pcs_postcode_style;
    INSERT INTO pcs_postcode_style SELECT * FROM OPENQUERY(mtnx87, 'SELECT * FROM pcs_postcode_style');
    INSERT INTO step_info VALUES('Completed pcs_postcode_style step 42 of 94', GETDATE());

    -- reg_region
    TRUNCATE TABLE reg_region;
    INSERT INTO reg_region WITH (TABLOCK) (reg_region, reg_description)
    SELECT LTRIM(RTRIM(reg_region)), LTRIM(RTRIM(reg_description))
    FROM OPENQUERY(mtnx87, 'SELECT * FROM reg_region') OPTION (MAXDOP 16);
    INSERT INTO step_info VALUES('Completed reg_region step 43 of 94', GETDATE());

    -- pt_pay_type
    TRUNCATE TABLE pt_pay_type;
    INSERT INTO pt_pay_type SELECT * FROM OPENQUERY(mtnx87, 'SELECT * FROM pt_pay_type');
    INSERT INTO step_info VALUES('Completed pt_pay_type step 44 of 94', GETDATE());

    -- sdl_serial_dealer
    TRUNCATE TABLE sdl_serial_dealer;
    INSERT INTO sdl_serial_dealer SELECT * FROM OPENQUERY(mtnx87, 'SELECT * FROM sdl_serial_dealer');
    INSERT INTO step_info VALUES('Completed sdl_serial_dealer step 45 of 94', GETDATE());

    -- sks_key_setting
    TRUNCATE TABLE sks_key_setting;
    INSERT INTO sks_key_setting SELECT * FROM OPENQUERY(mtnx87, 'SELECT * FROM sks_key_setting');
    INSERT INTO step_info VALUES('Completed sks_key_setting step 46 of 94', GETDATE());

    -- sortcodes
    TRUNCATE TABLE sortcodes;
    INSERT INTO sortcodes SELECT * FROM OPENQUERY(mtnx87, 'SELECT * FROM sortcodes');
    INSERT INTO step_info VALUES('Completed sortcodes step 47 of 94', GETDATE());

    -- spc_param_config
    TRUNCATE TABLE spc_param_config;
    INSERT INTO spc_param_config SELECT * FROM OPENQUERY(mtnx87, 'SELECT * FROM spc_param_config');
    INSERT INTO step_info VALUES('Completed spc_param_config step 48 of 94', GETDATE());

    -- spp_param_package
    TRUNCATE TABLE spp_param_package;
    INSERT INTO spp_param_package SELECT * FROM OPENQUERY(mtnx87, 'SELECT * FROM spp_param_package');
    INSERT INTO step_info VALUES('Completed spp_param_package step 49 of 94', GETDATE());

    -- spt_serv_para_tar
    TRUNCATE TABLE spt_serv_para_tar;
    INSERT INTO spt_serv_para_tar (spt_param_id, spt_tariff_code, spt_service_code, spt_service_type, spt_net_serv_code, spt_act_charge, spt_deact_charge, spt_act_inclusive, spt_package_code) 
    SELECT spt_param_id, LTRIM(rtrim(spt_tariff_code)), spt_service_code, spt_service_type, spt_net_serv_code, spt_act_charge, spt_deact_charge, spt_act_inclusive, spt_package_code 
    FROM OPENQUERY(mtnx87, 'SELECT * FROM spt_serv_para_tar');
    INSERT INTO step_info VALUES('Completed spt_serv_para_tar step 50 of 94', GETDATE());

    -- spv_param_values
    TRUNCATE TABLE spv_param_values;
    INSERT INTO spv_param_values SELECT * FROM OPENQUERY(mtnx87, 'SELECT * FROM spv_param_values');
    INSERT INTO step_info VALUES('Completed spv_param_values step 51 of 94', GETDATE());

    -- tpa_tariff_aux
    TRUNCATE TABLE tpa_tariff_aux;
    INSERT INTO tpa_tariff_aux WITH (TABLOCK) (tpa_tariff, tpa_audience, tpa_promo_sub, tpa_normal_sub)
    SELECT LTRIM(RTRIM(tpa_tariff)), tpa_audience, tpa_promo_sub, tpa_normal_sub
    FROM OPENQUERY(mtnx87, 'SELECT * FROM tpa_tariff_aux') OPTION (MAXDOP 16);
    INSERT INTO step_info VALUES('Completed tpa_tariff_aux step 52 of 94', GETDATE());

    -- ur_user_restrict
    TRUNCATE TABLE ur_user_restrict;
    INSERT INTO ur_user_restrict SELECT * FROM OPENQUERY(mtnx87, 'SELECT * FROM ur_user_restrict');
    INSERT INTO step_info VALUES('Completed ur_user_restrict step 53 of 94', GETDATE());

    -- ura_right_attrb
    TRUNCATE TABLE ura_right_attrb;
    INSERT INTO ura_right_attrb SELECT * FROM OPENQUERY(mtnx87, 'SELECT * FROM ura_right_attrb');
    INSERT INTO step_info VALUES('Completed ura_right_attrb step 54 of 94', GETDATE());

    -- uri_right
    TRUNCATE TABLE uri_right;
    INSERT INTO uri_right SELECT * FROM OPENQUERY(mtnx87, 'SELECT * FROM uri_right');
    INSERT INTO step_info VALUES('Completed uri_right step 55 of 94', GETDATE());

    -- urr_role_right
    TRUNCATE TABLE urr_role_right;
    INSERT INTO urr_role_right SELECT * FROM OPENQUERY(mtnx87, 'SELECT * FROM urr_role_right');
    INSERT INTO step_info VALUES('Completed urr_role_right step 56 of 94', GETDATE());

    -- us_user_def
    TRUNCATE TABLE us_user_def;
    INSERT INTO us_user_def SELECT * FROM OPENQUERY(mtnx87, 'SELECT * FROM us_user_def');
    INSERT INTO step_info VALUES('Completed us_user_def step 57 of 94', GETDATE());

    -- uur_user_role
    TRUNCATE TABLE uur_user_role;
    INSERT INTO uur_user_role SELECT * FROM OPENQUERY(mtnx87, 'SELECT * FROM uur_user_role');
    INSERT INTO step_info VALUES('Completed uur_user_role step 58 of 94', GETDATE());

    -- uut_user_right
    TRUNCATE TABLE uut_user_right;
    INSERT INTO uut_user_right SELECT * FROM OPENQUERY(mtnx87, 'SELECT * FROM uut_user_right');
    INSERT INTO step_info VALUES('Completed uut_user_right step 59 of 94', GETDATE());

    -- vsr_service
    TRUNCATE TABLE vsr_service;
    INSERT INTO vsr_service WITH (TABLOCK) (vsr_service_code, vsr_service_type, vsr_service_desc, vsr_originator, vsr_service_class, vsr_temp_deact, vsr_prorata, vsr_provider_id, vsr_short_desc, vsr_suspend)
    SELECT LTRIM(RTRIM(vsr_service_code)), LTRIM(RTRIM(vsr_service_type)), LTRIM(RTRIM(vsr_service_desc)), LTRIM(RTRIM(vsr_originator)), LTRIM(RTRIM(vsr_service_class)), LTRIM(RTRIM(vsr_temp_deact)), LTRIM(RTRIM(vsr_prorata)), LTRIM(RTRIM(vsr_provider_id)), LTRIM(RTRIM(vsr_short_desc)), LTRIM(RTRIM(vsr_suspend))
    FROM OPENQUERY(mtnx87, 'SELECT * FROM vsr_service') OPTION (MAXDOP 16);
    INSERT INTO step_info VALUES('Completed vsr_service step 60 of 94', GETDATE());

    -- slp_salesperson
    TRUNCATE TABLE slp_salesperson;
    INSERT INTO slp_salesperson SELECT * FROM OPENQUERY(mtnx87, 'SELECT * FROM slp_salesperson');
    INSERT INTO step_info VALUES('Completed slp_salesperson step 61 of 94', GETDATE());

    -- dealers
    TRUNCATE TABLE dealers;
    INSERT INTO dealers WITH (TABLOCK) (dealer_id, pl_acc_no, comm_plan, deal_type, activ_mtd, deact_mtd, reven_mtd, activ_ytd, deact_ytd, itemi_ytd, reven_ytd, commi_ytd, activ_cum, deact_cum, itemi_cum, reven_cum, commi_cum, last_comm, barr_indi, claw_bac1, claw_bac2, dealer_nl, qual_period, qbonusytd, date_created, claw_int1, claw_val1, claw_int2, claw_val2, epos_flag, acc_min_qty, acc_curr_qty, acc_ship_qty, region, dealer_group, dealer_direct, dealer_active, dealer_inactive)
    SELECT LTRIM(RTRIM(dealer_id)), LTRIM(RTRIM(ISNULL(pl_acc_no, ''))), LTRIM(RTRIM(comm_plan)), LTRIM(RTRIM(deal_type)), activ_mtd, deact_mtd, reven_mtd, activ_ytd, deact_ytd, itemi_ytd, reven_ytd, commi_ytd, activ_cum, deact_cum, itemi_cum, reven_cum, commi_cum, ISNULL(last_comm, ''), LTRIM(RTRIM(barr_indi)), claw_bac1, claw_bac2, LTRIM(RTRIM(ISNULL(dealer_nl, ''))), qual_period, qbonusytd, ISNULL(date_created, ''), claw_int1, claw_val1, claw_int2, claw_val2, LTRIM(RTRIM(ISNULL(epos_flag, ''))), acc_min_qty, acc_curr_qty, acc_ship_qty, LTRIM(RTRIM(region)), LTRIM(RTRIM(dealer_group)), LTRIM(RTRIM(dealer_direct)), LTRIM(RTRIM(dealer_active)), LTRIM(RTRIM(dealer_inactive))
    FROM OPENQUERY(mtnx87, 'SELECT * FROM dealers') OPTION (MAXDOP 16);
    INSERT INTO step_info VALUES('Completed dealers step 62 of 94', GETDATE());

    -- svr_serv_rule
    TRUNCATE TABLE svr_serv_rule;
    INSERT INTO svr_serv_rule WITH (TABLOCK) (svr_primary_serv, svr_serv_type, svr_target_serv, svr_serv_hierarchy, svr_net_tar)
    SELECT LTRIM(RTRIM(svr_primary_serv)), LTRIM(RTRIM(svr_serv_type)), LTRIM(RTRIM(svr_target_serv)), LTRIM(RTRIM(svr_serv_hierarchy)), svr_net_tar 
    FROM OPENQUERY(mtnx87, 'SELECT * FROM svr_serv_rule') OPTION (MAXDOP 16);
    INSERT INTO step_info VALUES('Completed svr_serv_rule step 63 of 94', GETDATE());

    -- sysdirm
    TRUNCATE TABLE sysdirm;
    INSERT INTO sysdirm SELECT LTRIM(RTRIM(ISNULL([key_value], ''))), LTRIM(RTRIM(ISNULL([description], ''))), LTRIM(RTRIM([system_key])) 
    FROM OPENQUERY(mtnx87, 'SELECT * FROM sysdirm');
    INSERT INTO step_info VALUES('Completed sysdirm step 64 of 94', GETDATE());

    -- opcosm
    TRUNCATE TABLE opcosm;
    INSERT INTO opcosm WITH (TABLOCK) (cost_of_sales, description, sales_account, stock_account, cost_of_sales_acc, uplift_account, uplift, spare)
    SELECT LTRIM(RTRIM(cost_of_sales)), LTRIM(RTRIM(description)), LTRIM(RTRIM(sales_account)), LTRIM(RTRIM(stock_account)), LTRIM(RTRIM(cost_of_sales_acc)), LTRIM(RTRIM(uplift_account)), uplift, LTRIM(RTRIM(spare))
    FROM OPENQUERY(mtnx87, 'SELECT * FROM opcosm') OPTION (MAXDOP 16);
    INSERT INTO step_info VALUES('Completed opcosm step 65 of 94', GETDATE());

    -- nm_netmat
    TRUNCATE TABLE nm_netmat;
    INSERT INTO nm_netmat WITH (TABLOCK) (nm_internal_tariff, nm_network_tariff, nm_contract_period, nm_ntwrk_contr_per, nm_min_canc_period, nm_higher_mig_type, nm_lower_mig_type, nm_same_mig_type, nm_network_id, nm_net_type)
    SELECT LTRIM(RTRIM(nm_internal_tariff)), LTRIM(RTRIM(nm_network_tariff)), LTRIM(RTRIM(nm_contract_period)), nm_ntwrk_contr_per, LTRIM(RTRIM(nm_min_canc_period)), LTRIM(RTRIM(nm_higher_mig_type)), LTRIM(RTRIM(nm_lower_mig_type)), LTRIM(RTRIM(nm_same_mig_type)), LTRIM(RTRIM(nm_network_id)), LTRIM(RTRIM(nm_net_type))
    FROM OPENQUERY(mtnx87, 'SELECT * FROM nm_netmat') OPTION (MAXDOP 16);
    INSERT INTO step_info VALUES('Completed nm_netmat step 66 of 94', GETDATE());

    -- hh_hierarchy_head
    TRUNCATE TABLE hh_hierarchy_head;
    INSERT INTO hh_hierarchy_head SELECT * FROM OPENQUERY(mtnx87, 'SELECT * FROM hh_hierarchy_head');
    INSERT INTO step_info VALUES('Completed hh_hierarchy_head step 67 of 94', GETDATE());

    -----------------------------------------------------------
    -- STANDALONE BATCH UPDATES (Steps 68 - 85)
    -----------------------------------------------------------
    UPDATE [cesettm] WITH (TABLOCK) SET [sett_category] = LTRIM(RTRIM([sett_category]));
    INSERT INTO step_info VALUES('Completed Update cesettm step 68 of 94', GETDATE());

    UPDATE [currency_configuration] WITH (TABLOCK) SET [curr_ref] = LTRIM(RTRIM([curr_ref])), [curr_symbol] = LTRIM(RTRIM([curr_symbol])), [dec_symbol] = LTRIM(RTRIM([dec_symbol])), [digit_group_symbol] = LTRIM(RTRIM([digit_group_symbol])), [curr_sym_alignment] = LTRIM(RTRIM([curr_sym_alignment])), [neg_alignment] = LTRIM(RTRIM([neg_alignment]));
    INSERT INTO step_info VALUES('Completed Update currency_configuration step 69 of 94', GETDATE());

    UPDATE [dcy_dealer_cycle] WITH (TABLOCK) SET [dcy_dealer_id] = LTRIM(RTRIM([dcy_dealer_id])), [dcy_cycle_no] = LTRIM(RTRIM([dcy_cycle_no]));
    INSERT INTO step_info VALUES('Completed Update dcy_dealer_cycle step 70 of 94', GETDATE());

    UPDATE [dpk_dealer_package] WITH (TABLOCK) SET [dpk_dealer_id] = LTRIM(RTRIM([dpk_dealer_id])), [dpk_package_code] = LTRIM(RTRIM([dpk_package_code]));
    INSERT INTO step_info VALUES('Completed Update dpk_dealer_package step 71 of 94', GETDATE());

    UPDATE [dsr_dealer_service] WITH (TABLOCK) SET [dsr_dealer_id] = LTRIM(RTRIM([dsr_dealer_id])), [dsr_service_code] = LTRIM(RTRIM([dsr_service_code]));
    INSERT INTO step_info VALUES('Completed Update dsr_dealer_service step 72 of 94', GETDATE());

    UPDATE [dtproperties] WITH (TABLOCK) SET [uvalue] = LTRIM(RTRIM([uvalue]));
    INSERT INTO step_info VALUES('Completed Update dtproperties step 73 of 94', GETDATE());

    UPDATE [dus_dealer_user] WITH (TABLOCK) SET [dus_dealer_id] = LTRIM(RTRIM([dus_dealer_id])), [dus_user_login] = LTRIM(RTRIM([dus_user_login]));
    INSERT INTO step_info VALUES('Completed Update dus_dealer_user step 74 of 94', GETDATE());

    UPDATE [mc_mask_character] WITH (TABLOCK) SET [mc_mask_char] = LTRIM(RTRIM([mc_mask_char])), [mc_mask_lang] = LTRIM(RTRIM([mc_mask_lang]));
    INSERT INTO step_info VALUES('Completed Update mc_mask_character step 75 of 94', GETDATE());

    UPDATE [Paste Errors] WITH (TABLOCK) SET [dcode] = LTRIM(RTRIM([dcode])), [ddesc] = LTRIM(RTRIM([ddesc])), [dflag] = LTRIM(RTRIM([dflag]));
    INSERT INTO step_info VALUES('Completed Update Paste Errors step 76 of 94', GETDATE());

    UPDATE [scripts] WITH (TABLOCK) SET [title] = LTRIM(RTRIM([title])), [script] = LTRIM(RTRIM([script]));
    INSERT INTO step_info VALUES('Completed Update scripts step 77 of 94', GETDATE());

    UPDATE [stkwhm] WITH (TABLOCK) SET [warehouse] = LTRIM(RTRIM([warehouse])), [description] = LTRIM(RTRIM([description]));
    INSERT INTO step_info VALUES('Completed Update stkwhm step 78 of 94', GETDATE());

    UPDATE [SystemIcons] WITH (TABLOCK) SET [IconKey] = LTRIM(RTRIM([IconKey])), [IconFileName] = LTRIM(RTRIM([IconFileName]));
    INSERT INTO step_info VALUES('Completed Update SystemIcons step 79 of 94', GETDATE());

    UPDATE [test] WITH (TABLOCK) SET [IconKey] = LTRIM(RTRIM([IconKey])), [IconFileName] = LTRIM(RTRIM([IconFileName]));
    INSERT INTO step_info VALUES('Completed Update test step 80 of 94', GETDATE());

    UPDATE [test1] WITH (TABLOCK) SET [iconkey] = LTRIM(RTRIM([iconkey])), [iconFileName] = LTRIM(RTRIM([iconFileName]));
    INSERT INTO step_info VALUES('Completed Update test1 step 81 of 94', GETDATE());

    UPDATE [as_arabic] WITH (TABLOCK) SET [mmess] = LTRIM(RTRIM([mmess]));
    INSERT INTO step_info VALUES('Completed Update as_arabic step 82 of 94', GETDATE());

    UPDATE [as_french] WITH (TABLOCK) SET [mmess] = LTRIM(RTRIM([mmess]));
    INSERT INTO step_info VALUES('Completed Update as_french step 83 of 94', GETDATE());

    UPDATE [as_german] WITH (TABLOCK) SET [mmess] = LTRIM(RTRIM([mmess]));
    INSERT INTO step_info VALUES('Completed Update as_german step 84 of 94', GETDATE());

    UPDATE [man_mandatory_fields] WITH (TABLOCK) SET [Form] = LTRIM(RTRIM([Form])), [Frame] = LTRIM(RTRIM([Frame])), [Control] = LTRIM(RTRIM([Control])), [Label] = LTRIM(RTRIM([Label])), [Default Value] = LTRIM(RTRIM([Default Value])), [Control Type] = LTRIM(RTRIM([Control Type]));
    INSERT INTO step_info VALUES('Completed Update man_mandatory_fields step 85 of 94', GETDATE());

    -----------------------------------------------------------
    -- INDEX RECREATION (Steps 86 - 94)
    -----------------------------------------------------------

    -- idx2 & idx3 on spt_serv_para_tar
    CREATE NONCLUSTERED INDEX [idx2] ON [dbo].[spt_serv_para_tar] ([spt_tariff_code] ASC) INCLUDE ([spt_service_code], [spt_service_type], [spt_package_code]) WITH (FILLFACTOR = 90, ONLINE = ON);
    INSERT INTO step_info VALUES('Create Index idx2 step 86 of 94', GETDATE());

    CREATE NONCLUSTERED INDEX [idx3] ON [dbo].[spt_serv_para_tar] ([spt_service_code] ASC) INCLUDE ([spt_tariff_code], [spt_service_type], [spt_package_code]) WITH (FILLFACTOR = 90, ONLINE = ON);
    INSERT INTO step_info VALUES('Create Index idx3 step 87 of 94', GETDATE());

    -- ts_tariff_service Indexes
    CREATE NONCLUSTERED INDEX [ncix_ts_internal_tariff_ts_service_code] ON [dbo].[ts_tariff_service] ([ts_internal_tariff] ASC, [ts_service_code] ASC) INCLUDE ([ts_sub_charge1]) WITH (FILLFACTOR = 90, ONLINE = ON);
    INSERT INTO step_info VALUES('Create Index ncix_ts_internal_tariff_ts_service_code step 88 of 94', GETDATE());

    CREATE NONCLUSTERED INDEX [Ix_ts_tariff_servicets_internal_tariff] ON [dbo].[ts_tariff_service] ([ts_internal_tariff] ASC) INCLUDE ([ts_act_inclusive]) WITH (ONLINE = ON);
    INSERT INTO step_info VALUES('Create Index Ix_ts_tariff_servicets_internal_tariff step 89 of 94', GETDATE());

    CREATE NONCLUSTERED INDEX [idx_ts_tariff_service_Includes2] ON [dbo].[ts_tariff_service] ([ts_internal_tariff] ASC, [ts_service_code] ASC) INCLUDE ([ts_sub_charge2]) WITH (FILLFACTOR = 90, ONLINE = ON);
    INSERT INTO step_info VALUES('Create Index idx_ts_tariff_service_Includes2 step 90 of 94', GETDATE());

    CREATE NONCLUSTERED INDEX [idx_ts_tariff_service_includes1] ON [dbo].[ts_tariff_service] ([ts_internal_tariff] ASC, [ts_service_code] ASC) INCLUDE ([ts_sub_charge3]) WITH (FILLFACTOR = 90, ONLINE = ON);
    INSERT INTO step_info VALUES('Create Index idx_ts_tariff_service_includes1 step 91 of 94', GETDATE());

    CREATE NONCLUSTERED INDEX [idx_ts_tariff_service_includes] ON [dbo].[ts_tariff_service] ([ts_package_code] ASC, [ts_charge_period] ASC, [ts_internal_tariff] ASC) INCLUDE ([ts_service_code], [ts_net_serv_code], [ts_charge_freq], [ts_act_inclusive]) WITH (FILLFACTOR = 90, ONLINE = ON);
    INSERT INTO step_info VALUES('Create Index idx_ts_tariff_service_includes step 92 of 94', GETDATE());

    CREATE NONCLUSTERED INDEX [icTariffService] ON [dbo].[ts_tariff_service] ([ts_package_code] ASC, [ts_internal_tariff] ASC, [ts_service_code] ASC) WITH (ONLINE = ON);
    INSERT INTO step_info VALUES('Create Index icTariffService step 93 of 94', GETDATE());

    -- vps_udx1 on vps_package_serv
    CREATE NONCLUSTERED INDEX [vps_udx1] ON [dbo].[vps_package_serv] ([vps_package_code] ASC, [vps_service_code] ASC) WITH (FILLFACTOR = 90, ONLINE = ON);
    INSERT INTO step_info VALUES('Create Index vps_udx1 step 94 of 94', GETDATE());

    -----------------------------------------------------------
    -- Finalization
    -----------------------------------------------------------
    DBCC TRACEOFF (610);

    EXEC msdb.dbo.sp_send_dbmail
        @recipients=N'cobus.robinson@mtn.com; koos.vanniekerk@mtn.com; lindelani.moledi@mtn.com; pieter.myburgh@mtn.com',
        @body_format = 'HTML',
        @body= 'DEV (Non Prod) MTN SQL Import Static Refresh - Step 1 _Success',
        @subject = 'DEV (Non Prod) MTN SQL FULL Eppix_Helios Static Refresh - Step 1 Succeeded',
        @profile_name = 'SQLDBA';

END
GO

