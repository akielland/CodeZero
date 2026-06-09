---
output:
  pdf_document: default
  html_document: default
---
# Veridical Data Science Project Start Guide

This document is a reusable starting guide for future data science projects. It is written for two audiences:

- a human analyst who wants a clear mental model of the workflow
- an LLM/agent that needs to help set up or continue a project without inventing an ad hoc structure

The purpose is not to force every project to use every folder. The purpose is to give every dataset, file, and result a clear epistemic status: what was observed, checked, cleaned, harmonized, enriched, derived, made analysis-ready, analyzed, validated, and reported.

## Core Principle

A veridical data science pipeline should separate these questions:

1. What data entered the project?
2. What do we know about the raw data quality?
3. What did we clean or exclude?
4. How did we harmonize different sources into common structures?
5. What external information did we add?
6. What features did we derive?
7. Which table is officially analysis-ready?
8. What analyses, models, sensitivity checks, and reports were produced?

Do not organize only by script name or file type. Organize by the knowledge status of each object in the pipeline.

The lifecycle is:

```text
observed
-> checked
-> cleaned
-> harmonized
-> externally enriched
-> feature engineered
-> analysis-ready
-> analyzed or modeled
-> validated
-> reported
```

## Recommended Generic Project Structure

```text
project/
  README.md
  config/
  data/
    raw/
    reference/
    manual_overrides/

  R/ or src/
  scripts/
  tests/

  outputs/
    00_run_logs/

    01_data_sources/
      data/
      audit/
      docs/

    02_raw_data_quality/
      data/
      audit/
      docs/

    03_cleaned_data/
      data/
      audit/
      docs/

    04_harmonized_data/
      data/
      audit/
      docs/

    05_external_enrichment/
      data/
      audit/
      docs/

    06_feature_engineering/
      data/
      audit/
      docs/

    07_analysis_ready/
      data/
      audit/
      docs/

    08_exploratory_analysis/
      tables/
      figures/
      audit/
      docs/

    09_statistical_analysis/
      tables/
      figures/
      models/
      audit/
      docs/

    10_predictive_modeling/
      data/
      models/
      metrics/
      figures/
      audit/
      docs/

    11_sensitivity_validation/
      tables/
      figures/
      audit/
      docs/

    12_decision_outputs/
      tables/
      figures/
      docs/

    13_reports/
```

Use only the folders needed for the project. An empty stage is acceptable if that stage is not relevant.

## Stage Definitions

### 01 Data Sources

Purpose: document what data entered the project.

This stage answers:

- What files, APIs, databases, surveys, registers, or external services are used?
- Where did each source come from?
- What period or population does it cover?
- Was it loaded successfully?
- Is it static, manually supplied, or retrieved from an external service?

Typical outputs:

- source manifest
- source availability table
- data inventory
- external data source notes
- provenance documentation

Example columns for a source manifest:

```text
source_name
source_type
file_path_or_access_method
source_system
date_or_period_covered
loaded_successfully
rows
columns
notes
```

External services such as OpenStreetMap/openrouteservice, weather APIs, census datasets, or emissions-factor databases should be documented here even if their processed outputs are stored later.

### 02 Raw Data Quality

Purpose: inspect raw data before changing it.

This stage answers:

- What is the row grain?
- What columns exist?
- How much missingness is present?
- Are identifiers unique or duplicated?
- What date ranges are covered?
- Are there obvious impossible values?
- Are there source-specific quirks that affect cleaning?

Typical outputs:

- raw column profiles
- row grain checks
- missingness summaries
- duplicate key checks
- date coverage checks
- raw data quality notes

This stage should not silently modify the data. It should describe the raw data condition.

### 03 Cleaned Data

Purpose: make each source internally valid while preserving traceability.

Cleaning fixes or flags source-specific problems without yet forcing different datasets into a common schema.

Examples:

- remove blank rows
- separate summary rows from observation rows
- parse dates
- standardize missing values
- fix simple type issues
- flag or exclude invalid rows
- reconcile rows kept versus removed

Typical outputs:

- cleaned source-specific tables
- cleaning reconciliation tables
- removed/excluded row audits
- cleaning notes

Important rule: every removal or exclusion should be auditable.

### 04 Harmonized Data

Purpose: put multiple cleaned sources into common structures.

Harmonization is not just cleaning. It maps different source schemas into a shared analysis language.

Examples:

- standardize `ShipmentId`, `OrderId`, and source-specific ID fields into common columns
- create common fields such as `delivery_mode`, `shipment_id`, `order_id`, `route_slug`, `status`, `stop_type`, `weight_kg`, and `volume_m3`
- preserve original source columns with prefixes
- define inclusion flags for comparable populations

Harmonization needs audit evidence.

Typical outputs:

- harmonized row-level tables
- source-to-standard column mapping
- source/mode reconciliation
- duplicate identifier audit
- inclusion/exclusion audit
- variable review
- harmonization notes

Important rule: a harmonized table is usually still a building block. It is not automatically the final analysis-ready dataset.

### 05 External Enrichment

Purpose: add new information from outside the original project datasets.

External enrichment is different from feature engineering because it imports or retrieves additional information.

Examples:

- OpenStreetMap/openrouteservice route distances
- geocoded coordinates
- weather variables
- census or neighborhood variables
- fuel or emissions factors
- public price, policy, or reference data

Typical outputs:

- enriched lookup tables
- API retrieval results
- geocoding or matching audits
- failure/missingness reports
- external-source assumptions
- enrichment notes

For example, OSM/ORS route distance should be handled like this:

- document OpenStreetMap/openrouteservice as an external source in `01_data_sources/docs/`
- store routed distance results, route pattern matches, geocoding audits, and retrieval status in `05_external_enrichment/`

Important rule: external enrichment introduces assumptions and source provenance. It should not be hidden inside final analysis results.

### 06 Feature Engineering

Purpose: derive new variables from data already available inside the project.

Feature engineering may use cleaned, harmonized, and externally enriched data, but it does not introduce a new external source by itself.

Examples:

- `delivery_year_week`
- `is_completed_delivery`
- `route_pattern_id`
- `deliveries_per_route`
- `km_per_delivery`
- `km_per_kg`
- `customer_segment`
- model-ready predictors

Typical outputs:

- derived feature tables
- feature dictionaries
- feature quality checks
- feature assumptions

Difference from external enrichment:

```text
external enrichment = add outside information
feature engineering = derive new variables from available information
```

### 07 Analysis Ready

Purpose: define the official dataset(s) that analysis should start from.

This is the clean boundary between pre-analysis data preparation and actual analysis.

An analysis-ready dataset should have:

- clear row grain
- documented population
- documented exclusions
- stable variable definitions
- no hidden source-specific ambiguity
- clear distance, date, weight, geography, and ID policies where relevant
- a README or data dictionary

Typical outputs:

- final master analysis table
- data dictionary
- analysis-ready README
- final inclusion/exclusion summary

Important rule: analysis should not start from raw, cleaned, or harmonized building-block tables unless the task explicitly requires a source-level audit.

### 08 Exploratory Analysis

Purpose: understand patterns before formal claims or models.

Examples:

- descriptive summaries
- distributions
- group comparisons
- outlier checks
- simple exploratory plots

Typical outputs:

- exploratory tables
- figures
- outlier audits
- exploratory notes

Exploratory analysis can inform later modeling, but should be clearly separated from the analysis-ready dataset construction.

### 09 Statistical Analysis

Purpose: estimate relationships, uncertainty, or effects using statistical methods.

Examples:

- confidence intervals
- hypothesis tests
- regression models
- causal or quasi-causal models
- subgroup comparisons

Typical outputs:

- model tables
- diagnostics
- figures
- assumptions
- statistical interpretation notes

### 10 Predictive Modeling

Purpose: build and evaluate predictive or machine learning models.

Examples:

- train/test splits
- cross-validation
- model metrics
- fitted models
- prediction outputs
- calibration checks

Typical outputs:

- model-ready data
- trained model artifacts
- metrics
- prediction tables
- validation figures
- model cards or documentation

Predictive modeling is not the same as explanatory statistical analysis. Keep them separate when both exist.

### 11 Sensitivity Validation

Purpose: test whether conclusions depend on assumptions.

Examples:

- alternative inclusion criteria
- alternative distance assumptions
- geographic-scope restrictions
- outlier removal/reweighting
- alternate model specifications
- external validation against another data source

Typical outputs:

- sensitivity tables
- validation figures
- robustness notes

For veridical DS, this stage is essential whenever assumptions materially affect claims.

### 12 Decision Outputs

Purpose: create decision-facing artifacts from the analysis.

Examples:

- ranked options
- scenario tables
- operational recommendations
- dashboards or decision summaries
- executive tables

Decision outputs should be traceable back to analysis results and analysis-ready data.

### 13 Reports

Purpose: produce final human-facing reports.

Examples:

- written report
- slide deck
- manuscript
- appendix
- reproducibility notes

Reports should not be the only place where logic exists. The pipeline should produce auditable tables and figures before the report uses them.

## Data, Audit, and Docs Inside Each Stage

For most stages, use the same internal pattern:

```text
data/   = datasets produced by the stage
audit/  = checks, reconciliation, quality evidence, failures, exclusions
docs/   = README, assumptions, data dictionary, interpretation notes
```

This avoids the common problem where data, checks, and notes are scattered randomly.

Not every stage needs all three subfolders. But when a stage creates important data, it should usually also create audit and documentation.

## Strict Naming Guidance

Use names that describe epistemic role, not vague importance.

Prefer:

```text
cleaned_data
harmonized_data
external_enrichment
feature_engineering
analysis_ready
analysis_results
```

Avoid using names like `canonical_tables` unless the table truly is the authoritative final data model. In many projects, "canonical" becomes confusing because cleaned intermediate data, enriched data, and analysis-ready data are all authoritative for different purposes.

## Agent/LLM Instructions For Starting A New Project

When helping start a new DS project:

1. First identify the project goal, intended analysis, expected data sources, and decision context.
2. Create or inspect the folder structure using the lifecycle above.
3. Do not skip raw data quality checks.
4. Do not collapse or deduplicate identifiers until the row grain and identifier policy are documented.
5. Keep cleaning, harmonization, external enrichment, feature engineering, and analysis separate.
6. Treat external services and external datasets as data sources with provenance, even when their outputs are used later as features.
7. Create an analysis-ready dataset before producing analysis claims.
8. Put descriptive analysis, statistical analysis, predictive modeling, sensitivity checks, and reports in separate stages when they all exist.
9. Every major table should have a documented grain, intended use, key fields, and known caveats.
10. Every claim should be traceable back to analysis-ready data and earlier audit evidence.

## Minimal Version For Small Projects

For a small project, collapse the structure only after preserving the conceptual boundaries:

```text
outputs/
  01_data_sources/
  02_raw_data_quality/
  03_prepared_data/
  04_analysis_ready/
  05_analysis_results/
  06_reports/
```

But even in the small version, keep these distinctions clear:

```text
source
quality check
preparation
analysis-ready
analysis
report
```

## Final Rule

The structure is successful if a future analyst can answer:

- Where did the data come from?
- What problems existed in the raw data?
- What did we clean or exclude?
- How were sources harmonized?
- What outside information was added?
- What variables were derived?
- Which table is safe to analyze?
- Which outputs are results rather than inputs?
- Which assumptions were tested?
- How does each final claim trace back to the data?

That is the practical meaning of a veridical DS pipeline.
