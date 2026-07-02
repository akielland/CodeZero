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
   - `reports/current_evidence_memo.Rmd`
   - `outputs/13_reports/current_evidence_memo.md`
   - `vds/decision_log.md`
   - `vds/assumptions.yml`
   - `outputs/12_decision_outputs/briefs/operational_efficiency_payload_harmonized_milestone_ccny_p95.md`
   - `outputs/12_decision_outputs/briefs/customer_behavior_counterfactual_vehicle_km_first_pass.md`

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

- `reports/current_evidence_memo.Rmd`
- `outputs/13_reports/current_evidence_memo.md`
- `outputs/12_decision_outputs/briefs/operational_efficiency_payload_harmonized_milestone_ccny_p95.md`
- `outputs/12_decision_outputs/tables/operational_efficiency_payload_harmonized_milestone_ccny_p95.csv`
- `outputs/12_decision_outputs/tables/operational_efficiency_descriptive_summary_ccny_p95.csv`
- `vds/decision_log.md`
- `vds/assumptions.yml`

Current carry-forward finding:

- CCNY has lower route km per delivery than home delivery in the observed
  Oslo/pilot scope.
- The same direction holds under the `ccny_p95` payload common-support rule.
- This is descriptive/common-support evidence, not a final net-impact or
  emissions claim.

## Exploratory Only

These areas are useful but should not be treated as final claim-ready evidence:

- Customer behavior and without-CCNY counterfactual vehicle-km scenarios.
- Delivery-time diagnostics and delivery-company time comparisons.
- Pickup area coverage and placement analysis.
- Vehicle load-factor/service-efficiency extensions unless their claim status is
  explicitly promoted later.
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

## Next Analysis Phase

Recommended next work:

1. Review and checkpoint the current worktree before any cleanup or new
   analysis work.
2. Keep orientation compact by maintaining this map instead of flattening the
   repository.
3. Continue formal analysis in `R/10_modeling.R` and write outputs to:
   - `outputs/09_statistical_analysis/`
   - `outputs/10_predictive_modeling/`
   - `outputs/11_sensitivity_validation/`
4. Implement emissions only after emission-factor assumptions and marginal-trip
   rules are explicitly approved in `vds/assumptions.yml` or another formal VDS
   decision record.
5. Promote exploratory results only by moving the logic into the numbered R
   pipeline, adding appropriate audit outputs, updating VDS guardrails, and
   adding focused tests where behavior is important.

## Minimal Reading Routine

For a normal project restart:

1. Read `PROJECT_MAP.md`.
2. Read `reports/current_evidence_memo.Rmd`.
3. Check the latest entries in `vds/decision_log.md`.
4. Check `vds/assumptions.yml` for current guardrails.
5. Read only the numbered `R/` file related to the task.
6. Open `outputs/` files only when tracing a specific result.
