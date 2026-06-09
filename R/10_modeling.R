run_modeling <- function(analysis_tables, config = codezero_config()) {
  list(
    claim_family = "statistical_models",
    purpose = "Placeholder for future GLM, mixed-effects, Bayesian, and diagnostic models.",
    output_dir = codezero_output_stage_dir(config, "statistical_analysis")
  )
}
