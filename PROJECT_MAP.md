# CodeZero Project Map

This map is the practical navigation layer for the CodeZero repository. It is
meant to help you decide what to read, what to trust, and what to leave alone
unless you are tracing a result.

## How To Read This Repository

Do not read every file in `outputs/`. Most output files are generated evidence,
audit tables, figures, or intermediate pipeline products. Read them only when
you need to trace a specific result back to its source.

Use three tiers instead:

1. **Tier 1: orientation and evidence state**
   - `README.md`
   - `AGENTS.md`
   - `reports/current_evidence_memo.Rmd`
   - `outputs/13_reports/current_evidence_memo.md`
   - `vds/decision_log.md`
   - `vds/assumptions.yml`
   - `outputs/09_statistical_analysis/home_delivery_stop_number_sensitivity/docs/home_delivery_stop_number_sensitivity_notes.md`
   - `outputs/09_statistical_analysis/home_delivery_stop_number_sensitivity/tables/level3_p3_reporting_summary.csv`
   - `outputs/09_statistical_analysis/central7_3km_strict_record/docs/central7_3km_home_route_record_incompleteness_note.md`
   - `outputs/12_decision_outputs/briefs/operational_efficiency_payload_harmonized_milestone_ccny_p95.md`
   - `outputs/12_decision_outputs/briefs/customer_behavior_counterfactual_vehicle_km_v2.md`
   - `outputs/12_decision_outputs/briefs/store_zone_access_sensitivity.md`

2. **Tier 2: learning path and implementation**
   - Numbered files in `R/`, starting with `R/00_config.R`.
   - `run_analysis.R` for the step-by-step execution script.
   - `_targets.R` for the reproducible pipeline map.
   - `tests/` when you want to understand what behavior is guarded.

3. **Tier 3: trace files**
   - Files under `outputs/`, read only when you need to verify, debug, or trace a
     reported number.
   - Start from `outputs/12_decision_outputs/` for decision-ready outputs, then
     walk backward to `outputs/08_exploratory_analysis/`,
     `outputs/07_analysis_ready/`, and earlier lifecycle stages as needed.

## Folder Roles

- `R/`: canonical analysis code. The numbered files are the human learning path.
- `_targets.R`: reproducible orchestration map. It should reflect the formal
  pipeline, even when `run_analysis.R` is easier for manual learning.
- `run_analysis.R`: script-style execution entry point.
- `outputs/`: lifecycle output archive. This is intentionally verbose because it
  preserves auditability.
- `outputs/12_decision_outputs/`: compact decision-facing evidence, figures,
  tables, and briefs.
- `outputs/13_reports/`: rendered report outputs.
- `reports/`: report source files.
- `vds/`: assumptions, decisions, hypothesis registry, robustness, and PCS/VDS
  guardrails.
- `data/metadata/`: source inventory, variable dictionaries, row-grain notes,
  and other metadata.
- `data/raw/`: local-only raw data. This is ignored by Git and should not be
  committed.
- `tests/`: regression checks for important pipeline behavior.
- `ad_hoc/`: non-canonical orientation and playground work. Do not cite this as
  approved evidence unless a result has been promoted into the formal pipeline.
- `background/`: project references and methodological background.
- `analysis/`: helper scripts outside the main R pipeline, currently used for
  supporting map rendering.

## Trusted Evidence

Use these as the current carry-forward evidence layer:

- `AGENTS.md`
- `reports/current_evidence_memo.Rmd`
- `outputs/13_reports/current_evidence_memo.md`
- `outputs/09_statistical_analysis/home_delivery_stop_number_sensitivity/docs/home_delivery_stop_number_sensitivity_notes.md`
- `outputs/09_statistical_analysis/home_delivery_stop_number_sensitivity/data/level3_operational_route_dataset.csv`
- `outputs/09_statistical_analysis/home_delivery_stop_number_sensitivity/tables/level3_operational_summary.csv`
- `outputs/09_statistical_analysis/home_delivery_stop_number_sensitivity/tables/level3_p3_reporting_summary.csv`
- `outputs/09_statistical_analysis/central7_3km_strict_record/docs/central7_3km_home_route_record_incompleteness_note.md`
- `outputs/12_decision_outputs/briefs/operational_efficiency_payload_harmonized_milestone_ccny_p95.md`
- `vds/decision_log.md`
- `vds/assumptions.yml`

Current carry-forward finding:

- The current operational baseline uses Level 3 continuous Pickup-to-Return
  home routes and scope-matched CCNY references. It does not apply a p95 payload
  exclusion.
- In full Oslo/pilot Level 3, the observed CCNY/home km-per-delivery ratio is
  0.615; the P3 payload-adjusted association is 0.904 (95% CI 0.795 to 1.029).
- In central 7 / 3 km Level 3, the observed ratio is 0.511; P3 is 0.681 (95% CI
  0.517 to 0.896).
- The observed KPI is primary; P3 is supporting adjusted evidence and P4 is a
  week sensitivity. None is causal.
- Systematic missing home-route context is a main data-validity finding. L1,
  L2, and L3 are separate evidence levels; L2 is an optimistic bound and L3 is
  selected rather than representative.
- The older full, `ccny_p95`, H-A1, broad central, and 345-delivery strict-model
  outputs remain historical context or sensitivity evidence. Do not promote
  them over the current Level 3 reporting files.
- The fixed store-to-zone access analysis is formal exploratory sensitivity
  evidence, not a replacement KPI: 1.738 estimated in-zone km per CCNY delivery
  versus 5.586 for home delivery in the selected central Level 3 populations.

## Exploratory Only

These areas are useful but should not be treated as final claim-ready evidence:

- Customer behavior vehicle-km scenarios: the respondent-level current
  footprint is under
  `outputs/08_exploratory_analysis/customer_behavior/current_footprint_v2/`,
  and the approved without-CCNY revision is under
  `outputs/08_exploratory_analysis/customer_behavior/counterfactual_v2/`.
  Earlier unversioned counterfactual files remain historical first-pass
  evidence.
- Delivery-time diagnostics and delivery-company time comparisons.
- Pickup area coverage and placement analysis.
- Fixed store-to-zone route decomposition under
  `outputs/11_sensitivity_validation/store_zone_access/`, with its focused
  report at `outputs/13_reports/store_zone_access_sensitivity.html`.
- Vehicle load-factor/service-efficiency extensions unless their claim status is
  explicitly promoted later.
- Full-scope and broad central route-efficiency outputs based on incomplete
  visible home-route records, except when explicitly labelled as recorded-file
  sensitivities.
- Earlier H-A1 v1/v2 and central P0-P4/R1 results when used as current headline
  evidence; they are retained for lineage and sensitivity only.
- Any output under `ad_hoc/`.

For these areas, preserve the distinction between descriptive findings,
exploratory scenarios, assumptions, robustness checks, and claim-ready results.

## Generated Audit Files

Generated audit files are not meant for normal reading. They exist to answer
questions like:

- Which rows were excluded?
- Did a join duplicate or drop records?
- Are route distances being used at the correct grain?
- Does a source variable have missingness or unexpected values?
- Can a reported number be reproduced from upstream data?

Common audit locations:

- `outputs/02_raw_data_quality/audit/`
- `outputs/03_cleaned_data/audit/`
- `outputs/04_harmonized_data/audit/`
- `outputs/05_external_enrichment/audit/`
- `outputs/07_analysis_ready/audit/`
- topic-specific audit folders inside later lifecycle stages.

You normally do not need to read these unless a result looks wrong or you are
reviewing whether an analysis step is defensible.

## What Not To Do

- Do not delete generated evidence just because there are many files.
- Do not move or rename existing `outputs/` paths casually; many are part of the
  audit trail.
- Do not restructure the project to match an older personal workflow if that
  weakens reproducibility or evidence traceability.
- Do not use `ad_hoc/` outputs as authoritative evidence.
- Do not claim emissions reductions.
- Do not claim final net impact.
- Do not treat statistical modeling, predictive validation, or emissions
  analysis as completed unless the formal pipeline and VDS documents say so.

## Current Publication-Preparation Phase

The analytical checkpoint at commit `55c0557` closes the current operational
model-development phase. Recommended work now proceeds in two separate streams:

1. Scientific book-chapter writing: build publication-ready structure and
   prose from the current evidence hierarchy without changing analytical
   values or claim status.
2. Questionnaire/register-data analysis: first audit source meaning, row grain,
   variables, missingness, denominators, and feasible linkage; then agree a
   compact analysis plan before implementing new models.

Work locally and sequentially unless parallel isolation is explicitly needed.
Any later model expansion must answer a publication need or a registered
hypothesis, use the formal pipeline, add audit and test coverage, and update the
VDS records before it enters chapter prose.

## Minimal Reading Routine

For a normal project restart:

1. Read `PROJECT_MAP.md`.
2. Read `AGENTS.md` and follow its current mandatory reading list.
3. Read `reports/current_evidence_memo.Rmd`.
4. Check the latest entries in `vds/decision_log.md`.
5. Check `vds/assumptions.yml` for current guardrails.
6. Read only the numbered `R/` file related to the task.
7. Open other `outputs/` files only when tracing a specific result.
