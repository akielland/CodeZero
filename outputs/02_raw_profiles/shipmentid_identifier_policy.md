# ShipmentId Identifier Policy

## Decision

- Use `ShipmentId` as the primary identifier for shipment-level comparison tables.
- Do not create fake or imputed values in the source `ShipmentId` column.
- Exclude rows with missing `ShipmentId` from future shipment-level comparison tables.
- Preserve rows with missing `ShipmentId` in audit and route-context outputs.
- Use `analysis_record_id` only as a technical trace identifier for audit/context rows.

## Current Missing-ShipmentId Evidence

- `ccny_orders` missing `ShipmentId` rows: 287
- `home_delivery` missing `ShipmentId` rows: 6599
- `route_orders` missing `ShipmentId` rows: 217
- `home_delivery` missing-`ShipmentId` route-context candidates: 6599
- `route_orders` missing-`ShipmentId` route-context candidates: 217

## Implementation Meaning

- Shipment-level canonical tables should require non-missing `ShipmentId`.
- Route-context tables may keep missing-`ShipmentId` rows when `RouteID`, `RouteSlug`, or route distance are informative.
- `OrderId` remains a customer-order identifier and should be retained for aggregation and sensitivity analyses.
- `RouteActualDistance (km)` remains route-level information and must not be summed over shipment rows.
