# H-A1 Modeling V2 Statistical Specification

Date: 2026-08-13

Status: accepted and implemented through the P0-P4 primary checkpoint and
route-size decomposition. The stability grid, pattern-aware uncertainty, and
publication selection remain pending. No v2 model is a publication result
until those results are diagnosed and reviewed.

## 1. Research Questions

H-A1 v2 separates three questions that were previously mixed together.

1. **Observed operational performance:** How many delivery-van route
   kilometres were used per completed delivery in each observed delivery
   system?
2. **Payload-adjusted route association:** Among routes inside the current
   CCNY service envelope, how does expected route-level km per completed
   delivery differ between CCNY and home delivery after standardizing
   route-average weight and volume?
3. **Route-size decomposition:** How does route distance and resulting km per
   delivery vary with completed deliveries per route, and does that
   association differ by delivery mode?

The first question is the decision KPI, the second is the primary adjusted
association analysis, and the third is a secondary operational decomposition.
They must not be presented as interchangeable estimates.

## 2. Claim Boundary

H-A1 is observational. Delivery mode was not randomized, and mode remains
entangled with geography, service eligibility, route planning, product mix,
customer selection, and distance measurement method.

The analysis may report observed route-km per completed delivery, adjusted
CCNY/home associations, stability across prespecified analyses, and
exploratory evidence about route size and consolidation.

The analysis may not report a causal effect of offering CCNY, a final
emissions reduction or net impact, an independently identified effect of
modeled versus observed distance, or a validated route-optimization or
predictive model.

## 3. Units, Variables, And Scope

### 3.1 Unit And Outcomes

One row represents one operational route. Route distance is a route-level
measure and must not be duplicated into delivery-row regressions.

Primary adjusted outcome:

```text
Y_i = route_distance_km_i / completed_delivery_rows_i
```

Secondary decomposition outcome:

```text
D_i = route_distance_km_i
```

with completed deliveries modeled flexibly as a predictor rather than imposed
as an offset.

### 3.2 Delivery Mode

```text
CCNY_i = 1 for CCNY routes
CCNY_i = 0 for home-delivery routes
```

### 3.3 Primary Payload Variables

```text
log_avg_weight_i = log(1 + route mean delivery weight in kg)
log_avg_volume_i = log(1 + route mean delivery volume in m3)
```

Mean payload measures describe the typical delivery carried by a route.
Maximum weight and volume remain important for defining the service-envelope
scope. They are not primary adjustment variables because maximum-to-average
gaps are strongly related to delivery count. Maximum values and gaps will be
examined in payload-form and route-size sensitivities.

Payload coefficients are controls, not target findings.

### 3.4 Primary Analysis Scope

The primary adjusted scope retains the existing `ccny_p95` rule for
continuity:

```text
maximum single-delivery weight <= 224.864 kg
maximum single-delivery volume <= 1.236699 m3
positive route distance
positive completed delivery count
complete route-average weight and volume
```

In v2 this is called the **CCNY p95 service-envelope scope**, not the
common-support sample. It excludes payloads above the operating envelope
represented by most CCNY routes, but it does not make the modes exchangeable
or guarantee multivariable overlap.

### 3.5 Scope Sensitivities

- Full Oslo/pilot scope with the same positivity and completeness rules.
- A strict two-sided marginal payload-range sensitivity. For each of mean
  weight, maximum weight, mean volume, and maximum volume, retain observations
  within the intersection of the mode-specific 1st-to-99th percentile ranges.
  The current audit retains 117 CCNY and 1,528 home-delivery routes before
  positive-distance exclusions.
- Report retention, mode counts, payload distributions, standardized mean
  differences, and sparse regions for every scope.

This rule establishes overlap in each marginal range but does not balance the
joint payload distributions or create exchangeability. Its name and
interpretation must not imply otherwise. Other cutoffs may be shown only as
labeled sensitivities.

## 4. Estimands

### 4.1 Observed System KPI

For each delivery mode `m`:

```text
KPI_m = sum(route_distance_km_i) / sum(completed_delivery_rows_i)
```

This gives completed deliveries equal influence and includes the observed
consolidation pattern. It is descriptive, not a regression estimand.

### 4.2 Primary Adjusted Estimand

> The primary adjusted H-A1 estimand is the CCNY-to-home-delivery ratio of
> expected arithmetic route-level km per completed delivery among
> positive-distance routes in the CCNY p95 service-envelope scope,
> standardized to the pooled delivery-weighted distribution of route-average
> weight and volume, with routes weighted by completed deliveries and without
> conditioning on delivery count or calendar week.

For a fitted conditional mean model, predict every route twice while
preserving its observed payload covariates:

```text
mu_hat_m = sum_i{ N_i * E_hat(Y_i | CCNY_i = m, payload_i) } / sum_i N_i
standardized ratio = mu_hat_1 / mu_hat_0
standardized difference = mu_hat_1 - mu_hat_0
```

These are associational standardizations. Setting the mode indicator for
prediction is a computational definition and must not be described as a
causal intervention.

Here `N_i` is completed deliveries on route `i`. Weighting aligns the adjusted
estimand with the operational KPI: a route with ten completed deliveries
represents ten delivered units, while a one-delivery route represents one.
This changes influence, not the unit of independent observation. The route
remains the analysis unit, and uncertainty must not treat deliveries within a
route as independent.

An equal-route adjusted model will be reported as a secondary sensitivity. It
answers a different question: expected performance for a randomly selected
route, giving small and large routes equal influence.

### 4.3 Route-Size Decomposition Estimand

The secondary estimand is the mode-specific expected route distance and
resulting km per delivery across the empirically overlapping delivery-count
range, standardized over the same payload variables.

Delivery count is not called a confounder here. It is an operational design
and demand variable that may be part of how CCNY achieves its observed
performance.

## 5. Primary Model And Nested Ladder

Use a Gamma generalized linear model with log link directly on route-level km
per completed delivery:

```text
Y_i | X_i ~ Gamma(mu_i, phi)

log(mu_i) = beta_0
          + beta_1 * CCNY_i
          + beta_2 * log_avg_weight_i
          + beta_3 * log_avg_volume_i

model weight_i = completed_delivery_rows_i
```

No delivery-count offset is needed in the written primary formulation because
the response is already km per delivery. Fitting route distance with
`offset(log(completed deliveries))` gives the same coefficients under this
Gamma log-link specification and is not independent robustness.

Completed deliveries enter as model weights, not as a normal predictor. This
retains consolidation as part of observed operational performance while
aligning the adjusted target with the KPI. Adding delivery count as a predictor
would instead condition on route size and belongs only in the route-size
decomposition.

The primary model omits calendar week. Week is a nuisance sensitivity because
its joint contribution was weak in the current service-envelope model and its
inclusion did not materially change the existing CCNY estimate.

All models below use the same complete-case service-envelope rows:

1. **P0, mode only:** `CCNY` only.
2. **P1, weight adjusted:** add log route-average delivery weight.
3. **P2, volume adjusted:** add log route-average delivery volume instead of
   weight.
4. **P3, weight and volume adjusted:** add both primary payload variables. P3
   is the proposed primary model.
5. **P4, week sensitivity:** add calendar-week fixed effects to P3.

For each step report standardized arithmetic means, ratio, percent difference,
absolute difference, 95% confidence intervals, two-sided p-value, sample size,
convergence, and the change in the CCNY estimate. Joint tests may describe
added information, but variable retention is not decided by p-values alone.

P0 must reproduce the descriptive KPI ratio on the identical positive-distance
complete-case rows. This is an implementation check linking the model ladder
to the decision metric.

## 6. Payload Form And Collinearity

The primary log-linear payload form is a parsimonious working model. Assess it
with:

- distributions and skewness by mode and scope;
- pairwise raw and log correlations;
- VIF-style diagnostics;
- partial-residual or comparable functional-form plots;
- natural cubic splines with three degrees of freedom for each log-average
  payload measure;
- a sensitivity adding maximum weight and maximum volume;
- a sensitivity using average payload plus max-to-average weight and volume
  gaps.

If the CCNY ratio changes materially across plausible forms, report the range
and do not present P3 as uniquely determined. Individual payload coefficients
must not receive operational or causal interpretations when collinearity makes
their conditional meaning unstable.

### 6.1 Very Small Payload Values

The p95 service-envelope rule controls the upper payload tail only. It does not
validate unusually small payload values or create a lower overlap boundary.

The current audit found few extremely small routes: one home-delivery route at
0.10 kg average weight, two CCNY and four home-delivery routes at or below 1 kg,
and four CCNY and five home-delivery routes at or below 0.01 m3 average volume.
Their delivery-level payload totals reconcile with route totals, so they are
not automatic calculation or join errors. Small IKEA items can also be valid.

Therefore:

- flag the smallest payload records for source and unit review;
- do not exclude a route merely because its payload is small;
- audit results using lower-bound sensitivities at average weight below 0.5
  and 1 kg and average volume below 0.005 and 0.01 m3;
- report whether these exclusions materially alter the CCNY estimate.

These are data-quality sensitivities, not alternative preferred samples.

### 6.2 One-Delivery Routes

One-delivery routes are retained in the KPI and primary model. They represent
real dispatches and are part of observed system efficiency. Removing them would
change the question to performance conditional on achieving consolidation.

The current full-scope audit found 28 of 270 CCNY routes and 215 of 2,995
home-delivery routes with one completed delivery. Their km/delivery is
naturally high because the entire route distance is assigned to one delivery.
This is not by itself an error or an outlier criterion.

Report one-delivery route frequency by mode and run a labeled sensitivity
restricted to routes with at least two deliveries. The p95 service-envelope
rule does not replace this check because payload eligibility and consolidation
are different dimensions.

## 7. Route-Size Decomposition

Use a Gamma log-link model for positive route distance without an offset:

```text
D_i | X_i ~ Gamma(mu_i, phi)

log(mu_i) = beta_0
          + beta_1 * CCNY_i
          + f(log(completed_delivery_rows_i))
          + CCNY_i * f(log(completed_delivery_rows_i))
          + beta_2 * log_avg_weight_i
          + beta_3 * log_avg_volume_i
```

`f()` is a natural cubic spline with three degrees of freedom. The interaction
is tested jointly and all corresponding main effects remain in the model.

Report standardized predicted route distance and predicted km per delivery for
both modes only across delivery counts supported by both groups. Show route
counts by mode with the predictions. This analysis describes how the mode
association varies with route size; it does not estimate the causal effect of
adding deliveries to a route.

## 8. Interaction Policy

The only prespecified substantive interaction in v2 is:

```text
delivery mode x flexible delivery count
```

No payload interaction is included in the primary adjusted model. This keeps
the main CCNY coefficient interpretable and avoids adding interactions without
a stable operational rationale.

Delivery-mode interactions with average weight, average volume, and payload
gaps may be used only as exploratory diagnostics. They require a joint test,
adequate observations from both modes, marginal predictions with confidence
intervals, and retesting after flexible delivery-count adjustment.

The earlier mode-by-weight-gap pattern is not a current finding because it
disappeared after flexible route-size adjustment.

## 9. Model-Family And Estimand Sensitivities

### 9.1 Lognormal Sensitivity

Fit the same nested specifications using ordinary regression on `log(Y)`.
Report geometric-mean ratios directly. For arithmetic-mean standardization,
use a documented retransformation/smearing method. Check residual normality,
heteroskedasticity, and influence on the log scale.

Do not compare ordinary AIC from `lm(log(Y))` directly with Gamma AIC on `Y`
unless the transformation Jacobian is handled.

### 9.2 Equal-Route Sensitivity

Refit P3 without completed-delivery weights. This estimates the association
for a typical route rather than a delivered unit. Differences from the primary
model are interpreted as an estimand difference, not as model failure.

### 9.3 Legacy Count Models

Poisson, quasi-Poisson, and negative-binomial deliveries-per-km models remain
inverse-outcome sensitivities. They are not primary because route distance is
an endogenous operational result rather than a neutral exposure, and Poisson
equidispersion is violated in the current data.

## 10. Diagnostics And Stability

### 10.1 Gamma Diagnostics

- convergence and warnings;
- residual deviance and dispersion;
- deviance and quantile residual plots against fitted values and covariates;
- binned observed-versus-fitted calibration;
- influence measures and mode-coefficient deletion diagnostics;
- observed versus fitted variance by fitted-value bins;
- an audited influential-route sensitivity.

Outcome skewness alone is not evidence that Gamma assumptions hold.

### 10.2 Dependence And Uncertainty

All CCNY distances are modeled from 17 recurring route patterns, while
home-delivery distances are observed actual values. The model cannot separate
this measurement-method difference from delivery mode.

Report conventional model-based uncertainty for reproducibility, supplemented
with:

- heteroskedasticity-robust route-level uncertainty;
- a pattern-aware stratified bootstrap that resamples CCNY route patterns and
  home-delivery routes within mode;
- date-clustered uncertainty as a calendar-dependence sensitivity;
- leave-one-CCNY-pattern-out estimates.

Because only 17 CCNY distance patterns exist, statistical significance must
not be inferred from the narrowest interval alone. If uncertainty methods
disagree, the notes must foreground that instability.

### 10.3 Proportionate Required Sensitivities

The applied pilot analysis requires a focused set rather than every possible
cross-combination:

- service-envelope, full-scope, and strict marginal-range samples;
- delivery-weighted Gamma and delivery-weighted lognormal outcome families;
- weight only, volume only, and weight-plus-volume adjustment;
- no week versus week fixed effects;
- delivery-weighted versus equal-route estimation;
- all valid routes versus routes with at least two deliveries;
- all valid payloads versus prespecified very-small-payload exclusions;
- all routes versus influential-route sensitivity.

Summarize direction, magnitude, uncertainty, convergence, and sample size. The
goal is a stable conclusion and honest range, not the smallest p-value.

## 11. Output And Versioning Plan

Preserve current v1 outputs. Write v2 under:

```text
outputs/09_statistical_analysis/h_a1_operational_efficiency/v2/
```

Required outputs:

- `audit/h_a1_v2_dataset_audit.csv`
- `audit/h_a1_v2_scope_overlap_audit.csv`
- `data/h_a1_v2_model_dataset.csv`
- `tables/h_a1_v2_descriptive_kpi.csv`
- `tables/h_a1_v2_primary_model_ladder.csv`
- `tables/h_a1_v2_standardized_results.csv`
- `tables/h_a1_v2_payload_diagnostics.csv`
- `tables/h_a1_v2_model_diagnostics.csv`
- `tables/h_a1_v2_stability_grid.csv`
- `tables/h_a1_v2_route_size_predictions.csv`
- `tables/h_a1_v2_pattern_influence.csv`
- `figures/h_a1_v2_primary_effect.png`
- `figures/h_a1_v2_route_size_decomposition.png`
- `figures/h_a1_v2_payload_overlap.png`
- `figures/h_a1_v2_diagnostics.png`
- `docs/h_a1_v2_modeling_notes.md`

The v1 notes remain for provenance. After v2 is accepted, the decision log
must state what v2 supersedes, and reports must read model IDs from a small
publication-selection table rather than hard-code legacy M2.

## 12. Review Gates

1. Accept or revise this specification.
2. Build and audit the v2 dataset and scopes without fitting outcomes.
3. Review payload overlap and missingness.
4. Fit the nested primary ladder and diagnostics.
5. Review primary results before fitting decomposition and exploratory
   interactions.
6. Fit route-size decomposition and stability grid.
7. Select publication presentation based on estimand alignment, diagnostics,
   and stability.
8. Rewrite canonical notes, decision log, evidence memo, and report.

No report result is updated before gates 1 through 6 are reviewed.
