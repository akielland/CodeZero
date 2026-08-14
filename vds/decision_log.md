# Decision Log

This file records judgment calls that can affect the analysis.

## 2026-05-19

- Repo root is the current workspace.
- Raw data remains local and ignored by Git.
- The pipeline uses numbered R files for readability and `_targets.R` for reproducible orchestration.
- Outputs use a medium theme-based structure with many inspectable intermediate files.
- Statistical models are future pipeline stages, not the starting point.

## 2026-06-10

- Replaced the old aggregated driver-observation CSV source with the weekly multi-sheet workbook `Sjåfør registrering av kunder CCNY Code Zero (Oct 2025- April 2026).xlsx`.
- The driver workbook is loaded in the raw stage as text from the bounded weekly-sheet range `A1:M25`, with `source_sheet` and `source_row_number` preserved. Type parsing is deferred to cleaning so date/count assumptions are explicit.
- Raw-quality audits now document driver sheet coverage, possible total rows, date parse issues, and count reconciliation before cleaning.
- Cleaned driver observations keep located rows with positive order counts and exclude location-missing total/blank rows to avoid double-counting. Date anomalies are flagged; dates outside the expected source year are not silently corrected.

## 2026-06-11

- Survey interpretation is deferred until source-variable understanding is explicit. The cleaned stage now writes a survey question map and checkbox group profile from SPSS labels before exploratory analysis.
- Analysis-ready survey outputs use two compact tables in the existing `07_analysis_ready` stage: a respondent-level theme table and a checked-option checkbox-long table.
- Survey themes are defined as satisfaction/NPS, transport to pickup point, counterfactual choice if CCNY was unavailable, communication/message recall, environmental belief and choice motives, demographics/car access, and survey provenance.
- Customer travel estimation should not be folded into route-efficiency comparison until survey transport assumptions and driver observations are reconciled and documented.
- Survey analysis now proceeds in VDS order: source/quality memo, theme-level descriptive tables, survey-versus-driver transport reconciliation, and a customer-travel scenario input table. Scenario rows are explicitly marked not ready for emissions claims until assumptions are reviewed.
- Added a customer-travel assumption review layer. Pickup-mode rows with both survey and driver evidence use a midpoint only as a review placeholder, with bounds spanning both sources; counterfactual choices keep raw multiple-response shares plus a normalized checked-option allocation candidate. No row is approved for emissions claims.
- Added a customer-travel arithmetic specification before emissions modelling. Walking and cycling are aggregated as active mode, public transport is excluded from first-pass customer-emissions arithmetic, survey assumptions are not distributed across pickup points/dates, and all formula rows remain unapproved until distance and marginal-trip assumptions are supplied.
- Added first vehicle-km scenario assumption decisions: pickup car roundtrip range is 1/3/6 km; own trip factor is 1; combined trip with no extra time is 0; any combined trip with extra time is 0.5; other counterfactual and post/parcel customer marginal travel are 0 km in first pass; store-trip distance will be derived from shortest/longest CCNY Oslo pickup point to IKEA Billingstad; home-delivery equivalent will use existing home-delivery km per delivery.

## 2026-06-12

- Reorganized `outputs/07_analysis_ready` into topic subfolders for customer behavior and operational efficiency while keeping payload comparability in its existing topic subfolders. This keeps analysis-ready outputs auditable without creating a new top-level survey folder.
- Added a first-pass exploratory CCNY vehicle-km test that adds customer car travel to IKEA CCNY route kilometres. The test uses the midpoint pickup-car share, the 1/3/6 km pickup roundtrip range, and an effective marginal-trip factor from survey own-trip and combined-trip answers. It is explicitly not an emissions result or counterfactual comparison.
- Added a descriptive vehicle-km-per-order comparison between home delivery, CCNY route-only, and CCNY with first-pass customer pickup travel. This is the correct denominator for comparison with home delivery, but it remains route/customer travel vehicle-km only and does not yet model the without-CCNY counterfactual.

## 2026-06-15

- Clarified the audit trail for the CCNY low/baseline/high customer pickup vehicle-km scenarios. Pickup-car share bounds come from the survey-versus-driver reconciliation: low uses driver-observed car share, high uses survey any-car self-report, and baseline uses the midpoint. Pickup car roundtrip distance remains an analyst first-pass scenario assumption of 1/3/6 km based on survey travel-time context and central Oslo pickup-point catchments; it is not measured from respondent home addresses or linked to pickup point/date.
- Implemented the first-pass without-CCNY counterfactual vehicle-km scenario. The table uses normalized checked-option survey allocation, derives IKEA store-trip low/baseline/high roundtrip distance from CCNY Oslo pickup-point coordinates to the manual IKEA Billingstad coordinate, reuses existing home-delivery route km per order for the home-delivery equivalent, and sets post/parcel, no-purchase, and other to 0 km. The comparison with CCNY vehicle-km is exploratory only; all rows remain `ready_for_emissions_claim = FALSE` and must not be used as emissions estimates or final net-impact claims.
- Updated the counterfactual vehicle-km scenario after assumption review. Vehicle-km now uses respondent-level fractional allocation for the multi-response counterfactual survey question: each respondent contributes one total unit split equally across selected options. Raw checked shares and global checked-option normalization remain audit context only. Store-trip distance now uses OpenRouteService/OpenStreetMap `driving-car` routed roundtrip distances from CCNY pickup-point origin proxies to IKEA Billingstad, with postcodes intentionally not used in this first pass because they add coarser geocoding assumptions and false-precision risk.

## 2026-06-16

- Added `vds/modeling_hypothesis_registry.md` as the required planning artifact before formal modeling starts. The registry separates operational, customer, pickup-point, vehicle-km/emissions-readiness, and future-pilot/ML hypotheses, and labels each by current claim strength so the modeling phase does not prematurely narrow to one regression or overstate evidence.
- Implemented H-A1 as the first formal statistical-analysis model. The primary result is a route-level adjusted association model for log route-km per completed delivery, with weight and week controls, using the `ccny_p95` common-support sample as the headline scope. Volume is deferred, nonpositive route distances are audited and excluded from log/Gamma models, and Gamma GLM is treated as robustness rather than the headline model.
- Added H-A1 count-rate robustness models for completed deliveries per route-km, using route distance as an offset and the same weight/week controls. Poisson, quasi-Poisson, and negative-binomial variants are reported as delivery-density robustness checks; the log route-km-per-delivery model remains the headline result, and quasi-Poisson is not compared by AIC because it is quasi-likelihood.

## 2026-06-30

- Added a home-delivery-only Pickup-to-Return time diagnostic under `outputs/08_exploratory_analysis/delivery_time/`. The diagnostic tests whether `last Return ActualArrival - first Pickup ActualArrival` is feasible as a route-duration estimator before any CCNY comparison or delivery-time model is introduced.
- The first implementation evaluates only home-delivery routes with at least one completed delivery, avoids raw address outputs, and classifies routes by Pickup/Return timestamp coverage, multiple pickups, Return finality, nonpositive elapsed time, unusually long elapsed time, and relationship to summed stop-level time and delivery count.
- Pickup-to-Return elapsed time is not promoted to a claim-ready primary metric by default. It must be interpreted as exploratory unless coverage is high, elapsed times are positive and plausible, Return occurs after all delivery stops, and the relationship with stop-level time and delivery count is interpretable.
- Added an exploratory home-delivery time-per-delivery estimate for the central-7 pickup-point, 3 km, publishable postcode-centroid catchment. The denominator keeps all full Oslo/pilot-scope home-delivery routes whose classified stop proxies are all inside the selected catchment, while the primary time numerator uses only routes passing the strict Pickup-to-Return screen.
- Added a stakeholder D/X interpretation to the home-delivery area time output. It estimates vehicle/driver time as `aggregate_minutes_per_completed_delivery * D`, uses the observed central-7 3 km area as X, and does not estimate wall-clock completion time without a separate parallel-vehicle assumption.
- Added an exploratory CCNY delivery-company time comparison for the central-7 scope. CCNY route time uses `ccny_RouteEnd - ccny_RouteStart`, joins to the operational route table as the authoritative denominator, includes only routes where all CCNY pickup stops are in the central 7, and excludes customer pickup/waiting time.

## 2026-07-01

- Added an exploratory vehicle load-factor metric to the operational-efficiency pipeline. One scoped operational route row is treated as one vehicle departure, all vehicles are assigned a 950 kg carrying capacity, loaded tonnes are `total_weight_kg / 1000`, and load factor is `total_weight_kg / 950`.
- The 75% load-factor threshold is 712.5 kg. Routes above 950 kg are retained in the main result, audited separately, and excluded only in a conservative sensitivity table.
- The over-capacity audit distinguishes routes where one delivery alone exceeds 950 kg from routes where multiple deliveries cumulatively exceed 950 kg, and records whether route totals match delivery-row payload totals.
- Added a payload-harmonized load-factor view using the existing `ccny_p95` route-level common-support rule. That rule removes routes whose maximum single delivery is outside CCNY common support: weight > 224.864 kg or volume > 1.236699 m3. It is not a global removal of the largest weights.

## 2026-07-02

- Implemented the first delivery-van GHG scenario for CCNY and home delivery. All pilot delivery vans are treated as electric using an explicit analyst override because project/operator information says the pilot used electric vans, despite inconsistent route fuel tags in source data.
- Electric-van GHG uses route kilometres, Ford E-Transit energy-use assumptions, and NVE location-based physical electricity factors: baseline 0.40 kWh/km with NVE 2024 klimadeklarasjon 11.85 g CO2e/kWh, plus winter/load sensitivity 0.50 kWh/km and NVE 2023 grid-factor sensitivity 15 g CO2e/kWh.
- Electric van tailpipe emissions are reported as 0 g CO2e/km. The 146 g/km value is retained only as a fossil-vehicle comparator and is not applied to electric vans.
- NVE klimadeklarasjon is used for the headline because it represents location-based physical electricity; NVE varedeklarasjon is not used as the headline because it is market/residual accounting and does not describe physical electricity in the socket.
- The output is a first-pass delivery-van GHG estimate, not final net impact, because customer pickup travel and without-CCNY counterfactual emissions remain outside this calculation.
- Added an exploratory observed driver-involvement metric for the home-delivery central-7 / 3 km area using raw `home_Driver`, not `VehicleName`. Weekly distinct driver counts are summed over observed weeks; the metric deliberately avoids dividing full-period distinct drivers by weeks.
- Added a matching exploratory CCNY central-7 driver-involvement scenario using the project-information assumption that 2 drivers were used for that pilot group. CCNY driver IDs are not available in the CCNY source rows, so this is an explicit assumption rather than an observed source-data count.
- Clarified the driver-week metric as a distinct weekly driver-involvement / fragmentation measure, not drivers required, payroll FTE, labor hours, concurrent vehicles, or final staffing need. Stakeholder reporting should prefer driver-week units per 100 completed deliveries and include weekly distribution diagnostics.
- Implemented a first-pass delivery-van PM scenario for CCNY and home delivery using provisional user-provided SSB van PM factors: 0.02 g/km for freely driving, 0.025 g/km midpoint baseline, and 0.03 g/km for 50 km/h. The exact SSB source table/link and whether the factors represent tailpipe-only or total PM still need confirmation.
- PM is reported across three route scopes: full Oslo/pilot scope, payload-harmonized `ccny_p95`, and central 7 pickup points / 3 km catchment. The central-7 scope uses CCNY routes where all pickup stops are in the central 7 and home-delivery routes where all publishable postcode-centroid stop proxies are inside the catchment.
- The PM output is first-pass delivery-van route arithmetic only: `pm_g_per_delivery = total_route_km * pm_g_per_km / completed_deliveries`. It excludes customer pickup travel and without-CCNY counterfactual emissions and is not a final net-impact claim.
- Implemented a first-pass delivery-vehicle congestion-pressure index for the central-7 / 3 km comparison scope using `I = sum_i(T_i * OccV_i)`. `T_i` is delivery-company vehicle minutes from the existing delivery-time comparison, and `OccV_i` is vehicle footprint area.
- The congestion-pressure index is delivery-vehicles-only in this first version. Customer pickup cars and without-CCNY counterfactual traffic are excluded.
- Baseline delivery-van road occupancy is an analyst first-pass footprint assumption: 6.0 m length * 2.1 m width = 12.6 m2, with compact and large van sensitivity rows. `vehicle_type == "Van"` maps to delivery van; observed non-van vehicle types are audited and excluded from headline rows until an occupancy assumption is added. Missing vehicle-type metadata is audited separately and retained under the delivery-vehicle pilot-scope assumption.
- The congestion-pressure output is exploratory footprint-minute arithmetic, not a network congestion model. It does not estimate queue formation, speed delay, lane capacity, intersection effects, or final net traffic impact.

## 2026-07-13

- Decoupled route-kilometre eligibility in the central-seven / 3 km route-efficiency model from CCNY `RouteStart` and `RouteEnd` validity. Central CCNY routes now enter that model on the basis of pickup-point geography; valid timestamp pairs remain required for delivery-time and time-based bootstrap analyses.
- The change does not alter the current central route-efficiency results. All 205 centrally classified CCNY rows in the route-time diagnostic have valid timestamp pairs, 204 join the route-level modeling table, and regenerated coefficient, bootstrap, and audit outputs match their pre-change versions exactly.

## 2026-08-13

- Accepted the H-A1 v2 specification for implementation while preserving v1 outputs. The observed decision KPI remains total route kilometres divided by total completed deliveries. The proposed primary adjusted model is a delivery-count-weighted Gamma log-link model for route-level km per completed delivery, adjusted for route-average weight and volume. Completed deliveries act as model weights to align the adjusted estimand with the KPI; delivery count is not included as a normal predictor in the primary model because consolidation is part of observed operational performance.
- The primary adjusted model contains no delivery-mode-by-payload interactions. The only prespecified substantive interaction is delivery mode by flexible delivery count in the separate route-size decomposition. Earlier weight-gap interaction checks remain exploratory and are not treated as findings because the pattern was explained by route size.
- One-delivery routes remain in the KPI and primary model because they are observed dispatches and part of system efficiency. A routes-with-at-least-two-deliveries analysis is a labeled sensitivity, not the preferred sample.
- The `ccny_p95` rule is described as a CCNY service-envelope scope rather than common support. It controls the upper payload tail but does not validate very small payloads or guarantee lower-tail overlap. Very small weight and volume records will be source-audited and assessed through prespecified exclusion sensitivities, not automatically removed.
- H-A1 remains an adjusted observational association analysis. CCNY distances are modeled from 17 recurring route patterns while home-delivery distances are recorded actual distances; this measurement difference is disclosed and cannot be separated from delivery mode with the current data.
- Implemented the H-A1 v2 P0-P4 checkpoint in the formal pipeline. P0 reproduces the delivery-weighted KPI ratio among Gamma-eligible positive-distance rows; 15 retained home-delivery routes with nonpositive distance remain explicitly excluded and audited. Route-level HC1 sandwich uncertainty is used so delivery-count analysis weights do not create artificial independent route observations.
- In the CCNY p95 service-envelope scope, CCNY delivery-row weight has mean 24.5 kg, median 13.5 kg, p90 61.0 kg, and p95 84.4 kg. About 40.9% of non-missing CCNY rows are at most 10 kg, 53.2% at most 15 kg, and 25.4% exceed 30 kg. The unit is a harmonized shipment/delivery comparison row, not necessarily one unique order; weight alone is not treated as evidence of active-transport suitability.
- The model-eligible P0 CCNY/home ratio is 0.273. Adding route-average weight and volume in P3 gives 0.268, with the payload terms jointly weak in this specification (route-robust Wald p = 0.927). Adding week fixed effects gives 0.292. These are adjusted associations and payload-adjustment diagnostics, not causal effects or proof that payload is irrelevant to logistics generally.
- The recorded source includes five primary-scope home-delivery routes above 500 km, including 11,120.93 km and 4,467.60 km. They remain in the recorded-distance primary result and are flagged for source verification. A post-audit diagnostic that excludes distances above 500 km changes the P3 ratio to 0.326 without changing direction; the threshold is not a validated correction or a prespecified exclusion.
- Standard Gamma IRLS was numerically unstable with the extreme recorded distances. H-A1 v2 therefore fits the equivalent Gamma log-link coefficient objective by direct numerical optimization, records convergence and influence diagnostics, and preserves the distance-plausibility sensitivity. This estimation choice does not resolve the underlying source-data issue.
- Implemented the separate H-A1 v2 route-size decomposition on the empirically shared 1–19 completed-delivery range. The equal-route Gamma log-link model uses route distance as the outcome, a three-degree natural spline for log delivery count, the joint mode-by-spline interaction, and average weight and volume controls. Delivery count is neither an offset nor an analysis weight in this secondary mechanism-oriented model.
- The route-robust joint test supports different mode-specific route-size curve shapes in the recorded-distance analysis (chi-square 23.03, 3 df, p = 3.98e-05). Standardized CCNY/home route-distance ratios are 0.213 at one delivery, 0.397 at ten deliveries, and 0.247 at nineteen deliveries. These are pointwise adjusted associations, not causal effects of changing route size.
- The recorded-distance home-delivery curve turns upward at larger route sizes, but that shape is not stable after excluding the five post-audit source distances above 500 km; the nineteen-delivery ratio changes from 0.247 to 0.526. The direction remains below one, but no operational interpretation of the high-count curve should be made before source verification and pattern-aware uncertainty analysis.
