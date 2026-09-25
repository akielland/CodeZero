# Master Dataset Readiness

## Main Inspection Result

- Do not build one flat master table immediately. Start with `master_orders` and `master_routes` so route-level distance is not duplicated across order/stop rows.
- CCNY links weakly to `route_orders` by `OrderId` (3 matches) but much better by `RouteSlug` (159 matches).
- Home delivery links strongly to `route_orders` by `RouteID` (1987 matched route IDs).
- `RouteActualDistance (km)` should be treated as route-level information. Collapse to one row per route before joining into order-level data.

## Recommended Cleaning Direction

1. Create route-level tables from `home_delivery` and `route_orders` before using route distance.
2. Create shipment-level CCNY and home-delivery comparison tables using non-missing `ShipmentId` as the primary identifier.
3. Join CCNY route distance from `route_orders` by `RouteSlug`, not by `OrderId`.
4. Preserve missing-`ShipmentId` rows in audit/context outputs with `analysis_record_id`; do not impute source `ShipmentId` values.
5. Keep survey, operational-route, and driver-observation grains separate. `Rådatafil_270326_TME.xlsx` is now an active linkage/classification source: all 141 complete survey Response IDs and OrderIds match, and pickup point is used to restrict survey analysis to the central seven sites.

## Files Written

- `raw_source_availability.csv`
- `raw_object_profile.csv`
- `raw_column_profile.csv`
- `row_grain_profile.csv`
- `join_key_overlap.csv`
- `date_coverage.csv`
- `route_distance_profile.csv`
- `key_category_profile.csv`
- `ccny_structure_profile.csv`
- `missing_shipmentid_summary.csv`
- `missing_shipmentid_audit.csv`
- `shipmentid_identifier_policy.md`
