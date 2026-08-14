# H-A1 v2 Primary Model Checkpoint Notes

## What This Checkpoint Covers

This checkpoint fits the pre-specified delivery-weighted Gamma log-link P0-P4 sequence within the CCNY p95 service-envelope scope. Route is the observational unit; completed delivery count is an analysis weight so the model targets the same delivery-weighted arithmetic route-km-per-delivery scale as the reported KPI.

## Delivery-Weight Interpretation

- CCNY delivery-row mean weight in this scope: 24.5 kg; median: 13.5 kg; p90: 61 kg; p95: 84.4 kg.
- Shares of non-missing CCNY rows: 40.9% <=10 kg, 53.2% <=15 kg, 74.6% <=30 kg, and 25.4% >30 kg.
- The mean is a per-delivery-row arithmetic mean, not a route-total average. The median and quantiles are needed because the right tail raises the mean.
- A harmonized shipment/delivery comparison row is not guaranteed to equal one unique customer order. Weight alone does not determine suitability for active/public transport.

## Model Sequence And Current Results

- P0 (mode only) model-eligible CCNY/home ratio: 0.273 (95% robust CI 0.222 to 0.335; p <0.001). This reproduces the delivery-weighted KPI ratio after the Gamma-required positive-distance and complete-covariate eligibility checks.
- P3 (mode + average weight + average volume) ratio: 0.268 (95% robust CI 0.212 to 0.34; p <0.001).
- P3 standardized means over the pooled delivery-weighted covariate distribution: CCNY 4.386 and home delivery 16.35 km per delivery.
- P4 adds calendar-week fixed effects as a sensitivity; its CCNY/home ratio is 0.292. Week is not part of the primary payload-adjusted model.

## Do Weight And Volume Add Information?

- Weight conditional on volume in P3: robust Wald p = 0.936.
- Volume conditional on weight in P3: robust Wald p = 0.849.
- Weight and volume jointly in P3: robust Wald p = 0.927.
These are adjustment diagnostics, not causal payload effects. The practical question is whether adding payload materially changes the CCNY coefficient and improves explanation, not whether every control must be individually significant.

## Recorded-Distance Data Quality

The source contains 5 primary-scope home-delivery routes with recorded distances above 500 km, including 11,120.93 km and 4,467.60 km. These records are retained in the recorded-distance primary result for continuity and separately flagged for source review.
Excluding only routes above 500 km in a post-audit diagnostic plausibility sensitivity changes the P3 CCNY/home ratio from 0.268 to 0.326. The direction remains the same, but the source values require verification before publication.

## Estimation And Diagnostics

The Gamma log-link coefficient objective is fitted by direct numerical optimization. This is the same coefficient objective used by the Gamma log-link GLM, but it avoids the numerical divergence encountered by standard iteratively reweighted least squares in the presence of extreme recorded route distances.
All seven fitted checkpoint models converged. The maximum absolute normalized final gradient was 8.06e-07.
Confidence intervals and p-values use route-level HC1 sandwich uncertainty with delivery-count analysis weights. Influence results are retained in the audit output.

## Guardrails And Next Review

- This is an adjusted observational association, not a causal effect.
- The outcome is delivery-company route-km efficiency, not emissions or final net impact.
- CCNY distance is partly route-pattern modelled, while home-delivery distance is recorded; pattern-aware uncertainty remains to be added.
- Payload terms are controls, not substantive causal findings.
- The separate route-size decomposition is documented in `h_a1_v2_route_size_decomposition_notes.md`; it does not replace P0-P4.
- No evidence from `ad_hoc/` is used.
