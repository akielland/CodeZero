# Customer-Car Break-Even: Methods And Findings

## Question

How much marginal customer car travel can central-seven CCNY add before its total vehicle-km per order reaches the observed central home-delivery Level 3 route-km benchmark?

## Calculation

For car-use share `p` and average marginal car distance `d`:

`total CCNY vehicle-km/order = observed CCNY route km/delivery + p × d`

The break-even share is:

`p* = (observed home km/delivery - observed CCNY route km/delivery) / d`

The customer distance is *marginal* added driving. A dedicated pickup trip can contribute its estimated car legs, while a pickup combined with another errand contributes only the estimated extra travel attributable to CCNY.

## Primary central result

Observed central-seven CCNY route intensity is 3.839602 km/delivery and observed central 3 km home intensity is 7.507925 km/delivery. This leaves 3.668323 km/order of customer-car headroom.

The current 122-response survey scope has 121 mode-eligible responses, of which 25 use a car on at least one pickup leg (20.7%). Their estimated mean marginal car distance is 5.267 km per car-using order, giving 1.088154 customer car km per eligible order and 4.927756 total CCNY vehicle-km/order.

At the current marginal-distance profile, break-even occurs at 69.7% car use: 84.3 of 121 eligible orders in expectation, or at least 85 whole car-using orders under this fixed-profile arithmetic. The current customer car addition uses 29.7% of the available route-km headroom.

If every order used a car, the average marginal customer distance would need to remain below 3.668 km for CCNY to stay below the home benchmark.
At the current 20.7% car share, the corresponding distance break-even is 17.755 km per car-using order.

Selected distance sensitivities:

- At 4 marginal km per car-using order, break-even is 91.7% car use.
- At 8 marginal km per car-using order, break-even is 45.9% car use.
- At 10 marginal km per car-using order, break-even is 36.7% car use.
- At 15 marginal km per car-using order, break-even is 24.5% car use.
- At 20 marginal km per car-using order, break-even is 18.3% car use.

## Supporting broad benchmark

Using the same central-seven CCNY baseline against total Oslo/pilot home delivery (7.065262 km/order), the headroom is 3.225660 km/order and the current-profile break-even car share is 61.2%. This is deliberately destination-geography unmatched and is supporting sensitivity evidence, not the primary central comparison.
For historical all-ten-site pilot context, the CCNY baseline is 4.347260 km/order and the corresponding current-profile break-even share is 51.6%.

## Analytical-zone sensitivity

The existing fixed-gate route decomposition estimates 1.738474 in-zone km per CCNY delivery and 5.586173 per home delivery, leaving 3.847699 km/order of in-zone customer-car headroom. The seven-circle zone is not the Oslo municipal boundary.

If 100% of the current-profile customer car distance occurred inside this analytical zone, the break-even car share would be 73.1%. If 75% occurred inside, it would be 97.4%; if 50% occurred inside, the threshold would be 146.1% and could not be reached with at most 100% car use under the fixed current distance profile.

These fractions are bounds, not estimates. Exact inside-Oslo customer-car thresholds require customer origins and routes plus an official boundary.

## What else matters

- **Trip chaining:** marginal added distance matters more than whether a car was used at all. A pickup on an existing trip can add little driving.
- **Trip length and geography:** more drivers taking short local trips can be less consequential than fewer drivers taking long dedicated trips. The survey has no home-coordinate route reconstruction.
- **Home-delivery and CCNY route response:** route km per delivery may change with order volume, route density, vehicle loads, pickup-point placement, and network design. This calculation holds both observed route benchmarks fixed.
- **Vehicle and energy mix:** equal vehicle-km need not imply equal greenhouse gas emissions, energy use, or non-exhaust particles when customer cars and delivery vehicles differ.
- **Traffic pressure:** vehicle size, parking and dwell time, curb use, time of day, and road segment matter. Vehicle-km is not a congestion model.
- **Order consolidation and occupancy:** one trip can collect multiple orders or serve several people. The current arithmetic treats one eligible response as one order-equivalent.
- **Counterfactual behavior:** if CCNY disappears, customers may use home delivery, drive to a store, use parcel delivery, postpone, or not purchase. Those alternatives belong in a system comparison, not this single break-even.
- **Access and equity:** walking, cycling and transit access, convenience, price, safety, and who can use the service are relevant even when they do not enter the vehicle-km threshold.

## Guardrails

The calculation uses observed aggregate route km per completed delivery, not P3 standardized model means. P3 is an adjusted association and is not an additive physical distance ledger.
The central home and CCNY samples remain origin-unmatched and selected. The survey car-distance estimate is time- and mode-based, not GPS-observed, and does not reveal what portion of customer driving occurs inside the Oslo zone.
Accordingly, these are exploratory thresholds for vehicle-km only. They are not emissions, congestion, causal, forecasting, or final net-impact results.
