clean_survey <- function(raw_data, config = codezero_config()) {
  list(
    purpose = "Clean labelled survey data and preserve checkbox semantics.",
    expected_outputs = c(
      "outputs/03_cleaning_checks/survey_checkbox_checks.csv",
      "outputs/04_canonical_tables/survey_clean.csv"
    )
  )
}
