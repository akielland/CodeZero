implementation_improvements <- function(analysis_tables, config = codezero_config()) {
  list(
    claim_family = "implementation_improvements",
    purpose = "Translate operational and customer evidence into concrete improvement suggestions.",
    output_dir = codezero_output_stage_dir(config, "decision_outputs")
  )
}
