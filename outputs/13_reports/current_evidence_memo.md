---
title: "CodeZero Current Evidence Memo"
date: "2026-08-27"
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

The project entered publication preparation after the Level 3 operational-efficiency checkpoint. First-pass emissions arithmetic and statistical association modeling are implemented, but neither is a final net-impact or causal result. The first approved questionnaire analysis now includes respondent-level current-footprint and without-CCNY counterfactual v2 vehicle-km scenarios; driver/register source reconciliation and predictive validation remain unfinished workstreams.


|Area                                            |Status                                                                                      |
|:-----------------------------------------------|:-------------------------------------------------------------------------------------------|
|Raw source inspection and cleaning              |Implemented with audit outputs                                                              |
|Operational efficiency                          |Current Level 3 observed KPI checkpoint                                                     |
|Payload harmonization                           |Historical service-envelope context; no Level 3 p95 filter                                  |
|Customer behavior and counterfactual vehicle-km |Exploratory respondent-level current footprint and counterfactual v2                        |
|Pickup area coverage                            |Exploratory first pass                                                                      |
|Emissions                                       |First-pass arithmetic; not final emissions                                                  |
|Statistical modeling                            |Current Level 3 P0-P4 checkpoint implemented; older H-A1/central models retained as lineage |
|Sensitivity and validation                      |Operational checks implemented; predictive and source-system validation incomplete          |

# Carry-Forward Findings

## Operational Efficiency

The current operational baseline uses Level 3 continuous Pickup-to-Return home records and scope-matched CCNY references. In both selected comparisons, observed aggregate route km per verified delivery is lower for CCNY than for home delivery.

- Full Oslo/pilot Level 3: 4.347 km per delivery for CCNY and 7.065 for home delivery; P3 ratio 0.904 (95% route-robust CI 0.795 to 1.029).
- Central 7 / 3 km Level 3: 3.840 km per delivery for CCNY and 7.508 for home delivery; P3 ratio 0.681 (0.517 to 0.896).

Observed arithmetic is primary; P3 is supporting adjusted evidence. The full-scope P3 interval includes one, while the central P3 interval remains below one. Both comparisons are selected, origin-unmatched, observational, and subject to unresolved source and CCNY route-pattern uncertainty.

The central audit demonstrates that `RouteActualDistance` may describe a fuller or unknown-scope route than the supplied visible completed-delivery denominator. Because the same home-delivery source files feed the historical full and payload-harmonized views, those broad results remain recorded-file context until IKEA confirms the export and distance semantics.

## Historical Payload-Harmonized Context

The same direction holds after restricting the comparison to the `ccny_p95` service envelope. This is an eligibility-style upper payload restriction, not proof that the remaining mode-specific payload distributions have common support or are balanced.

- Payload-harmonized scope: CCNY has 4.45 route km per delivery across 1991 retained deliveries.
- Payload-harmonized home delivery has 16.01 route km per delivery across 8078 retained deliveries.
- On this aggregate measure, home delivery is 3.60 times higher than CCNY.

Within this service-envelope scope, the CCNY delivery-row weight distribution has a mean of 24.5 kg and a median of 13.5 kg. About 40.9% of non-missing delivery rows weigh at most 10 kg, 53.2% at most 15 kg, and 25.4% exceed 30 kg. The mean is therefore raised by a substantial right tail; it is not a route-total average or the weight of a typical delivery. These data also cannot determine active-transport suitability from weight alone, because volume, package shape/count, pickup distance, physical ability, and transport aids matter. The unit is a harmonized shipment/delivery comparison row, not necessarily one unique customer order.

The descriptive comparison is not causal. The current H-A1 v2 checkpoint adjusts the route-km association for average weight and volume while keeping the delivery-weighted KPI as its target scale. Full interpretation and source-distance sensitivity results are maintained in the living report and H-A1 v2 checkpoint notes.

The secondary route-size decomposition models route distance across the shared 1–19 deliveries-per-route range. Its route-robust joint mode-by-flexible-count test gives `p = 3.98e-05`. This supports different associational route-size curves, but the high-count home-delivery shape is sensitive to recorded distances above 500 km and requires source verification. Pattern-aware uncertainty for the 17 recurring CCNY distance patterns is still pending, so the narrow p-value is not publication-level evidence. The model is not a causal effect of adding deliveries.

The central home-delivery route audit changes the status of the earlier cleaned central model. Only 176 of 495 records contain stop 1, 53 contain the complete numbered sequence from 1 through the visible maximum, and 48 can be certified as continuous Pickup-to-Return records. An incomplete record cannot establish that every route stop is inside the central catchment, and its recorded route distance may not correspond to its visible completed-delivery denominator. The former cleaned central P0-P4 and R1 results are therefore retained as recorded-file sensitivities rather than the preferred internally valid central analysis.

The current Level 3 models now use the visible-position denominator throughout. In the central comparison, 48 home routes / 347 verified deliveries are compared with 204 CCNY routes / 2025 deliveries. Observed aggregate intensity is 7.508 km per home delivery versus 3.840 for CCNY. Payload-adjusted P3 standardizes to 5.894 versus 4.011 and gives a CCNY/home ratio of 0.681 (95% route-robust CI 0.517 to 0.896). The full-scope Level 3 P3 ratio is 0.904 (0.795 to 1.029). These remain selected, origin-unmatched associations; the earlier 345-delivery strict-model files are retained as historical audit outputs.

A three-level StopNumber sensitivity now makes the denominator uncertainty explicit. In the central visible-stop scope, L1 gives 20.98 km per visible numbered completed Delivery position. L2 assumes every unexplained position before the final Return is a completed delivery after subtracting visible pickups, returns, breaks, charging events, and non-completed deliveries; this deliberately home-favourable bound gives 10.87. L3, the strict continuous-record subset, gives 7.51. The full Oslo/pilot L3 extension gives 7.07 for home delivery versus 4.35 for CCNY. The current Level 3 P0-P4 models use the same visible completed-position N as these L3 descriptive rows, including completed positions without shipment IDs. L2 is a bound, not a corrected delivery count, and L3 remains selected; neither resolves the geography of absent stops.


Table: Current Level 3 observed and payload-adjusted route-efficiency results

|Scope                                                       | CCNY routes| Home routes| CCNY deliveries| Home deliveries| Observed CCNY km/delivery| Observed home km/delivery| P3 adjusted CCNY km/delivery| P3 adjusted home km/delivery| P3 CCNY/home ratio| P3 CI low| P3 CI high| P4 week-adjusted ratio|
|:-----------------------------------------------------------|-----------:|-----------:|---------------:|---------------:|-------------------------:|-------------------------:|----------------------------:|----------------------------:|------------------:|---------:|----------:|----------------------:|
|Full Oslo/pilot Level 3 home versus full CCNY reference     |         270|         487|            2262|            4595|                     4.347|                     7.065|                        5.699|                        6.304|              0.904|     0.795|      1.029|                  0.890|
|Central 7 / 3 km Level 3 home versus central CCNY reference |         204|          48|            2025|             347|                     3.840|                     7.508|                        4.011|                        5.894|              0.681|     0.517|      0.896|                  0.611|

The operational summary has therefore been rebuilt from one internally consistent definition. The earlier draft mixed route counts from the central sample with payload medians from a separate payload-harmonized sample, labelled total km divided by total deliveries as a median, and labelled mean deliveries per route as a median. The corrected values are:


Table: Level 3 operational summary and central CCNY reference

|Delivery mode / scope                     | Routes| Deliveries| Total km| Median route km| Aggregate km per delivery| Mean deliveries per route| Median deliveries per route| Median delivery weight (kg)| Median total route weight (kg)|
|:-----------------------------------------|------:|----------:|--------:|---------------:|-------------------------:|-------------------------:|---------------------------:|---------------------------:|------------------------------:|
|Home Delivery (Full Oslo pilot; Level 3)  |    487|       4595| 32464.88|           65.12|                      7.07|                      9.44|                           9|                       67.02|                         924.91|
|Home Delivery (Central 7 / 3 km; Level 3) |     48|        347|  2605.25|           53.12|                      7.51|                      7.23|                           6|                       76.28|                         938.29|
|CCNY (Central 7 pickup points)            |    204|       2025|  7775.20|           38.91|                      3.84|                      9.93|                           9|                       13.90|                         227.73|

For home delivery, N and payload both come from distinct visible numbered completed Delivery positions on continuous Pickup-to-Return records. Total route weight enters its median only for routes with weight recorded on every selected position. CCNY is the central reference rather than an L3 record because the source has no directly analogous home-route completeness test. The two home rows are selected subsets, and the central home comparison remains origin-unmatched (Furuset versus Billingstad for CCNY).

The corresponding route-level file is `outputs/09_statistical_analysis/home_delivery_stop_number_sensitivity/data/level3_operational_route_dataset.csv`. It contains 487 full-pilot home L3 rows, 48 central-seven / 3 km home L3 rows, and 204 central CCNY reference rows. Because the central home routes are members of the full-pilot group, `route_record_id` is the unique long-form analysis identifier.


Table: Level 3 operational service indicators with explicit coverage

|Delivery mode / scope                     |Distinct driver units | Mean weekly driver units per 100 deliveries| Distinct vehicle units| Mean weekly vehicle units per 100 deliveries| Mean deliveries per tour| Median headline load factor (%)|Load-factor routes | Vehicle minutes per delivery|Timed routes |
|:-----------------------------------------|:---------------------|-------------------------------------------:|----------------------:|--------------------------------------------:|------------------------:|-------------------------------:|:------------------|----------------------------:|:------------|
|Home Delivery (Full Oslo pilot; Level 3)  |53 observed           |                                        7.51|                     31|                                         7.20|                     9.44|                           78.78|151/487            |                        32.76|475/487      |
|Home Delivery (Central 7 / 3 km; Level 3) |22 observed           |                                       17.58|                     16|                                        18.28|                     7.23|                           84.93|16/48              |                        40.84|47/48        |
|CCNY (Central 7 reference)                |Not available         |                                          NA|                      2|                                         3.48|                     9.93|                           23.97|197/204            |                        26.01|204/204      |


Table: Eligible vehicle departures at or above 75% of assumed carrying capacity

|Delivery mode / scope                     | Capacity assumption (kg)| 75% threshold (kg)|Eligible departures | At or above threshold| Share of eligible departures (%)|
|:-----------------------------------------|------------------------:|------------------:|:-------------------|---------------------:|--------------------------------:|
|Home Delivery (Full Oslo pilot; Level 3)  |                      950|              712.5|151/487             |                    86|                            56.95|
|Home Delivery (Central 7 / 3 km; Level 3) |                      950|              712.5|16/48               |                    11|                            68.75|
|CCNY (Central 7 reference)                |                      950|              712.5|197/204             |                     8|                             4.06|


Table: Delivery-company route-window time per completed delivery

|Delivery mode / scope                     | Minutes per completed delivery|Timed routes | Timed-route coverage (%)| Deliveries on timed routes| Delivery coverage (%)|
|:-----------------------------------------|------------------------------:|:------------|------------------------:|--------------------------:|---------------------:|
|Home Delivery (Full Oslo pilot; Level 3)  |                          32.76|475/487      |                    97.54|                       4482|                 97.54|
|Home Delivery (Central 7 / 3 km; Level 3) |                          40.84|47/48        |                    97.92|                        333|                 95.97|
|CCNY (Central 7 reference)                |                          26.01|204/204      |                   100.00|                       2025|                100.00|

Full-period home driver counts are observed source IDs. CCNY driver counts are unavailable: the project information concerns two vehicles, which must not be converted into two drivers. The home KPI is the arithmetic mean across observed weeks of `100 * distinct weekly drivers / weekly completed deliveries`; it measures involvement and fragmentation, not staffing or FTE. Home headline load factor requires complete payload and exactly one visible Pickup because multiple Pickups may represent reloading waves; CCNY assumes one depot departure. Time is delivery-company route-window time with route coverage reported, not customer time or wall-clock staffing.

The vehicle KPI uses the same weekly arithmetic-mean definition. Home delivery counts distinct observed `home_VehicleName` values in each week. CCNY uses the explicit project information that two vehicles served the operation, applied as two vehicle units in each observed week; contextual vehicle labels inherited from route-distance evidence are not treated as physical vehicle IDs. This is a normalized involvement indicator, not a vehicle-concurrency or minimum-fleet model.

The analysis uses the confirmed carrying capacity of 950 kg, making the 75% threshold 712.5 kg. For each eligible departure, `load factor = complete route payload in kg / 950`; the KPI is `departures with payload >= 712.5 kg / all eligible departures`. It counts eligible departure records, not distinct physical vehicles. Home routes require complete payload and exactly one visible Pickup; complete-payload routes with multiple Pickups are excluded because total route payload may span several warehouse departures. The central-home estimate therefore has only 16/48 route-record coverage and should be presented with that denominator.

Time per delivery is calculated as `total eligible route-window minutes / completed deliveries on the same timed routes`. It is a pooled vehicle/driver-time KPI, not the unweighted mean of route-level time-per-delivery values. Home delivery uses strict first-Pickup-to-final-Return elapsed time; CCNY uses valid RouteStart-to-RouteEnd elapsed time. The result excludes customer time and must not be interpreted as staffing time or literal wall-clock time to complete one delivery.

Level 3 currently uses **no p95 payload exclusion**. The established broader `ccny_p95` route-maximum cutoffs are 224.864 kg and 1.236699 m3. Recalculated on the new 204-route central CCNY reference, the route-maximum p95 values are 234.448 kg and 1.341978 m3; individual-delivery-row p95 values are 97.108 kg and 0.494106 m3. These recalculated values are audit context only and do not change route selection.

<div class="figure">
<img src="/Users/anderskielland/Documents/CodeZero/CodeZero_Codex/outputs/09_statistical_analysis/home_delivery_stop_number_sensitivity/figures/level3_weight_overlap_by_mode.png" alt="Recorded delivery-weight overlap in the new central comparison. CCNY p95 lines are descriptive and are not applied as Level 3 filters." width="100%" />
<p class="caption">Recorded delivery-weight overlap in the new central comparison. CCNY p95 lines are descriptive and are not applied as Level 3 filters.</p>
</div>

Median individual delivery weight is 76.3 kg for central Level 3 home delivery and 13.9 kg for CCNY. The descriptive CCNY delivery-row p95 is 97.1 kg, exceeded by 39.8% of finite positive central-home delivery weights. At route-maximum grain, 62.5% of central-home route maxima exceed the descriptive CCNY route p95. This material product-mix difference is important context for stakeholders and supports payload-adjusted and overlap-restricted sensitivity results; it is not evidence that delivery mode causes product weight.

# Exploratory Findings

## Customer Behavior And Counterfactual Vehicle-Km

Counterfactual v2 compares the implemented respondent-level current CCNY footprint with a without-CCNY scenario based on respondent-level fractional allocation of the 141 survey answers. The store alternative uses the approved provisional 50/50 Billingstad/Furuset split and a 62.5% car-participation proxy; the full and central comparisons use their respective observed Level 3 home-delivery km values.

- Full Oslo/pilot: current CCNY footprint 5.83 versus without-CCNY 10.15 vehicle-km per original order-equivalent; counterfactual minus current 4.32.
- Central 7 / 3 km: current CCNY footprint 5.32 versus without-CCNY 10.26; counterfactual minus current 4.94.
- Approved one-factor without-CCNY range: 7.21 to 15.24 in full Oslo/pilot and 7.31 to 15.35 in central 7 / 3 km.

Post/parcel, other, non-car store activity, and possible non-IKEA substitution remain unquantified. Their zero entries are conservative omissions, not evidence of no transport. This is vehicle-km arithmetic only, not an emissions estimate, causal effect, or final net-impact claim. The Level 3 operational baseline and P3 are unchanged.

## Pickup Area Coverage

Pickup area coverage is currently estimated as straight-line circular catchments around pickup points, de-overlapped by grid-cell union.

For the central-7 / 3 km route-km comparison, home-delivery distance quality is assessed only among routes whose publishable postcode-centroid stops all fall inside that catchment. Of 514 central-area routes, 504 have positive distance. The area-specific high-tail review temporarily excludes 19 routes (63 deliveries) above 230.11 km from distance calculations. Two are isolated probable reporting errors; 17 are unresolved distance-scope/provenance cases rather than confirmed errors. The routes remain in non-distance and recorded-distance sensitivity analyses, and no corrected distance is imputed.

- All 10 pickup points, 1 km radius: 26.226 km2 after removing overlap.
- All 10 pickup points, 3 km radius: 132.066 km2 after removing overlap.
- Central 7 pickup points, 1 km radius: 16.793 km2 after removing overlap.
- Closest pickup-point pair: Bjølsen and Torshov, about 600 m apart.
- Pickup-point pairs with overlapping catchments: 8 at 1 km radius and 24 at 3 km radius.

This is not a walking-network service area and is not clipped to an official Oslo boundary.

# Guardrails

- No final or customer-inclusive emissions estimate has been implemented.
- No final net-impact claim should be made.
- Counterfactual v2 remains exploratory and assumption-sensitive despite stable direction across the approved one-factor scenarios.
- Statistical models estimate adjusted associations, not causal effects.
- Files under `ad_hoc/` are not authoritative analysis evidence.
- Any result used for conclusions should be generated through the numbered `R/` pipeline and lifecycle `outputs/` structure.

# Existing Decision Briefs

- `outputs/12_decision_outputs/briefs/operational_efficiency_payload_harmonized_milestone_ccny_p95.md`
- `outputs/12_decision_outputs/briefs/customer_behavior_counterfactual_vehicle_km_v2.md`

# Key Evidence Files


|File                                                                                                                      |
|:-------------------------------------------------------------------------------------------------------------------------|
|outputs/12_decision_outputs/tables/operational_efficiency_payload_harmonized_milestone_ccny_p95.csv                       |
|outputs/12_decision_outputs/tables/operational_efficiency_descriptive_summary_ccny_p95.csv                                |
|outputs/08_exploratory_analysis/customer_behavior/counterfactual_v2/tables/counterfactual_v2_level3_comparison.csv        |
|outputs/08_exploratory_analysis/customer_behavior/counterfactual_v2/tables/counterfactual_v2_components.csv               |
|outputs/08_exploratory_analysis/pickup_area_coverage/tables/ccny_pickup_area_coverage.csv                                 |
|outputs/08_exploratory_analysis/pickup_area_coverage/docs/ccny_pickup_area_coverage_notes.md                              |
|outputs/09_statistical_analysis/central7_3km_strict_record/docs/central7_3km_home_route_record_incompleteness_note.md     |
|outputs/09_statistical_analysis/home_delivery_stop_number_sensitivity/docs/home_delivery_stop_number_sensitivity_notes.md |
|outputs/09_statistical_analysis/home_delivery_stop_number_sensitivity/tables/level3_p3_reporting_summary.csv              |
|vds/decision_log.md                                                                                                       |
|vds/assumptions.yml                                                                                                       |

# Recommended Next Work

1. Draft the scientific chapter from the current evidence hierarchy: route-record validity, observed Level 3 KPI, P3 supporting association, P4 sensitivity, and explicitly exploratory supporting indicators.
2. Review the implemented questionnaire current-footprint and counterfactual v2 results before deciding whether any additional Family B descriptive analysis is chapter-relevant; keep driver/register work at its separate native grain.
3. Reconcile the incomplete home-route export and `RouteActualDistance` semantics with IKEA before upgrading broad route-efficiency claims.
4. Convert exploratory customer vehicle-km scenarios into stability checks before using them in any claim-level result.
5. Upgrade pickup-area coverage with official boundary clipping and network service areas before making access or placement claims.
6. Implement customer-inclusive emissions only after emission factors and marginal-trip rules are approved.
