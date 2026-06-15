# Milestone: Operational Efficiency Finding After Payload Harmonization

## Finding

- CCNY uses substantially fewer route kilometres per delivery than home delivery in the observed Oslo/pilot-scope operation.
- The same direction holds after restricting the comparison to routes within observed CCNY payload common support.
- This is the first route-efficiency finding that is ready to carry forward as a project result, with clear caveats.

## Why This Matters

- The full comparison answers the real operational portfolio question: what happened in the observed operation.
- The payload-harmonized comparison answers a narrower like-for-like question: what happens when we compare routes carrying delivery sizes that CCNY plausibly served.
- Both belong in the story. The payload distributions are themselves an important result because home delivery carries many heavier and larger deliveries.

## How To Read Km Per Delivery

- `aggregate_km_per_delivery` is total route kilometres divided by total completed deliveries. It answers the portfolio question: across the whole observed operation, how many route kilometres were used per delivery?
- `mean_km_per_delivery` first calculates `route_distance_km / completed_delivery_rows` for each route, then takes the mean across routes. It answers the typical-route average question and gives each route equal weight.
- `median_km_per_delivery` also starts from route-level `route_distance_km / completed_delivery_rows`, then takes the median across routes. It is useful because route-level ratios are skewed.
- For headline operational-efficiency claims, use `aggregate_km_per_delivery`. For descriptive context, report the route-level mean and median as well.

## Full Oslo/Pilot-Scope Comparison

- CCNY: 270 routes, 2262 deliveries, 4.34726 km per delivery.
- Home delivery: 2995 routes, 21169 deliveries, 15.696061 km per delivery.
- Home delivery is 3.61 times higher than CCNY on aggregate km per delivery in the full scoped comparison.

## Payload-Harmonized Comparison

- Rule: `ccny_p95`; maximum single-delivery weight <= 224.864 kg and maximum single-delivery volume <= 1.236699 m3.
- CCNY retained: 245 routes and 1991 deliveries.
- Home delivery retained: 1068 routes and 8078 deliveries.
- CCNY: 4.446377 km per delivery.
- Home delivery: 16.009588 km per delivery.
- Home delivery is 3.6 times higher than CCNY on aggregate km per delivery in the payload-harmonized comparison.

## Statistical Interpretation

- This is not a formal weight-adjusted regression result.
- It is a common-support comparison: the analysis avoids comparing CCNY with home-delivery routes carrying payloads outside the observed CCNY service envelope.
- Because the direction of the result is stable across the full scoped comparison and the payload-harmonized comparison, the finding is stronger than the original descriptive result alone.
- The result should not be interpreted as evidence that all home-delivery activity can be replaced by CCNY. It supports a narrower claim about routes in the CCNY-plausible payload range.

## Files

- `outputs/12_decision_outputs/figures/operational_efficiency_full_vs_payload_harmonized_ccny_p95.png`
- `outputs/12_decision_outputs/figures/payload_distribution_difference_by_mode.png`
- `outputs/12_decision_outputs/figures/payload_route_count_histogram_by_mode.png`
- `outputs/12_decision_outputs/figures/payload_common_support_retention_by_rule.png`
- `outputs/12_decision_outputs/figures/payload_harmonization_scope_counts_ccny_p95.png`
- `outputs/12_decision_outputs/tables/operational_efficiency_descriptive_summary_ccny_p95.csv`
- `outputs/12_decision_outputs/tables/operational_efficiency_payload_harmonized_milestone_ccny_p95.csv`
- `outputs/07_analysis_ready/data/payload_harmonized/operational_efficiency_routes_payload_harmonized_ccny_p95.csv`
- `outputs/07_analysis_ready/audit/payload_harmonized/payload_harmonization_audit_ccny_p95.csv`
