customer_behavior_metrics <- function(analysis_tables, config = codezero_config()) {
  list(
    claim_family = "customer_behavior",
    purpose = "Summarise satisfaction, pickup modes, alternative choices, and adoption barriers.",
    output_dir = file.path(config$output_dir, "06_customer_behavior")
  )
}
