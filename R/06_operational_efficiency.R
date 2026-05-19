operational_efficiency_metrics <- function(analysis_tables, config = codezero_config()) {
  list(
    claim_family = "operational_efficiency",
    purpose = "Compare CCNY, home delivery, and store-trip operational metrics without mixing row grains.",
    output_dir = file.path(config$output_dir, "05_operational_efficiency")
  )
}
