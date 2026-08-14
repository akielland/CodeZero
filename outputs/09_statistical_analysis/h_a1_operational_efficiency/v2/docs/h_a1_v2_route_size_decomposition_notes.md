# H-A1 v2 Route-Size Decomposition Notes

## Question And Estimand

This secondary analysis asks how expected route distance and the resulting km per delivery vary with completed deliveries per route, and whether that route-size association differs between CCNY and home delivery. It does not re-estimate the primary delivery-weighted KPI.

Route distance is modeled with a Gamma log link. Log completed-delivery count is represented by a natural cubic spline with three degrees of freedom, interacted jointly with mode. Average weight and volume are adjustment controls. There is no offset and routes receive equal analysis weight.

## Shared Route-Size Support

Both modes have observed routes at every integer count from 1 to 19 completed deliveries. Predictions are restricted to that range.
The decomposition contains 1288 routes: 235 CCNY and 1053 home-delivery routes.
Predictions standardize both modes over the same pooled eligible route-level distribution of average weight and volume. This is an associational standardization, not an intervention.

## Interaction Test

The joint route-robust test of the three mode-by-count-spline terms gives chi-square 23.03 on 3 df (p = 3.98e-05). This supports describing different route-size curve shapes in the recorded-distance analysis, but it is not a causal interaction.
In the post-audit distance <=500 km diagnostic, the joint test gives p = <2e-16.

## Standardized Predictions

- 1 delivery: predicted route distance CCNY 32.8 km and home delivery 153.9 km; predicted km/delivery 32.77 and 153.94, respectively; route-distance ratio 0.213.
- 5 deliveries: predicted route distance CCNY 34.6 km and home delivery 132.8 km; predicted km/delivery 6.92 and 26.56, respectively; route-distance ratio 0.26.
- 10 deliveries: predicted route distance CCNY 38.2 km and home delivery 96.1 km; predicted km/delivery 3.82 and 9.61, respectively; route-distance ratio 0.397.
- 15 deliveries: predicted route distance CCNY 38.4 km and home delivery 121.5 km; predicted km/delivery 2.56 and 8.1, respectively; route-distance ratio 0.316.
- 19 deliveries: predicted route distance CCNY 38.1 km and home delivery 154.3 km; predicted km/delivery 2 and 8.12, respectively; route-distance ratio 0.247.

The fitted CCNY route-distance curve is comparatively flat across the shared range, while the recorded-distance home-delivery curve falls through the middle of the range and turns upward at larger route sizes. Consequently, km per delivery decreases strongly with route size for CCNY and remains higher for home delivery throughout the shared range.

## Distance-Plausibility Sensitivity

- 1 delivery: primary ratio 0.213; distance <=500 km diagnostic ratio 0.247.
- 5 deliveries: primary ratio 0.26; distance <=500 km diagnostic ratio 0.306.
- 10 deliveries: primary ratio 0.397; distance <=500 km diagnostic ratio 0.412.
- 15 deliveries: primary ratio 0.316; distance <=500 km diagnostic ratio 0.483.
- 19 deliveries: primary ratio 0.247; distance <=500 km diagnostic ratio 0.526.
The upward home-delivery turn at large route sizes is not stable after excluding the five primary-scope source distances above 500 km. In that diagnostic, predicted home-delivery route distance declines across the range and the CCNY/home ratio moves closer to one as route size increases. The direction of lower predicted CCNY distance remains unchanged.

## Interpretation

The decomposition indicates that route size is operationally important and that the mode difference is not constant across route sizes. It does not mean that adding deliveries would causally produce the fitted changes. Route size reflects demand, geography, dispatch design, service rules, and consolidation.
This model helps explain why delivery count should not be inserted as an ordinary confounder in the primary KPI-aligned model: conditioning on count asks a different, mechanism-oriented question and removes part of the observed consolidation pattern.

## Diagnostics And Guardrails

Both decomposition fits converged; maximum normalized gradient = 1.15e-05.
- Pointwise intervals use route-level HC1 sandwich uncertainty.
- The spline has three degrees of freedom as specified; no payload interactions were added.
- Sparse exact-count cells are shown through route counts and should receive less interpretive weight.
- CCNY distances remain route-pattern modeled while home-delivery distances are recorded.
- The >500 km diagnostic is post-audit and does not validate a corrected distance threshold.
- This is adjusted association evidence, not a causal, emissions, or final net-impact result.
- No evidence from `ad_hoc/` is used.
