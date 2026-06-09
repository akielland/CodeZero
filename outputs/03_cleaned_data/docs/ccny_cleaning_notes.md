# CCNY Cleaning Notes

## What This Step Does

- Creates a canonical CCNY order table by keeping rows with `OrderId` and separating non-order rows.
- Preserves removed rows in an audit table rather than discarding them silently.
- Preserves `SUMMARY` rows as route-block evidence.
- Checks that CCNY date-like fields align with the source worksheet week.

## Row Accounting

- Raw CCNY rows: 2851
- Clean order rows kept: 2313
- Blank separator rows removed: 272
- SUMMARY rows separated: 262
- Rows removed because `OrderId` is missing: 4
- Missing-OrderId rows with route/date/status information: 4

## Date/Week Check

- Date values checked across RouteStart, RouteEnd, Pickup, EstStart, and EstEnd: 11006
- Week/year mismatches found: 0

## Outputs

- `outputs/03_cleaned_data/data/ccny_orders_clean.csv`
- `outputs/03_cleaned_data/data/ccny_route_blocks.csv`
- `outputs/03_cleaned_data/audit/ccny_removed_rows.csv`
- `outputs/03_cleaned_data/audit/ccny_date_week_check.csv`
- `outputs/03_cleaned_data/audit/ccny_cleaning_reconciliation.csv`
