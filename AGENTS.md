# CodeZero Agent Context

This file is the first document an AI agent should read when starting a new
CodeZero chat.

## Read First

Read these files before proposing or changing analysis logic:

- `README.md`
- `vds/decision_log.md`
- `vds/assumptions.yml`
- `outputs/12_decision_outputs/briefs/operational_efficiency_payload_harmonized_milestone_ccny_p95.md`
- `outputs/12_decision_outputs/briefs/customer_behavior_counterfactual_vehicle_km_first_pass.md`
- `outputs/12_decision_outputs/briefs/electric_van_ghg_first_pass.md`
- `outputs/12_decision_outputs/briefs/delivery_van_pm_first_pass.md`
- `outputs/12_decision_outputs/briefs/delivery_vehicle_congestion_pressure_first_pass.md`
- `outputs/09_statistical_analysis/h_a1_operational_efficiency/docs/h_a1_modeling_notes.md`
- `reports/current_evidence_memo.Rmd`
- `reports/codezero_report.Rmd`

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

- The first descriptive evidence pass is mostly complete.
- First-pass delivery-van GHG and PM arithmetic is implemented, but it is not a
  final emissions or net-impact result.
- H-A1 operational-efficiency statistical modeling has started, and a targeted
  central 7 pickup points / 3 km route-efficiency model is planned/implemented
  as exploratory adjusted association evidence.
- The current report lens is the central 7 pickup points / 3 km urban-core
  case, supported by full Oslo/pilot and payload-harmonized context.
- Further statistical and predictive work should use `R/10_modeling.R`,
  `outputs/09_statistical_analysis`, `outputs/10_predictive_modeling`, and
  `outputs/11_sensitivity_validation`.

## Current Findings To Carry Forward

- Operational efficiency: CCNY has lower route km per delivery than home
  delivery in the observed Oslo/pilot scope.
- Payload harmonization: the same direction holds under the `ccny_p95`
  common-support rule.
- Customer behavior and without-CCNY counterfactual vehicle-km are first-pass
  exploratory scenarios only.
- Pickup area coverage is first-pass straight-line coverage only, not a
  walking-network service area and not clipped to an official Oslo boundary.
- Central 7 / 3 km is a useful reporting lens because route-km, delivery-company
  time, driver-week involvement, PM arithmetic, and delivery-vehicle
  footprint-minute indicators point in the same direction; keep all central 7 /
  3 km claims within their exploratory geography/time/model guardrails.
- H-A1 supports an adjusted association statement for route-km intensity, not a
  causal effect.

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
