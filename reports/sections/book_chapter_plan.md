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
Oslo/pilot setting. The strongest internally aligned comparison uses Level 3
continuous Pickup-to-Return home records and shows that the magnitude depends
materially on geography and payload adjustment. Systematic missing home-route
context is itself a central methodological finding. The planning value of the
consolidation signal also depends on payload fit, customer travel,
counterfactual behavior, geography, delivery-vehicle impacts, and street-use
pressure. The chapter's contribution is therefore both substantive and
methodological: it reports the urban logistics signal while showing how source
completeness and evidence hierarchy constrain defensible pilot claims.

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
- Home-route StopNumber completeness, raw-to-harmonized reconciliation, and
  three-level denominator sensitivity.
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
- Route-record validity and denominator hierarchy:
  - L1 uses visible completed positions;
  - L2 is a deliberately optimistic upper-denominator bound;
  - L3 uses continuous Pickup-to-Return records and is the current internal-
    alignment population;
  - never describe L2 as corrected N or L3 as representative of all routes.
- Payload context:
  - Level 3 applies no p95 exclusion;
  - report the observed product-weight imbalance and payload coverage;
  - retain the earlier `ccny_p95` analysis as historical service-envelope
    context.
- Statistical modeling:
  - P0 delivery-weighted Gamma log-link baseline aligned with the observed
    aggregate km-per-delivery KPI;
  - P3 adds route-average weight and volume and is the preferred supporting
    adjusted association;
  - P4 adds week fixed effects as a sensitivity;
  - report both full Oslo/pilot and central 7 / 3 km Level 3 scopes;
  - route-level unit of analysis;
  - association interpretation only.
- Exploratory scenario methods:
  - customer and counterfactual vehicle-km;
  - delivery-van GHG and PM arithmetic;
  - delivery-company time and driver-week involvement;
  - delivery-vehicle footprint-minute index.

#### 5. Results

- Main data-validity result:
  - most broad central home-route records cannot be certified as complete;
  - the delivered files preserve the numbered gaps and the pipeline did not
    create them;
  - broad route-km-per-visible-delivery results are recorded-file sensitivities.
- Current Level 3 operational-efficiency result:
  - full Oslo/pilot observed CCNY/home ratio 0.615; P3 0.904 (95% route-robust
    CI 0.795 to 1.029; p = 0.126);
  - central 7 / 3 km observed ratio 0.511; P3 0.681 (0.517 to 0.896; p = 0.006);
  - observed arithmetic remains primary and P3 is supporting adjusted evidence.
- Historical context:
  - the earlier full, `ccny_p95`, H-A1, and broad-central results show model and
    sample lineage but are not the current publication baseline.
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
- Systematic missing home-route context prevents broad like-for-like
  numerator-denominator verification.
- L3 improves internal alignment but is selected; the central home subset has
  48 routes / 347 deliveries and is not representative by construction.
- The central comparison is origin-unmatched: retained home routes originate at
  Furuset while the CCNY patterns originate at Billingstad.
- Route-level HC1 uncertainty does not include systematic source uncertainty or
  recurring CCNY route-pattern reuse.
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

- Level 3 P0-P4 route-efficiency sequence in two scope-matched comparisons:
  - current publication-facing operational model family;
  - observed KPI is primary, P3 is supporting, and P4 is sensitivity;
  - canonical output: [Level 3 P3 reporting summary](../../outputs/09_statistical_analysis/home_delivery_stop_number_sensitivity/tables/level3_p3_reporting_summary.csv).
- Three-level StopNumber sensitivity:
  - L1, L2, and L3 expose denominator uncertainty without treating missing
    positions as known deliveries;
  - canonical notes: [StopNumber sensitivity notes](../../outputs/09_statistical_analysis/home_delivery_stop_number_sensitivity/docs/home_delivery_stop_number_sensitivity_notes.md).
- Historical model lineage:
  - H-A1 v1/v2, earlier payload service-envelope, broad central, R1, and the
    345-delivery strict models remain audit/sensitivity evidence.

### Later Model Work Only If Publication-Justified

- Do not expand the operational model family merely to add complexity. A new
  operational model must answer a specific chapter question, address a named
  limitation, or respond to verified source information.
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
  - use respondent-level survey counterfactual choices and keep the
    driver-observed pickup-mode registrations as a separate triangulation
    source rather than pooling their grains;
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

- [Modeling code](../../R/10_modeling.R): formal statistical model logic.
- [Modeling hypothesis registry](../../vds/modeling_hypothesis_registry.md): model hypotheses and interpretation
  rules before implementation.
- [Statistical-analysis outputs](../../outputs/09_statistical_analysis/): GLM and statistical association model
  outputs.
- [Predictive-modeling outputs](../../outputs/10_predictive_modeling/): optimization or predictive planning models
  after validation or scenario-evaluation rules are defined.
- [Sensitivity and validation outputs](../../outputs/11_sensitivity_validation/): robustness checks, counterfactual
  stability checks, scenario stability, and alternative assumption tests.

## Evidence Map

### Carry-Forward Evidence

- Operational route efficiency:
  - [StopNumber sensitivity notes](../../outputs/09_statistical_analysis/home_delivery_stop_number_sensitivity/docs/home_delivery_stop_number_sensitivity_notes.md)
  - [Level 3 operational summary](../../outputs/09_statistical_analysis/home_delivery_stop_number_sensitivity/tables/level3_operational_summary.csv)
  - [Level 3 P3 reporting summary](../../outputs/09_statistical_analysis/home_delivery_stop_number_sensitivity/tables/level3_p3_reporting_summary.csv)
  - [Level 3 route dataset](../../outputs/09_statistical_analysis/home_delivery_stop_number_sensitivity/data/level3_operational_route_dataset.csv)
- Route-record data validity:
  - [Home-route record incompleteness note](../../outputs/09_statistical_analysis/central7_3km_strict_record/docs/central7_3km_home_route_record_incompleteness_note.md)
- Historical operational context:
  - [Payload-harmonized milestone brief](../../outputs/12_decision_outputs/briefs/operational_efficiency_payload_harmonized_milestone_ccny_p95.md)
  - [Historical H-A1 modeling notes](../../outputs/09_statistical_analysis/h_a1_operational_efficiency/docs/h_a1_modeling_notes.md)
  - [Historical broad-central outputs](../../outputs/09_statistical_analysis/central7_3km_route_efficiency/)

### Exploratory Supporting Evidence

- Customer behavior and counterfactual vehicle-km:
  - [Customer-behavior counterfactual v2 brief](../../outputs/12_decision_outputs/briefs/customer_behavior_counterfactual_vehicle_km_v2.md)
- Electric delivery-van GHG:
  - [Electric-van GHG first-pass brief](../../outputs/12_decision_outputs/briefs/electric_van_ghg_first_pass.md)
- Delivery-van PM:
  - [Delivery-van PM first-pass brief](../../outputs/12_decision_outputs/briefs/delivery_van_pm_first_pass.md)
- Delivery-vehicle footprint-minutes:
  - [Delivery-vehicle footprint-minute brief](../../outputs/12_decision_outputs/briefs/delivery_vehicle_congestion_pressure_first_pass.md)
- Current living report:
  - [Living report source](../codezero_report.Rmd)
  - [Rendered living report](../../outputs/13_reports/codezero_report.md)

### Governance And Guardrails

- [Decision log](../../vds/decision_log.md)
- [Assumptions register](../../vds/assumptions.yml)
- [Modeling hypothesis registry](../../vds/modeling_hypothesis_registry.md)
- [Agent context](../../AGENTS.md)

## Claim Guardrails

### Claims The Chapter Can Make Strongly

- The delivered home-route files contain systematic missing route context, and
  the CodeZero harmonization pipeline did not create the numbered gaps.
- In the selected Level 3 comparisons, observed CCNY route km per verified
  delivery is lower than observed home-delivery route km per verified delivery.

### Claims The Chapter Can Make Carefully

- In central 7 / 3 km Level 3, P3 supports an adjusted association between CCNY
  and lower route-km intensity; in full Oslo/pilot Level 3 the P3 interval
  includes one.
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

1. Confirm book/editor requirements, audience, length, citation style, and
   deliverable format before drafting.
2. Freeze a compact evidence-and-claim matrix from the current canonical files.
3. Finalize the chapter thesis and architecture around the data-validity result,
   Level 3 operational evidence, and city-planning contribution.
4. Draft methods and limitations before results prose so denominators, evidence
   levels, and claim boundaries are fixed.
5. Draft results from generated tables and figures, with observed KPI and P3
   clearly separated.
6. Integrate questionnaire/register results only after that separate analysis
   reaches a documented checkpoint.
7. Draft planner implications, introduction, abstract, and conclusion after the
   empirical core is stable.
8. Run a final claim-to-source, number, terminology, and cross-section
   consistency audit before Word export.

## Open Decisions

- Confirm final chapter title and book/editor requirements.
- Decide whether Part II is a full second part or a shorter applied implications
  section.
- Decide whether the route-record incompleteness finding belongs in the main
  results, a methods/data-quality subsection, or both.
- Decide how the pending questionnaire/register results will enter the chapter
  without delaying the operational evidence draft.
- Decide how much quantitative detail belongs in the chapter body versus tables
  or appendix.
- Treat the central 7 / 3 km case as the primary narrative lens, with the
  broader Oslo/pilot scope used as context, comparability evidence, and a check
  against overinterpreting the central case.
