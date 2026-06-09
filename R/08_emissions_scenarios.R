emissions_scenarios <- function(analysis_tables, config = codezero_config()) {
  list(
    claim_family = "emissions_scenarios",
    purpose = "Estimate emissions under transparent vehicle, customer-trip, and allocation assumptions.",
    output_dir = codezero_output_stage_dir(config, "decision_outputs")
  )
}
