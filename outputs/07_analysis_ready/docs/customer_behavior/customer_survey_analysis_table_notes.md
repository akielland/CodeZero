# Customer Survey Analysis-Ready Tables

## Purpose

These tables make the SPSS-labelled customer survey readable before interpretation. They are designed for descriptive and hypothesis-generating analysis of CCNY customer behavior.

## Tables

- `outputs/07_analysis_ready/data/customer_behavior/customer_survey_respondent_themes.csv`: 122 rows; one row per response with key labelled survey themes and derived flags.
- `outputs/07_analysis_ready/data/customer_behavior/customer_survey_checkbox_long.csv`: 801 rows; one row per checked checkbox option.
- `outputs/03_cleaned_data/audit/survey_question_map.csv`: source variable map with SPSS labels, value labels, checkbox grouping, themes, and analysis notes.
- `outputs/03_cleaned_data/audit/survey_checkbox_group_profile.csv`: checkbox group profile for multiple-response questions.

## Use Before Interpretation

- Start with respondent counts, missingness, checkbox denominators, and response status.
- Treat transport, counterfactual choice, communication recall, environmental belief, satisfaction/NPS, and demographics/car access as separate descriptive themes.
- Keep customer travel estimates separate from IKEA route efficiency until survey transport assumptions and driver observations are explicitly reconciled.

## Caveats

- The checkbox-long table contains checked options only; denominators come from the respondent table.
- Open text remains in the full `survey_clean.csv` for manual qualitative review and is not summarized in the analysis-ready respondent table.
- The analysis-ready tables use 122 verified central-seven respondents; the 19 Ullern, Rosenholm, and Hauketo responses remain in the full cleaned source and scope audit.
- These outputs do not support causal interpretation by themselves.
