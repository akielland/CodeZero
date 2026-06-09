# Home-Delivery Cleaning Readiness

## Current Interpretation

- `All deliveries` means rows where `StopType == "Delivery"`.
- The full home-delivery source also includes operational rows: `Pickup`, `Return`, `Break`, and `Charging`.
- Repeated `OrderId` rows are not automatically duplicates. They can represent multiple shipments, multiple delivery attempts, cancellations/failures before completion, or several shipments belonging to the same IKEA order.
- Keep all source rows inspectable. The first CCNY-vs-home-delivery comparison should use shipment-level delivery rows with non-missing `ShipmentId`, with completed delivery rows as the strict starting definition.
- A one-row-per-`OrderId` canonical table is possible later, but only after defining aggregation rules for multi-shipment, multi-route, and multi-attempt orders.
- `RouteActualDistance (km)` is route-level and must not be summed over order or stop rows.

## Key Counts

- All source rows: 35209
- Delivery rows only: 26541
- Completed delivery rows only: 25144
- Rows with missing `OrderId`: 6821
- Repeated `OrderId` values among delivery rows: 2060
- Conservative exact duplicate-key rows: 2
- Routes with multiple `RouteActualDistance (km)` values: 0
- Highest observed rows for one non-missing `OrderId`: 13
- Missing-`OrderId` rows classified as CCNY-like route context: 864
- Missing-`OrderId` rows classified as non-CCNY operational/unclassified: 5957
- CCNY-like missing-`OrderId` route candidates: 408
- CCNY-like route candidates matched to `route_orders` CCNY routes: 160

## Files Written

- `home_delivery_structure_profile.csv`
- `home_delivery_repeated_orderid_profile.csv`
- `home_delivery_duplicate_key_check.csv`
- `home_delivery_route_distance_grain_check.csv`
- `home_delivery_repeated_orderid_examples.csv`
- `home_delivery_missing_orderid_audit.csv`
- `home_delivery_missing_orderid_route_match.csv`

## Next Decision

Build the first home-delivery canonical table at shipment grain using non-missing `ShipmentId`; keep order-level aggregation as a later sensitivity table.
