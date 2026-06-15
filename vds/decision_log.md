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

## 2026-06-11

- Survey interpretation is deferred until source-variable understanding is explicit. The cleaned stage now writes a survey question map and checkbox group profile from SPSS labels before exploratory analysis.
- Analysis-ready survey outputs use two compact tables in the existing `07_analysis_ready` stage: a respondent-level theme table and a checked-option checkbox-long table.
- Survey themes are defined as satisfaction/NPS, transport to pickup point, counterfactual choice if CCNY was unavailable, communication/message recall, environmental belief and choice motives, demographics/car access, and survey provenance.
- Customer travel estimation should not be folded into route-efficiency comparison until survey transport assumptions and driver observations are reconciled and documented.
- Survey analysis now proceeds in VDS order: source/quality memo, theme-level descriptive tables, survey-versus-driver transport reconciliation, and a customer-travel scenario input table. Scenario rows are explicitly marked not ready for emissions claims until assumptions are reviewed.
- Added a customer-travel assumption review layer. Pickup-mode rows with both survey and driver evidence use a midpoint only as a review placeholder, with bounds spanning both sources; counterfactual choices keep raw multiple-response shares plus a normalized checked-option allocation candidate. No row is approved for emissions claims.
- Added a customer-travel arithmetic specification before emissions modelling. Walking and cycling are aggregated as active mode, public transport is excluded from first-pass customer-emissions arithmetic, survey assumptions are not distributed across pickup points/dates, and all formula rows remain unapproved until distance and marginal-trip assumptions are supplied.
- Added first vehicle-km scenario assumption decisions: pickup car roundtrip range is 1/3/6 km; own trip factor is 1; combined trip with no extra time is 0; any combined trip with extra time is 0.5; other counterfactual and post/parcel customer marginal travel are 0 km in first pass; store-trip distance will be derived from shortest/longest CCNY Oslo pickup point to IKEA Billingstad; home-delivery equivalent will use existing home-delivery km per delivery.

## 2026-06-12

- Reorganized `outputs/07_analysis_ready` into topic subfolders for customer behavior and operational efficiency while keeping payload comparability in its existing topic subfolders. This keeps analysis-ready outputs auditable without creating a new top-level survey folder.
- Added a first-pass exploratory CCNY vehicle-km test that adds customer car travel to IKEA CCNY route kilometres. The test uses the midpoint pickup-car share, the 1/3/6 km pickup roundtrip range, and an effective marginal-trip factor from survey own-trip and combined-trip answers. It is explicitly not an emissions result or counterfactual comparison.
- Added a descriptive vehicle-km-per-order comparison between home delivery, CCNY route-only, and CCNY with first-pass customer pickup travel. This is the correct denominator for comparison with home delivery, but it remains route/customer travel vehicle-km only and does not yet model the without-CCNY counterfactual.
