# CodeZero CCNY Evaluation

This repository evaluates whether IKEA's **Click and Collect Nearby You (CCNY)** experiment improves delivery outcomes compared with home delivery and customer trips to an IKEA store.

The analysis is designed to answer four linked questions:

1. Does CCNY improve operational efficiency?
2. Does CCNY plausibly reduce emissions and traffic?
3. How do customers actually use and experience the service?
4. What should be improved in future city implementations?

## Start Here

If the repository feels large, start with `PROJECT_MAP.md`. It explains which
files are trusted evidence, which files are exploratory, and which generated
outputs should only be opened when tracing or debugging a result.

## Current Phase

The operational-efficiency analysis reached a publication-preparation
checkpoint on 2026-08-26. Current reporting uses the Level 3 continuous
Pickup-to-Return home-route population in a three-part comparison hierarchy:
central-seven CCNY versus central 3 km home delivery is primary, the same
central-seven CCNY population versus full Oslo/pilot home delivery is a
supporting broad benchmark, and all-ten-site CCNY versus full home delivery is
historical whole-pilot context. The
observed aggregate km-per-delivery KPI is primary, P3 is the supporting
payload-adjusted association, and P4 is a week sensitivity. Earlier H-A1,
payload-harmonized, broad central, and 345-delivery strict-model outputs remain
in the repository as historical context or sensitivity evidence.

A separate fixed-gate sensitivity now decomposes the primary central Level 3
routes into store-access and estimated in-zone kilometres. It uses only the 48
complete home routes and 204 central CCNY routes and does not replace the
observed KPI or P3/P4 models.

The next two workstreams are scientific book-chapter writing and a separate
questionnaire/register-data analysis. Read `AGENTS.md` before starting either
stream; it contains the canonical reading order and claim guardrails.

## Project Structure

The project uses a readable numbered R pipeline. The numbered files are the human learning path; `_targets.R` is the reproducible execution map.

```text
R/
├── 00_config.R
├── 01_load_raw_data.R
├── 02_inspect_raw_data.R
├── 03_clean_orders.R
├── 04_clean_survey.R
├── 05_build_analysis_tables.R
├── 06_operational_efficiency.R
├── 07_customer_behavior.R
├── 07_route_pattern_osm.R
├── 08_emissions_scenarios.R
├── 09_implementation_improvements.R
├── 10_modeling.R
├── 11_visualizations.R
├── 12_report_helpers.R
├── 13_exploratory_analysis.R
├── 14_payload_comparability_exploration.R
├── 15_pickup_area_coverage.R
├── 16_delivery_time_diagnostic.R
├── 17_traffic_congestion.R
├── 18_store_zone_access_sensitivity.R
├── 19_survey_central7_reanalysis.R
├── 20_weekly_orders_by_delivery_mode.R
├── 21_customer_car_break_even.R
└── 22_monthly_deliveries_by_delivery_mode.R
```

Outputs are organized by veridical data-science lifecycle stage:

```text
outputs/
├── 00_run_logs/
├── 01_data_sources/
├── 02_raw_data_quality/
├── 03_cleaned_data/
├── 04_harmonized_data/
├── 05_external_enrichment/
├── 06_feature_engineering/
├── 07_analysis_ready/
├── 08_exploratory_analysis/
├── 09_statistical_analysis/
├── 10_predictive_modeling/
├── 11_sensitivity_validation/
├── 12_decision_outputs/
└── 13_reports/
```

## Raw Data

Raw data is local-only and ignored by Git. Current and future raw inputs live in `data/raw/`, with filenames documented in `data/metadata/README.md`.

Do not commit raw Excel, CSV, SAV, or temporary Excel lock files.

`Rådatafil_270326_TME.xlsx` is an active linkage/classification source. Its complete-response IDs and OrderIds reconcile to the SPSS survey and CCNY order source; `Leveringspunkt` defines the 122-response central-seven survey analysis scope. The SPSS file remains the questionnaire-value authority.

## Running the Current Exploration

In RStudio, open `CodeZero_Codex.Rproj` first. That sets the working directory to the project root, so relative paths like `R/00_config.R` work.

For a familiar step-by-step script, run:

```sh
Rscript run_analysis.R
```

That loads the raw data and writes source, raw-quality, cleaning, harmonization, enrichment, feature, and analysis-ready outputs under `outputs/`.

An early, non-canonical exploratory scan is archived under `ad_hoc/`. It can
still be run from the repo root if you need to inspect the original orientation
work:

```sh
Rscript ad_hoc/exploratory/initial_exploration.R
```

It writes the current first-pass outputs to:

```text
outputs/08_exploratory_analysis/initial_exploration/
```

Formal analysis should be promoted into the numbered `R/` pipeline and written
through the lifecycle `outputs/` folders. Do not treat `ad_hoc/` as an
authoritative analysis path.

## Pipeline Orchestration

`_targets.R` is included from the start, but it is intentionally thin. It sources the numbered R files and defines high-level pipeline targets. The `targets` package is not currently installed in this environment; install it before running `targets::tar_make()`.

## Veridical Data Science / PCS

The `vds/` folder records assumptions, decision points, and robustness checks. The project will use a lightweight PCS framing:

- **Predictability:** do results hold when evaluated out of sample or against alternative outcomes?
- **Computability:** are results reproducible and computationally stable?
- **Stability:** do conclusions survive reasonable alternative definitions, date windows, exclusions, and model families?

## Reports

The current interim evidence memo is maintained at:

```text
reports/current_evidence_memo.Rmd
outputs/13_reports/current_evidence_memo.md
```

The focused fixed-gate store-access sensitivity is documented at:

```text
reports/store_zone_access_sensitivity.Rmd
outputs/13_reports/store_zone_access_sensitivity.html
```

New AI-agent chats should start by reading `AGENTS.md`.

The formal central-seven survey rerun is implemented in `R/19_survey_central7_reanalysis.R`. The weekly Level 3 order-count table, figure, and exploratory CCNY weekly trend model are implemented in `R/20_weekly_orders_by_delivery_mode.R`. The customer-car vehicle-km break-even table and figure are implemented in `R/21_customer_car_break_even.R`. The grouped monthly delivery chart with the nested home-delivery geography is implemented in `R/22_monthly_deliveries_by_delivery_mode.R`; none of these analyses relies on `ad_hoc/` code.
