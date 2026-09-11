# Home-Delivery StopNumber Three-Level Sensitivity

## Analytical Question

Can home-delivery route efficiency be better understood by comparing the delivered visible completed-delivery denominator, a StopNumber-based optimistic bound, and a strict continuous-record subset? Yes, provided the three levels are not treated as equally verified estimates.

## The Three Levels

1. **L1 — broad visible N:** recorded distance divided by visible completed Delivery rows. This retains the largest sample but has the weakest numerator-denominator alignment.
2. **L2 — terminal-Return bound:** for routes whose final visible numbered stop is Return, potential delivery stops equal the last Return StopNumber minus distinct visible Pickup, Return, Break, and Charging positions. For comparison with completed deliveries, the preferred bound additionally subtracts visible failed, canceled, or otherwise non-completed Delivery positions. Every remaining unexplained position is assumed to be a completed delivery. This is deliberately optimistic for home delivery and is not an imputed truth.
3. **L3 — strict continuous records:** numbering starts at 1 and is continuous through the final Return, with Pickup and Return visible. N remains the observed completed-delivery count. This gives the strongest alignment but the most selected sample.

## Why the Off-by-One Is Not Added

When StopNumber begins at 1, a final Return numbered k represents k numbered positions (1 through k). Therefore the proposed count is k minus the number of known non-delivery positions; no +1 is added. Distinct positions, rather than rows, are subtracted.

## Central 7 / 3 km Results

- CCNY reference: 3.840 km per visible completed delivery.
- L1 broad home records: 20.977 km per visible numbered completed Delivery position across 485 positive-distance routes.
- The existing analysis-table denominator gives 21.054 on the same routes. The small difference occurs because some visible completed Delivery positions lack shipment IDs and were not retained in the primary shipment table.
- On the same 215 terminal-Return-eligible home routes, the visible denominator gives 18.743 km per visible numbered completed Delivery position.
- The user's potential-delivery-stop formula gives 10.141 km per potential delivery stop.
- The completed-delivery-compatible optimistic bound gives 10.874 km per potentially completed delivery (home/CCNY ratio 2.832).
- L3 strict continuous home records: 7.508 km per visible numbered completed Delivery position across 48 routes (home/CCNY ratio 1.955).
- For comparison, the existing strict model's analysis-table denominator gives 7.551 on those routes.
- Across the central audit, 7 routes have a visible completed-position count different from the primary analysis-table count; the source contains 9 additional visible completed positions. Within the positive-distance strict subset, 2 routes contain 2 such additional positions.

The central comparison is informative because even the deliberately home-favourable L2 completed-delivery bound remains above the CCNY reference. It does not prove that the missing positions were deliveries, nor that their geography was central.

## Full Oslo/Pilot Strict-Record Extension

Applying L3 to all in-pilot-scope route records retains 487 positive-distance home routes and gives 7.065 km per visible numbered completed Delivery position, versus 4.347 for CCNY (home/CCNY ratio 1.625).
The full-scope route audit contains 2995 home records; 493 pass the strict sequence rule before positive-distance screening. The previously approved 19 central distance exclusions remain in the audit and are not used in distance summaries.
The full audit contains 22 routes where visible completed-position count differs from the primary analysis-table count and 26 additional visible completed positions in total.

## What This Comparison Does and Does Not Establish

- It shows how much the home result depends on an incomplete visible denominator.
- The matched L2 visible row separates route selection from denominator reconstruction.
- L2 is a bound/scenario, not a corrected dataset. Missing positions can be non-delivery work, and their completion status and geography are unknown.
- L3 is the preferred internal-alignment analysis but remains selected; route origin and other operating conditions differ from CCNY.
- The central geography remains based on visible geocodable deliveries. L2 cannot prove that missing positions were inside the 3 km area.
- The full-scope L2 population still contains 1 unverified recorded distance(s) above 500 km. It should remain a sensitivity until a full-scope distance audit is completed.
- None of the three levels resolves whether RouteActualDistance includes depot access, multiple loading waves, absent deliveries, or other driver work.

## Corrected Level 3 Operational Summary

The table `tables/level3_operational_summary.csv` recalculates route, delivery, distance, and payload metrics on one internally consistent definition. It labels total route km divided by total deliveries as aggregate km per delivery and reports mean and median deliveries per route separately. Home payload uses weights on the same visible numbered completed Delivery positions used for N, and route-total weight medians require complete position weights; CCNY is a central reference rather than an L3 record because the source-specific completeness test has no direct analogue.

## Observed Level 3 KPI and P3 Status

P0-P4 have now been fitted canonically to the latest Level 3 delivery denominator for three deliberately separated comparisons. Home delivery is restricted to verified continuous Pickup-to-Return records. CCNY is a reference population and does not have a directly analogous home StopNumber completeness test.

| Scope | Mode | Routes | Deliveries | Observed km/delivery | P3 adjusted km/delivery |
|---|---|---:|---:|---:|---:|
| Primary: central 7 / 3 km | CCNY | 204 | 2025 | 3.840 | 4.011 |
| Primary: central 7 / 3 km | Home | 48 | 347 | 7.508 | 5.894 |
| Benchmark: central 7 / full Oslo home | CCNY | 204 | 2025 | 3.840 | 5.090 |
| Benchmark: central 7 / full Oslo home | Home | 487 | 4595 | 7.065 | 6.355 |
| Historical: all 10 / full Oslo home | CCNY | 270 | 2262 | 4.347 | 5.699 |
| Historical: all 10 / full Oslo home | Home | 487 | 4595 | 7.065 | 6.304 |

| Scope | P3 CCNY/home ratio | 95% robust CI | P3 p-value | P4 week-adjusted ratio |
|---|---:|---:|---:|---:|
| Primary: central 7 / 3 km | 0.681 | 0.517-0.896 | 0.006 | 0.611 |
| Benchmark: central 7 / full Oslo home | 0.801 | 0.702-0.914 | 0.001 | 0.789 |
| Historical: all 10 / full Oslo home | 0.904 | 0.795-1.029 | 0.126 | 0.890 |

The primary central comparison estimates 31.9% lower standardized CCNY km per delivery (p = 0.006). The Oslo-wide benchmark retains the central-seven CCNY network but broadens home delivery to the full Level 3 population; P3 estimates 19.9% lower standardized CCNY km per delivery (p = 0.001). The historical all-ten-site comparison attenuates to 9.6% lower and its robust interval includes one (p = 0.126).
Recorded weight/volume position coverage is 99.1% for central home, 97.7% for full-scope home, and approximately 99.6% for CCNY. Every selected route has a finite route-average payload control, but not every delivery position has recorded payload.
The observed values are total route kilometres divided by completed deliveries and remain the primary auditable stakeholder KPI. P0 reproduces their CCNY/home ratio.
P3 adds route-average delivery weight and volume and is the preferred adjusted association within each stated Level 3 comparison. Its standardized km-per-delivery values are model-derived comparisons over the pooled delivery-weighted payload distribution; they do not replace the kilometres actually observed. Because that pooled distribution changes by scope, standardized mode means should not be compared across scopes even when the underlying central CCNY routes are the same.
The 3 km restriction defines the primary home-delivery comparison area; it is not a claim that central pickup-point users live within 3 km. The Oslo-wide benchmark therefore answers a useful broader question, but its destination geography is deliberately unmatched and P3 does not adjust for geography, depot, density, travel mode, or customer selection.
P4 adds calendar-week fixed effects as a sensitivity. All intervals use route-level HC1 sandwich uncertainty with delivery-count analysis weights. These models remain selected, origin-unmatched, observational associations and must not be interpreted causally.
The three results are nested contrasts that reuse the same central CCNY routes and/or the same home routes; they are not independent replications. The all-ten-site result is retained as historical pilot context because the three edge sites were terminated and their customer areas can cross Oslo's boundary.
The earlier strict-record P3 files based on 345 central home deliveries are retained as historical audit outputs. For current reporting use `tables/level3_p3_reporting_summary.csv`, which uses all 347 verified central Level 3 delivery positions and the 4,595 verified full-scope positions.

## Route-Level Level 3 Analysis Dataset

The file `data/level3_operational_route_dataset.csv` is the reusable route-level analysis dataset. It contains 487 full-pilot home Level 3 rows, 48 central-seven / 3 km home Level 3 rows, and 204 central CCNY reference rows. The 48 central home routes also occur in the full-pilot group, so `route_record_id`, not `route_key`, is unique across the long-form file.
The route file carries the Level 3 delivery denominator, distance, payload completeness, visible Pickup count, observed home driver IDs, the CCNY driver-data-unavailable label, vehicle metadata, load-factor eligibility, and route-time eligibility. Missing time or payload is retained and flagged rather than silently deleting the route.

## Payload P95 Context

Level 3 currently applies no p95 weight or volume exclusion. The established broader `ccny_p95` route-maximum thresholds are 224.864 kg and 1.236699 m3. Recalculated on the 204-route Level 3 central CCNY reference, the route-maximum p95 values are 234.448 kg and 1.341978 m3. At individual-delivery-row grain they are 97.108 kg and 0.494106 m3. The delivery-row percentiles are descriptive and are not equivalent to a route-maximum eligibility rule. See `audit/level3_payload_p95_context.csv`.

## Level 3 Weight Overlap

At individual-delivery grain, median recorded weight is 76.28 kg for central Level 3 home delivery and 13.90 kg for the central CCNY reference. The descriptive central CCNY p95 is 97.11 kg; 39.8% of finite positive home-delivery weights exceed it.
At route-maximum grain, median maximum single-delivery weight is 371.85 kg for central home and 73.40 kg for CCNY. The CCNY p95 is 234.45 kg, exceeded by 62.5% of central home route maxima.
These descriptive differences show that the observed product mix is not balanced between modes and therefore supports payload-adjusted and overlap-restricted sensitivity analyses. They do not show that delivery mode causes product weight. Level 3 continues to apply no p95 payload exclusion. See `tables/level3_weight_overlap_summary.csv`, `data/level3_weight_overlap_plot_data.csv`, and `figures/level3_weight_overlap_by_mode.png`.

## Vehicle Departures At Or Above 75% Load Factor

Using the confirmed 950 kg carrying capacity (75% = 712.5 kg), 86 of 151 eligible full-pilot home departures (56.95%), 11 of 16 eligible central home departures (68.75%), and 8 of 197 eligible central CCNY departures (4.06%) meet the threshold.
For each eligible departure, load factor equals complete route payload in kg divided by 950. The KPI is the number with payload at least 712.5 kg divided by all eligible departure records.
The denominator is eligible departure records, not distinct physical vehicles. Home records require complete payload and exactly one visible Pickup; CCNY requires complete payload and assumes one depot departure. The analysis uses the confirmed 950 kg carrying capacity throughout. See `tables/level3_load_factor_75pct_summary.csv`.

## Delivery-Company Time Per Completed Delivery

The pooled Level 3 result is 32.76 delivery-company vehicle/driver minutes per completed delivery for full-pilot home delivery, 40.84 for central-seven / 3 km home delivery, and 26.01 for the central CCNY reference.
The KPI equals total eligible route-window minutes divided by completed deliveries on the same timed routes. It is not the unweighted mean of route-level ratios.
Timed-route coverage is 475/487 for full-pilot home, 47/48 for central home, and 204/204 for CCNY. Delivery coverage is 97.54%, 95.97%, and 100.00%, respectively.
Home time is strict first-Pickup-to-final-Return elapsed time; CCNY time is valid RouteStart-to-RouteEnd elapsed time. The metric is delivery-company route-window time, not customer time, staffing time, or literal wall-clock time to complete one delivery. See `tables/level3_time_per_delivery_summary.csv`.

## Further Operational Metrics

The file `tables/level3_operational_service_summary.csv` reports driver involvement, vehicle involvement, deliveries per tour, load factor, and delivery-company minutes per delivery for the three analysis groups. `tables/level3_driver_week_summary.csv` is the weekly driver audit behind the arithmetic mean of the weekly per-100-delivery ratios; the pooled ratio is retained as a diagnostic. `tables/level3_vehicle_week_summary.csv` provides the analogous weekly vehicle audit.
For home delivery, the headline load factor is limited to complete-payload records with exactly one visible Pickup because multiple Pickup positions can represent reloading waves; route-total payload divided by 950 kg on multi-pickup routes is retained only as arithmetic sensitivity. CCNY assumes one depot departure.
Home time uses strict first-Pickup-to-final-Return elapsed time; CCNY uses RouteStart-to- RouteEnd. Both are vehicle/driver route-window measures, exclude customer time, and are reported with route and delivery coverage. CCNY driver metrics are unavailable because two vehicles is not a driver count. Home driver-week units measure involvement and fragmentation, not staffing, payroll FTE, or concurrent drivers. The vehicle KPI uses observed home VehicleName values and an explicit two-vehicle-per-observed-week CCNY assumption; it is not a minimum-fleet or concurrency estimate.

## Recommended Reporting

Report L1 as the delivered-file calculation, L2 as a deliberately optimistic bound, and L3 as the strongest internal-validity subset. Show all three together, but do not average them or present L2 as the true number of deliveries.
