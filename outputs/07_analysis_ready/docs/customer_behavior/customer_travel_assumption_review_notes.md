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
- For counterfactual choices, raw response shares are preserved and a separate normalized checked-option allocation is provided only as a modelling candidate.

## Counterfactual Allocation Issue

- Largest raw counterfactual option: IKEA store trip at 51.1% of respondents.
- Normalized checked-option allocation sums to approximately 100%.
- This normalization is not a behavioral truth; it is a candidate rule for forcing multiple-response answers into a scenario allocation.

## Guardrail

- Every row is `ready_for_emissions_claim = FALSE` until the baseline rule, sensitivity bounds, and counterfactual allocation rule are reviewed.
- The next VDS step is a human decision on scenario rules, not customer-travel emissions calculation.
