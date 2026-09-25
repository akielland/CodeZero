# Manuscript Update: Central-Seven Survey Reanalysis

## What Changed

The questionnaire analyses now use 122 respondents verified at the seven central pickup points. Nineteen complete responses remain preserved in the source and audit trail but are excluded from analysis: five from Ullern Idrettspark, seven from Rosenholm, and seven from Hauketo stasjon parkering.

- Hauketo stasjon parkering: 7 respondents.
- Rosenholm: 7 respondents.
- Ullern Idrettspark: 5 respondents.

Eligibility was determined by matching `survey.sav` field `Vrid` to Excel `Response ID`, requiring Excel `Status = Complete`, and classifying Excel `Leveringspunkt` with the same pickup-point mapping used by the operational central-seven analysis. Address spelling and punctuation variants were normalized to one named pickup-point category; no site categories were combined beyond those address variants.

This is a scope correction, not deletion. The full 141-response file remains available for historical comparison. The suburban sites were cancelled and are outside the central-seven publication lens. The analysis does not infer that every excluded respondent lives outside Oslo; home addresses were not used in the analytical outputs.

## Updated Descriptive Findings

- Satisfaction remains high: mean 4.35/5, with 86.6% satisfied or very satisfied (historical all-site values: 4.37 and 87.0%).
- Mean recommendation is 8.02/10 and NPS is 34.7 (historical all-site: 8.01 and 32.9).
- Household car access falls to 37.7% from 45.4%, and car use on either pickup leg falls to 20.5% from 29.1%. This confirms that the 19 excluded edge-site respondents were unusually car-oriented.
- 25.4% combined pickup with other errands and 60.7% reported at most ten minutes one way (historical all-site: 27.0% and 61.7%).
- Without CCNY, 50.8% selected an IKEA store and 31.1% selected home delivery; these were 51.1% and 34.0% in the historical all-site sample.
- Linked central-seven orders had mean weight 22.8 kg (median 15.0) and mean 7.06 items (median 4). Historical all-site means were 24.9 kg and 7.23 items.

## Updated Survey-Based Vehicle-Km Scenarios

- The primary current-footprint calculation now has 122 survey records, 121 mode-eligible records, and 121 analysis-eligible records. Marginal customer car travel is 1.088154 km per eligible order-equivalent, down from 1.483213 with all 141 respondents.
- In the central 7 / 3 km publication scope, observed CCNY route km plus the revised customer component is 4.927756 km per order-equivalent (route-only 3.839602 plus customer 1.088154).
- The publication-facing central-seven nearest-store without-CCNY scenario is 6.558626 vehicle-km per order-equivalent, versus 4.927756 for current CCNY; the arithmetic difference is +1.630870. With all 141 respondents the corresponding values were 7.228775, 5.322815, and +1.905960.
- The fractional car-access proxy among central-seven store selectors is 56.5%, replacing the historical 62.5%. The central-seven routed store roundtrip remains 20.225571 km because the requested change was respondent eligibility; the pre-specified unweighted seven-site distance rule was not changed to respondent weighting.

## What Did Not Change

- The Level 3 operational route populations, observed route-km KPIs, and P3 payload-adjusted associations are unchanged.
- The seven central pickup points and three excluded edge sites use the same site mapping already used by the operational analysis.
- Survey respondents are still not merged as if they were driver/register observations or operational route records.
- The current-footprint and without-CCNY results remain exploratory vehicle-km scenarios. They are not causal effects, emissions results, or final net-impact estimates.
- The original files in `outputs/08_exploratory_analysis/initial_exploration/` remain an all-site 141-response historical snapshot. They were not overwritten and should not be cited as current results.

## Suggested Manuscript Wording

Questionnaire analyses were restricted to 122 complete respondents whose response IDs were linked to one of the seven central CCNY pickup points. Nineteen respondents linked to Ullern, Rosenholm, or Hauketo were excluded because those edge sites were cancelled and fall outside the publication-facing central Oslo service configuration. The full 141-response source was retained for audit. In the restricted sample, satisfaction remained high, while household car access and reported car use were materially lower than in the all-site sample. Survey-based customer vehicle-km and without-CCNY scenarios were therefore recalculated using the 122 respondents; operational Level 3 route results were unchanged. These questionnaire-based calculations are descriptive or exploratory and should not be interpreted as causal effects or final emissions impacts.

## Files For Manuscript Updating

- `tables/descriptive_statistics_change_after_exclusion.csv`: direct historical-versus-current comparison.
- `tables/current_footprint_full141_vs_central122.csv`: revised customer-travel arithmetic.
- `tables/counterfactual_v2_full141_vs_central122.csv`: revised without-CCNY arithmetic.
- `tables/survey_scope_counts_by_pickup_point.csv`: included and excluded sample counts.
- `audit/respondent_scope_audit.csv` and `audit/survey_linkage_checks.csv`: reproducibility checks.
