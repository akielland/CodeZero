# Harmonized Data Output Guide

## Purpose

- This folder is the controlled handoff from source-specific cleaned data to common analysis structures.
- The tables preserve row-level source traceability while making the comparable IKEA delivery fields easier to inspect.
- Do not treat `ShipmentId` or `OrderId` as unique row keys; duplicates are expected and audited in `outputs/04_harmonized_data/audit`.

## Files

- `ccny_orders_clean.csv`: one kept source row from the pure CCNY workbook.
  - Current rows: 2313; columns: 39
- Intended for CCNY row-level delivery/order tracing, not final route-efficiency comparison.
- Recommended row key: `source_sheet` + `.source_row`.

- `ccny_route_blocks.csv`: one CCNY worksheet route block, including summary-row route evidence where available.
  - Current rows: 285; columns: 37
- Intended for CCNY route/block-level route-effort construction and route-distance audit.
- Recommended route key: `source_sheet` + `ccny_block_id` + `route_slug` for rows with non-missing `route_slug`.

- `ikea_delivery_shipments.csv`: one harmonized source shipment/stop row across `ccny`, `home_delivery`, and `ccny_like_home_source`.
  - Current rows: 37522; columns: 110
- Intended as the broad source-preserving handoff for audits and later analysis builders.
- Recommended row key: `analysis_record_id`.

- `ikea_delivery_shipments_analysis_candidate.csv`: one reduced analysis-facing row per harmonized shipment/stop record.
  - Current rows: 37522; columns: 24
- Intended for readable inspection and first-pass analysis design.
- Recommended row key: `analysis_record_id`.

- `ikea_delivery_shipments_variable_review.csv`: one variable review row per broad-table or derived column.
  - Current rows: 114; columns: 8
- Intended for documenting variable roles, missingness, and source-preservation status.
- Recommended row key: `column`.

## Current Data Rules

- `ccny_like_home_source` rows are excluded from the primary comparison and retained only for audit or route-distance evidence.
- Home-delivery private addresses are not routed in this stage.
- Table grains are intentionally unchanged: no shipment-level deduplication and no route-level collapse happens in this folder.
- Route-level operational-efficiency analysis should start from `outputs/07_analysis_ready/data/operational_efficiency/operational_efficiency_routes.csv`.

## Control Artifacts

- `outputs/04_harmonized_data/audit/harmonized_tables_control_summary.csv` records row counts, column counts, declared grain, recommended keys, duplicate-key checks, downstream role, and pass/warn status for these files.
- Existing cleaning checks also audit row accounting, excluded rows, duplicate shipment IDs, source/mode splits, missingness, and CCNY-like home-source overlap.
