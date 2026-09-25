---
output:
  pdf_document: default
  html_document: default
---
# Modeling Hypothesis Registry

Date created: 2026-06-16

This registry records statistical, machine-learning, policy, logistics,
environmental, and future-pilot hypotheses considered for the CodeZero CCNY
evaluation before formal modeling starts.

The purpose is to keep the modeling phase organized from the beginning. A
hypothesis appearing here is not a claim. It is a candidate question with an
explicit data basis, stakeholder relevance, feasible method, current claim
strength, limitations, and future study implication.

## 2026-08-26 Phase Status

- The first operational model-development phase is complete for the current
  publication checkpoint. H-A1 through H-A3 now have implemented Level 3
  evidence, although the resulting estimates remain observational and subject
  to the documented selection, origin, record-completeness, and CCNY
  route-pattern limitations.
- Current operational reporting uses
  `outputs/09_statistical_analysis/home_delivery_stop_number_sensitivity/tables/level3_p3_reporting_summary.csv`.
  Observed aggregate km per delivery is primary, P3 is the supporting
  payload-adjusted association, and P4 is the week sensitivity.
- The earlier H-A1 v1/v2, payload-harmonized, broad central, and 345-delivery
  strict-model outputs remain historical context or sensitivity evidence.
- The Family B questionnaire/register source audit has begun. The first approved
  implementation is an exploratory respondent-level H-B3 current-footprint
  vehicle-km scenario; no inferential Family B model is preselected. Survey
  respondents and driver/register rows remain separate, and other Family B
  questions still require question-specific pre-specification.
- Families C through E remain later exploratory or future-data work unless a
  specific chapter requirement justifies advancing one of them.

## How To Use This Registry

- Use this document before adding formal modeling logic to `R/10_modeling.R`.
- Treat `outputs/09_statistical_analysis`, `outputs/10_predictive_modeling`,
  and `outputs/11_sensitivity_validation` as the downstream locations for
  selected hypotheses.
- Keep descriptive findings, exploratory scenarios, assumptions, robustness
  checks, predictive models, and claim-ready results separate.
- Do not use `ad_hoc/` outputs as authoritative evidence.
- Do not claim emissions reductions, final net impact, or completed
  statistical validation from this registry alone.

## Status Labels

- `descriptive-ready`: current formal pipeline outputs can support descriptive
  interpretation.
- `association-feasible`: current data can support a statistical association
  model, with non-causal interpretation unless design assumptions are added.
- `implemented-association`: a formal association analysis exists, but its
  interpretation remains non-causal and subject to its registered guardrails.
- `exploratory-only`: current data can support hypothesis generation or
  sensitivity analysis, but not strong statistical or policy claims.
- `predictive-planning-candidate`: potentially useful for forecasting,
  optimization, or decision support, but needs explicit validation before use.
- `future-data-needed`: current data are insufficient; the hypothesis is mainly
  a future study or pilot-design target.
- `not-claim-ready`: the topic may matter, but current assumptions, data, or
  validation do not support a claim.

## Current Data Foundation

- Route-level operations: `outputs/07_analysis_ready/data/operational_efficiency/operational_efficiency_routes.csv`
  has 3,265 in-scope routes, including delivery mode, route distance, delivery
  count, payload totals, date/week, vehicle/fuel fields, and route-efficiency
  outcomes.
- Payload comparability: `outputs/07_analysis_ready/data/payload_comparability/operational_efficiency_routes_payload_features.csv`
  adds route-level payload features for 3,265 routes.
- Payload common support: `outputs/07_analysis_ready/data/payload_harmonized/operational_efficiency_routes_payload_harmonized_ccny_p95.csv`
  has 1,313 retained routes under the `ccny_p95` common-support rule.
- Current Level 3 operational data:
  `outputs/09_statistical_analysis/home_delivery_stop_number_sensitivity/data/level3_operational_route_dataset.csv`
  contains 487 full-pilot home rows, 48 central-seven / 3 km home rows, and 204
  central CCNY reference rows. The current P3 model dataset duplicates the
  required route groups across the three named comparison scopes and adds the
  270-route all-ten-site CCNY reference for historical context.
- Survey behavior: `outputs/07_analysis_ready/data/customer_behavior/customer_survey_respondent_themes.csv`
  has 122 complete respondents verified at the seven central pickup points, with transport, counterfactual choice,
  satisfaction, message recall, environmental belief, motives, and demographics.
  The full 141-response source and the 19-record exclusion audit remain available
  under `outputs/03_cleaned_data/`.
- Driver observations: `outputs/03_cleaned_data/data/driver_observations_clean.csv`
  has 374 pickup-point/date rows with observed order counts and pickup modes.
- Pickup context: `outputs/07_analysis_ready/data/customer_behavior/customer_behavior_pickup_point_comparison.csv`
  has 10 pickup points with observed pickup-mode shares and simple context
  variables.
- Vehicle-km scenarios: the earlier first-pass customer and counterfactual tables
  remain under `outputs/08_exploratory_analysis/customer_behavior/tables/`. The
  respondent-level current-footprint scenario is under
  `outputs/08_exploratory_analysis/customer_behavior/current_footprint_v2/`, with
  sensitivities under `outputs/11_sensitivity_validation/customer_behavior/`.
  All remain exploratory and are not emissions or final net-impact claims.

## Family A: Operational Efficiency And Logistics Design

### H-A1: CCNY Route-Km Intensity After Adjustment

- Stakeholder relevance: IKEA logistics, Oslo urban freight planning,
  environment, future logistics planning.
- Decision question: Is CCNY still associated with lower route-km per delivery
  than home delivery in the selected Level 3 populations after adjusting for
  route-average delivery weight and volume?
- Outcome variable: route-km intensity, such as `route_distance_km` with a
  delivery-count offset, or `km_per_completed_delivery`.
- Candidate predictors: `delivery_mode`, `completed_delivery_rows`, payload
  weight/volume, date/week, vehicle/fuel fields, distance-quality indicators.
- Data source and unit: route-level operational and payload tables; one row per
  route.
- Feasible method: association model plus robust sensitivity checks.
- Current claim strength: `implemented-association`.
- Current implementation status: P0-P4 are complete for three explicitly
  separated Level 3 comparisons. Central-seven CCNY versus central 3 km home
  is primary; its P3 ratio is 0.681 (95% route-robust CI 0.517 to 0.896).
  Central-seven CCNY versus full Oslo/pilot home is a supporting broad
  benchmark; its P3 ratio is 0.801 (0.702 to 0.914). All-ten-site CCNY versus
  full home is historical whole-pilot context; its P3 ratio is 0.904 (0.795 to
  1.029). The observed KPI is primary within each role, P3 is the supporting
  payload-adjusted association, and P4 is the week sensitivity.
- Main risks and confounders: CCNY is not randomly assigned; delivery mode is
  confounded with geography, product mix, payload envelope, operating design,
  route planning, depot, and customer selection. The Oslo-wide benchmark is
  deliberately destination-geography unmatched, and the comparisons reuse
  routes rather than providing independent replication.
- Missing data needed: comparable route geometry, customer origin/destination
  zones, service-area assignment rules, route planner constraints, congestion
  or travel-time context.
- Future pilot or city-planning implication: if stable, this supports designing
  urban freight consolidation pilots where route density and pickup-point
  placement are planned jointly.

### H-A2: Payload Explains Part Of The Efficiency Gap

- Stakeholder relevance: IKEA logistics, future service design.
- Decision question: How much of the observed efficiency gap is related to
  payload weight, volume, and large-item route composition?
- Outcome variable: `km_per_completed_delivery`, `route_distance_km`, or
  `deliveries_per_route_km`.
- Candidate predictors: total payload, max delivery weight/volume, mean delivery
  weight/volume, payload bands, delivery count, delivery mode.
- Data source and unit: route-level payload feature table; one row per route.
- Feasible method: descriptive decomposition, common-support analysis, and
  association modeling.
- Current claim strength: `implemented-association` for the registered average
  weight/volume adjustment; additional payload-mechanism questions remain
  exploratory.
- Main risks and confounders: payload variables partly encode service type;
  heavy/large deliveries may be structurally unsuitable for CCNY; adjustment can
  hide rather than solve service-selection differences.
- Missing data needed: item category, package dimensions by order, capacity
  constraints, customer eligibility rules.
- Future pilot or city-planning implication: helps define which product and
  order profiles are realistic candidates for neighborhood pickup expansion.

### H-A3: Payload-Harmonized Finding Is Stable Across Model Families

- Stakeholder relevance: IKEA decision-making, external credibility.
- Decision question: Does the lower CCNY route-km intensity hold under
  alternative model families and outlier rules within the CCNY-plausible payload
  envelope?
- Outcome variable: route-km intensity and deliveries per route-km.
- Candidate predictors: delivery mode, delivery count, payload, week/date.
- Data source and unit: `ccny_p95` payload-harmonized route table; one row per
  retained route.
- Feasible method: robustness checks across GLM-style models, log transforms,
  quantile/median models, nonparametric summaries, and outlier exclusions.
- Current claim strength: `implemented-association` for the current P0-P4
  sequence and scope sensitivity; broader model-family and pattern-aware
  validation remains incomplete.
- Main risks and confounders: common support does not create exchangeability;
  retained home-delivery routes can still differ from CCNY routes.
- Missing data needed: true service eligibility, customer address zones,
  dispatch constraints, route optimization settings.
- Future pilot or city-planning implication: provides a more defensible basis
  for deciding whether larger city pilots should prioritize CCNY-plausible
  payload segments.

### H-A4: Route Efficiency Improves Over Pilot Weeks

- Stakeholder relevance: IKEA operations, future logistics planning.
- Decision question: Did CCNY route efficiency improve as the pilot matured?
- Outcome variable: CCNY route-km per completed delivery, completed deliveries
  per route, or deliveries per route-km.
- Candidate predictors: pilot week, route pattern, pickup-point mix, delivery
  count, route distance quality.
- Data source and unit: CCNY route-level operational table; one row per route.
- Feasible method: descriptive trend analysis and exploratory association model.
- Current claim strength: `exploratory-only`.
- Main risks and confounders: changing demand, route mix, pickup-point mix,
  holidays, weather, staffing, and data coverage can mimic learning.
- Missing data needed: planning rules by week, staffing, marketing intensity,
  demand exposure, failed/late pickup operational records.
- Future pilot or city-planning implication: indicates whether pilots need a
  ramp-up period before evaluation windows are treated as representative.

### H-A5: Route Density Drives Efficiency More Than Delivery Mode Alone

- Stakeholder relevance: IKEA logistics, Oslo freight planning.
- Decision question: Are efficiency gains primarily explained by consolidating
  more deliveries into dense route patterns rather than by the CCNY label itself?
- Outcome variable: route-km per delivery or deliveries per route-km.
- Candidate predictors: completed deliveries per route, unique orders, route
  distance, pickup route pattern, mode, payload.
- Data source and unit: route-level operational tables; one row per route.
- Feasible method: association model and partial-dependence style descriptive
  summaries.
- Current claim strength: `association-feasible`.
- Main risks and confounders: delivery count is both an operational design
  variable and a result of demand; conditioning on it can change the estimand.
- Missing data needed: route planning constraints, unserved demand, delivery
  windows, geographic stop dispersion.
- Future pilot or city-planning implication: helps determine whether city-scale
  gains require demand aggregation, pickup-point density, or both.

### H-A6: Vehicle/Fuel Mix Changes Operational Interpretation

- Stakeholder relevance: IKEA fleet planning, environment.
- Decision question: Does vehicle/fuel mix differ enough between CCNY and home
  delivery to affect how route-km results should be interpreted?
- Outcome variable: vehicle/fuel category shares, route-km by vehicle/fuel, or
  route-km intensity stratified by vehicle/fuel.
- Candidate predictors: delivery mode, vehicle type, vehicle class, fuel type,
  week/date, route distance.
- Data source and unit: route-level operational table; one row per route.
- Feasible method: descriptive comparison and stratified sensitivity analysis.
- Current claim strength: `descriptive-ready`.
- Main risks and confounders: vehicle/fuel variables may be missing, coded
  differently by source, or tightly coupled to delivery mode.
- Missing data needed: verified fleet energy/fuel use, load factor, vehicle
  occupancy/capacity, trip purpose.
- Future pilot or city-planning implication: clarifies whether route-km
  efficiency should be paired with fleet electrification or vehicle-size policy.

## Family B: Customer Behavior, Access, And Experience

### H-B1: Car Access Predicts Car Use For Pickup

- Stakeholder relevance: Oslo transport planning, environment, customer access.
- Decision question: Are customers with car access more likely to use a car for
  CCNY pickup?
- Outcome variable: `pickup_used_any_car`.
- Candidate predictors: `has_car_access`, pickup travel time, trip type, age
  group, gender, environmental motive.
- Data source and unit: survey respondent table; one row per respondent.
- Feasible method: small exploratory logistic association model.
- Current claim strength: `exploratory-only`.
- Main risks and confounders: survey is self-reported and has 122 central-seven
  respondents; pickup point and OrderId are linked for eligibility, but records
  are not merged to operational routes and car access may proxy household location
  or product size.
- Missing data needed: respondent origin zone, item size,
  observed pickup mode, sampling frame and response weights.
- Future pilot or city-planning implication: informs whether CCNY should target
  locations that reduce car dependence or segment communication by car access.

### H-B2: Travel Time Predicts Pickup Mode

- Stakeholder relevance: Oslo accessibility planning, IKEA service placement.
- Decision question: Are shorter stated travel times associated with active or
  low-car pickup modes?
- Outcome variable: any-car pickup, active-mode pickup, or low-car pickup mode.
- Candidate predictors: pickup travel-time category, car access, trip type,
  age group, pickup person.
- Data source and unit: survey respondent table; one row per respondent.
- Feasible method: exploratory association model and descriptive trend check.
- Current claim strength: `exploratory-only`.
- Main risks and confounders: travel time is self-reported and categorical; mode
  choice and travel time may both be caused by location.
- Missing data needed: respondent origin, routed travel time by mode, household
  constraints.
- Future pilot or city-planning implication: helps define catchment thresholds
  for walkable or low-car pickup-point placement.

### H-B3: Trip Chaining Reduces Marginal Customer Travel

- Stakeholder relevance: environment, Oslo transport planning, IKEA service
  design.
- Decision question: Are customers who combine pickup with other errands less
  likely to create high marginal vehicle-km?
- Outcome variable: pickup trip type, combined-trip extra-time category, or
  inferred marginal-trip factor.
- Candidate predictors: pickup mode, travel time, car access, age group,
  environmental motive.
- Data source and unit: survey respondent table and customer-travel assumption
  tables; one row per respondent or scenario input.
- Feasible method: respondent-level descriptive vehicle-km arithmetic and
  one-factor sensitivity analysis. The implemented current-footprint scenario
  uses observed car legs, dedicated versus combined trip type, reported
  additional time, and an explicit time-to-distance conversion.
- Implementation status: `implemented-exploratory-current-footprint`; outputs are
  under `outputs/08_exploratory_analysis/customer_behavior/current_footprint_v2/`.
- Current claim strength: `exploratory-only`.
- Main risks and confounders: marginal distance is not directly measured;
  current rules are assumptions; trip purpose and route detour are unknown.
- Missing data needed: actual origin/destination chains, GPS or travel diary
  data, purpose of linked errands, direct marginal detour distance.
- Future pilot or city-planning implication: future pilots should measure trip
  chaining directly if environmental claims depend on marginal customer travel.

### H-B4: Counterfactual Choice Differs By Customer Context

- Stakeholder relevance: IKEA strategy, environment, future logistics planning.
- Decision question: Which customers say they would have chosen IKEA store,
  home delivery, post/parcel, no purchase, or other options without CCNY?
- Outcome variable: checked counterfactual options or respondent-level
  fractional counterfactual allocation.
- Candidate predictors: car access, pickup mode, travel time, age group,
  satisfaction, environmental motive, message recall.
- Data source and unit: survey respondent table; one row per respondent.
- Feasible method: descriptive respondent-level fractional allocation and
  prespecified vehicle-km scenario arithmetic. Exploratory multinomial or
  separate binary association models remain possible later, but are not needed
  for the implemented chapter-facing counterfactual calculation.
- Implementation status: `implemented-exploratory-counterfactual-v2`; outputs
  are under
  `outputs/08_exploratory_analysis/customer_behavior/counterfactual_v2/`, with
  one-factor sensitivities under
  `outputs/11_sensitivity_validation/customer_behavior/counterfactual_v2/`.
- Implemented scope: respondent-level fractional allocation, store-car
  participation proxies, scope-specific Level 3 home-delivery km, and explicit
  conservative omissions for post/parcel and uncoded alternatives. The book
  chapter selects the central-seven nearest-store proxy (20.225571 km mean
  routed roundtrip); the earlier ten-site 50/50 allocation remains formal
  lineage or sensitivity context. The Level 3 operational baseline and P3 are
  unchanged.
- Current claim strength: `exploratory-only`.
- Main risks and confounders: multiple-response question, self-reported
  counterfactual, no observed behavior validation, small sample.
- Missing data needed: revealed-choice alternative availability, prices,
  delivery fees, customer origin, order content, randomized service offer data.
- Future pilot or city-planning implication: identifies which alternatives a
  future pilot must measure to estimate substitution rather than simple uptake.

### H-B5: Communication Recall Is Associated With Environmental Belief

- Stakeholder relevance: IKEA communication, environment, customer trust.
- Decision question: Are customers who recall CCNY or environmental messages
  more likely to believe the service reduces emissions or traffic?
- Outcome variable: belief about emissions effect, belief about traffic effect,
  message environmental clarity, message trust.
- Candidate predictors: general CCNY information recall, neighborhood-message
  recall, order-confirmation-message recall, demographics, motives.
- Data source and unit: survey respondent table; one row per respondent.
- Feasible method: exploratory ordinal/binary association model and descriptive
  crosstabs.
- Current claim strength: `exploratory-only`.
- Main risks and confounders: recall is post-treatment and self-reported;
  environmentally motivated customers may notice messages more often.
- Missing data needed: randomized message exposure, timing of exposure, message
  variant, purchase funnel data.
- Future pilot or city-planning implication: future communication tests should
  randomize message exposure if IKEA wants to estimate message effects.

### H-B6: Environmental Motives Predict CCNY Choice Experience

- Stakeholder relevance: IKEA customer strategy, environment.
- Decision question: Are customers who value environmental delivery more likely
  to report satisfaction, trust, or perceived environmental benefit?
- Outcome variable: satisfaction score, NPS score/category, message trust,
  belief emissions effect.
- Candidate predictors: environmental motive, price motive, pickup-place
  motive, pickup-time motive, delivery-speed motive.
- Data source and unit: survey respondent table; one row per respondent.
- Feasible method: exploratory ordinal/binary association model.
- Current claim strength: `exploratory-only`.
- Main risks and confounders: survey captures only CCNY users; motives are
  stated after choice; no non-user comparison group.
- Missing data needed: pre-choice motive measurement, non-user survey, offer
  exposure, price and delivery-time alternatives.
- Future pilot or city-planning implication: helps design customer segmentation
  and future survey instruments, not proof of demand causality.

### H-B7: Satisfaction Is Linked To Pickup Convenience

- Stakeholder relevance: IKEA customer experience, future service design.
- Decision question: Are shorter travel time, own pickup, active modes, or
  practical pickup-place motives associated with higher satisfaction/NPS?
- Outcome variable: satisfaction score or NPS category.
- Candidate predictors: pickup travel time, pickup person, pickup mode, trip
  type, practical pickup-place motive, pickup-time motive.
- Data source and unit: survey respondent table; one row per respondent.
- Feasible method: exploratory ordinal association model and descriptive
  subgroup summaries.
- Current claim strength: `exploratory-only`.
- Main risks and confounders: high satisfaction is skewed; respondent selection
  can bias upward; no comparison to customers who rejected or did not use CCNY.
- Missing data needed: full customer sampling frame, nonresponse analysis,
  failed-pickup records, customer complaint/contact data.
- Future pilot or city-planning implication: helps define service-quality
  measures for broader rollout evaluation.

## Family C: Pickup-Point Placement And Urban Planning

### H-C1: Population Near Pickup Points Predicts Walking Share

- Stakeholder relevance: Oslo city planning, IKEA pickup-point siting,
  environment.
- Decision question: Do pickup points with more nearby population have higher
  observed walking share?
- Outcome variable: walked share of observed orders.
- Candidate predictors: population within 250 m, population within 1 km,
  distance to closest public transport, parking availability.
- Data source and unit: pickup-point comparison table; one row per pickup point.
- Feasible method: descriptive scatterplots and rank/correlation checks.
- Current claim strength: `exploratory-only`.
- Main risks and confounders: only 10 pickup points; straight-line population
  catchments; no official boundary clipping; no customer origins.
- Missing data needed: walking-network service areas, official Oslo boundary,
  building/residential distribution, customer origin zones, order volume
  exposure by site.
- Future pilot or city-planning implication: suggests what siting variables to
  include in a future placement study.

### H-C2: Public Transport Proximity Predicts Low-Car Pickup

- Stakeholder relevance: Oslo transport planning, environment, customer access.
- Decision question: Are pickup points closer to public transport associated
  with lower car share or higher low-car share?
- Outcome variable: car share or low-car share of observed orders.
- Candidate predictors: distance to closest public transport, bus, metro, tram,
  train, population near site, parking availability.
- Data source and unit: pickup-point context and driver observations; one row
  per pickup point or pickup point/date.
- Feasible method: descriptive association, repeated daily summaries, and
  exploratory clustered models only if diagnostics support them.
- Current claim strength: `exploratory-only`.
- Main risks and confounders: 10 sites; PT distance is crude; actual origin,
  route, schedule, weather, and order size are unavailable.
- Missing data needed: network travel times, headways, station access, customer
  origins, product weight/volume by pickup, weather and day-of-week context.
- Future pilot or city-planning implication: informs whether future pilots
  should pre-specify PT-accessible versus car-accessible siting arms.

### H-C3: Parking Availability Increases Car Share

- Stakeholder relevance: Oslo curb/parking policy, IKEA site design,
  environment.
- Decision question: Are pickup points with easier parking associated with
  higher observed car pickup share?
- Outcome variable: car share of observed orders.
- Candidate predictors: parking availability, population nearby, PT distance,
  site type, observation days.
- Data source and unit: pickup-point comparison table and driver observations.
- Feasible method: descriptive comparison and exploratory association.
- Current claim strength: `exploratory-only`.
- Main risks and confounders: parking variable may be qualitative; site
  selection is not random; customer origin and product size may dominate.
- Missing data needed: measured parking supply, curb rules, parking occupancy,
  pickup duration, car access by customer origin.
- Future pilot or city-planning implication: helps design pilots that test
  pickup-point convenience without unintentionally encouraging car trips.

### H-C4: Pickup-Point Catchment Overlap Affects Network Design

- Stakeholder relevance: Oslo city planning, IKEA network design.
- Decision question: Are pickup points too clustered or too dispersed for
  efficient city coverage?
- Outcome variable: de-overlapped catchment area, pairwise distance, overlap
  count, site-level demand.
- Candidate predictors: pickup-point location, catchment radius, population
  within catchment, PT access.
- Data source and unit: pickup area coverage outputs and pickup context; one
  row per site or pairwise site comparison.
- Feasible method: descriptive spatial sensitivity analysis.
- Current claim strength: `exploratory-only`.
- Main risks and confounders: current coverage is straight-line, not walking
  network service area, and not clipped to official Oslo boundary.
- Missing data needed: official boundary, pedestrian network, barriers,
  population grid, real customer origins, candidate site inventory.
- Future pilot or city-planning implication: supports future location-allocation
  modeling after spatial data are upgraded.

### H-C5: Daily Pickup-Mode Variation Signals Operational Instability

- Stakeholder relevance: IKEA operations, Oslo planning, future pilot design.
- Decision question: Do pickup modes vary enough day to day that site-level
  averages hide unstable behavior?
- Outcome variable: daily walked/cycled/car/unknown shares.
- Candidate predictors: pickup point, date/week, observed order count, site
  context.
- Data source and unit: daily driver-observation table; one row per pickup
  point/date.
- Feasible method: descriptive variance decomposition and exploratory
  repeated-measure models.
- Current claim strength: `exploratory-only`.
- Main risks and confounders: daily counts can be small; driver observations may
  include unknown modes and non-pickups; weather and promotions are missing.
- Missing data needed: weather, day-of-week events, pickup windows, staffing,
  campaign exposure, exact observation protocol.
- Future pilot or city-planning implication: future pilots should plan minimum
  observation windows and day-level covariates before comparing sites.

## Family D: Vehicle-Km, Emissions Readiness, And Environmental Impact

### H-D1: Counterfactual Store-Trip Share Drives Vehicle-Km Results

- Stakeholder relevance: environment, Oslo transport planning, IKEA strategy.
- Decision question: How sensitive are without-CCNY vehicle-km results to the
  share of customers who would otherwise travel to IKEA?
- Outcome variable: counterfactual vehicle-km per original CCNY delivery.
- Candidate predictors: respondent-level fractional counterfactual allocation,
  store-trip distance scenario, home-delivery route-km per order.
- Data source and unit: counterfactual vehicle-km scenario tables; scenario and
  respondent allocation units.
- Feasible method: sensitivity analysis.
- Current claim strength: `exploratory-only`.
- Main risks and confounders: counterfactual is self-reported; pickup points
  proxy origins; post/parcel, no-purchase, and other options currently have
  simplified zero-km assumptions.
- Missing data needed: observed alternative behavior, customer origins, actual
  store chosen, trip chaining, post/parcel logistics, alternative prices.
- Future pilot or city-planning implication: future pilots should measure
  substitution directly because environmental conclusions depend on what CCNY
  replaces.

### H-D2: CCNY Customer Pickup Travel Can Offset Route-Km Savings

- Stakeholder relevance: environment, Oslo transport planning, IKEA service
  design.
- Decision question: Under what pickup car-share and pickup-distance
  assumptions does customer pickup travel materially reduce route-km advantage?
- Outcome variable: CCNY total vehicle-km per original CCNY delivery, including
  route-km plus first-pass customer pickup travel.
- Candidate predictors: pickup car share, pickup roundtrip distance,
  marginal-trip factor, route-km per order.
- Data source and unit: first-pass customer pickup vehicle-km scenario tables.
- Feasible method: sensitivity analysis.
- Current claim strength: `exploratory-only`.
- Main risks and confounders: customer origins and marginal detours are not
  measured; survey and driver observations differ in grain.
- Missing data needed: customer origin, pickup point link, observed mode,
  trip-chain detour distance, order-level payload.
- Future pilot or city-planning implication: future pilots should collect
  customer-trip data if pickup logistics are expected to support environmental
  policy claims.

### H-D3: Emissions Claims Require Approved Emission Factors

- Stakeholder relevance: environment, IKEA sustainability, Oslo policy.
- Decision question: What additional assumptions are required before vehicle-km
  scenarios can become emissions scenarios?
- Outcome variable: not yet implemented; candidate future outcomes include kg
  CO2e per delivery or total CO2e for route/customer scenarios.
- Candidate predictors: vehicle-km by vehicle type, diesel/electric van factors,
  fossil/electric car factors, public transport allocation, marginal trip rules.
- Data source and unit: future emissions scenario tables; route, customer, and
  scenario units.
- Feasible method: future sensitivity analysis after assumptions are approved.
- Current claim strength: `future-data-needed`, `not-claim-ready`.
- Main risks and confounders: emission factors, vehicle energy use, marginal
  public transport allocation, vehicle occupancy, and customer trip chaining are
  unresolved.
- Missing data needed: approved emission factors, fleet energy/fuel data, car
  fuel/EV mix, public transport treatment, marginal-trip assumptions.
- Future pilot or city-planning implication: defines the minimum assumption set
  for an environmental evaluation that Oslo or IKEA could defend externally.

### H-D4: Home-Delivery Equivalent Is Sensitive To Operational Scope

- Stakeholder relevance: IKEA logistics, environment, methodological audit.
- Decision question: Does the home-delivery vehicle-km equivalent change under
  alternative route scopes, payload restrictions, and outlier handling?
- Outcome variable: home-delivery route-km per order or per completed delivery.
- Candidate predictors: payload common-support rule, pilot-scope status,
  outlier rules, route distance quality/source, date/week.
- Data source and unit: route-level operational and payload tables.
- Feasible method: sensitivity analysis and robustness summary.
- Current claim strength: `association-feasible` for route-km, `not-claim-ready`
  for emissions.
- Main risks and confounders: home delivery includes different service
  populations and payload types; extreme route-distance values can dominate.
- Missing data needed: service eligibility, customer zones, dispatch rules,
  route planner constraints.
- Future pilot or city-planning implication: supports transparent denominator
  choices before using home delivery as a counterfactual benchmark.

### H-D5: Public Transport Treatment Changes Environmental Interpretation

- Stakeholder relevance: Oslo transport planning, environment.
- Decision question: How should public transport pickup trips be treated in
  vehicle-km and emissions scenarios?
- Outcome variable: customer travel vehicle-km or future emissions scenario
  outputs.
- Candidate predictors: public transport pickup share, marginal passenger
  allocation, trip chaining, pickup distance.
- Data source and unit: survey respondent table and scenario assumptions.
- Feasible method: future sensitivity analysis.
- Current claim strength: `future-data-needed`, `not-claim-ready`.
- Main risks and confounders: public transport marginal emissions are not
  equivalent to private car vehicle-km; current first pass excludes public
  transport from customer-emissions arithmetic.
- Missing data needed: public transport mode, route, marginal capacity
  assumption, emission factors, access/egress modes.
- Future pilot or city-planning implication: future surveys should distinguish
  public transport legs and access modes if public-policy environmental claims
  are planned.

## Family E: Future Pilot/Study Design And ML Opportunities

### H-E1: Predict Which Orders Are Operationally Suitable For CCNY

- Stakeholder relevance: IKEA logistics, future city logistics planning.
- Decision question: Can operational and payload features predict which orders
  or routes are likely to be efficient candidates for CCNY?
- Outcome variable: future suitability label, route efficiency, or successful
  CCNY assignment.
- Candidate predictors: order payload, volume, route density, customer zone,
  pickup-point proximity, delivery window, vehicle capacity.
- Data source and unit: current route/order tables plus future linked order and
  customer-zone data.
- Feasible method: predictive model after a defensible target label and
  validation design are defined.
- Current claim strength: `predictive-planning-candidate`,
  `future-data-needed`.
- Main risks and confounders: current CCNY assignment is selected rather than
  randomized; current data lack customer origin zones and explicit eligibility.
- Missing data needed: eligibility rules, customer origin zones, candidate
  pickup-point distances, item/category constraints, service outcomes.
- Future pilot or city-planning implication: could support operational decision
  tools for routing eligible urban orders to neighborhood pickup options.

### H-E2: Predict Pickup-Point Car Share From Site Features

- Stakeholder relevance: Oslo planning, IKEA site selection, environment.
- Decision question: Can site features predict which pickup points will have
  lower car share?
- Outcome variable: site-level or day-level car share.
- Candidate predictors: population near site, PT distance, parking availability,
  site type, catchment accessibility, weather, day-of-week, order volume.
- Data source and unit: current pickup-point context and driver observations,
  plus future expanded site data.
- Feasible method: future predictive model; current data support exploratory
  signals only.
- Current claim strength: `predictive-planning-candidate`,
  `future-data-needed`.
- Main risks and confounders: only 10 current sites; no independent validation
  set; site selection is not random.
- Missing data needed: many more sites or pilot waves, candidate-site inventory,
  network accessibility, customer origin zones, weather and calendar variables.
- Future pilot or city-planning implication: could become a city logistics
  siting model if future pilots deliberately vary site characteristics.

### H-E3: Optimize Pickup-Point Network Coverage

- Stakeholder relevance: Oslo city planning, IKEA network design, customer
  access.
- Decision question: What set of pickup points would maximize customer access
  while minimizing car dependence and route effort?
- Outcome variable: coverage, expected low-car access, expected route-km,
  demand served, overlap, equity/access metrics.
- Candidate predictors: candidate site locations, population grid, PT network,
  road network, customer demand zones, route depot/origin, capacity constraints.
- Data source and unit: future spatial optimization dataset; candidate site and
  demand-zone units.
- Feasible method: location-allocation optimization and scenario simulation.
- Current claim strength: `predictive-planning-candidate`,
  `future-data-needed`.
- Main risks and confounders: current coverage analysis is straight-line and not
  official-boundary clipped; current demand origins are unavailable.
- Missing data needed: official Oslo boundary, pedestrian and road networks,
  candidate site inventory, demand zones, costs, site capacity, equity weights.
- Future pilot or city-planning implication: directly relevant to scalable city
  logistics planning once spatial data are upgraded.

### H-E4: Design A Quasi-Experimental Or Randomized Future Pilot

- Stakeholder relevance: Oslo, IKEA, environment, customers.
- Decision question: What future design would let the project estimate causal
  effects of CCNY access on logistics, customer behavior, and environmental
  outcomes?
- Outcome variable: route-km per delivery, uptake, pickup mode, customer
  vehicle-km, satisfaction, emissions scenario outputs.
- Candidate predictors: randomized or quasi-random service availability,
  distance to pickup point, message exposure, price/delivery-time offers, site
  characteristics.
- Data source and unit: future pilot with linked order, customer, site, route,
  and survey/observed-mode data.
- Feasible method: future randomized encouragement design, stepped-wedge rollout,
  difference-in-differences, regression discontinuity by service boundary, or
  matched quasi-experiment.
- Current claim strength: `future-data-needed`.
- Main risks and confounders: current pilot was not designed for causal
  identification; exposure, eligibility, and counterfactual choices are not
  experimentally controlled.
- Missing data needed: assignment mechanism, pre-period data, control areas,
  linked customer/order outcomes, observed modes, service alternatives.
- Future pilot or city-planning implication: this is the clearest path to
  stronger claims that can guide policy and investment.

### H-E5: Use Message Experiments To Estimate Communication Effects

- Stakeholder relevance: IKEA communication, environment, customer behavior.
- Decision question: Do environmental or neighborhood-consolidation messages
  change uptake, trust, perceived benefit, or pickup behavior?
- Outcome variable: uptake, message recall, environmental belief, satisfaction,
  pickup mode, counterfactual choice.
- Candidate predictors: randomized message variant, channel, timing, customer
  segment, order context.
- Data source and unit: future randomized message experiment; customer or order
  unit.
- Feasible method: randomized A/B test or factorial experiment.
- Current claim strength: `future-data-needed`.
- Main risks and confounders: current survey recall is self-reported after
  choice and cannot identify message effects.
- Missing data needed: randomized exposure logs, message variant, order funnel
  outcomes, post-choice survey, privacy-safe customer linkage.
- Future pilot or city-planning implication: helps decide whether communication
  can shift behavior or only explain the service.

### H-E6: Build A Linked Pilot Data Model For Future Evaluation

- Stakeholder relevance: IKEA analytics, Oslo evidence standards, environment.
- Decision question: What data structure is needed for future pilots to support
  stronger statistical and ML analysis?
- Outcome variable: not a single outcome; this is an evaluation-design
  hypothesis.
- Candidate predictors: linked customer origin zone, pickup point, order
  payload, route, actual pickup mode, trip chain, price, time window, message
  exposure, service alternatives.
- Data source and unit: future integrated pilot dataset with privacy-safe keys.
- Feasible method: future data architecture and evaluation design.
- Current claim strength: `future-data-needed`.
- Main risks and confounders: privacy, data minimization, linkage errors, and
  inconsistent grains can make future evidence weak even with more data.
- Missing data needed: formal data dictionary, privacy-safe linkage plan,
  consent/sampling design, observation protocol, route/customer/site keys.
- Future pilot or city-planning implication: creates the foundation for city and
  logistics planning evidence that is stronger than post hoc descriptive
  analysis.

## Prioritization For The Publication-Preparation Phase

1. Freeze H-A1 through H-A3 as the current operational checkpoint unless a
   documented publication requirement or verified source correction warrants a
   formal update. Do not add models merely because they are available.
2. Continue Family B from the questionnaire/register source and feasibility
   audit. H-B3 current-footprint arithmetic is the first exploratory
   implementation; use descriptive denominators and missingness first and
   pre-specify only a small inferential model set that the effective sample size
   and question structure can support.
3. Keep survey respondents and driver/register observations separate unless a
   documented linkage key and compatible grain exist. Triangulation across
   sources is not respondent-level pooling.
4. Advance H-B1, H-B4, H-B5, or another Family B question only after the audit
   ranks it by scientific relevance, measurement validity, sample support, and
   chapter contribution.
5. Treat H-C1 through H-C5 as descriptive or future-pilot planning hypotheses,
   H-D1 through H-D5 as scenario/assumption-readiness work, and H-E1 through
   H-E6 as future data-collection or validation design.

## Cross-References

- `README.md`: project purpose, pipeline structure, lifecycle output stages.
- `vds/decision_log.md`: decisions affecting assumptions and analysis order.
- `vds/assumptions.yml`: active scenario assumptions and emissions guardrails.
- `reports/current_evidence_memo.Rmd`: current evidence state and carry-forward
  findings.
- `outputs/12_decision_outputs/briefs/operational_efficiency_payload_harmonized_milestone_ccny_p95.md`:
  current carry-forward operational-efficiency and payload-harmonization brief.
- `outputs/12_decision_outputs/briefs/customer_behavior_counterfactual_vehicle_km_v2.md`:
  exploratory respondent-level vehicle-km counterfactual v2 brief.

## Review Checklist Before Modeling

- Every selected hypothesis has an explicit outcome, predictor set, data source,
  unit of analysis, and claim-strength label.
- No selected hypothesis relies on `ad_hoc/` outputs as authoritative evidence.
- No selected hypothesis claims emissions reductions or final net impact.
- Survey models remain separated from route-efficiency models unless a defensible
  respondent/order/pickup-point link is introduced.
- Pickup-point models acknowledge the 10-site limit unless expanded future data
  are available.
- Sensitivity checks are planned before any model result is promoted into a
  decision brief.
