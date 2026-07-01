# Vehicle Load-Factor Service-Efficiency Notes

## Purpose

This note adds a route-departure load-utilization view to the operational-efficiency analysis. It answers how heavily delivery vehicles were loaded when departing for delivery routes, using route rows as vehicle departures.

This is service-efficiency evidence only. It is not an emissions estimate and does not support a final net-impact claim.

## Definitions

- One row in the scoped operational-efficiency route table is treated as one vehicle departure.
- All vehicles are assigned the same maximum carrying capacity: 950 kg.
- `loaded_tonnes = total_weight_kg / 1000`.
- `load_factor = total_weight_kg / 950`.
- The 75% threshold is 712.5 kg.
- `load_factor_at_or_above_75pct` is true when `total_weight_kg >= 712.5`.
- `load_factor_over_capacity` is true when `total_weight_kg > 950`.

## Payload-Harmonized Scope

The existing `ccny_p95` payload-harmonized dataset removes routes whose maximum single delivery is outside CCNY common support: weight > 224.864 kg or volume > 1.236699 m3.

This is not a global removal of the largest weights. It is a route-level common-support rule using both maximum single-delivery weight and maximum single-delivery volume.

## Main Results: Full Scoped Routes

- CCNY route departures at or above 75% load factor: 8 / 270 (2.96%). Over-capacity routes: 0 / 270 (0.00%).
- Home-delivery route departures at or above 75% load factor: 1589 / 2995 (53.06%). Over-capacity routes: 682 / 2995 (22.77%).
- Mean loaded tonnes per route departure: CCNY 0.227; home delivery 0.756.

## Conservative Result Excluding Over-Capacity Routes

- CCNY route departures at or above 75% load factor: 8 / 270 (2.96%).
- Home-delivery route departures at or above 75% load factor: 907 / 2313 (39.21%).

## Payload-Harmonized Result

- Payload-harmonized `ccny_p95` over-capacity routes: CCNY 0 / 245 (0.00%); home delivery 20 / 1068 (1.87%).
- Payload-harmonized `ccny_p95` route departures at or above 75% load factor: CCNY 2 / 245 (0.82%); home delivery 232 / 1068 (21.72%).

## Why Some Routes Exceed 950 kg

Routes above 950 kg are retained in the main result because they are observed route payload totals under the shared capacity assumption. They are audited separately and excluded only in the conservative sensitivity.

- home_delivery, cumulative_route_load_over_capacity: 646 routes.
- home_delivery, single_delivery_over_capacity: 36 routes.

The audit distinguishes routes where one delivery alone exceeds 950 kg from routes where several deliveries cumulatively exceed 950 kg. It also records whether the route total matches delivery-row payload totals.

## Output Files

- `outputs/08_exploratory_analysis/tables/vehicle_load_factor_summary.csv`
- `outputs/08_exploratory_analysis/tables/vehicle_load_factor_summary_excluding_over_capacity.csv`
- `outputs/08_exploratory_analysis/tables/vehicle_load_factor_summary_payload_harmonized_ccny_p95.csv`
- `outputs/07_analysis_ready/audit/operational_efficiency/vehicle_load_factor_over_capacity_audit.csv`
