# Driver Observation Cleaning Readiness

## Source Shape

- Weekly sheets with positive order counts: 30.
- Located observed order count before cleaning: 2457.
- Rows requiring date attention: 66.

## Cleaning Rules To Apply

- Preserve `source_sheet` and `source_row_number` as provenance.
- Standardize spelling variants of the cancellation column into `cancelled`.
- Parse native Excel dates and Excel serial-number dates.
- Exclude closed/no-observation rows where the order count is missing or zero.
- Exclude location-missing total rows from analysis summaries to avoid double-counting.
- Keep rows with positive observed order counts even when some mode counts are missing; missing mode counts are treated as zero in summaries.

## VDS Status

This source is ready for source-specific cleaning, but date anomalies remain visible in `driver_observation_date_audit.csv`.
