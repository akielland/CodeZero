# IKEA Delivery Shipments Variable Review

## What This Step Does

- Reviews the broad source-preserving `ikea_delivery_shipments.csv` table.
- Creates a smaller `ikea_delivery_shipments_analysis_candidate.csv` table for easier RStudio inspection.
- Keeps the broad table unchanged so source information is not lost.

## Core Analysis Variables

- Core variables are the harmonized columns used across CCNY and home delivery: identifiers, delivery mode, route keys, date, status, stop type, geography, size, route-distance source value, and inclusion flags.
- The first comparison should filter `included_in_primary_shipment_comparison == TRUE`.
- Primary comparison rows currently available: 27036

## Source Preservation Variables

- Columns with `ccny_` and `home_` prefixes preserve original source fields.
- These are useful for audit and later source-specific analyses, but they are too wide for first descriptive analysis.

## Redundant Variables

- Some source variables duplicate harmonized columns, for example `ccny_ShipmentId` / `home_ShipmentId` versus `shipment_id`.
- They remain in the broad table to prove where harmonized values came from.

## Source-Specific Variables

- Some variables exist only for one source, such as home-delivery driving-time fields or CCNY worksheet/block fields.
- These are not bad variables, but they should not be treated as directly comparable without a specific analysis plan.

## Missing ShipmentId

- Rows missing `shipment_id` in the broad table: 6610
- Missing `shipment_id` is acceptable in the broad table because it contains audit and route-context rows.
- Missing `shipment_id` is not acceptable in the primary shipment comparison, so those rows are excluded by the inclusion flag.

## Derived Dates

- `delivery_year`, `delivery_iso_week`, `delivery_month`, and `delivery_year_week` are derived from `delivery_date` in the analysis candidate table.
- Week variables are convenience variables; `delivery_date` remains the primary date variable.

## Current Table Sizes

- Broad table columns: 110
- Analysis candidate columns: 24
- Rows in both tables: 37522

## Variable Role Counts

- audit_provenance: 4; core_analysis: 16; derived_analysis: 4; redundant_harmonized_source: 18; source_preservation: 27; source_specific: 45
