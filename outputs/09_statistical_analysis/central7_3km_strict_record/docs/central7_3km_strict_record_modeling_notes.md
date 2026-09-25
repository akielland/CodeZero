# Central 7 / 3 km Strict-Record Modeling Notes

## Purpose

This is the current internal-validity analysis for the central 7 / 3 km comparison. It retains all central CCNY routes and restricts home delivery to route records whose visible stop numbering starts at 1, is continuous, contains Pickup and Return, and ends in Return.

The strict rule permits multiple pickups and loading waves. It is a record-completeness screen, not a claim that one pickup occurs per route.

## Scope

- ccny: 204 routes, 2025 completed deliveries, 3.84 aggregate km per delivery.
- home_delivery: 48 routes, 345 completed deliveries, 7.551 aggregate km per delivery.
- Strict home routes: 48 of 495 retained central home records.
- stop_numbers_do_not_start_at_one: 319 routes.
- internal_stop_number_gap: 123 routes.
- return_not_visible: 5 routes.
- All strict home routes are sender 095 / IKEA Furuset; current central CCNY patterns originate at IKEA Billingstad.
- No Furuset-versus-Billingstad distance adjustment is applied in this first strict-record analysis.
- The origin difference is expected to favour home delivery because Furuset is inside Oslo and closer to the central delivery area, but that is an operational inference pending a formal routed-distance sensitivity.

## P0-P4 Results

- P0 descriptive-aligned CCNY/home ratio: 0.508 (95% robust CI 0.415 to 0.623; p = 5.78e-11).
- P1 weight-adjusted ratio: 0.506 (95% robust CI 0.367 to 0.698; p = 3.27e-05).
- P2 volume-adjusted ratio: 0.777 (95% robust CI 0.594 to 1.016; p = 0.0649).
- P3 weight-and-volume adjusted CCNY/home ratio: 0.685 (95% robust CI 0.521 to 0.901; p = 0.00674).
- P3 standardized km per delivery: CCNY 4.014; home delivery 5.863.
- P4 week-adjusted sensitivity ratio: 0.617 (95% robust CI 0.456 to 0.833).
- Route bootstrap home/CCNY ratio: 1.967 (diagnostic 95% interval 1.604 to 2.384).

## R1 Route-Size Decomposition

Shared support is N = 1 to 15. The mode-by-route-size interaction test gives chi-square 7.299 on 3 df (p = 0.0629).
- N = 1: CCNY/home predicted route-distance ratio 1.357 (pointwise 95% CI 0.668 to 2.757).
- N = 2: CCNY/home predicted route-distance ratio 0.986 (pointwise 95% CI 0.689 to 1.411).
- N = 5: CCNY/home predicted route-distance ratio 0.692 (pointwise 95% CI 0.553 to 0.866).
- N = 10: CCNY/home predicted route-distance ratio 0.65 (pointwise 95% CI 0.531 to 0.797).
- N = 15: CCNY/home predicted route-distance ratio 0.901 (pointwise 95% CI 0.66 to 1.23).

## Interpretation

- P0-P4 retain completed-delivery weights N. P0 reproduces the strict-sample aggregate km-per-delivery ratio.
- P3 is the preferred adjusted association within this selected strict-record population; it is not a causal mode effect.
- The legacy equal-route OLS sensitivity does not reproduce the delivery-weighted estimand: its CCNY/home ratio is 0.979 (conventional 95% CI 0.749 to 1.281). This null sensitivity is disclosed but is not the agreed KPI-aligned model.
- The strict record rule improves numerator-denominator alignment but selects only 48 home routes and therefore does not establish representativeness for all home delivery.
- R1 is exploratory and pointwise. Its low-N estimates are imprecise because only seven strict home routes have N = 1 or 2.
- R1's low-N curve is influence-sensitive: the largest approximate interaction-coefficient deletion change comes from a one-delivery home route. Do not interpret the N = 1 point estimate as a stable operational reversal.
- CCNY distances remain partly route-pattern modelled while home distances are recorded.
- This module does not adjust for the Furuset-versus-Billingstad origin difference and does not support final emissions or net-impact claims.
