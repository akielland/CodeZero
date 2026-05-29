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

## Outputs

- `outputs/05_operational_efficiency/ccny_delivery_master.csv`
- `outputs/05_operational_efficiency/ccny_route_summary.csv`
- `outputs/05_operational_efficiency/ccny_route_google_distance_inputs.csv`
