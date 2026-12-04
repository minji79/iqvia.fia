
proc contents data=input.caap17_long_v00; run;
proc contents data=input.plan_pt_yr; run;
proc print data=input.plan_pt_yr  (obs=20); run;

/*==========================================================================================================================*
 |  1. check ALL Variables
 *==========================================================================================================================*/

* group;
analysis_plan_type
category
category_tie_changes /* remove */
market
market2
market_class
market_class2
market_class_full
market_class_adj /* made */
usc4
usc_3
usc_5
usc_3_description
usc_4_desc
usc_5_description

* outcomes;
encnt_outcm_cd
final_status /* like nonfinal, final_rejected, ... */
finality_disagreement /* remove */
formulary_reject
nc_reject /* ??? */
outcome_conflict
pa_reject
pd
rejection_code_description
rejection_code_normalized
rejection_formulary_related
rejection_mechanism
rejection_study_group
rejection_submechanism
rejection_transaction
rel_q /* ??? */
rj
rjct_cd
rv

encnt_outcm_cd
final_status
rjct_cd

* ban;
ban
original_ban
original_eff_date
original_enact_date

* timing;
svc_dt
year
days_supply_cnt
days_to_adjudct_cnt
dspnsd_qty
calendar_event_quarter /* ??? */
calendar_quarter
eff_date
enact_date
observed_study_years
original_event_quarter /* ??? */
period /* ??? */
policy_event_year /* ??? */
policy_exact_date_verified /* remove */
policy_first_full_year
policy_registry_matched /* remove */
policy_status

* patient characteristics;
age_unknown /* remove */
annual_join_ok /* remove */
patient_age
patient_age_topcoded_flag /* remove */
patient_birth_year
patient_gender
patient_id
patient_reference_fallback_flag /* remove */
patient_reference_year /* remove */
patient_state
patient_year_join_ok /* remove */
patient_zip3

proc freq data=input.caap17_long_v00; table age_unknown; run;

* drug;
biosimilar_legacy_excluded /* remove */
branded_generic
current_commercial_rx /* remove */
current_commercial_ssb /* remove */
drug_labeler_corp_name
form_name
molecule_name
ndc
otc_indicator
product_reference_matched_flag /* remove */
product_source_vintage /* remove */
rb_2023_gnindds
rb_any_ssb /* remove */
rb_class_conflict /* remove */
rb_fields_match_year /* remove */
rb_filename_year /* remove */
rb_genind
rb_gnindds
rb_manfnme
rb_prodnme
rb_product_conflict /* remove */
rb_source_rows /* remove */
rb_year_vintage_supported /* remove */
strength
supply_28_30
valid_supply
volume_30d


* coupon use;
assistance_type    /* ??? what is "no_flagged_coupon_route" */
coupon
coupon1
coupon2
coupon_flag_mismatch  /* remove */
coupon_public_route    /* ??? */
dual_coupon_routes     /* ??? */

* payment ;
coupon_primary_amt
coupon_secondary_amt
final_opc_amt
final_paid
gross_per_30d
gross_primary
high_payment /* ??? */
negative_payment /* ??? */
offset
offset_per_30d
oop_bf_coupon
oop_per_30d
payment_identity_observed /* remove */
payment_identity_ok /* remove */
pre_oop_per_30d
pri_pat_pay_amt
pri_payer_pay_amt
sec_payer_pay_amt
std_copay_amt
total_cost
total_cost_complete /* only PAID & null instead of 0 */

* claim characters (refills, ..);
auth_rfll_nbr
chnl_cd
claim_id
claim_row_key /* remove */
cob_ind /* remove */
fill_nbr
final_claim_ind_aug /* ??? */
final_claim_ind_rx /* ??? */
rx_orig_cd
rx_screen_legacy
rx_typ_cd
rx_written_dt

* plan;
est_broad_assignment_rule /* like, primary_paid_program_dominant */
est_plan_assignment_rule /* like, primary_paid_program_dominant */
est_plan_paid_share
est_sidecar_matched /* remove */
estimated_broad_program /* commercial ... */
estimated_insurer_assigned_flag /* remove */
estimated_insurer_exact_tie_flag /* remove */
estimated_insurer_payer_id
estimated_insurer_payer_name
estimated_insurer_plan_id
estimated_insurer_plan_name
estimated_model_linked /* remove */
estimated_model_name
estimated_plan_type
exact_plan_missing_any_year /* remove */
exact_plan_stable_observed /* remove */
has_commercial_paid_evidence
has_medicaid_paid_evidence
has_medicare_paid_evidence
main_plan
main_plan_entire
main_plan_entire_1724 /* remove */
main_plan_entire_1725 /* remove */
main_plan_legacy
main_plan_paid_tiebreakv /* remove */
medicaid1 
medicaid2
medicare1
medicare2
model_count /* remove */
model_type_name
payer_id
plan_id
plan_model_type_name
plan_name
plan_payer_name
plan_type
plan_type_legacy
sec_payer_id
sec_plan_id
sec_plan_model_type_name
sec_plan_name
sec_plan_payer_name

* estimated??;
est_broad_confidence /* high, medium, ... */ /* remove */
estimated_insurer_confidence /* high, medium, ... */ /* remove */
secondary_reconcile_gap /* remove */
sglt2 /* remove */
stability_join_ok /* remove */

* to compare with the legacy table -> all removed;
include_legacy_1724
include_legacy_1725 /* not remove */
include_updated
include_updated_ssb
known_under65
legacy_category_tie
legacy_day_selected
legacy_est_plan_id
legacy_est_program /* not remove */
legacy_like_eligible
legacy_rule_mismatch
legacy_rule_recomputed
legacy_stable_1724
legacy_stable_1725


/*==========================================================================================================================*
 |  Marge with files:
 *==========================================================================================================================*/

/* remove variables */
%macro yearly(data=, refer=);
data &data; set &refer; drop
finality_disagreement
policy_exact_date_verified
policy_registry_matched
age_unknown
annual_join_ok 
patient_age_topcoded_flag
patient_reference_fallback_flag 
patient_reference_year 
patient_year_join_ok 
biosimilar_legacy_excluded
current_commercial_rx
current_commercial_ssb
product_reference_matched_flag
product_source_vintage
rb_any_ssb 
rb_class_conflict
rb_fields_match_year 
rb_filename_year 
rb_product_conflict 
rb_source_rows
rb_year_vintage_supported 
coupon_flag_mismatch 
payment_identity_observed
payment_identity_ok 
claim_row_key 
cob_ind
est_sidecar_matched
estimated_insurer_assigned_flag
estimated_insurer_exact_tie_flag
estimated_model_linked
exact_plan_missing_any_year
exact_plan_stable_observed
main_plan_entire_1724 
main_plan_entire_1725 
main_plan_paid_tiebreakv 
model_count
est_broad_confidence
estimated_insurer_confidence
secondary_reconcile_gap
sglt2
stability_join_ok
include_legacy_1724
include_updated
include_updated_ssb
known_under65
legacy_category_tie
legacy_day_selected
legacy_est_plan_id
legacy_like_eligible
legacy_rule_mismatch
legacy_rule_recomputed
legacy_stable_1724
legacy_stable_1725
; run;

%mend yearly;
%yearly(data=input.caap17_long_v01, refer=input.caap17_long_v00);
%yearly(data=input.caap18_long_v01, refer=input.caap18_long_v00);
%yearly(data=input.caap19_long_v01, refer=input.caap19_long_v00);
%yearly(data=input.caap20_long_v01, refer=input.caap20_long_v00);
%yearly(data=input.caap21_long_v01, refer=input.caap21_long_v00);
%yearly(data=input.caap22_long_v01, refer=input.caap22_long_v00);
%yearly(data=input.caap23_long_v01, refer=input.caap23_long_v00);
%yearly(data=input.caap24_long_v01, refer=input.caap24_long_v00);
%yearly(data=input.caap25_long_v01, refer=input.caap25_long_v00);


data input.caap1725_long_v00; set input.caap17_long_v01 input.caap18_long_v01 input.caap19_long_v01 input.caap20_long_v01 input.caap21_long_v01 input.caap22_long_v01 input.caap23_long_v01 input.caap24_long_v01 input.caap25_long_v01; run;

 There were 5609073 observations read from the data set INPUT.CAAP17_LONG_V01.
NOTE: There were 5495834 observations read from the data set INPUT.CAAP18_LONG_V01.
NOTE: There were 5286151 observations read from the data set INPUT.CAAP19_LONG_V01.
NOTE: There were 5163504 observations read from the data set INPUT.CAAP20_LONG_V01.
NOTE: There were 4892768 observations read from the data set INPUT.CAAP21_LONG_V01.
NOTE: There were 5083775 observations read from the data set INPUT.CAAP22_LONG_V01.
NOTE: There were 6166603 observations read from the data set INPUT.CAAP23_LONG_V01.
NOTE: There were 6625054 observations read from the data set INPUT.CAAP24_LONG_V01.
NOTE: There were 6097216 observations read from the data set INPUT.CAAP25_LONG_V01.
NOTE: The data set INPUT.CAAP1725_LONG_V00 has 50419978 observations and 143 variables.
NOTE: DATA statement used (Total process time):

