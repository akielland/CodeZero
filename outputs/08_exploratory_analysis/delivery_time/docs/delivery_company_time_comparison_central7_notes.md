# Delivery-Company Time Comparison: Central-7 Scope

## Purpose

This exploratory comparison adds CCNY delivery-company route time to the existing home-delivery central-7 time estimate. Customer pickup travel time, customer waiting time, and customer time burden are not included.

## Why RouteStart And RouteEnd Are Used For CCNY

`ccny_RouteStart` and `ccny_RouteEnd` are route-level CCNY timestamps repeated on the CCNY stop rows. The diagnostic groups rows to the operational route key, uses the earliest RouteStart and latest RouteEnd, and calculates elapsed minutes as `ccny_RouteEnd - ccny_RouteStart`.

The first-pass checks flag missing starts/ends, multiple starts/ends, nonpositive elapsed time, and elapsed time over 12 hours. In the primary central-7 comparison, only valid positive RouteStart-to-RouteEnd pairs are used.

## Comparison Scope

The primary CCNY scope is central-7 only: routes where all CCNY pickup stops are in the central 7 pickup-point group. This matches the area logic used for the home-delivery central-7 / 3 km benchmark more closely than using all CCNY routes.

The operational-efficiency route table remains the authoritative route denominator. The CCNY RouteStart/RouteEnd diagnostic is joined onto that route table before summarising.

## How The Metrics Differ

Home delivery uses strict Pickup-to-Return elapsed time from the home-delivery timestamp diagnostic, and only a subset of area routes passes that strict time screen.

CCNY uses RouteStart-to-RouteEnd elapsed time for central-7 operational routes. This is also delivery-company elapsed route-window time, but it comes from CCNY route-level fields rather than home-delivery stop-type evidence.

Both rows should be read as delivery-company time. Neither row includes customer pickup travel time or customer waiting time.

## Measurement Unit

The headline unit is `vehicle minutes / completed delivery`. The formula is `total_delivery_company_vehicle_minutes / completed_deliveries_with_delivery_company_time`.

The denominator is completed deliveries, not square kilometres. The central-7 / 3 km area is the comparison context. For home delivery, the estimate is inside the full 66.439 km2 central-7 / 3 km area. For CCNY, the estimate uses central-7 route scope aligned to that same comparison context.

This metric is not minutes per km2. A per-km2 time metric would need a separate column, for example `delivery_company_vehicle_minutes_per_km2`.

## Results

- Home delivery: 177 timed routes, 771 timed deliveries, 70.4 delivery-company minutes per completed delivery.
- CCNY central-7: 204 timed routes, 2025 timed deliveries, 26.01 delivery-company minutes per completed delivery.
- Home-delivery time coverage: 34.4% of selected area route records.
- CCNY time coverage: 100% of selected central-7 route records.

## Guardrails

- This is exploratory.
- This is delivery-company time only.
- Customer time is excluded.
- No emissions or final net-impact claims are made.
- Public outputs avoid customer addresses, phone numbers, exact coordinates, latitude, and longitude.
