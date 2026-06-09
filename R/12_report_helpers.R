build_report_inputs <- function(analysis_tables, operational_efficiency, customer_behavior, emissions_scenarios, config = codezero_config()) {
  list(
    purpose = "Collect tables, figures, assumptions, and notes for the R Markdown report.",
    output_dir = codezero_output_stage_dir(config, "reports")
  )
}
