# Central 7 / 3 km Home-Delivery Route-Record Incompleteness

## Why This Is an Important Result

This is a data-validity finding that changes which operational quantities can be estimated from the home-delivery files. It is not merely a statistical outlier or a sensitivity of one coefficient. It affects the geographic route definition, the distance numerator, the completed-delivery denominator, payload controls, route-size models, and downstream per-delivery indicators.

The finding belongs in the main analysis limitations and data-quality results. It does not by itself establish IKEA contractual non-compliance; that requires comparison with the agreed extraction specification.

## What the Delivered Records Show

- Central cleaned home-route records audited: 495.
- Records containing visible stop number 1: 176.
- Records with a continuous numbered sequence beginning at stop 1: 53.
- Records certifiable as complete Pickup-to-Return records: 48.
- Records with at least one internal numbered gap between the first and last visible stop: 241.
- Numbered positions absent between the first and last visible stop: 842.
- Minimum numbered positions absent when the expected sequence is counted from stop 1 through the visible maximum: 1902.
- Records with no visible Pickup: 292; records with no visible Return: 266.
- Billingstad / sender 091: 315 records, of which 0 are certifiably complete.
- Furuset / sender 095: 180 records, of which 48 are certifiably complete.

## Evidence That the Analytical Pipeline Did Not Create the Gaps

- The delivered raw workbooks contain 3440 rows for the audited routes; the row-preserving harmonized table contains 3440.
- Routes with a raw-versus-harmonized row-count difference: 0.
- Routes split across multiple raw source files, dates, or route IDs: 0.
- The separate RouteOrders workbook covers 258 audited routes. Routes for which it supplies a missing numbered position: 0.

These checks establish that the numbered gaps are present in the files received and were not produced by the route-level cleaning or route-key construction. They do not establish why the source export omitted the route context.

## The Two Primary Estimand Failures

The desired central-area quantity is `D_central / N_central`, where both distance and completed deliveries refer to the same central-area task. For an incomplete record, the available calculation may instead be `D_full_or_unknown / N_visible`.

1. **Geographic attribution is not verifiable.** Unobserved stops may lie outside the central-seven / 3 km area. An incomplete record can only be described as having all *visible* geocodable stops inside the area; it cannot be certified as a route whose complete stop set is inside the area.
2. **The distance numerator and delivery denominator may not correspond.** `RouteActualDistance` may describe a fuller vehicle route than the supplied completed-delivery rows. The visible completed-delivery count is correctly counted from the received rows, but it is not verified as the denominator corresponding to the recorded route distance.

Both failures can inflate attributed home-delivery kilometres per visible delivery. Their magnitude cannot be reconstructed from stop numbers alone because absent positions may be deliveries, pickups, returns, breaks, charging stops, or other operational events.

## Consequences for the Analysis

- Among positive-distance records, aggregate recorded km per visible completed delivery is 7.551 for complete records and 23.233 for incomplete or unverifiable records. This comparison is descriptive and is confounded by sender/origin.
- **Central geography:** the broad route classification must be renamed or qualified as `all visible stops inside`, not `all route stops inside`.
- **P0 and the descriptive KPI:** km per delivery can be upward biased when full or unknown-scope route distance is divided by an incomplete visible denominator.
- **P1-P4 payload adjustment:** missing deliveries may also omit their weight and volume. Route-average payload controls may therefore describe only visible deliveries rather than the payload associated with the full route distance.
- **R1 route-size decomposition:** visible completed deliveries may not equal true route size. Apparent long distances at small N can therefore be a denominator or extraction artifact rather than an operational route-size mechanism.
- **Outlier interpretation:** some long routes may be valid whole-route or whole-shift distances that are misattributed to a small visible subset, rather than erroneous distance entries. The two most extreme records can still be probable reporting errors, but the additional high tail should also be interpreted as a distance-attribution problem.
- **Time, GHG, PM, congestion, and other per-delivery indicators:** any indicator using route distance or route time divided by visible deliveries can inherit the same numerator-denominator mismatch.
- **Uncertainty:** model confidence intervals condition on the supplied records and do not include systematic missing-route-context uncertainty.
- **Selection:** the strict subset improves internal numerator-denominator alignment but is not representative by construction. All strict home routes are Furuset / sender 095; no Billingstad / sender 091 route passes the rule.

## What Is Proven and What Is Not

### Established from the files

- The delivered route records contain systematic missing stop context.
- The gaps are present before analysis and were not introduced by the harmonization pipeline.
- Most broad central home routes cannot be certified as complete central-area routes.
- Recorded route distance cannot safely be paired with visible completed-delivery count on those records without source clarification.

### Not established from the files

- The type of every absent stop or the exact number of absent completed deliveries.
- Whether the export was intentionally limited to selected orders, affected by a source-system rule, or incompletely delivered.
- Whether `RouteActualDistance` covers all absent stops, depot access, multiple loading waves, or other work.
- Contractual non-compliance. That conclusion requires the agreement or data-delivery specification and an IKEA source-system reconciliation.

## Current Analytical Treatment

- Preserve the broad data as a recorded-file and source-reconciliation sensitivity, not as the internally valid central route-efficiency population.
- Use the 48 continuous Pickup-to-Return home records for the current strict internal-validity analysis, with explicit selection and origin guardrails.
- Do not replace observed N with maximum StopNumber as if it were known truth. A separate sensitivity may use the final Return StopNumber after subtracting visible non-delivery and non-completed positions, but only as an explicitly optimistic upper bound on completed deliveries.
- Do not apply an origin-distance correction until the route record and loading-wave semantics are established.

## Required IKEA Reconciliation

Request confirmation of the export population, StopNumber semantics, RouteActualDistance scope, extraction filters, sender-091/Billingstad difference, and a complete stop-level re-export for an agreed route sample. The strongest verification is an expected-versus-delivered row reconciliation produced directly from the source system.

## Figure Interpretation

`central7_3km_recorded_distance_vs_visible_deliveries.png` illustrates the analytical consequence of incomplete records. It is not the primary proof of missing route context; the raw numbered gaps and source reconciliation are the proof. The figure should be presented together with the completeness funnel or an anonymized stop-sequence example.
