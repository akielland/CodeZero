# Operational Efficiency Notes

## Population Rule

- CCNY delivery counts use only pure CCNY route blocks from the CCNY workbook.
- `ccny_like_home_source` rows are not counted as CCNY deliveries; they are used only as route-distance context when the same `RouteSlug` appears.
- Home delivery counts use `included_in_primary_shipment_comparison == TRUE`.
- The primary route-efficiency table keeps only routes classified as `in_pilot_scope`; all routes are retained separately for audit and sensitivity checks.

## Route Distance Handling

- CCNY observed route distance first comes from `route_orders` by `RouteSlug`.
- If missing, CCNY uses matching `ccny_like_home_source` route distance by `RouteSlug` as contextual observed route distance.
- Remaining CCNY route distances are imputed from the median observed CCNY distance with the same delivery-address count; otherwise the overall observed CCNY median is used.
- Route-distance quality and source fields are kept so observed-only and observed-plus-imputed sensitivity checks can be run later.

## Current Coverage

- CCNY route blocks: 270
- CCNY route blocks with observed/context route distance: 268
- CCNY route blocks with imputed distance: 2
- Home delivery routes: 2995
- Home delivery routes with observed route distance: 2995

## Outputs

- `outputs/06_feature_engineering/data/route_effort_by_mode.csv`
- `outputs/07_analysis_ready/data/operational_efficiency/operational_efficiency_routes_all.csv`
- `outputs/07_analysis_ready/data/operational_efficiency/operational_efficiency_routes.csv`
- `outputs/07_analysis_ready/audit/operational_efficiency/operational_efficiency_pilot_scope_audit.csv`
- `outputs/08_exploratory_analysis/tables/distance_efficiency_by_mode.csv`
- `outputs/08_exploratory_analysis/tables/vehicle_fuel_mix_by_mode.csv`
- `outputs/05_external_enrichment/audit/ccny_like_home_route_distance_evidence.csv`
