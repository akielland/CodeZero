---
title: "CodeZero Current Evidence Memo"
date: "2026-06-16"
output:
  html_document:
    toc: true
    toc_depth: 2
---



# Purpose

This memo records the current evidence state for the CodeZero CCNY evaluation. It is an interim orientation and decision-review document, not the final report.

The project asks four linked questions:

1. Does CCNY improve operational efficiency?
2. Does CCNY plausibly reduce emissions and traffic?
3. How do customers actually use and experience the service?
4. What should be improved in future city implementations?

# Current Lifecycle Status

The descriptive evidence phase is mostly complete. Emissions and statistical modeling are not implemented yet.


|Area                                            |Status                               |
|:-----------------------------------------------|:------------------------------------|
|Raw source inspection and cleaning              |Implemented with audit outputs       |
|Operational efficiency                          |Carry-forward descriptive finding    |
|Payload harmonization                           |Carry-forward common-support finding |
|Customer behavior and counterfactual vehicle-km |Exploratory first pass               |
|Pickup area coverage                            |Exploratory first pass               |
|Emissions                                       |Not implemented                      |
|Statistical modeling                            |Not started                          |
|Sensitivity and validation                      |Not started                          |

# Carry-Forward Findings

## Operational Efficiency

CCNY uses substantially fewer route kilometres per delivery than home delivery in the observed Oslo/pilot-scope operation.

- Full Oslo/pilot scope: CCNY has 4.35 route km per delivery across 2262 deliveries; home delivery has 15.70 route km per delivery across 21169 deliveries.
- On this aggregate measure, home delivery is 3.61 times higher than CCNY.

## Payload-Harmonized Comparison

The same direction holds after restricting the comparison to routes within observed CCNY payload common support under the `ccny_p95` rule.

- Payload-harmonized scope: CCNY has 4.45 route km per delivery across 1991 retained deliveries.
- Payload-harmonized home delivery has 16.01 route km per delivery across 8078 retained deliveries.
- On this aggregate measure, home delivery is 3.60 times higher than CCNY.

This is a common-support descriptive comparison, not a formal weight-adjusted regression.

# Exploratory Findings

## Customer Behavior And Counterfactual Vehicle-Km

The current counterfactual vehicle-km scenario compares observed CCNY vehicle-km with a first-pass without-CCNY scenario based on survey counterfactual choices.

- Baseline CCNY vehicle-km per original CCNY delivery: 4.92.
- Baseline counterfactual vehicle-km per original CCNY delivery: 20.41.
- Low/baseline/high counterfactual vehicle-km per original CCNY delivery: 14.62 / 20.41 / 28.13.
- Baseline CCNY minus counterfactual vehicle-km per original CCNY delivery: -15.50.

This is vehicle-km arithmetic only. It is not an emissions estimate and not a final net-impact claim.

## Pickup Area Coverage

Pickup area coverage is currently estimated as straight-line circular catchments around pickup points, de-overlapped by grid-cell union.

- All 10 pickup points, 1 km radius: 26.226 km2 after removing overlap.
- All 10 pickup points, 3 km radius: 132.066 km2 after removing overlap.
- Central 7 pickup points, 1 km radius: 16.793 km2 after removing overlap.
- Closest pickup-point pair: Bjølsen and Torshov, about 600 m apart.
- Pickup-point pairs with overlapping catchments: 8 at 1 km radius and 24 at 3 km radius.

This is not a walking-network service area and is not clipped to an official Oslo boundary.

# Guardrails

- No emissions estimate has been implemented.
- No final net-impact claim should be made.
- Counterfactual vehicle-km remains first-pass and assumption-sensitive.
- Statistical modeling has not started.
- Files under `ad_hoc/` are not authoritative analysis evidence.
- Any result used for conclusions should be generated through the numbered `R/` pipeline and lifecycle `outputs/` structure.

# Existing Decision Briefs

- `outputs/12_decision_outputs/briefs/operational_efficiency_payload_harmonized_milestone_ccny_p95.md`
- `outputs/12_decision_outputs/briefs/customer_behavior_counterfactual_vehicle_km_first_pass.md`

# Key Evidence Files


|File                                                                                                      |
|:---------------------------------------------------------------------------------------------------------|
|outputs/12_decision_outputs/tables/operational_efficiency_payload_harmonized_milestone_ccny_p95.csv       |
|outputs/12_decision_outputs/tables/operational_efficiency_descriptive_summary_ccny_p95.csv                |
|outputs/08_exploratory_analysis/customer_behavior/tables/ccny_vs_counterfactual_vehicle_km_comparison.csv |
|outputs/08_exploratory_analysis/customer_behavior/tables/counterfactual_vehicle_km_first_pass.csv         |
|outputs/08_exploratory_analysis/pickup_area_coverage/tables/ccny_pickup_area_coverage.csv                 |
|outputs/08_exploratory_analysis/pickup_area_coverage/docs/ccny_pickup_area_coverage_notes.md              |
|vds/decision_log.md                                                                                       |
|vds/assumptions.yml                                                                                       |

# Recommended Next Work

1. Implement emissions only after emission-factor assumptions and marginal-trip rules are explicitly approved.
2. Start statistical analysis/modeling in the formal pipeline, using `R/10_modeling.R`, `outputs/09_statistical_analysis`, `outputs/10_predictive_modeling`, and `outputs/11_sensitivity_validation`.
3. Convert exploratory vehicle-km scenarios into stability checks before using them in any claim-level result.
4. Upgrade pickup-area coverage with official boundary clipping and network service areas before making access or placement claims.
