# Decision Log

This file records judgment calls that can affect the analysis.

## 2026-05-19

- Repo root is the current workspace.
- Raw data remains local and ignored by Git.
- The pipeline uses numbered R files for readability and `_targets.R` for reproducible orchestration.
- Outputs use a medium theme-based structure with many inspectable intermediate files.
- Statistical models are future pipeline stages, not the starting point.
