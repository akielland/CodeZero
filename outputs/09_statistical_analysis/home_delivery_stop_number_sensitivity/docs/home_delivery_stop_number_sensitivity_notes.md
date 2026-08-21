---
output:
  pdf_document: default
  html_document: default
---
# Home-Delivery StopNumber Three-Level Sensitivity

## Analytical Question

Can home-delivery route efficiency be better understood by comparing the delivered visible completed-delivery denominator, a StopNumber-based optimistic bound, and a strict continuous-record subset? Yes, provided the three levels are not treated as equally verified estimates.

## The Three Levels

1. **L1 — broad visible N:** recorded distance divided by visible completed Delivery rows. This retains the largest sample but has the weakest numerator-denominator alignment.
2. **L2 — terminal-Return bound:** for routes whose final visible numbered stop is Return, potential delivery stops equal the last Return StopNumber minus distinct visible Pickup, Return, Break, and Charging positions. For comparison with completed deliveries, the preferred bound additionally subtracts visible failed, canceled, or otherwise non-completed Delivery positions. Every remaining unexplained position is assumed to be a completed delivery. This is deliberately optimistic for home delivery and is not an imputed truth.
3. **L3 — strict continuous records:** numbering starts at 1 and is continuous through the final Return, with Pickup and Return visible. N remains the observed completed-delivery count. This gives the strongest alignment but the most selected sample.

## Why the Off-by-One Is Not Added

When StopNumber begins at 1, a final Return numbered k represents k numbered positions (1 through k). Therefore the proposed count is k minus the number of known non-delivery positions; no +1 is added. Distinct positions, rather than rows, are subtracted.

## Central 7 / 3 km Results

- CCNY reference: 3.840 km per visible completed delivery.
- L1 broad home records: 20.977 km per visible numbered completed Delivery position across 485 positive-distance routes.
- The existing analysis-table denominator gives 21.054 on the same routes. The small difference occurs because some visible completed Delivery positions lack shipment IDs and were not retained in the primary shipment table.
- On the same 215 terminal-Return-eligible home routes, the visible denominator gives 18.743 km per visible numbered completed Delivery position.
- The user's potential-delivery-stop formula gives 10.141 km per potential delivery stop.
- The completed-delivery-compatible optimistic bound gives 10.874 km per potentially completed delivery (home/CCNY ratio 2.832).
- L3 strict continuous home records: 7.508 km per visible numbered completed Delivery position across 48 routes (home/CCNY ratio 1.955).
- For comparison, the existing strict model's analysis-table denominator gives 7.551 on those routes.
- Across the central audit, 7 routes have a visible completed-position count different from the primary analysis-table count; the source contains 9 additional visible completed positions. Within the positive-distance strict subset, 2 routes contain 2 such additional positions.

The central comparison is informative because even the deliberately home-favourable L2 completed-delivery bound remains above the CCNY reference. It does not prove that the missing positions were deliveries, nor that their geography was central.

## Full Oslo/Pilot Strict-Record Extension

Applying L3 to all in-pilot-scope route records retains 487 positive-distance home routes and gives 7.065 km per visible numbered completed Delivery position, versus 4.347 for CCNY (home/CCNY ratio 1.625).
The full-scope route audit contains 2995 home records; 493 pass the strict sequence rule before positive-distance screening. The previously approved 19 central distance exclusions remain in the audit and are not used in distance summaries.
The full audit contains 22 routes where visible completed-position count differs from the primary analysis-table count and 26 additional visible completed positions in total.

## What This Comparison Does and Does Not Establish

- It shows how much the home result depends on an incomplete visible denominator.
- The matched L2 visible row separates route selection from denominator reconstruction.
- L2 is a bound/scenario, not a corrected dataset. Missing positions can be non-delivery work, and their completion status and geography are unknown.
- L3 is the preferred internal-alignment analysis but remains selected; route origin and other operating conditions differ from CCNY.
- The central geography remains based on visible geocodable deliveries. L2 cannot prove that missing positions were inside the 3 km area.
- The full-scope L2 population still contains 1 unverified recorded distance(s) above 500 km. It should remain a sensitivity until a full-scope distance audit is completed.
- None of the three levels resolves whether RouteActualDistance includes depot access, multiple loading waves, absent deliveries, or other driver work.

## Recommended Reporting

Report L1 as the delivered-file calculation, L2 as a deliberately optimistic bound, and L3 as the strongest internal-validity subset. Show all three together, but do not average them or present L2 as the true number of deliveries.
