# Survey Cleaning Readiness

## Scope

- Raw survey rows: 141.
- Central-seven analysis rows: 122; excluded cancelled-edge-site rows: 19.
- Raw survey columns: 106.
- Labelled checkbox columns: 58.
- Checkbox question groups: 6.

## Variable Themes

- communication_message_recall: 31 variables
- counterfactual_choice: 6 variables
- demographics_car_access: 3 variables
- environmental_belief_choice_motives: 10 variables
- satisfaction_nps_experience: 7 variables
- survey_admin_provenance: 17 variables
- transport_to_pickup: 32 variables

## Checkbox Groups

- var97: 11 options; 141 respondents with at least one checked option
- var98: 7 options; 141 respondents with at least one checked option
- var99: 7 options; 141 respondents with at least one checked option
- var103: 5 options; 141 respondents with at least one checked option
- var100: 14 options; 140 respondents with at least one checked option
- var101: 14 options; 140 respondents with at least one checked option

## Recommended Analysis-Ready Tables

- Respondent-level survey theme table: one row per response, with readable labelled fields and key theme flags for satisfaction, NPS, transport, counterfactual choice, message recall, environmental belief, and demographics/car access.
- Survey checkbox-long table: one row per respondent-option for checked checkbox choices, preserving the source column, question group, option label, and theme.
- Survey question map: one row per source variable, retaining the SPSS question label, value labels, checkbox grouping, theme, and analysis note.

## VDS Position

This step is source understanding and cleaning readiness. It should support later exploratory analysis, but it does not interpret customer behavior or make causal claims.
