# CodeZero Report Inputs

This folder contains curated report-ready tables and figures for `reports/codezero_report.Rmd`.

Existing exploratory and decision-output files are preserved in their original locations. Report figures are copied or regenerated here so the report has a stable asset folder without weakening the audit trail.

## Figures

- `figure_01_central7_3km_oslo_map.png`: Central 7 pickup points with 3 km catchments (copied_from_existing_exploratory_map).
- `figure_02_route_km_per_delivery_comparison.png`: Route km per delivery for focused and Oslo-wide central-seven benchmarks (generated_from_report_route_km_table).
- `figure_03_central7_3km_kpi_panel.png`: Central 7 / 3 km KPI comparison panel (generated_from_report_kpi_table).
- `figure_04_customer_vehicle_km_sensitivity.png`: Customer pickup and counterfactual vehicle-km sensitivity (generated_from_customer_vehicle_km_tables).
- `figure_05_driver_observed_pickup_modes.png`: Driver-observed customer pickup modes (generated_from_driver_observation_summary).
- `figure_06_payload_common_support_retention.png`: Payload common-support route retention by rule (copied_from_decision_output_payload_figure).

## Guardrails

- Report figures must not be treated as new source evidence; they summarize canonical CSV outputs.
- The central 7 / 3 km map remains a straight-line circular catchment view, not a walking-network service area and not an official Oslo boundary clip.
- The Oslo-wide route comparison holds central-seven CCNY fixed and is a geographically unmatched supporting benchmark, not a matched counterfactual.
- Customer pickup and counterfactual vehicle-km figures are exploratory scenario summaries, not emissions or final net-impact claims.
