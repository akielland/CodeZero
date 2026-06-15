# Payload Comparability Exploration Notes

## Purpose

- This is exploratory comparison-design work, not destructive cleaning and not final sensitivity analysis.
- `payload` means the logistics load carried by a delivery or route: weight and volume.
- The goal is to assess whether CCNY and home delivery are carrying comparable payloads before defining a payload-comparable route-efficiency sample.

## Input

- Delivery-level payload values come from `outputs/04_harmonized_data/data/ikea_delivery_shipments_analysis_candidate.csv`.
- The population is restricted to routes already present in `outputs/07_analysis_ready/data/operational_efficiency/operational_efficiency_routes.csv`, the Oslo/pilot-scope primary route table.
- A reusable route-level payload feature table is written to `outputs/07_analysis_ready/data/payload_comparability/operational_efficiency_routes_payload_features.csv`.

## Delivery-Level Payload

- CCNY delivery weight median/p95/max: 13.9 / 101.421 / 481.59 kg.
- Home-delivery weight median/p95/max: 66.515 / 357.3895 / 2067.05 kg.
- CCNY delivery volume median/p95/max: 0.068332 / 0.512048 / 5.283612 m3.
- Home-delivery volume median/p95/max: 0.294743 / 1.686483 / 9.726342 m3.

## Route-Level Payload

- CCNY route max-delivery-weight median/p95/max: 65.84 / 224.864 / 481.59 kg.
- Home-delivery route max-delivery-weight median/p95/max: 231.52 / 725.875 / 2067.05 kg.

## Common-Support Candidates

- Using the CCNY p95 route max-payload rule retains 245 of 270 CCNY routes and 1068 of 2995 home-delivery routes.
- The CCNY p95 candidate thresholds are 224.864 kg for max single-delivery weight and 1.236699 m3 for max single-delivery volume.
- The selected payload-harmonized comparison rule is `ccny_p95`, retaining 245 CCNY routes and 1068 home-delivery routes.

## Interpretation

- If home delivery carries many heavier or larger deliveries outside CCNY common support, the all-route comparison is not a fully harmonized counterfactual comparison.
- The full Oslo/pilot-scope comparison remains part of the story. The payload-harmonized table answers the narrower like-for-like comparison question.

## Outputs

- `outputs/07_analysis_ready/data/payload_comparability/operational_efficiency_routes_payload_features.csv`
- `outputs/07_analysis_ready/data/payload_harmonized/operational_efficiency_routes_payload_harmonized_ccny_p95.csv`
- `outputs/07_analysis_ready/audit/payload_comparability/payload_route_join_audit.csv`
- `outputs/07_analysis_ready/audit/payload_harmonized/payload_harmonization_audit_ccny_p95.csv`
- `outputs/08_exploratory_analysis/payload_comparability/tables/`
- `outputs/08_exploratory_analysis/payload_comparability/figures/`
- `outputs/08_exploratory_analysis/payload_comparability/docs/`
