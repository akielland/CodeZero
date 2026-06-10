# Decision Log

This file records judgment calls that can affect the analysis.

## 2026-05-19

- Repo root is the current workspace.
- Raw data remains local and ignored by Git.
- The pipeline uses numbered R files for readability and `_targets.R` for reproducible orchestration.
- Outputs use a medium theme-based structure with many inspectable intermediate files.
- Statistical models are future pipeline stages, not the starting point.

## 2026-06-10

- Replaced the old aggregated driver-observation CSV source with the weekly multi-sheet workbook `Sjåfør registrering av kunder CCNY Code Zero (Oct 2025- April 2026).xlsx`.
- The driver workbook is loaded in the raw stage as text from the bounded weekly-sheet range `A1:M25`, with `source_sheet` and `source_row_number` preserved. Type parsing is deferred to cleaning so date/count assumptions are explicit.
- Raw-quality audits now document driver sheet coverage, possible total rows, date parse issues, and count reconciliation before cleaning.
- Cleaned driver observations keep located rows with positive order counts and exclude location-missing total/blank rows to avoid double-counting. Date anomalies are flagged; dates outside the expected source year are not silently corrected.
