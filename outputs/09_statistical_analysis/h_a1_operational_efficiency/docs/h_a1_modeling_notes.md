# H-A1 Modeling Notes: Adjusted Route-Km Intensity

## What H-A1 Tests

H-A1 asks whether CCNY routes are associated with better route efficiency than home-delivery routes after adjusting for observed route delivery weight and calendar week.

The statistical target is an adjusted association, not a causal effect of offering CCNY. The pilot was not randomized, and route planning, geography, customer selection, product mix, and service eligibility may still differ between CCNY and home delivery after adjustment.

## Main Finding

- In the preferred `ccny_p95` common-support log-linear model, CCNY has an adjusted route-km-per-completed-delivery ratio of `0.59` relative to home delivery.
- This corresponds to approximately `41%` lower route-km per completed delivery for CCNY, with 95% CI `0.519` to `0.672` and two-sided p-value `2.380e-15`.
- The inverse of the headline ratio is about `1.694`, meaning the headline model is directionally consistent with CCNY having higher completed-delivery density per route-km.

Plain-language interpretation: within the observed pilot/common-support route data, and after adjusting for average delivery weight, maximum delivery weight, and week, CCNY routes still use fewer route kilometres per completed delivery than home delivery. This strengthens the descriptive finding, but it does not prove causation.

## How To Interpret The CCNY Coefficient

`CCNY_i` is a binary route indicator: `CCNY_i = 1` for CCNY routes and `CCNY_i = 0` for home-delivery routes. The coefficient `beta_1` is estimated on the log route-km-per-completed-delivery scale, so it should be interpreted after exponentiation.

For the headline model, `beta_1 = -0.527`. Exponentiating gives `exp(beta_1) = 0.59`, which means CCNY has an adjusted route-km-per-completed-delivery level that is `0.59` times the home-delivery level, conditional on the included weight controls and week fixed effects.

The percent difference is `(exp(beta_1) - 1) * 100 = -41%`. In words: within the `ccny_p95` common-support sample, CCNY is associated with about `41%` lower route-km per completed delivery than home delivery after adjustment.

The adjusted coefficient should be read alongside the descriptive and unadjusted results:

- Full descriptive aggregate: CCNY `4.347` km/delivery; home delivery `15.696` km/delivery; descriptive ratio `0.277` (`-72.3%`).
- Payload-harmonized descriptive aggregate: CCNY `4.446` km/delivery; home delivery `16.01` km/delivery; descriptive ratio `0.278` (`-72.2%`).
- M0 unadjusted full-scope log model: CCNY/home ratio `0.35` (`-65%`).
- M2 adjusted common-support headline model: CCNY/home ratio `0.59` (`-41%`).

The descriptive gap is larger than the adjusted headline model gap. This means payload composition, week, and common-support restrictions explain part of the raw CCNY/home difference. They do not remove the association: the adjusted model still estimates lower route-km per completed delivery for CCNY. This is evidence progression across descriptive, unadjusted, and adjusted analyses, not a causal decomposition.

## How To Interpret Weight Coefficients

The headline model is log-log in the weight terms: `log(km_per_delivery) ~ beta * log(1 + weight)`. Therefore, `exp(beta)` for a weight term is not the effect of adding one kilogram. It is the multiplier for an `e`-fold change in `1 + weight`, conditional on the other variables in the model.

A more intuitive scale is doubling. In the headline model, the average-weight coefficient is `1.937`, so doubling `1 + avg_weight_per_delivery_kg` is associated with an approximate route-km intensity multiplier of `2^1.937 = 3.83`, holding max delivery weight, CCNY status, and week fixed.

The max-weight coefficient is `-1.979`, so doubling `1 + max_delivery_weight_kg` is associated with an approximate multiplier of `2^-1.979 = 0.254`, holding average delivery weight, CCNY status, and week fixed.

These two conditional weight interpretations are difficult to read as standalone operational effects because average delivery weight and maximum delivery weight are correlated. They are included to adjust for payload composition; the CCNY coefficient is the target result.

## Weight And Week Significance

The two weight terms are jointly statistically significant in the headline common-support model (`F = 681.149`, p < 2.2e-16`). This supports treating payload composition as relevant to route-km intensity, while still treating the individual weight coefficients as adjustment controls rather than substantive claims.

In the same common-support sample, average and maximum delivery weight are correlated: raw avg/max correlation `0.707`, log avg/log max correlation `0.853`. VIFs are CCNY `1.655`, log avg weight `5.047`, and log max weight `3.892`.

Week fixed effects are included as nuisance controls for calendar and pilot-timing differences such as operational learning, staffing, routing changes, rollout timing, seasonality, or traffic conditions. They are not target findings. In the headline model, the week fixed effects are not jointly significant at the 5% level (`F = 1.333`, p = `0.1089`), so H-A1 should not claim a clear time or learning effect from this model.

## Unit Of Analysis And Data Scope

- One row is one route. Delivery-row models are not used because route distance is measured at route level; repeating route distance across deliveries would create artificial precision.
- The outcome in the main model is `km_per_completed_delivery = route_distance_km / completed_delivery_rows`.
- Weight adjustment uses `avg_weight_per_delivery_kg` and `max_delivery_weight_kg`. Total route weight is not used as a predictor because it mechanically increases with the number of deliveries.
- Volume is not included as a regression covariate in H-A1 v1. The M2 common-support sample is still inherited from the existing payload-harmonization table, which filters routes using both maximum single-delivery weight and maximum single-delivery volume. Therefore M2 is a weight-adjusted regression on a weight-and-volume-filtered route scope, not a volume-adjusted regression.

## Outcome Skewness And Log Scale

The skewness diagnostic is calculated on the model outcome using the standardized third central moment:

```text
skewness(x) = mean((x_i - mean(x))^3) / sd(x)^3
```

Pooled values are relevant because the regression is fitted on pooled route-level data with `ccny_indicator` as a predictor. By-mode values are also shown because pooled skewness can partly reflect a mixture of groups with different means, variances, and sample sizes. These are scale diagnostics for the outcome, not proof that the fitted residuals are normal.

- `full_oslo_pilot_scope`, `pooled`: n = 3199; mean = `28.524`, median = `13.4`, p95 = `106.466`, max = `5560.465`; skewness on original scale = `45.936`, skewness on log scale = `0.568`.
- `full_oslo_pilot_scope`, `ccny`: n = 270; mean = `8.579`, median = `4.95`, p95 = `29.464`, max = `42.739`; skewness on original scale = `1.974`, skewness on log scale = `0.645`.
- `full_oslo_pilot_scope`, `home_delivery`: n = 2929; mean = `30.363`, median = `14.346`, p95 = `110.73`, max = `5560.465`; skewness on original scale = `44.163`, skewness on log scale = `0.67`.
- `payload_harmonized_ccny_p95`, `pooled`: n = 1298; mean = `31.074`, median = `11.322`, p95 = `117.668`, max = `5560.465`; skewness on original scale = `32.758`, skewness on log scale = `0.641`.
- `payload_harmonized_ccny_p95`, `ccny`: n = 245; mean = `8.835`, median = `4.95`, p95 = `31.268`, max = `42.739`; skewness on original scale = `1.901`, skewness on log scale = `0.638`.
- `payload_harmonized_ccny_p95`, `home_delivery`: n = 1053; mean = `36.248`, median = `13.047`, p95 = `126.438`, max = `5560.465`; skewness on original scale = `29.64`, skewness on log scale = `0.674`.

These diagnostics support using the log scale: route-km per completed delivery is right-skewed within both modes and especially in home delivery, while the log-transformed outcome is much closer to symmetric. The Gaussian assumption in M0-M2 still applies to residuals on the log scale, so residual diagnostics remain necessary.

## Weight Covariates, Log Scale, And Collinearity

The adjusted models use two weight controls: `avg_weight_per_delivery_kg` captures the typical delivery weight on a route, while `max_delivery_weight_kg` captures whether the route contains one unusually heavy delivery. These are adjustment controls, not target findings; the individual weight coefficients should not be interpreted as substantive project results.

The model uses `log(1 + weight)` for the headline weight controls because the weight variables are right-skewed and because a raw-kilogram linear effect is unlikely to be constant over the whole payload range. The log form gives a diminishing-marginal-effect working scale and reduces the influence of extreme payload values. This is a functional-form choice, not proof that the true relationship is logarithmic.

Pooled weight-distribution diagnostics:

- `full_oslo_pilot_scope`, `avg_weight_per_delivery_kg`: n = 3192; median = `93.071`, p95 = `373.49`, max = `2067.05`, skewness = `4.197`.
- `full_oslo_pilot_scope`, `max_delivery_weight_kg`: n = 3192; median = `212.755`, p95 = `700.846`, max = `2067.05`, skewness = `1.803`.
- `full_oslo_pilot_scope`, `log_avg_weight_per_delivery_kg`: n = 3192; median = `4.544`, p95 = `5.926`, max = `7.634`, skewness = `-0.36`.
- `full_oslo_pilot_scope`, `log_max_delivery_weight_kg`: n = 3192; median = `5.365`, p95 = `6.554`, max = `7.634`, skewness = `-1.006`.
- `payload_harmonized_ccny_p95`, `avg_weight_per_delivery_kg`: n = 1298; median = `55.82`, p95 = `112.155`, max = `222.63`, skewness = `0.924`.
- `payload_harmonized_ccny_p95`, `max_delivery_weight_kg`: n = 1298; median = `117.935`, p95 = `205.565`, max = `224.7`, skewness = `-0.085`.
- `payload_harmonized_ccny_p95`, `log_avg_weight_per_delivery_kg`: n = 1298; median = `4.04`, p95 = `4.729`, max = `5.41`, skewness = `-1.508`.
- `payload_harmonized_ccny_p95`, `log_max_delivery_weight_kg`: n = 1298; median = `4.779`, p95 = `5.331`, max = `5.419`, skewness = `-2.064`.

Average delivery weight and maximum delivery weight are correlated, so the two weight controls should be treated as joint adjustment variables. Collinearity diagnostics for the current adjusted model predictors are:

- `full_oslo_pilot_scope`: raw avg/max correlation = `0.797`, log avg/log max correlation = `0.894`; VIFs: CCNY `1.351`, log avg weight `5.502`, log max weight `5.016`.
- `payload_harmonized_ccny_p95`: raw avg/max correlation = `0.707`, log avg/log max correlation = `0.853`; VIFs: CCNY `1.655`, log avg weight `5.047`, log max weight `3.892`.

## What `ccny_p95` Means Here

`ccny_p95` means that the common-support cutoffs are calculated from the CCNY route distribution. For this run, the 95th-percentile cutoff for route-level maximum single-delivery weight is `224.864 kg`, and the 95th-percentile cutoff for route-level maximum single-delivery volume is `1.236699 m3`.

A route is included in the M2 common-support sample if its maximum single-delivery weight is <= `224.864 kg` and its maximum single-delivery volume is <= `1.236699 m3`. These are sample-selection cutoffs, not confidence intervals. Volume is mentioned here only because the inherited common-support sample uses it as a filter; the H-A1 regression itself does not estimate a volume coefficient.

Calling the `ccny_p95` adjusted log-linear model the headline model means it is the preferred H-A1 association estimate: it is interpretable, aligned with the existing km-per-delivery evidence, and uses the more comparable payload scope. It is not a final causal or environmental claim.

## Model Ladder And Why Each Model Exists

### M0: Unadjusted Log-Linear Model

```text
y_i = log(km_per_completed_delivery_i)

y_i | CCNY_i ~ N(mu_i, sigma^2)
mu_i = beta_0 + beta_1 * CCNY_i

equivalently:
y_i = beta_0 + beta_1 * CCNY_i + epsilon_i
epsilon_i ~ N(0, sigma^2)
```

M0 is an ordinary log-linear Gaussian regression: the normality assumption is for the residuals on the log route-km-per-delivery scale, not for route-km per delivery itself. It asks whether CCNY and home delivery differ in route-km per completed delivery before weight or week adjustment.

### M1 And M2: Adjusted Log-Linear Models

```text
y_i = log(km_per_completed_delivery_i)

y_i | X_i ~ N(mu_i, sigma^2)
mu_i = beta_0
  + beta_1 * CCNY_i
  + beta_2 * log(1 + avg_weight_per_delivery_kg_i)
  + beta_3 * log(1 + max_delivery_weight_kg_i)
  + gamma_week[route_year_week_i]

equivalently:
y_i = mu_i + epsilon_i
epsilon_i ~ N(0, sigma^2)
```

- M1 uses the full Oslo/pilot route scope.
- M2 uses the `ccny_p95` common-support route scope and is the headline H-A1 model.

The log-linear model is the headline model because it directly models the business metric already used in the descriptive analysis: route kilometres per completed delivery. The log scale is useful because the metric is positive and skewed, and `exp(beta_ccny)` has a clean ratio interpretation.

### Weight Functional-Form Sensitivities

The W-models keep the same route-level outcome and week adjustment but vary the weight controls. They test whether the CCNY estimate depends on using both log-transformed weight variables in the headline specification.

- `M2_common_support_weight_adjusted_log_headline`: adjusted CCNY/home route-km ratio `0.59`; 95% CI `0.519` to `0.672`; p-value `2.380e-15`.
- `W1_full_log_avg_weight_only`: adjusted CCNY/home route-km ratio `0.628`; 95% CI `0.551` to `0.715`; p-value `2.707e-12`.
- `W2_common_support_log_avg_weight_only`: adjusted CCNY/home route-km ratio `0.324`; 95% CI `0.271` to `0.388`; p-value `6.231e-33`.
- `W3_full_log_max_weight_only`: adjusted CCNY/home route-km ratio `0.324`; 95% CI `0.285` to `0.369`; p-value `5.410e-62`.
- `W4_common_support_log_max_weight_only`: adjusted CCNY/home route-km ratio `0.214`; 95% CI `0.186` to `0.247`; p-value `1.355e-86`.
- `W5_full_raw_avg_max_weight`: adjusted CCNY/home route-km ratio `0.41`; 95% CI `0.369` to `0.456`; p-value `3.770e-58`.
- `W6_common_support_raw_avg_max_weight`: adjusted CCNY/home route-km ratio `0.416`; 95% CI `0.365` to `0.473`; p-value `2.364e-38`.

The sensitivity models are interpretation checks, not replacements for the headline model. All W-model CCNY/home ratios remain below 1, so the direction is stable across the one-weight and raw-weight specifications. The magnitude is sensitive to the weight functional form: across W1-W6, the adjusted ratios range from `0.214` to `0.628`.

### Weighted Log-Linear Sensitivities

The weighted variants use `completed_delivery_rows` as weights. These ask whether the result changes when routes with more completed deliveries receive more influence. They are sensitivities because the unweighted route-level model is the cleaner answer to the route-level association question.

### Gamma GLM Robustness Models

```text
route_distance_km_i ~ Gamma(mean = mu_i, log link)

log(mu_i) =
  log(completed_delivery_rows_i)
  + beta_0
  + beta_1 * CCNY_i
  + beta_2 * log(1 + avg_weight_per_delivery_kg_i)
  + beta_3 * log(1 + max_delivery_weight_kg_i)
  + gamma_week[route_year_week_i]
```

The Gamma model estimates the same broad route-km-intensity question by modeling total route distance and using completed deliveries as an offset. It is treated as robustness, not headline, because it requires a positive continuous outcome and a Gamma mean-variance relationship, and the full-scope Gamma model did not converge. The common-support Gamma model did converge and points in the same direction as the headline log-linear model.

### Count-Rate Companion Models

```text
completed_delivery_rows_i ~ count family

log(E(completed_delivery_rows_i)) =
  log(route_distance_km_i)
  + beta_0
  + beta_1 * CCNY_i
  + beta_2 * log(1 + avg_weight_per_delivery_kg_i)
  + beta_3 * log(1 + max_delivery_weight_kg_i)
  + gamma_week[route_year_week_i]
```

These models flip the outcome: instead of route kilometres per delivery, they model completed deliveries per route-km. `log(route_distance_km_i)` is an offset. `exp(beta_ccny) > 1` means higher adjusted delivery density for CCNY.

Poisson is relevant because completed deliveries are counts. It is not used as the headline model because deliveries are not random events occurring along a neutral exposure. Routes are planned, and route distance is partly a result of the same operational design that determines the number of deliveries. Also, the Poisson equidispersion assumption is not supported here: the common-support Poisson residual deviance/df is about `3.899`.

Quasi-Poisson keeps the same mean structure but adjusts standard errors for overdispersion. It does not have an ordinary likelihood, so AIC is not reported. Negative binomial explicitly models overdispersion and fits the count-rate framing better here; the common-support negative-binomial residual deviance/df is about `1.043`.

## Count-Rate Companion Results

- The common-support negative-binomial model estimates an adjusted delivery-density ratio of `1.495` for CCNY versus home delivery, with 95% CI `1.315` to `1.699` and p-value `7.432e-10`.
- The common-support quasi-Poisson model estimates a delivery-density ratio of `1.78`, but with overdispersion-adjusted inference and no AIC.
- These count-rate models support the same direction as the headline log-linear model: CCNY appears more route-efficient in the observed adjusted association analysis.

- `C1_full_poisson_delivery_density`: delivery-density ratio 1.568; residual deviance/df: 3.465; AIC: 22601.339.
- `C2_common_support_poisson_delivery_density`: delivery-density ratio 1.78; residual deviance/df: 3.899; AIC: 9726.078.
- `C3_full_quasipoisson_delivery_density`: delivery-density ratio 1.568; residual deviance/df: 3.465; AIC: not available.
- `C4_common_support_quasipoisson_delivery_density`: delivery-density ratio 1.78; residual deviance/df: 3.899; AIC: not available.
- `C5_full_negative_binomial_delivery_density`: delivery-density ratio 1.186; residual deviance/df: 1.035; AIC: 17985.985; theta: 4.163.
- `C6_common_support_negative_binomial_delivery_density`: delivery-density ratio 1.495; residual deviance/df: 1.043; AIC: 7542.218; theta: 3.467.

## Assumptions And Diagnostics

- Shared observational assumption: these models adjust for observed weight and week only. They do not remove all confounding from geography, route planning, service eligibility, customer selection, or product mix.
- Shared unit assumption: routes are treated as analysis units. Repeated route patterns, route planners, vehicles, or pickup-point structures are not explicitly modeled in H-A1 v1.
- Log-linear assumption: log route-km per completed delivery is an adequate working scale for the association estimate. Nonpositive route distances are excluded and audited.
- Weight-control assumption: average and maximum delivery weight are included as adjustment controls. Their coefficients are not interpreted as standalone findings, especially because the two variables are correlated.
- Gamma assumption: route distance is positive continuous and follows the Gamma working mean-variance structure. The full-scope Gamma model did not converge, so it should not be used as headline evidence.
- Poisson assumption: the conditional mean equals the conditional variance. The residual deviance/df values above 3 show overdispersion, so plain Poisson standard errors are too optimistic.
- Quasi-Poisson assumption: the Poisson mean structure is retained while allowing overdispersion. It is useful for standard errors but not AIC comparison.
- Negative-binomial assumption: overdispersion can be represented by the negative-binomial variance structure. This is the most plausible count-rate companion among the count models tested here, but it remains observational.

## Dataset Audit

- `full_oslo_pilot_scope`: 3265 route rows; 3192 adjusted-model eligible rows; 66 nonpositive route-distance rows excluded from log/offset models; 73 total rows excluded from adjusted models.
- `payload_harmonized_ccny_p95`: 1313 route rows; 1298 adjusted-model eligible rows; 15 nonpositive route-distance rows excluded from log/offset models; 15 total rows excluded from adjusted models.

## Model Warnings

- `S3_full_gamma_offset` warning: glm.fit: algorithm did not converge. This model should be treated as diagnostic rather than headline evidence.

## Guardrails

- H-A1 supports an adjusted association statement, not a causal statement.
- The result is about route-km efficiency, not emissions.
- The result is not a final net-impact claim.
- No `ad_hoc/` outputs are used.
- The headline result remains the `ccny_p95` adjusted log-linear route-km-per-completed-delivery model.
