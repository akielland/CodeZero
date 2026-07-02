# Home Delivery Pickup-to-Return Time Diagnostic

## Purpose

This exploratory diagnostic tests whether home-delivery route duration can be estimated as `last Return ActualArrival - first Pickup ActualArrival`.

## Headline Diagnostics

- Home-delivery routes evaluated: 3406.
- Routes with a valid positive Pickup-to-Return pair: 1673 (49.1%).
- Routes passing all first-pass primary-estimator checks: 1605 (47.1%).
- Median valid Pickup-to-Return elapsed time: 331.4 minutes.
- Median ratio of Pickup-to-Return elapsed time to summed completed-stop time: 1.17.
- Routes with multiple Pickup timestamps: 1178.
- Routes where Return is not the final actual timestamp: 1606.
- Routes with Pickup-to-Return elapsed time over 12 hours: 21.
- Correlation with summed completed-stop time: 0.485.
- Correlation with completed delivery count: 0.078.

## How Routes Enter The Two Pickup-to-Return Groups

The diagnostic starts from home-delivery rows only. Rows are grouped by `route_slug`, and routes are kept only when `completed_delivery_count > 0`.

`Pickup` evidence uses rows where `home_StopType == "Pickup"` and `home_ActualArrival` is present. `Return` evidence uses rows where `home_StopType == "Return"` and `home_ActualArrival` is present.

`first_pickup_actual_arrival` is the earliest Pickup timestamp on the route. `last_return_actual_arrival` is the latest Return timestamp on the route. `pickup_to_return_elapsed_min` is calculated as `last_return_actual_arrival - first_pickup_actual_arrival` in minutes.

A route enters the valid positive Pickup-to-Return group when:

```r
valid_pickup_return_pair =
  !missing_pickup_actual_arrival &
  !missing_return_actual_arrival &
  !nonpositive_pickup_to_return_elapsed
```

A route enters the stricter first-pass primary-estimator group when:

```r
strict_primary_candidate =
  valid_pickup_return_pair &
  !return_not_final_by_stop_number &
  !return_not_final_by_actual_arrival &
  !return_before_last_delivery_actual_arrival &
  !unusually_long_pickup_to_return_elapsed
```

The valid-pair rule does not require exactly one Pickup and one Return. It allows multiple Pickup or Return timestamps by using the first Pickup and the last Return. Multiple Pickup/Return routes are flagged separately because they may indicate reloads, route continuation, or operational complexity.

The strict rule is a conservative first-pass screen for routes where Pickup-to-Return looks more defensible as a route envelope. Among the 1,673 valid routes, 68 fail the stricter checks.

## Interpretation Rule

Pickup-to-Return elapsed time should be treated as a primary route-duration estimator only if coverage is high, elapsed times are positive and plausible, Return usually occurs after all delivery stops, and the relationship with stop-level time and delivery count is interpretable.

If many routes fail these checks, Pickup-to-Return is still useful as an elapsed-window diagnostic, but route-time estimation should use a separately documented metric such as summed stop-level time.

## Outputs

- `outputs/08_exploratory_analysis/delivery_time/tables/home_delivery_route_time_diagnostic.csv`
- `outputs/08_exploratory_analysis/delivery_time/tables/home_delivery_pickup_return_feasibility_summary.csv`
- `outputs/08_exploratory_analysis/delivery_time/figures/home_delivery_stop_type_sequence_examples.png`
- `outputs/08_exploratory_analysis/delivery_time/figures/home_delivery_pickup_return_coverage.png`
- `outputs/08_exploratory_analysis/delivery_time/figures/home_delivery_pickup_return_duration_distribution.png`
- `outputs/08_exploratory_analysis/delivery_time/figures/home_delivery_pickup_return_vs_stop_time_sum.png`
- `outputs/08_exploratory_analysis/delivery_time/figures/home_delivery_pickup_return_vs_delivery_count.png`

## Guardrails

- This is home-delivery-only.
- This is exploratory and does not estimate CCNY route time.
- No emissions or final net-impact claims are made.
- Public outputs avoid raw home addresses and exact home coordinates.
