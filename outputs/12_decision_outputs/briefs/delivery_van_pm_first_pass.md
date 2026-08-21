# Delivery Van PM First Pass

## Finding

- Full Oslo/pilot scope baseline: CCNY is 0.1087 g PM per delivery; home delivery is 0.3924 g PM per delivery.
- Payload-harmonized `ccny_p95` baseline: CCNY is 0.1112 g PM per delivery; home delivery is 0.4002 g PM per delivery.
- Central 7 / 3 km baseline: CCNY is 0.0960 g PM per delivery; home delivery is 0.5172 g PM per delivery.

## Method

- Baseline PM factor is 0.025 g PM/km, the midpoint between provisional user-provided SSB van PM factors of 0.020 and 0.030 g PM/km.
- Formula: `pm_g_per_delivery = total_route_km * pm_g_per_km / completed_deliveries`.
- Full and payload-harmonized scopes use the operational route tables. The central 7 / 3 km scope uses the pickup-area benchmark: CCNY routes with all pickup stops in the central 7, and home-delivery routes with all publishable postcode-centroid stop proxies inside the selected catchment.

## Guardrails

- This is first-pass delivery-van PM arithmetic, not a final net-impact result.
- Customer pickup travel and without-CCNY counterfactual emissions are not included.
- The exact SSB source table/link still needs to be attached. Until then, the factors are recorded as provisional user-provided SSB assumptions.
- Do not describe the SSB factors as tailpipe-only or total PM until the source definition is confirmed.
- The central 7 / 3 km sample is exploratory and tied to postcode-centroid catchment filtering, not exact home-address geography or walking-network service areas.

## Files

- `outputs/12_decision_outputs/tables/delivery_van_pm_assumptions.csv`
- `outputs/12_decision_outputs/tables/delivery_van_pm_by_scope_mode.csv`
