---
editor_options:
  markdown:
    wrap: 72
output: pdf_document
---

# H-A1 Modeling V2 Audit

Date: 2026-08-12

Status: planning and audit artifact. This document does not replace the
current H-A1 outputs and does not establish a new headline model.

## Purpose

This audit freezes the current H-A1 implementation before the
statistical analysis is reorganized. It distinguishes the questions
answered by the existing models, records unresolved assumptions, and
prevents exploratory diagnostics from being mistaken for publication
findings.

H-A1 remains an observational route-level analysis. It can support
adjusted association statements, not causal effects, emissions
reductions, or final net impact claims.

## Current Data And Analysis Samples

The current source is the route-level payload feature table with 3,265
unique routes: 270 CCNY and 2,995 home-delivery routes.

-   Full Oslo/pilot scope: 3,265 routes. Sixty-six routes have
    nonpositive route distance, and nine routes lack maximum delivery
    weight. The current adjusted models therefore use 3,192 routes.
-   Current `ccny_p95` scope: 1,313 routes, consisting of 245 CCNY and
    1,068 home-delivery routes. Fifteen routes have nonpositive route
    distance, leaving 1,298 routes in the current models.
-   The `ccny_p95` rule retains routes when maximum single-delivery
    weight is at or below 224.864 kg and maximum single-delivery volume
    is at or below 1.236699 m3. It is an upper-tail eligibility filter,
    not a two-sided overlap interval.
-   All 270 CCNY route distances are modeled values from 17 recurring
    clean route patterns, whereas all 2,995 home-delivery route distances
    are recorded as observed actual distances. Distance measurement method
    is therefore perfectly confounded with delivery mode. Within each CCNY
    pattern, the same modeled distance is reused while delivery count and
    payload can vary.

The lower end of payload overlap has not been formally restricted.
Whether very small deliveries are operationally relevant for both modes
remains an unresolved common-support decision for v2.

## The Outcome Is Not Yet A Single Estimand

All current analyses use the phrase "km per delivery," but they do not
estimate exactly the same quantity.

1.  The descriptive aggregate is total route kilometres divided by total
    completed deliveries within a mode. Every delivery contributes to
    the denominator, and routes with more deliveries have more
    influence.
2.  The unweighted log-linear model estimates a conditional difference
    in the geometric mean of route-level km per delivery. Every route
    has equal influence.
3.  The delivery-count-weighted log-linear models also operate on the
    geometric mean scale but give routes with more completed deliveries
    greater influence. They are not direct models of the arithmetic
    aggregate rate.
4.  The Gamma models estimate conditional arithmetic-mean ratios for
    route-level km per delivery, with each route as an observation.
5.  The count models reverse the outcome and estimate completed
    deliveries per route-km under count-distribution and offset
    assumptions.

The v2 specification must name which of these is the primary decision
estimand before naming a primary model family.

## Current Model Inventory

| Current component | Question actually answered | Proposed v2 role |
|------------------------|------------------------|------------------------|
| Descriptive full and `ccny_p95` aggregates | What route-km per delivery was observed in each system? | Descriptive benchmark |
| M0 unadjusted log-linear model | How do route-level geometric means differ by mode in the full scope? | Unadjusted model benchmark |
| M1/M2 weight-and-week log-linear models | How do route-level geometric means differ conditional on average weight, maximum weight, and week? | Primary candidate, subject to redesign |
| W1-W6 weight specifications | How sensitive is the mode coefficient to weight variable selection and transformation? | Payload functional-form sensitivity |
| S1/S2 delivery-count-weighted log models | What happens when larger routes receive more influence? | Estimand/weighting sensitivity |
| S3/S4 Gamma distance models with delivery offset | How do conditional arithmetic means of route-level km per delivery differ? | Primary-family candidate or robustness |
| C1-C6 count-rate models | How does completed-delivery density per route-km differ under Poisson, quasi-Poisson, or negative-binomial assumptions? | Secondary inverse-outcome sensitivity |
| Recent weight-gap interaction checks | Does the apparent mode difference vary with route payload heterogeneity? | Exploratory diagnostic only |
| Recent flexible delivery-count checks | Does route size explain the apparent weight-gap interaction? | Route-size decomposition diagnostic |

The recent interaction and flexible delivery-count checks were read-only
diagnostics. They have not been promoted into `R/10_modeling.R` or
canonical outputs.

## Findings That Remain Valid At This Checkpoint

-   The descriptive direction is clear: observed CCNY route-km per
    completed delivery is lower than home delivery in both the full and
    current payload-filtered scopes.
-   The current common-support log-linear model estimates a CCNY/home
    ratio of 0.590 (95% CI 0.519 to 0.672).
-   The current common-support Gamma model estimates a CCNY/home
    arithmetic-mean ratio of 0.516 (95% CI 0.422 to 0.632).
-   The direction remains below one across the implemented weight and
    model-family sensitivities, but the magnitude is not stable enough
    to summarize with one number without stating the estimand and
    specification.
-   Calendar-week fixed effects are not jointly significant in the
    current common-support weight-adjusted log model (F = 1.333, p =
    0.1089). Their inclusion changes the CCNY ratio very little in that
    sample.
-   Volume adds information beyond the current weight terms in
    preliminary diagnostics, but it is not yet part of the formal H-A1
    regression models.
-   The apparent delivery-mode-by-weight-gap interaction is strongly
    entangled with delivery count. After allowing a flexible
    mode-specific association between delivery count and route
    distance/intensity, the weight-gap interaction is not supported. It
    must not currently be reported as evidence that CCNY is less
    efficient for heterogeneous payloads.
-   Ordinary route-level standard errors treat 270 CCNY rows as independent
    even though their distance information comes from only 17 route patterns.
    Current confidence intervals and p-values do not fully represent this
    distance-data structure and should not be treated as final inferential
    uncertainty.

## Important Statistical Clarifications

### Gamma Direct Outcome Versus Distance Offset

For the current common-support specification, fitting a Gamma log-link
model directly to route-level km per delivery and fitting route distance
with `log(completed deliveries)` as an offset give identical regression
coefficients. The offset version expresses

``` text
E(route distance | X, N) = N * exp(X beta),
```

which is equivalent at the coefficient level to

``` text
E(route distance / N | X, N) = exp(X beta).
```

These are not independent robustness results. AIC values from the direct
and offset formulations should not be compared because the response
scales differ.

### Delivery Count Is Both Mechanism And Conditioning Variable

Delivery count is already in the denominator of route-km per delivery.
Conditioning on it changes the question. Without count adjustment, the
mode comparison includes the consolidation pattern achieved by each
operating system. With count adjustment, the analysis asks how modes
compare at similar route sizes. The latter is useful for mechanism
analysis but may adjust away an important part of CCNY's operational
design.

### Average/Maximum Payload Representation

Average and maximum weight are highly correlated in the current model.
Their individual coefficients are difficult to interpret while holding
the other fixed. Re-expressing maximum weight as average weight plus a
max-to-average gap is algebraically useful, but the gap is also strongly
associated with delivery count because larger routes have more
opportunities to contain an extreme delivery. The same issue must be
assessed for volume.

## Problems To Resolve In V2

1.  Define whether the primary estimand is the observed system
    aggregate, the typical route, or a standardized payload-adjusted
    route comparison.
2.  Build nested comparisons on identical rows so changes due to sample,
    payload adjustment, week, and model family are not conflated.
3.  Add volume formally and select a payload representation that is
    interpretable and not dominated by collinearity.
4.  Decide whether the current upper-only `ccny_p95` rule provides
    sufficient overlap or whether a two-sided/common-density rule is
    needed.
5.  Separate the overall operational comparison from the
    route-size/consolidation decomposition.
6.  Evaluate lognormal and Gamma assumptions using residual, influence,
    calibration, and stability diagnostics rather than outcome skewness
    alone.
7.  Test nonlinear payload relationships before interpreting linear
    log-payload coefficients.
8.  Assess dependence or repeated structure by date/week, driver,
    vehicle, and route pattern where identifiers have adequate support.
9.  Decide whether geography can be controlled or stratified using
    defensible route-level variables without introducing proxy
    precision.
10. Quantify sensitivity to the systematic difference between modeled CCNY
    distance and observed home-delivery distance; no regression adjustment
    can identify that measurement-method effect separately from delivery
    mode.
11. Replace stale report language only after the v2 model hierarchy is
    agreed.

## Current Documentation Inconsistencies

-   `reports/codezero_report.Rmd` hard-codes M2 as the headline H-A1
    model.
-   `reports/current_evidence_memo.Rmd` still states that statistical
    modeling has not started.
-   `vds/decision_log.md` records the current weight-and-week log model
    as the primary H-A1 result. A future decision-log entry must
    explicitly supersede, rather than silently erase, that decision if
    v2 changes the primary model.

## Next Decision Checkpoint

Before editing `R/10_modeling.R`, agree on the following sentence:

> The primary H-A1 estimand is ...

That sentence should identify the population, whether routes or
deliveries receive equal influence, what is standardized or adjusted,
and whether consolidation is included in the mode comparison or held
constant.

After that decision, the v2 specification can define the primary model,
secondary route-size decomposition, and robustness ladder without mixing
their interpretations.
