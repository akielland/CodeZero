# Ad Hoc Workspace

This folder is for non-canonical project work: early orientation, one-off
checks, experiments, notebooks, and helper scripts that are not part of the
formal VDS pipeline.

The authoritative analysis path is:

- `R/` for numbered pipeline code
- `_targets.R` and `run_analysis.R` for orchestration
- `outputs/` for lifecycle data, audit files, notes, figures, tables, briefs,
  and reports
- `vds/` for assumptions, decision logs, robustness checks, and PCS framing
- `reports/` for report source files

Any result used in conclusions must be promoted into the formal pipeline and
written through the lifecycle `outputs/` structure. Do not treat files in
`ad_hoc/` as approved analysis evidence.
