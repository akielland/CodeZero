# Store-to-Central-Zone Access-Distance Sensitivity

## Purpose

This module removes a fixed routed access leg between each IKEA store and the first agreed crossing of the combined central-seven 3 km zone. It estimates delivery-vehicle distance inside that zone for the already selected Level 3 comparison.

It does not use any home-delivery route outside the 48 complete central Level 3 routes.

## Fixed Store-to-Zone Reference

- Billingstad to the Sollerud crossing: 10.306 km; reverse direction: 10.551 km.
- Furuset to the Ulven crossing: 4.193 km; reverse direction: 4.356 km.
- Routing source: OSRM, profile `driving`, retrieved 2026-09-08.
- The route anchor is Stortorvet. The crossing is where that routed corridor first enters the union of seven 3 km circles. Direction-specific carriageways give slightly different crossing coordinates and distances.

## Selected Populations

- Home delivery: 48 complete central Level 3 routes / 347 verified deliveries.
- CCNY: 204 central reference routes / 2025 deliveries.
- The scope reconciliation audit must pass before results are written.

## How Crossings Are Counted

Home-delivery stop positions are ordered by the complete 1-to-n StopNumber sequence. Addresses are classified as Billingstad, Furuset, or non-store. A transition from a store position to a non-store position counts one outbound leg; the reverse transition counts one inbound leg. Consecutive rows or positions at the same store do not create extra crossings.

The manual override file contains 15 reviewed route-boundary decisions. These cover routes whose first listed task is a customer Pickup or whose final listed task is a customer Return. The reviewed decision adds the otherwise implicit Furuset departure or final Furuset return. Raw customer addresses are not written to the output audits.

CCNY routes use one Billingstad outbound and one Billingstad inbound leg per selected route. All 204 selected route origins resolve to Billingstad; 180 use a raw start address and 24 use the existing route-name sender inference. CCNY routed distance assumes return to origin.

No selected route is classified as physically visiting both IKEA stores. There are 2 route(s) with both 091 and 095 sender tokens, but the physical address sequence resolves to one store. The original source has no standalone Sender column: home sender tokens are embedded in RouteTag and CCNY sender tokens are embedded in OrderTags. They remain supporting metadata and do not create store visits.

## Results

- Home delivery: 78 Furuset outbound and 78 inbound legs; 666.848 external-access km removed.
- CCNY: 204 Billingstad outbound and 204 inbound legs; 4254.785 external-access km removed.
- Observed km per delivery: CCNY 3.840; home 7.508.
- Estimated in-zone km per delivery: CCNY 1.738; home 5.586.
- Estimated CCNY/home in-zone ratio: 0.311.
- Arithmetic home-minus-CCNY difference: 3.848 km per delivery, or 384.8 km per 100 deliveries.
- Explicit-transition-only check, before the 15 manual route-boundary decisions: CCNY 1.738, home 5.768 km per delivery; ratio 0.301.

## Time Interpretation

The reference table includes route-engine access durations so the external access burden can be described. These minutes are not subtracted from the existing route-window time KPI in this version. Home time is first Pickup to final Return, while CCNY time is RouteStart to RouteEnd; subtracting the same type of access duration from those different windows would imply unsupported comparability.

## Guardrails

- This is a fixed-gate route-decomposition sensitivity, not GPS-observed in-zone driving.
- The seven-circle union is the analytical central zone; it is not the Oslo municipal boundary and not a traffic-regulation boundary.
- Home RouteActualDistance is treated as containing the reviewed store-access legs, but its exact source-system scope remains unconfirmed.
- CCNY route distance is modelled and includes an assumed return to origin; home distance is recorded actual distance.
- The route populations, observed Level 3 KPI, P3, and P4 remain unchanged.
- The arithmetic difference is descriptive and non-causal. It is not an avoided-emissions estimate, network-congestion model, or final net-impact result.

## Audit Files

- `data/store_zone_access_route_detail.csv`: one row per selected analytical route.
- `audit/store_zone_home_stop_event_audit.csv`: privacy-safe ordered stop-position classifications for the 48 home routes.
- `audit/store_zone_manual_override_application.csv`: application of documented manual boundary decisions.
- `audit/store_zone_scope_reconciliation.csv`: proof that only 48 home and 204 CCNY routes entered.
- `tables/store_zone_access_reference.csv`: fixed directional distances, coordinates, routing provenance, and reference durations.
- `tables/store_zone_access_summary.csv` and `tables/store_zone_access_comparison.csv`: mode totals and comparison arithmetic.
- `figures/store_zone_fixed_crossings_map.png` and `figures/store_zone_access_km_per_delivery.png`: fixed-entry map and result figure.
