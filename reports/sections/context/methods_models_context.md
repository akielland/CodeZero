# Methods And Models Context

## Purpose

Use this context brief for Chat 2: Methods And Modeling. The goal is to write
the data, metric, payload-harmonization, statistical-modeling, counterfactual,
and modeling-roadmap sections with defensible scientific language.

## Relevant Chapter Sections

- Data sources and evidence lifecycle
- Route-efficiency metrics
- Payload harmonization
- H-A1 adjusted route-km intensity model
- Central 7 / 3 km adjusted route-efficiency model
- Expanded GLM and robustness models
- Counterfactual customer-travel models
- Planning and optimization models

## Key Evidence Files

- `reports/sections/book_chapter_plan.md`
- `R/10_modeling.R`
- `vds/modeling_hypothesis_registry.md`
- `outputs/09_statistical_analysis/h_a1_operational_efficiency/docs/h_a1_modeling_notes.md`
- `outputs/09_statistical_analysis/central7_3km_route_efficiency/docs/central7_3km_modeling_notes.md`
- `outputs/12_decision_outputs/briefs/customer_behavior_counterfactual_vehicle_km_first_pass.md`

## Guardrails

- Route-level analysis is required because route distance is measured at route
  level.
- GLM and robustness expansion can strengthen stability evidence, but does not
  make the study causal.
- Counterfactual customer-travel modeling remains assumption-sensitive.
- Optimization models are prospective planning tools, not proof that the pilot
  was optimally placed.

## Open Decisions

- Which GLM or robustness model family to prioritize next.
- Whether counterfactual modeling belongs in the main methods or a scenario
  subsection.
- Whether planning optimization is presented as future work or as a separate
  city-planner methods subsection.

## Current Writing Status

- Methods prose has not yet been drafted in full.
- Initial equation syntax is available in the working draft for later expansion.

