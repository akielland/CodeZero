# Operational Efficiency Output Guide

## Use These First

- `ccny_delivery_master.csv`: one row per real pure-CCNY delivery row. Use this when analysing orders, shipments, load, status, row-level tags, or membership in the same route.
  - Current rows: 2302
- `ccny_route_summary.csv`: one row per pure-CCNY route/block. Use this when analysing route distance, route stop combinations, route-level load, vehicle, fuel, and route-distance quality.
  - Current rows: 274
- `route_effort_by_mode.csv`: comparable route-level table for CCNY and home delivery. Use this for the main operational-efficiency comparison.
  - Current rows: 3677

## Keep For Validation

- `ccny_route_google_distance_inputs.csv`: route origins, ordered stop addresses, and return destinations prepared for later Google/API distance validation.
  - Current rows: 274
- `ccny_route_distance_evidence.csv`: route-distance provenance showing route-orders evidence, ccny-like home-source evidence, imputation source, and final distance quality.
  - Current rows: 274
- `ccny_collection_address_audit.csv`: raw-to-routing address audit used to document collection-point address standardisation.
  - Current rows: 24
- `ccny_non_delivery_payload_rows.csv`: excluded non-delivery/payload rows from the pure CCNY workbook. These are kept for reconciliation, not analysis.
  - Current rows: 11
- `ccny_like_home_route_distance_evidence.csv`: home-source rows that look CCNY-like and are used only as route-distance evidence by `RouteSlug`.
  - Current rows: 408

## Summary Outputs

- `distance_efficiency_by_mode.csv`: compact summary of kilometres per delivery/order/kg/m3 by delivery mode and distance-quality/source.
  - Current rows: 4
- `vehicle_fuel_mix_by_mode.csv`: vehicle/fuel mix by delivery mode.
  - Current rows: 9

## Notes

- `ccny_route_distance_notes.md`: notes specific to CCNY route-distance construction.
- `operational_efficiency_notes.md`: notes for the broader CCNY versus home-delivery operational-efficiency layer.

## Current Data Rules

- CCNY delivery rows come only from the pure CCNY workbook.
- Home-delivery private addresses are not used as CCNY delivery or stop addresses.
- `ccny_like_home_source` contributes distance evidence only by `RouteSlug`; it never contributes CCNY delivery rows or collection stops.
- `ccny_delivery_master.csv` keeps non-completed CCNY delivery rows for transparency, but `included_in_ccny_delivery_analysis` marks completed delivery rows used in analysis.
- `ccny_route_summary.csv` and `ccny_route_google_distance_inputs.csv` are the main files for later route-distance validation.

## Recommended Next Step

- Manually inspect a small sample of routes in `ccny_route_summary.csv`, then compare `ccny_route_google_distance_inputs.csv` against Google/API route distances.
