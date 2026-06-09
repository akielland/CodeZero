clean_survey <- function(raw_data, config = codezero_config()) {
  list(
    purpose = "Clean labelled survey data and preserve checkbox semantics.",
    expected_outputs = c(
      "outputs/03_cleaned_data/audit/survey_checkbox_checks.csv",
      "outputs/03_cleaned_data/data/survey_clean.csv"
    )
  )
}
