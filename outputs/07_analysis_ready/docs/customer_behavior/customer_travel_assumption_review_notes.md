# Customer Travel Assumption Review

## Purpose

This review converts descriptive survey and driver-observation evidence into proposed scenario assumptions for discussion. It is not an emissions model and does not approve any assumption for claims.

## Current Status

- Candidate assumption rows: 14.
- High-priority rows needing review: 7.
- Rows not approved for emissions claims: 14.
- Survey-driver reconciliation rows needing review: 2.

## Proposed Baseline Rules

- For pickup modes with both survey and driver-observation evidence, the review baseline is the midpoint between the two sources and sensitivity bounds span both values.
- For survey-only trip-purpose and public-transport inputs, the review baseline is the survey share.
- For combined-trip extra-time inputs, the denominator is combined-trip respondents only.
- For counterfactual choices, raw response shares are preserved for descriptive audit. Vehicle-km arithmetic uses respondent-level fractional allocation.

## Counterfactual Allocation Issue

- Largest raw counterfactual option: IKEA store trip at 51.1% of respondents.
- Raw checked response shares sum to approximately 134.8% because respondents could select multiple options.
- Respondent-level fractional allocation sums to approximately 100% because each respondent contributes total weight 1 across selected options.
- Fractional allocation is not a behavioral truth; it is a candidate rule for preserving multiple-response answers in a one-unit-per-respondent scenario allocation.

## Guardrail

- Every row is `ready_for_emissions_claim = FALSE` until the baseline rule, sensitivity bounds, and counterfactual allocation rule are reviewed.
- The next VDS step is a human decision on scenario rules, not customer-travel emissions calculation.
