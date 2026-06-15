# Payload-Harmonized Route Comparison Notes

## Purpose

- This table defines a like-for-like route comparison set using observed CCNY payload support.
- It does not replace the full Oslo/pilot-scope comparison. The full comparison remains the observed operational portfolio result.

## Rule

- Selected rule: `ccny_p95`.
- Include routes only when the maximum single-delivery weight is <= 224.864 kg and the maximum single-delivery volume is <= 1.236699 m3.
- The rule is route-level because route distance cannot be defensibly allocated to one delivery without extra assumptions.

## Retained Population

- CCNY retained routes/deliveries: 245 / 1991.
- Home-delivery retained routes/deliveries: 1068 / 8078.

## Full Versus Payload-Harmonized Result

- Payload-harmonized CCNY aggregate km per delivery: 4.446377.
- Payload-harmonized home-delivery aggregate km per delivery: 16.009588.
- Full-scope comparison remains available in `outputs/07_analysis_ready/data/operational_efficiency/operational_efficiency_routes.csv`; it contains 3265 routes.

## Outputs

- `outputs/07_analysis_ready/data/payload_harmonized/operational_efficiency_routes_payload_harmonized_ccny_p95.csv`
- `outputs/07_analysis_ready/audit/payload_harmonized/payload_harmonization_audit_ccny_p95.csv`
- `outputs/07_analysis_ready/docs/payload_harmonized/payload_harmonization_notes_ccny_p95.md`
- `outputs/08_exploratory_analysis/payload_comparability/tables/payload_harmonized_mode_comparison_ccny_p95.csv`
