---
output:
  pdf_document: default
  html_document: default
---
# Central 7 / 3 km Route-Efficiency Modeling Notes

## Purpose

This module applies the pre-specified H-A1 v2 model family to the cleaned central-seven / 3 km population. It contains a KPI-aligned delivery-weighted P0-P4 sequence, a separate equal-route route-size interaction model, and the former central OLS specification retained only as a legacy sensitivity.

## Notation

For route i: D_i is route distance in km; N_i is completed deliveries; M_i is 1 for CCNY and 0 for home delivery; Wbar_i and Vbar_i are average delivery weight and volume; and B_k(log N_i) are the three natural-spline basis terms for route size.

## P0: KPI-Reproduction Baseline

$$
\log E(D_i) = \log(N_i) + \alpha + \beta M_i
$$

P0 uses a Gamma working mean with log link, offset log(N_i), and analysis weight N_i. The implemented parameterization fits D_i/N_i with weight N_i; for the Gamma log-link coefficient objective this is algebraically equivalent to fitting D_i with offset log(N_i) and the same weight. Route-level HC1 sandwich uncertainty is used.

## P1-P3: Payload Adjustment

P1 adds log(1 + Wbar_i), P2 adds log(1 + Vbar_i), and the primary adjusted P3 model includes both:

$$
\log E(D_i) = \log(N_i) + \alpha + \beta M_i + \gamma_W\log(1+\bar W_i) + \gamma_V\log(1+\bar V_i)
$$

Average weight and volume are adjustment controls. Their coefficients are not interpreted as causal payload effects or proof that all confounding is removed.

## P4: Calendar-Week Sensitivity

P4 adds calendar-week fixed effects to P3. It is a temporal sensitivity, not the primary payload-adjusted model.

## R1: Route-Size Decomposition

$$
\log E(D_i) = \alpha + \beta M_i + \sum_{k=1}^{3}\gamma_k B_k(\log N_i) + \sum_{k=1}^{3}\delta_k M_i B_k(\log N_i) + \theta_W\log(1+\bar W_i) + \theta_V\log(1+\bar V_i)
$$

R1 models route distance directly with a Gamma log link, equal route weights, no offset, a three-degree natural spline for log delivery count, and the full mode-by-spline interaction. Predictions are restricted to delivery counts observed in both modes.

## Legacy OLS Sensitivity

The former central model is retained but is no longer the headline model: log(D_i/N_i) is regressed on mode, log average weight, log maximum weight, and calendar-week fixed effects with equal route weights.

## Main Result

- P0 model-eligible CCNY/home ratio: 0.182 (95% robust CI 0.164 to 0.203; p <2e-16).
- P0 uses 689 positive-distance routes representing 4507 completed deliveries. 10 retained home-delivery routes have nonpositive recorded distance and remain in the descriptive scope audit but cannot enter the Gamma model.
- P3 primary adjusted CCNY/home ratio: 0.252 (95% robust CI 0.209 to 0.304; p <2e-16).
- P3 standardized km per delivery: CCNY 4.621; home delivery 18.324.
- P4 week-adjusted sensitivity ratio: 0.258 (95% robust CI 0.217 to 0.307).
- P3 joint robust Wald test for average weight and volume controls: p = <2e-16.
- Legacy OLS sensitivity ratio: 0.541 (95% conventional OLS CI 0.461 to 0.635).

## Route-Size Result

The shared delivery-count support is N = 1 to 15. The joint robust test of the three mode-by-count-spline terms gives chi-square 72.71 on 3 df (p = 1.12e-15).
- At N = 1, standardized CCNY/home route-distance ratio: 0.273 (pointwise 95% CI 0.234 to 0.319).
- At N = 5, standardized CCNY/home route-distance ratio: 0.312 (pointwise 95% CI 0.283 to 0.343).
- At N = 10, standardized CCNY/home route-distance ratio: 0.417 (pointwise 95% CI 0.385 to 0.451).
- At N = 15, standardized CCNY/home route-distance ratio: 0.518 (pointwise 95% CI 0.439 to 0.611).

## Bootstrap Diagnostics

- Route km per completed delivery: home/CCNY ratio 5.39 (bootstrap diagnostic interval 4.85 to 6.01).
- Delivery-company vehicle minutes per completed delivery: home/CCNY ratio 2.71 (bootstrap diagnostic interval 2.36 to 3.09).
- Delivery-vehicle footprint-minutes per completed delivery: home/CCNY ratio 2.71 (bootstrap diagnostic interval 2.36 to 3.11).

## Scope Audit

- ccny: 204 retained distance routes (204 model-eligible; 0 nonpositive-distance exclusions), 2025 completed deliveries, 3.84 aggregate route km per delivery.
- home_delivery: 495 retained distance routes (485 model-eligible; 10 nonpositive-distance exclusions), 2526 completed deliveries, 20.687 aggregate route km per delivery.

## Home-Delivery Distance Quality

- The central-7 / 3 km distance screen excludes 19 reviewed home-delivery routes (63 completed deliveries) above the area-specific high-tail review fence of 230.107 km.
- The quarantined set contains 2 probable reporting errors and 17 unresolved scope/provenance cases. Excluded routes remain in time, coverage, recorded-distance sensitivity, and other non-distance analyses; no replacement distance is imputed.

## Generated Model Artifacts

- `central7_3km_model_coefficients.csv`: P0-P4 delivery-weighted Gamma coefficient table.
- `central7_3km_primary_model_comparison.csv`: headline mode ratios for P0-P4.
- `central7_3km_primary_standardized_results.csv`: model-standardized km-per-delivery results.
- `central7_3km_route_size_interaction_test.csv`, predictions, and contrasts: R1 route-size decomposition.
- `central7_3km_legacy_ols_model_coefficients.csv`: former central model retained as sensitivity only.

## Guardrails

- This is an adjusted association, not a causal estimate.
- The home-delivery geography uses publishable postcode-centroid stop proxies, not exact home coordinates.
- The 3 km catchment is a straight-line circular catchment, not a walking-network service area and not clipped to an official Oslo boundary.
- P0-P4 and R1 are adjusted observational association models, not causal effects of delivery mode, payload, or route size.
- P4 has a substantially higher information-matrix condition number because it adds 30 week indicators; it is retained as a sensitivity, and its mode ratio remains close to P3.
- CCNY route distances remain partly route-pattern modelled while home-delivery distances are recorded; the current route-level HC1 uncertainty does not account for reuse of recurring CCNY route patterns.
- Delivery-company time and congestion-pressure diagnostics exclude customer pickup travel and waiting time.
- Bootstrap intervals are route-level uncertainty diagnostics, not causal confidence intervals.
