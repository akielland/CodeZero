# CodeZero Agent Context

This file is the first document an AI agent should read when starting a new
CodeZero chat.

## Read First

Read these files before proposing or changing analysis logic:

- `README.md`
- `vds/decision_log.md`
- `vds/assumptions.yml`
- `outputs/12_decision_outputs/briefs/operational_efficiency_payload_harmonized_milestone_ccny_p95.md`
- `outputs/12_decision_outputs/briefs/customer_behavior_counterfactual_vehicle_km_v2.md`
- `outputs/12_decision_outputs/briefs/electric_van_ghg_first_pass.md`
- `outputs/12_decision_outputs/briefs/delivery_van_pm_first_pass.md`
- `outputs/12_decision_outputs/briefs/delivery_vehicle_congestion_pressure_first_pass.md`
- `outputs/09_statistical_analysis/central7_3km_strict_record/docs/central7_3km_home_route_record_incompleteness_note.md`
- `outputs/09_statistical_analysis/home_delivery_stop_number_sensitivity/docs/home_delivery_stop_number_sensitivity_notes.md`
- `outputs/09_statistical_analysis/home_delivery_stop_number_sensitivity/tables/level3_p3_reporting_summary.csv`
- `reports/current_evidence_memo.Rmd`
- `reports/codezero_report.Rmd`

Read these only when tracing the earlier model lineage or a historical result:

- `outputs/09_statistical_analysis/h_a1_operational_efficiency/docs/h_a1_modeling_notes.md`
- `vds/h_a1_modeling_v2_specification.md`
- `vds/h_a1_modeling_v2_audit.md`
- `outputs/09_statistical_analysis/central7_3km_route_efficiency/`
- the earlier strict-record P0-P4 files based on 345 central home deliveries

## Repository Rules

- Formal analysis belongs in numbered `R/` files, `_targets.R`,
  `run_analysis.R`, lifecycle `outputs/`, `vds/`, and `reports/`.
- `ad_hoc/` is non-canonical. Treat it as orientation, playground, one-off
  checks, or helper work only. Do not use it as approved analysis evidence.
- Do not move or rename existing `outputs/` paths casually. Many files are part
  of the audit trail and are referenced by notes, briefs, and tests.
- Raw data stays local and ignored by Git. Do not commit raw Excel, CSV, SAV,
  Numbers, or temporary lock files.
- Keep VDS/PCS guardrails explicit: distinguish descriptive findings,
  exploratory scenarios, assumptions, robustness checks, and claim-ready
  results.

## Current Project Phase

- The project entered the publication-preparation phase on 2026-08-26 after the
  Level 3 operational-efficiency checkpoint was finalized and pushed.
- The current operational reporting baseline is the Level 3 continuous
  Pickup-to-Return home-route population, compared with scope-matched CCNY
  reference routes. Use the visible numbered completed-delivery positions as N.
- Observed total route km divided by completed deliveries is the primary
  auditable stakeholder KPI. P3 is the preferred supporting payload-adjusted
  association; P4 is a calendar-week sensitivity. These models are not causal.
- The former broad H-A1 and central 7 / 3 km models, and the earlier strict
  345-delivery files, remain historical or recorded-file sensitivity evidence.
- First-pass delivery-van GHG and PM arithmetic is implemented, but it is not a
  final emissions or net-impact result.
- The current report lens is the central 7 pickup points / 3 km urban-core
  case, supported by the full Oslo/pilot Level 3 comparison, the three-level
  StopNumber sensitivity, and historical payload-harmonized context.
- The next two distinct workstreams are scientific chapter writing and a
  separate questionnaire/register-data analysis. Do not silently change the
  operational Level 3 baseline while working in either stream.

## Phase-Transition Working Rules

- Start a separate chat for each distinct outcome, but keep durable guidance in
  this file and checked-in documentation.
- Work locally and sequentially unless parallel isolation is explicitly needed.
- The writing stream may reorganize publication-facing prose and tables, but it
  must not create new analytical claims or replace generated values manually.
- The questionnaire/register-data stream must begin with a source, grain,
  variable, missingness, and linkage audit before selecting models. Survey
  respondents and driver/register observations have different grains and must
  not be merged as if they were individual-level matched records.
- Any new analysis that changes a reported result must be implemented in the
  formal pipeline, tested, documented in `vds/decision_log.md` and
  `vds/assumptions.yml`, and then reflected in the reports.

## Task-Specific Reading

For scientific chapter writing, also read before drafting:

- `PROJECT_MAP.md`
- `reports/sections/book_chapter_plan.md`
- all Markdown files in `reports/sections/context/`
- `vds/modeling_hypothesis_registry.md`
- `vds/robustness_summary.Rmd`

Treat `reports/sections/drafts/00_chapter_working_draft.Rmd` as an older draft
to audit and selectively reuse, not as an authoritative source of current
numbers or model status.

For questionnaire/register-data analysis, also read before proposing models:

- `data/metadata/README.md`
- `data/metadata/source_file_manifest.csv`
- `data/metadata/row_grain_dictionary.csv`
- `data/metadata/variable_dictionary.csv`
- `outputs/02_raw_data_quality/docs/driver_observation_cleaning_readiness.md`
- `outputs/03_cleaned_data/docs/survey_cleaning_readiness.md`
- `outputs/03_cleaned_data/audit/survey_question_map.csv`
- `outputs/03_cleaned_data/audit/survey_checkbox_group_profile.csv`
- `outputs/07_analysis_ready/docs/customer_behavior/customer_survey_analysis_table_notes.md`
- `outputs/07_analysis_ready/data/customer_behavior/customer_survey_respondent_themes.csv`
- `outputs/07_analysis_ready/data/customer_behavior/customer_survey_checkbox_long.csv`
- `outputs/03_cleaned_data/data/driver_observations_clean.csv`

Then trace the relevant numbered pipeline files before changing logic:
`R/01_load_raw_data.R`, `R/02_inspect_raw_data.R`, `R/04_clean_survey.R`,
`R/05_build_analysis_tables.R`, `R/07_customer_behavior.R`, and
`R/10_modeling.R`.

## Current Findings To Carry Forward

- Operational efficiency: CCNY has lower route km per delivery than home
  delivery in the observed Level 3 comparisons, before payload adjustment.
- Full Oslo/pilot Level 3: observed CCNY/home km-per-delivery ratio is 0.615;
  P3 is 0.904 (95% route-robust CI 0.795 to 1.029; p = 0.126).
- Central 7 / 3 km Level 3: observed CCNY/home ratio is 0.511; P3 is 0.681
  (95% route-robust CI 0.517 to 0.896; p = 0.006).
- The large full-scope descriptive difference is substantially attenuated by
  average weight and volume adjustment. The central adjusted association
  remains below one in the selected, origin-unmatched comparison.
- Systematic missing home-route context is a main data-validity result. L1, L2,
  and L3 must be shown as distinct evidence levels; L2 is an optimistic bound,
  not a corrected N, and L3 is internally safer but selected.
- The historical `ccny_p95` payload-harmonized result remains context about the
  earlier service-envelope analysis, not the current Level 3 selection rule.
- Level 3 applies no p95 payload exclusion. Product-weight imbalance is
  stakeholder-relevant context and supports P3 adjustment.
- Customer current-footprint and without-CCNY counterfactual v2 vehicle-km are
  exploratory scenarios only. Counterfactual v2 uses respondent-level
  fractional allocation, a provisional 50/50 Billingstad/Furuset store split,
  and scope-specific Level 3 home-delivery km; the earlier Billingstad-only
  first pass remains historical.
- Pickup area coverage is first-pass straight-line coverage only, not a
  walking-network service area and not clipped to an official Oslo boundary.
- Central 7 / 3 km is the primary publication lens, but its home comparison is
  restricted to 48 Level 3 routes / 347 verified deliveries and is
  origin-unmatched (Furuset home routes versus Billingstad CCNY patterns).

## Do Not Claim Yet

- Do not claim final emissions reductions.
- Do not claim final net impact.
- Do not treat first-pass delivery-van GHG/PM arithmetic as full lifecycle or
  customer-inclusive emissions.
- Do not treat the counterfactual vehicle-km scenario as final.
- Do not treat adjusted association models as causal effects.
- Do not treat central 7 / 3 km delivery-time or driver-week metrics as staffing
  requirements, payroll FTE, or wall-clock completion estimates.
- Do not treat delivery-vehicle footprint-minute arithmetic as a network
  congestion model.
- Do not treat predictive validation as completed.
- Do not use `ad_hoc/` outputs as authoritative evidence unless the result has
  been promoted into the formal pipeline.
