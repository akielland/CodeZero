# CCNY Area Benchmark: Methodology, Values, And Cautious Interpretation

## Purpose

This note explains the current area-normalized CCNY benchmark in plain language. The analysis combines operational route data, pickup-point geography, home-delivery postcode geography, customer survey evidence, and first-pass customer pickup car-km assumptions.

The output is exploratory decision support. It helps compare CCNY and home delivery within the same pickup-area footprints, but it is not an emissions estimate, not a causal model, and not a final net-impact claim.

## Data Sources Used

- CCNY operational route data: route counts, completed delivery rows, unique orders, and route kilometres.
- CCNY pickup-point geography: the 10 pickup-point coordinates and the central-7 grouping.
- Home-delivery operational route data: route counts, completed delivery rows, postcodes, and route kilometres.
- Kartverket/Geonorge postcode polygons: public postcode-level representative points for filtering home-delivery routes without publishing home addresses.
- Customer survey time-plus-mode table: support for 1 km, 3 km, and `above_3km` pickup-distance interpretation.
- Existing customer pickup car-km assumptions: low, baseline, and high car-share and roundtrip-distance scenarios.

No generated benchmark output contains raw home addresses, customer names, order IDs, shipment IDs, exact home coordinates, or address-level geocoding strings.

## What The Main Area Benchmark Does

The main table `ccny_home_delivery_area_normalized_summary.csv` is route-only. It compares IKEA route kilometres and deliveries against the same de-overlapped pickup catchment area.

The current catchment definitions are:

- all 10 pickup points, 1 km radius
- all 10 pickup points, 3 km radius
- central 7 pickup points, 1 km radius
- central 7 pickup points, 3 km radius

For CCNY, all-10 rows use all observed CCNY routes. Central-7 rows include only routes where all CCNY pickup stops are in the central 7. Mixed central/excluded routes are audited and not partially allocated.

- Central-7 CCNY retained routes: 204 routes and 2,025 completed delivery rows.
- Mixed central/excluded CCNY routes excluded from the central-7 headline row: 13 routes, 107 deliveries, and 511.446 route km.
- Fully excluded pickup-point routes outside central 7: 53 routes, 130 deliveries, and 1546.862 route km.

For home delivery, routes are filtered with publishable postcode-polygon centroids. The primary rule includes only routes where all classified stop-proxy postcodes are inside the selected CCNY catchment. Mixed inside/outside routes are audit/sensitivity context, not the headline comparison.

## Key Route-Only Values

- All 10, 1 km: CCNY has 4.347 route km per delivery; filtered home delivery has 42.811.
- All 10, 3 km: CCNY has 4.347 route km per delivery; filtered home delivery has 21.629.
- Central 7, 1 km: CCNY has 3.840 route km per delivery; filtered home delivery has 41.060.
- All 10, 1 km area-normalized route km: CCNY has 374.952 route km per km2; filtered home delivery has 568.069.
- Central 7, 1 km area-normalized route km: CCNY has 463.002 route km per km2; filtered home delivery has 726.188.

These values support the same broad operational pattern as earlier work: CCNY uses substantially fewer route kilometres per delivery than comparable filtered home-delivery routes. Area normalization does not remove that pattern.

## Customer Pickup Car-Km Sensitivity

The route-only benchmark does not include customers travelling to collect from CCNY. Because this matters, the pipeline writes a separate table, `ccny_customer_pickup_vehicle_km_area_sensitivity.csv`.

This sensitivity uses unique orders to estimate customer pickup car trips, because customer pickup travel is order/customer-facing. It also keeps completed delivery rows as the area-benchmark delivery denominator, so both grains are visible.

## Raw Data To Final Values: Calculation Lineage

The customer pickup car-km sensitivity is built from aggregate operational route data, cleaned survey fields, driver-observation reconciliation, and explicit assumption-decision tables. It does not use respondent-level addresses or exact customer coordinates.

| Source dataset or table | Raw field or survey variable | Original survey question text where relevant | Cleaned or derived field | Calculation role | Final output column affected |
|---|---|---|---|---|---|
| `operational_efficiency_routes.csv` / route summaries | route identifiers, delivery rows, unique orders, route distance | Not survey data | `route_count`, `completed_delivery_count`, `unique_order_count`, `ikea_route_km` | Observed CCNY route numerator and denominators | `route_count`, `completed_delivery_count`, `unique_order_count`, `ikea_route_km` |
| `ccny_pickup_area_coverage.csv` | pickup-point coordinates and 25 m catchment grid | Not survey data | de-overlapped straight-line catchment area | Shared area denominator | `covered_area_km2`, `total_vehicle_km_per_km2`, `total_vehicle_km_per_30000m2` |
| Customer survey via `customer_survey_respondent_themes.csv` | `var101` checkbox group | Da du skulle hente varene dine, hvilke(t) transportmiddel ble brukt for å komme til hentestedet? Sett flere kryss hvis du brukte mer enn ett transportmiddel | `pickup_used_fossil_car`, `pickup_used_electric_car`, `pickup_used_any_car`, public transport, bicycle, and walk flags | Defines pickup mode evidence and car-mode subset | `customer_pickup_car_share_pct`, `above3_car_respondent_count` |
| Customer survey via `customer_survey_respondent_themes.csv` | `var109` | Kan du anslå omtrent reisetid til hentestedet? | `pickup_travel_time` | Combined with mode speed and circuity to classify straight-line-equivalent radius support | `above3_tail_sensitivity`, `above3_car_share_basis` |
| Customer survey via `customer_survey_respondent_themes.csv` | `var86` | Var hentingen en egen tur eller kombinert tur med andre ærend? | `pickup_trip_type`, `own_trip_share`, `combined_trip_share` | Determines how much customer travel is marginal rather than part of another trip | `effective_marginal_trip_factor` |
| Customer survey via `customer_survey_respondent_themes.csv` | `var88` | Du svarte at du kombinerte turen med andre ærend Hvor mye lengre ble reisen din for å hente bestillingen, sammenlignet med reisen du ville hatt uten stopp ved hentestedet? | `combined_trip_extra_time` | Separates combined trips with no extra travel from combined trips with extra travel | `effective_marginal_trip_factor` |
| `customer_travel_assumption_review.csv` | survey and driver-observation reconciliation | Not a survey question; derived review table | `pickup_any_car_share`, low/baseline/high car-share inputs | Supplies low, baseline, and high car-share assumptions | `customer_pickup_car_share_pct` |
| `customer_travel_assumption_decisions.csv` | `d_pickup_car_roundtrip`, `marginal_trip_factor_own_trip`, `marginal_trip_factor_combined_no_extra`, `marginal_trip_factor_combined_extra_time` | Not survey data; explicit assumption decisions | pickup car roundtrip range and marginal-trip allocation factors | Supplies distance and allocation assumptions | `customer_pickup_car_roundtrip_km`, `effective_marginal_trip_factor` |
| `ccny_customer_pickup_vehicle_km_first_pass.csv` | low, baseline, high scenario rows | Not survey data; generated first-pass scenario table | scenario inputs reused by area benchmark | Carries reviewed customer car-km assumptions into the area table | `customer_car_scenario`, `customer_pickup_car_km`, `total_vehicle_km` |
| `survey_pickup_time_mode_radius_support.csv` | mode plus travel-time groups | Derived from `var101` and `var109` | `straight_line_equivalent_radius_category`, `estimated_path_distance_midpoint_km` | Builds the above-3km car tail scenario | `above3_tail_sensitivity`, `above3_car_respondent_count` |

## Customer Pickup Car-Km Scenario Arithmetic

The same arithmetic is used for all customer-car scenarios in `ccny_customer_pickup_vehicle_km_area_sensitivity.csv`:

```text
customer_pickup_car_trips = unique_order_count * customer_pickup_car_share_pct / 100
customer_pickup_car_km = customer_pickup_car_trips * customer_pickup_car_roundtrip_km * effective_marginal_trip_factor
total_vehicle_km = ikea_route_km + customer_pickup_car_km
total_vehicle_km_per_completed_delivery = total_vehicle_km / completed_delivery_count
total_vehicle_km_per_km2 = total_vehicle_km / covered_area_km2
```

`effective_marginal_trip_factor` adjusts for whether a pickup trip was a separate customer journey or part of another journey. In the current first-pass assumptions, own pickup trips count as 1, combined trips with no extra time count as 0, and combined trips with extra time count as 0.5. The resulting aggregate factor is inherited from `ccny_customer_pickup_vehicle_km_first_pass.csv`.

The original `low`, `baseline`, and `high` rows use manual first-pass `1/3/6 km` roundtrip assumptions from `customer_travel_assumption_decisions.csv`. Those rows are kept unchanged for audit continuity.

The `catchment_average_distance_sensitivity` row is added as a safer area-linked sensitivity. It does not replace the manual `1/3/6 km` assumptions. It derives the customer pickup car roundtrip distance from the selected catchment radius:

```text
average one-way straight-line distance inside circle = 2/3 * catchment_radius
catchment-derived car roundtrip path distance = 2 * average one-way straight-line distance * car_circuity_factor
car_circuity_factor = 1.35
```

- For a 1 km radius: `2 * (2/3 * 1) * 1.35 = 1.8 km` roundtrip.
- For a 3 km radius: `2 * (2/3 * 3) * 1.35 = 5.4 km` roundtrip.

This catchment-derived row assumes customers are roughly distributed inside the circular pickup catchment. It is still exploratory because the catchments are straight-line circles, not routed street-network service areas.

| Scenario | Calculation meaning |
|---|---|
| `route_only` | Adds no customer pickup car-km. `customer_pickup_car_share_pct = 0`, `customer_pickup_car_roundtrip_km = 0`, and `total_vehicle_km = ikea_route_km`. |
| `low` | Uses low customer-car assumptions: 19.1% pickup car share and 1.0 km roundtrip pickup distance. |
| `baseline` | Uses the midpoint/default customer-car assumptions: 23.4% pickup car share and 3.0 km roundtrip pickup distance. |
| `catchment_average_distance_sensitivity` | Uses the baseline customer-car share and marginal-trip factor, but derives roundtrip distance from the selected radius: 1.8 km for 1 km catchments and 5.4 km for 3 km catchments. |
| `high` | Uses high customer-car assumptions: 27.7% pickup car share and 6.0 km roundtrip pickup distance. |
| `above3_tail_sensitivity` | Uses survey car-mode rows classified as `above_3km`: 15 respondents, 10.714% of answered time-plus-mode rows, and 13.222 km roundtrip path-distance proxy. It is a tail sensitivity, not a new catchment radius. |

## Worked Example: All 10 Pickup Points, 1 Km, Baseline

- Inputs: 2,253 unique orders, 23.4% pickup car share, 3.0 km roundtrip, and effective marginal-trip factor 0.787750.
- Customer pickup car trips: 2,253 * 23.4% = 527.202 car pickup trips.
- Customer pickup car-km: 527.202 * 3.0 * 0.787750 = 1245.910 vehicle-km.
- Total vehicle-km: 9833.503 IKEA route-km + 1245.910 customer pickup car-km = 11079.413 vehicle-km.
- Per completed delivery: 11079.413 / 2,262 = 4.898 vehicle-km per completed delivery.
- Per covered km2: 11079.413 / 26.226 = 422.459 vehicle-km per covered km2.

- All 10, 1 km route-only: 4.347 vehicle km per completed delivery.
- All 10, 1 km baseline customer-car sensitivity: 4.898 vehicle km per completed delivery.
- All 10, 1 km `above3_tail_sensitivity`: 5.459 vehicle km per completed delivery.
- Central 7, 1 km route-only: 3.840 vehicle km per completed delivery.
- Central 7, 1 km baseline customer-car sensitivity: 4.390 vehicle km per completed delivery.
- Central 7, 1 km `above3_tail_sensitivity`: 4.951 vehicle km per completed delivery.

The `above3_tail_sensitivity` is deliberately not a new headline radius. It uses survey car-mode rows classified as `above_3km` after the time-plus-mode and circuity adjustment. In the current table, it is based on 15 car-mode above-3km respondents.

## Interpretation

- The strongest current comparison remains route-only CCNY versus filtered home delivery, because both sides use observed operational route kilometres.
- Customer pickup car-km increases CCNY vehicle-km, but in the current sensitivity rows it does not erase the route-km-per-delivery advantage relative to filtered home delivery.
- The 1 km radius remains the conservative/local catchment. The 3 km radius remains an extended-access sensitivity. The `above_3km` survey evidence should be treated as tail risk and uncertainty around customer access, not as proof that the service area should be expanded to 5 km.
- Central-7 results are now cleaner than earlier drafts because the CCNY numerator is filtered to central-7 routes instead of dividing all-10 operations by central-7 area.
- Area-normalized values are useful for comparison across contexts, but they are sensitive to the straight-line catchment assumption and the lack of Oslo-boundary clipping.

## Main Caveats

- Pickup catchments are straight-line circles, not walking-network or driving-network service areas.
- Catchments are not clipped to an official Oslo boundary.
- Home-delivery geography uses postcode-polygon centroids, not exact home locations.
- Customer pickup car-km uses survey and scenario assumptions, not observed respondent-level routes from home to pickup point.
- Public transport, walking, cycling, and combined-trip behavior are simplified in the vehicle-km sensitivity.
- No emissions factors are applied, so none of these outputs should be described as emissions reductions.

## Current Practical Conclusion

The area-normalized benchmark strengthens the descriptive finding that CCNY is operationally route-km efficient relative to filtered home delivery in the Oslo/pilot scope. The customer pickup car-km sensitivity is important because CCNY transfers some movement from IKEA vans to customers, especially car users and above-3km tail cases. Under the current assumptions, that added customer car-km raises CCNY vehicle-km but does not overturn the broad route-efficiency pattern.

The result should be presented as exploratory evidence with transparent assumptions, not as a final net-impact or emissions claim.
