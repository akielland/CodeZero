---
output:
  pdf_document: default
  html_document: default
---
# CodeZero Book Chapter Plan

This is the living publication workspace for a scientific book chapter based on
the CodeZero CCNY pilot. It is a planning document, not the final chapter draft.
Manual edits are expected and should be treated as part of the project record.

## Working Chapter Title

Neighborhood Pickup Points in Urban Freight Systems: Route Efficiency, Customer
Travel, and Planning Evidence from the CodeZero CCNY Pilot

## Working Thesis

The CodeZero CCNY pilot is an urban freight systems case: neighborhood
pickup-point delivery was associated with lower delivery-company route
kilometres per completed delivery than home delivery in the observed
Oslo/pilot setting, but the planning value of that consolidation depends on
payload fit, customer travel, counterfactual behavior, geography, delivery
vehicle impacts, and street-use pressure. The chapter's strongest current
evidence is operational route efficiency. Its broader contribution is to show
how that operational signal can be connected to decision-relevant scenario
evidence while keeping final emissions, congestion, staffing, net-impact, and
causal claims guarded until the supporting evidence is complete.

## Planned Chapter Architecture

### Part I: Scientific Pilot Evidence

#### 1. Introduction

- Frame the urban freight problem: last-mile delivery growth, city traffic,
  emissions pressure, and the need for consolidation strategies.
- Introduce neighborhood pickup points as one possible consolidation model.
- End the introduction with a combined research aim, contribution, and claim
  scope subsection rather than separate standalone contribution or claim-boundary
  sections.
- State the chapter aim: evaluate when the central-7 CCNY pilot evidence makes
  neighborhood pickup points a defensible city-logistics intervention, with
  route efficiency as the empirical anchor and broader impact evidence kept
  claim-bounded.

#### 2. Pilot Context And Study Design

- Describe the IKEA Click and Collect Nearby You concept.
- Describe the Oslo/pilot setting and the role of pickup points.
- Explain why the central 7 pickup points / 3 km urban-core lens is the primary
  chapter narrative, while the broader Oslo/pilot scope remains context and
  comparability evidence.
- Clarify that the three non-central pickup locations are pilot context rather
  than the main chapter focus unless their operational status and termination
  reasons are documented explicitly.
- Clarify that the central 7 / 3 km geography is still exploratory.
- Clarify that the study is observational, not randomized.

#### 3. Data Sources And Evidence Lifecycle

- Route-level operational data for CCNY and home delivery.
- Payload and comparability data.
- Customer survey and driver-observation data.
- Pickup-area and central-7 / 3 km geography outputs.
- Delivery-van GHG, PM, time, driver-week, and footprint-minute scenario
  outputs.
- VDS/PCS framing: separate descriptive findings, adjusted associations,
  exploratory scenarios, robustness checks, and claim-ready results.

#### 4. Methods

- Descriptive route-efficiency metrics:
  - aggregate route km per completed delivery;
  - route-level mean and median km per completed delivery as context.
- Payload harmonization:
  - use `ccny_p95` as the current common-support rule;
  - retain the distinction between full observed operation and comparable
    payload scope.
- Statistical modeling:
  - H-A1 adjusted route-km intensity model;
  - central 7 / 3 km adjusted route-efficiency model;
  - GLM-style robustness beyond the first-pass adjusted model;
  - model-family comparison for route-km intensity and delivery density;
  - route-level unit of analysis;
  - association interpretation only.
- Exploratory scenario methods:
  - customer and counterfactual vehicle-km;
  - delivery-van GHG and PM arithmetic;
  - delivery-company time and driver-week involvement;
  - delivery-vehicle footprint-minute index.

#### 5. Results

- Main operational-efficiency result:
  - CCNY uses fewer route km per delivery in the observed Oslo/pilot scope.
- Payload-harmonized result:
  - the same direction holds under the `ccny_p95` common-support rule.
- Adjusted association evidence:
  - H-A1 supports lower route-km intensity for CCNY after simple payload and
    week adjustment;
  - central 7 / 3 km model points in the same direction.
- Central 7 / 3 km urban-core indicators:
  - route km per delivery;
  - delivery-company vehicle minutes per delivery;
  - driver-week involvement per 100 deliveries;
  - first-pass PM arithmetic;
  - delivery-vehicle footprint-minutes.
- Customer and counterfactual context:
  - use as exploratory vehicle-km scenario evidence only.

#### 6. Limitations

- Observational design: no causal effect claim.
- Route-planning, geography, service eligibility, product mix, customer
  selection, and pilot operations remain confounders.
- Central 7 / 3 km geography uses straight-line catchments and postcode-centroid
  proxies, not exact home-address or walking-network service areas.
- Customer travel and without-CCNY behavior are assumption-sensitive.
- Delivery-van GHG and PM outputs are first-pass delivery-vehicle arithmetic,
  not final lifecycle or net-impact estimates.
- Driver-week metrics are involvement/fragmentation indicators, not staffing
  requirements.
- Footprint-minute arithmetic is not a network congestion model.

### Part II: Recommendations For City Planners

#### 7. When Neighborhood Pickup Points Are Most Promising

- Dense urban areas where pickup points can consolidate many deliveries into
  short delivery-company routes.
- Product and payload segments that fit the pickup-point operating model.
- Locations where customer pickup can plausibly occur with low marginal travel.

#### 8. Pickup-Point Density And Placement Principles

- Treat pickup-point placement and route density as a joint design problem.
- Evaluate walking, cycling, public transport, and car access together.
- Avoid relying only on straight-line catchments for final planning decisions.
- Use network-based accessibility and official boundary clipping in future
  planning studies.

#### 9. How Planners Should Interpret The Evidence

- Route-km efficiency is the strongest current evidence.
- Adjusted models support association, not causation.
- Emissions, PM, traffic, and customer-travel outputs are useful for scenario
  framing, not final impact claims.
- A successful pickup-point system requires both efficient freight operations
  and controlled customer-side travel.

#### 10. Data Requirements For Future Pilots

- Verified route geometry and route-planning constraints.
- Customer origin zones or privacy-preserving catchment assignment.
- Linked customer pickup mode, pickup point, order size, and trip-chain
  information.
- Vehicle telemetry or charger-meter energy data.
- Verified PM and emissions factors with clear definitions.
- Network travel-time and access measures.
- Exposure and demand data for predictive validation.

#### 11. Policy, Procurement, And Evaluation Implications

- Design pilots with evaluation requirements built in from the start.
- Require clear separation of freight-operator impacts and customer-side
  impacts.
- Use staged evidence thresholds before making emissions or congestion claims.
- Treat pickup-point systems as part of a broader urban logistics portfolio,
  not as a universal replacement for home delivery.

## Modeling Roadmap

### Current Core Models For The Chapter

- H-A1 adjusted route-km intensity model:
  - primary formal adjusted association evidence;
  - output location: `outputs/09_statistical_analysis/h_a1_operational_efficiency/`.
- Central 7 / 3 km adjusted route-efficiency model:
  - urban-core model aligned with the chapter's applied reporting lens;
  - output location: `outputs/09_statistical_analysis/central7_3km_route_efficiency/`.

### Candidate Model Expansions

- Expanded GLM and robustness models:
  - compare log-linear route-km intensity models, Gamma GLM models with
    delivery-count offsets, and Poisson/quasi-Poisson/negative-binomial
    delivery-density models;
  - test alternative payload specifications, outlier rules, and common-support
    definitions;
  - use model-family agreement as robustness evidence, not causal proof.
- Payload mechanism models:
  - estimate how payload weight, volume, and large-item route composition relate
    to the CCNY/home efficiency gap.
- Route-density models:
  - test whether delivery density explains route efficiency beyond the delivery
    mode label.
- Pilot-week / learning models:
  - explore whether CCNY route efficiency changed over the pilot period.
- Central-area robustness models:
  - compare alternative pickup-point groups, radii, and home-delivery geography
    filters.
- Customer behavior models:
  - exploratory models for car pickup, active pickup, trip chaining, and
    counterfactual choice.
- Counterfactual customer-travel models:
  - combine survey counterfactual choices with driver-observed pickup-mode
    registrations;
  - keep observed CCNY delivery-company route km, customer pickup travel, and
    hypothetical without-CCNY behavior separate;
  - test sensitivity to customer-origin proxies, marginal trip-distance rules,
    public-transport treatment, and post/parcel alternatives.
- Planner-facing scenario models:
  - evaluate pickup-point density, catchment size, customer pickup travel, and
    threshold conditions for likely benefit.
- Planning and optimization models:
  - develop location-allocation, p-median or max-coverage style scenarios,
    catchment sensitivity checks, pickup-point density scenarios, and threshold
    simulations for future city planning;
  - frame optimization as prospective decision support, not proof that the
    observed pilot was optimally placed.

### Repo Locations For Modeling Work

- `R/10_modeling.R`: formal statistical model logic.
- `vds/modeling_hypothesis_registry.md`: model hypotheses and interpretation
  rules before implementation.
- `outputs/09_statistical_analysis/`: GLM and statistical association model
  outputs.
- `outputs/10_predictive_modeling/`: optimization or predictive planning models
  after validation or scenario-evaluation rules are defined.
- `outputs/11_sensitivity_validation/`: robustness checks, counterfactual
  stability checks, scenario stability, and alternative assumption tests.

## Evidence Map

### Carry-Forward Evidence

- Operational route efficiency:
  - `outputs/12_decision_outputs/briefs/operational_efficiency_payload_harmonized_milestone_ccny_p95.md`
  - `outputs/12_decision_outputs/tables/operational_efficiency_payload_harmonized_milestone_ccny_p95.csv`
- H-A1 adjusted association:
  - `outputs/09_statistical_analysis/h_a1_operational_efficiency/docs/h_a1_modeling_notes.md`
  - `outputs/09_statistical_analysis/h_a1_operational_efficiency/tables/h_a1_model_coefficients.csv`
- Central 7 / 3 km modeling:
  - `outputs/09_statistical_analysis/central7_3km_route_efficiency/docs/central7_3km_modeling_notes.md`
  - `outputs/09_statistical_analysis/central7_3km_route_efficiency/tables/central7_3km_model_coefficients.csv`

### Exploratory Supporting Evidence

- Customer behavior and counterfactual vehicle-km:
  - `outputs/12_decision_outputs/briefs/customer_behavior_counterfactual_vehicle_km_first_pass.md`
- Electric delivery-van GHG:
  - `outputs/12_decision_outputs/briefs/electric_van_ghg_first_pass.md`
- Delivery-van PM:
  - `outputs/12_decision_outputs/briefs/delivery_van_pm_first_pass.md`
- Delivery-vehicle footprint-minutes:
  - `outputs/12_decision_outputs/briefs/delivery_vehicle_congestion_pressure_first_pass.md`
- Current living report:
  - `reports/codezero_report.Rmd`
  - `outputs/13_reports/codezero_report.md`

### Governance And Guardrails

- `vds/decision_log.md`
- `vds/assumptions.yml`
- `vds/modeling_hypothesis_registry.md`
- `AGENTS.md`

## Claim Guardrails

### Claims The Chapter Can Make Strongly

- CCNY used fewer route kilometres per completed delivery than home delivery in
  the observed Oslo/pilot scope.
- The same direction holds after payload common-support filtering under
  `ccny_p95`.

### Claims The Chapter Can Make Carefully

- Adjusted route-level models support an association between CCNY and lower
  route-km intensity.
- Expanded GLM models can strengthen robustness evidence if the direction is
  stable across defensible model families, but they do not establish causality.
- The central 7 / 3 km urban-core case provides a coherent exploratory reporting
  lens where multiple indicators point in the same direction.
- Counterfactual models can clarify plausible without-CCNY scenarios, but they
  remain assumption-sensitive.
- Optimization models can support future planning decisions, but they do not
  prove that the observed pilot was optimally placed.

### Evidence To Keep Exploratory

- Customer counterfactual vehicle-km.
- Customer pickup travel impacts.
- Delivery-company time comparison.
- Driver-week involvement.
- Delivery-van GHG and PM arithmetic.
- Delivery-vehicle footprint-minute arithmetic.

### Claims Not To Make

- Do not claim final emissions reductions.
- Do not claim final net impact.
- Do not claim causal effects.
- Do not treat first-pass GHG or PM arithmetic as full lifecycle or
  customer-inclusive emissions.
- Do not treat central 7 / 3 km delivery-time or driver-week metrics as staffing
  requirements, payroll FTE, or wall-clock completion estimates.
- Do not treat footprint-minute arithmetic as a network congestion model.
- Do not treat predictive validation as completed.

## Suggested Writing Order

1. Refine the chapter thesis and abstract-style summary.
2. Draft Part I methods around the current pipeline and evidence lifecycle.
3. Draft Part I results around operational route efficiency and modeling.
4. Decide which new model family to prioritize next.
5. Draft Part II city-planner recommendations.
6. Revisit limitations and claim language after the modeling roadmap is updated.
7. Convert selected sections into final book-chapter prose.

## Open Decisions

- Confirm final chapter title and book/editor requirements.
- Decide whether Part II is a full second part or a shorter applied implications
  section.
- Choose the next model expansion to implement.
- Decide how much quantitative detail belongs in the chapter body versus tables
  or appendix.
- Treat the central 7 / 3 km case as the primary narrative lens, with the
  broader Oslo/pilot scope used as context, comparability evidence, and a check
  against overinterpreting the central case.
