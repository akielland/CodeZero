# CCNY Home-Source Overlap Audit

## Purpose

- Audits `ccny_like_home_source` rows against pure CCNY rows without changing primary inclusion rules.
- Checks overlap by `ShipmentId`, `OrderId`, and `RouteSlug`.
- Keeps `ccny_like_home_source` excluded from the primary shipment comparison.

## Classification Rules

- `duplicate/context evidence`: home-source CCNY-like row matches a pure CCNY row by `ShipmentId` or `OrderId`.
- `return/non-delivery context`: no exact ID match and the row is not a completed delivery stop.
- `route context without shipment`: completed delivery row has no shipment id but shares a `RouteSlug` with pure CCNY.
- `possible missing CCNY delivery`: completed delivery row has no exact pure-CCNY ID match.
- `unresolved`: remaining rows after the rules above.

## Results

- CCNY-like home-source rows audited: 1108
- Rows matching pure CCNY by `ShipmentId` or `OrderId`: 199
- Rows sharing a pure CCNY `RouteSlug`: 794
- Possible missing CCNY delivery rows: 3
- Unresolved rows: 0

## Outputs

- `outputs/04_harmonized_data/audit/ccny_home_source_overlap_audit.csv`
- `outputs/04_harmonized_data/audit/ccny_home_source_overlap_summary.csv`
- `outputs/04_harmonized_data/docs/ccny_home_source_overlap_notes.md`
