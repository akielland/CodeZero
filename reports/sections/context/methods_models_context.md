# Methods And Models Context

## Purpose

Use this context brief inside the scientific-writing workstream. The goal is to
write the data, route-record validity, metric, payload, statistical-modeling,
counterfactual, and future-methods sections with defensible scientific language.

## Relevant Chapter Sections

- Data sources and evidence lifecycle
- Route-efficiency metrics
- Home-route record completeness and L1-L3 denominator sensitivity
- Level 3 operational dataset and descriptive KPIs
- Level 3 P0-P4 model family for full Oslo/pilot and central 7 / 3 km
- Historical H-A1 and broad-central model lineage
- Counterfactual customer-travel models
- Planning and optimization models

## Key Evidence Files

- `reports/sections/book_chapter_plan.md`
- `R/10_modeling.R`
- `vds/modeling_hypothesis_registry.md`
- `outputs/09_statistical_analysis/central7_3km_strict_record/docs/central7_3km_home_route_record_incompleteness_note.md`
- `outputs/09_statistical_analysis/home_delivery_stop_number_sensitivity/docs/home_delivery_stop_number_sensitivity_notes.md`
- `outputs/09_statistical_analysis/home_delivery_stop_number_sensitivity/tables/level3_p3_reporting_summary.csv`
- `outputs/09_statistical_analysis/home_delivery_stop_number_sensitivity/data/level3_operational_route_dataset.csv`
- `outputs/12_decision_outputs/briefs/customer_behavior_counterfactual_vehicle_km_first_pass.md`

## Guardrails

- Route distance is measured at route level. Do not repeat it at delivery grain
  or imply delivery-level independent observations.
- L2 is an optimistic bound, not corrected N. L3 improves alignment but is
  selected and origin-unmatched.
- Observed aggregate km per delivery is primary. P3 is supporting adjusted
  evidence; P4 is a week sensitivity. None is causal.
- Level 3 applies no p95 payload exclusion. The older `ccny_p95` result is
  historical service-envelope context.
- Counterfactual customer-travel modeling remains assumption-sensitive.
- Optimization models are prospective planning tools, not proof that the pilot
  was optimally placed.

## Open Decisions

- Whether counterfactual modeling belongs in the main methods or a scenario
  subsection.
- Whether planning optimization is presented as future work or as a separate
  city-planner methods subsection.
- Whether the route-record finding is reported in both data/methods and results.

## Current Writing Status

- Methods prose has not yet been drafted in full.
- Initial equation syntax is available in the working draft, but it must be
  checked against the current P0-P4 Level 3 definitions before reuse.
