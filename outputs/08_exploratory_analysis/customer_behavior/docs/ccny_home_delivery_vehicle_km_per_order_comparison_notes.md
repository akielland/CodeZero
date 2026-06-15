# CCNY Versus Home Delivery Vehicle-Km Per Order Comparison

## Purpose

This table puts the first-pass CCNY customer-pickup vehicle-km scenario onto the same denominator as the existing home-delivery route analysis: vehicle-km per order.

## What Is Compared

- Home delivery: observed IKEA route vehicle-km divided by home-delivery orders in the Oslo/pilot operational route scope.
- CCNY route-only: observed/modelled IKEA CCNY route vehicle-km divided by CCNY orders in the same operational route scope.
- CCNY with customer pickup: CCNY route vehicle-km plus first-pass customer pickup car vehicle-km, divided by CCNY orders.

## Evidence And Decision Sources

- Pickup car share comes from `outputs/07_analysis_ready/data/customer_behavior/customer_travel_assumption_review.csv`, row `pickup_any_car_share`.
- The low pickup-car share is the driver-observed car share: 19.1%. The high pickup-car share is the survey any-car self-report share: 27.7%.
- The baseline pickup-car share is the midpoint between those two sources. This is a review baseline, not a claim that the true value is exactly halfway between survey and driver observations.
- The survey and driver sources have different grains: survey is respondent-level self-report; driver observation is observed pickup/order behavior. The low/high range is used because those sources are broadly aligned but not identical.
- Pickup car roundtrip distance comes from `outputs/07_analysis_ready/data/customer_behavior/customer_travel_assumption_decisions.csv`, row `d_pickup_car_roundtrip`, and is also recorded in `vds/assumptions.yml`.
- The pickup-distance low/baseline/high values are 1/3/6 km roundtrip per pickup car order.
- That distance range is an analyst scenario assumption based on survey travel-time context and central Oslo pickup-point catchments. It is not measured from respondent home addresses and is not yet linked to pickup point/date.
- The effective marginal-trip factor comes from survey trip-type and combined-trip extra-time answers, with own trips counted as 1, combined trips with no extra time as 0, and combined trips with extra time as 0.5.

## Low, Baseline, And High Assumptions

- Low CCNY with customer pickup combines the lower pickup-car share, 19.1%, with the short pickup-distance assumption, 1 km roundtrip.
- Baseline CCNY with customer pickup uses the survey/driver midpoint pickup-car share, 23.4%, and the baseline pickup-distance assumption, 3 km roundtrip.
- High CCNY with customer pickup combines the higher pickup-car share, 27.7%, with the long pickup-distance assumption, 6 km roundtrip.
- The lower pickup-car share comes from driver observations; the higher pickup-car share comes from survey any-car self-report. The midpoint remains a review baseline.
- The distance range is the approved first-pass assumption for customer car roundtrip distance to/from CCNY pickup points; it is not yet distributed by pickup point or date.
- All three scenarios use the same effective marginal-trip factor from the survey own-trip and combined-trip answers.

## First-Pass Results

- Home delivery route-only vehicle-km per order: 15.858625.
- CCNY route-only vehicle-km per order: 4.364626.
- CCNY with customer pickup, low scenario: 4.515087 vehicle-km per order.
- CCNY with customer pickup, baseline scenario: 4.917627 vehicle-km per order.
- CCNY with customer pickup, high scenario: 5.673867 vehicle-km per order.
- Baseline CCNY with customer pickup is 0.310092 times the home-delivery route-only km per order.
- High minus low CCNY with customer pickup span: 1.15878 vehicle-km per order and 2610.732 total vehicle-km.
- The direct high-minus-low values are written to `outputs/08_exploratory_analysis/customer_behavior/tables/ccny_home_delivery_vehicle_km_per_order_sensitivity_span.csv`.

## Guardrails

- This is a vehicle-km comparison, not an emissions comparison.
- Home delivery is not adjusted for customer counterfactual behavior because customers do not travel to receive home delivery.
- CCNY is adjusted for actual pickup customer travel, but only with first-pass aggregate assumptions.
- This still does not answer the full counterfactual question: what would CCNY customers have done without CCNY?
- The next step for net impact is to build a separate counterfactual table for store trip, home delivery, post/parcel, no purchase, and other.
