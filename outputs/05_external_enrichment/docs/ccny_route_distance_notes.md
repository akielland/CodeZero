# CCNY Route Distance Notes

## Purpose

- Creates a simple CCNY delivery master from the pure CCNY workbook only.
- Preserves route start address and collection-point addresses for every route.
- Uses `ccny_like_home_source` only as route-distance evidence by `RouteSlug`; it does not contribute delivery rows or stop addresses.

## Current Coverage

- CCNY master rows: 2302
- CCNY route summary rows: 274
- Routes with observed/context distance: 268
- Routes with imputed distance: 3
- Routes still missing distance: 3
- Google distance input rows ready: 274

## Route Pattern Distance Reliability

- `ccny_unique_route_patterns.csv` groups CCNY route-days by origin and ordered collection stops, with return to origin treated as an explicit assumption.
- `route_distance_km_current_range` is `route_distance_km_current_max - route_distance_km_current_min` within each route pattern.
- `current_distance_reliability_flag` uses this rule: `single_observation` for one route-day; `missing_current_distance` when no current distance exists; `low_within_pattern_variability` for 0-10 km range; `moderate_within_pattern_variability` for >10-25 km range; `high_within_pattern_variability` for >25 km range.
- High within-pattern variability means the current distance evidence should be treated as provisional rather than a final physical route-distance estimate.

## Outputs

- `outputs/06_feature_engineering/data/ccny_delivery_master.csv`
- `outputs/06_feature_engineering/data/ccny_route_summary.csv`
- `outputs/05_external_enrichment/data/ccny_route_google_distance_inputs.csv`
