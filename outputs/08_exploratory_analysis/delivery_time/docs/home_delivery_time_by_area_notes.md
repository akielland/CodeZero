# Home Delivery Time Per Delivery In Central-7 3 km Area

## Purpose

This exploratory summary estimates home-delivery time per completed delivery inside the same central-7, 3 km postcode-centroid catchment used in the CCNY pickup-area benchmark.

## Area Filter

- Pickup point group: `central_7_pickup_points`.
- Catchment radius: `3000` metres.
- Geography track: `publishable_postcode_centroid_first_pass`.
- Route inclusion rule: `all_stops_inside_selected_catchment`.
- Operational scope: `full_oslo_pilot_scope`.

The route inclusion rule means every classified postcode-centroid stop proxy on the home-delivery route must fall inside the selected central-7, 3 km pickup catchment. Mixed inside/outside routes remain excluded from the primary estimate because route time cannot be cleanly split across only the inside-area stops.

The area route and delivery denominator uses the operational-efficiency route table so it reconciles to the existing pickup-area benchmark. The strict-time delivery count and aggregate minutes-per-delivery calculation use the route-time diagnostic `completed_delivery_count`, matching the Pickup-to-Return diagnostic grain.

## Analysis Logic In Plain Language

The analysis has two filters. The first filter defines the geography. It keeps only home-delivery routes where all classified stop proxies are inside the selected central-7, 3 km area. This gives the area denominator: the routes and deliveries that belong to the same area definition used in the CCNY pickup-area benchmark.

The second filter defines which of those area routes have trustworthy time evidence. A route is used for the primary time estimate only if the Pickup-to-Return timestamps pass the strict checks. This means the time rate is estimated from a subset of the area routes, not from every route in the area.

In this run, the area filter keeps 514 route records and 2589 completed deliveries. The strict time filter keeps 177 of those route records and 771 completed deliveries. That is 34.4% of the selected area route records.

The strict-time subset is used because it gives better control over route duration. The result is therefore an estimate from the observed routes with reliable timestamps, applied to the full observed area demand. It should be read as an exploratory estimate for home deliveries inside this area, not as a measurement of every area route.

The area filter is what makes the estimate more comparable to another pilot or experiment: both sides must use the same type of area definition, the same all-stops-inside rule, and the same meaning of time.

## Time Needed For D Deliveries In X km2

The stakeholder value estimates vehicle/driver time, not wall-clock completion time. The formula is `estimated_vehicle_minutes = aggregate_minutes_per_completed_delivery * D`.

For this observed area, `X = 66.439` km2 and the displayed default uses `D = 2589` completed deliveries, the full area delivery denominator.

- Delivery density for the default D/X value: 38.97 completed deliveries per km2.
- Estimated vehicle/driver time for default D: 182265.3 minutes, or 3037.8 driver-hours.
- Strict-time evidence base: 177 routes and 771 completed deliveries.
- Observed route/vehicle context: 514 area route records and 37 unique vehicle names before time filtering; 22 unique vehicle names among strict-time routes.

`X` describes the area and delivery density. It does not independently change the estimated time unless a routing model explicitly estimates how geography or density changes route duration. Calendar completion time would require a separate vehicle-parallelism assumption, for example `clock_hours = driver_hours / number_of_parallel_vehicles`.

## Time Filter

The primary time metric uses strict Pickup-to-Return routes only. A route must have a valid positive Pickup-to-Return pair and pass the first-pass checks that Return is final by stop number and timestamp, Return is not before the last delivery timestamp, and elapsed time is not over 12 hours.

## Result

- Area routes before time filtering: 514.
- Area deliveries before time filtering: 2589.
- Routes with strict Pickup-to-Return time: 177.
- Strict-time route coverage share: 34.4%.
- Completed deliveries on strict-time routes: 771.
- Total strict Pickup-to-Return minutes: 54278.3.
- Aggregate minutes per completed delivery: 70.4.
- Median route minutes per completed delivery: 101.04.
- Median route elapsed minutes: 315.7.

## Diagnostic Context

- Valid but not strict Pickup-to-Return routes: 4.
- Routes missing Pickup or Return evidence: 333.
- Routes with multiple Pickup timestamps: 106.
- Routes where Return is not final by stop number or timestamp: 298.
- Routes over 12 hours: 1.

## Reconciliation

- Route count reconciles to pickup-area benchmark: TRUE.
- Delivery count reconciles to pickup-area benchmark: TRUE.

## Guardrails

- This remains exploratory and home-delivery-only.
- This does not estimate CCNY delivery time yet.
- This does not support emissions or final net-impact claims.
- Route-level audit outputs avoid raw addresses and exact coordinates.
