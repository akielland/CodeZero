# Customer Travel Assumption Decisions

## Purpose

This memo records the current human decisions for the first vehicle-km scenario. It is an audit layer between descriptive survey analysis and later calculation.

## Decision Status

- Assumptions approved for first vehicle-km scenario: 7.
- Assumptions with approved rule but pending derivation: 2.
- No assumption is approved for final emissions claims.

## Key Decisions

- Pickup car roundtrip distance: low 1 km, baseline 3 km, high 6 km.
- Marginal trip factors: own trip = 1, combined no-extra-time = 0, combined extra-time = 0.5.
- `Other` counterfactual is set to 0 km in the first vehicle-km scenario.
- Store-trip distance will be derived from CCNY pickup points inside Oslo to IKEA Billingstad: shortest pickup point as low, longest as high, representative midpoint/mean as baseline.
- Home-delivery equivalent will use existing home-delivery km per delivery.
- Post/parcel customer marginal travel is set to 0 km in the first pass; freight-to-post-point is not modelled yet.
- Pickup car fuel split for later emissions prep: fossil 42.5%, electric 57.5% of pickup car mode selections.

## Guardrail

These decisions make the next vehicle-km scenario auditable, but they do not by themselves estimate emissions or support net-impact claims.
