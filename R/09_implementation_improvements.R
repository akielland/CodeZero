implementation_improvements <- function(analysis_tables, config = codezero_config()) {
  list(
    claim_family = "implementation_improvements",
    purpose = "Translate operational and customer evidence into concrete improvement suggestions.",
    output_dir = file.path(config$output_dir, "08_implementation_improvements")
  )
}
