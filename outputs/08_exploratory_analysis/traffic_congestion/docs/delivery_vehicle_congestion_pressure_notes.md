# Delivery-Vehicle Congestion Pressure Index

## Purpose

This first-pass exploratory index estimates delivery-vehicle traffic pressure as vehicle footprint-minutes in the central-7 comparison scope.

The calculation follows `I = sum_i(T_i * OccV_i)`, where `T_i` is delivery-company vehicle minutes for vehicle type `i` and `OccV_i` is road occupancy represented as vehicle footprint area.

## Scope

- Traffic included: delivery vehicles only.
- Traffic excluded: customer pickup cars, without-CCNY counterfactual travel, queueing, speed delay, lane capacity, and intersection effects.
- Area context X: 66.439 km2 central-7 / 3 km postcode-centroid catchment.
- Home delivery time uses the strict Pickup-to-Return estimator from the existing delivery-time diagnostic.
- CCNY time uses `ccny_RouteStart` to `ccny_RouteEnd` for routes where all pickup stops are in the central 7.

## Occupancy Assumption

- Baseline delivery van footprint: 6 m * 2.1 m = 12.6 m2.
- Compact and large van assumptions are retained as sensitivity rows.
- Vehicle dimensions are first-pass analyst assumptions and should be replaced with operator vehicle-spec data if available.

## Results

- Home delivery baseline: 887.04 m2-min per completed delivery.
- CCNY baseline: 327.77 m2-min per completed delivery.
- In square-metre-hours, home delivery is 14.78 sqm-hour per completed delivery and CCNY is 5.46 sqm-hour per completed delivery.
- Home delivery is 2.71 times higher than CCNY on the baseline delivery-vehicle pressure index.

Because both modes currently use the same delivery-van footprint assumption, the home-vs-CCNY index ratio equals the delivery-company minutes-per-delivery ratio.

## Guardrails

- This is not a network congestion model.
- It does not estimate queue formation, speed delay, lane saturation, intersection delay, or final traffic impact.
- It should not be used as a final net-impact claim.
- Customer travel is intentionally outside this first version.

## Source Outputs

- `outputs/08_exploratory_analysis/traffic_congestion/tables/delivery_vehicle_congestion_pressure_central7.csv`
- `outputs/08_exploratory_analysis/traffic_congestion/tables/vehicle_occupancy_assumptions.csv`
- `outputs/08_exploratory_analysis/traffic_congestion/tables/delivery_vehicle_congestion_pressure_comparison.csv`
- `outputs/08_exploratory_analysis/traffic_congestion/audit/unmapped_vehicle_type_audit.csv`
