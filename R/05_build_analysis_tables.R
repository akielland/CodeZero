build_analysis_tables <- function(clean_orders_data, clean_survey_data, config = codezero_config()) {
  list(
    clean_orders = clean_orders_data,
    clean_survey = clean_survey_data,
    purpose = "Build canonical analysis tables for operational, behavioural, emissions, and improvement claims."
  )
}
