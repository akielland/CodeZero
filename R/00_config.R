codezero_config <- function(root = ".") {
  list(
    root = normalizePath(root, mustWork = TRUE),
    raw_dir = file.path(root, "data", "raw"),
    output_dir = file.path(root, "outputs"),
    current_exploration_dir = file.path(root, "outputs", "08_exploratory_analysis", "initial_exploration"),
    expected_raw_files = c(
      "Code Zero Ordre data (Okt 2025-April 2026).xlsx",
      "RouteOrders_okt 2025-Jan 2026.xlsx",
      "survey.sav",
      "Pick up point context.csv",
      "Sjåfør registrering av kunder CCNY Code Zero (Oct 2025- April 2026).xlsx"
    ),
    expected_raw_dirs = c(
      "Hjemmelevering Okt 2025-April 2026"
    ),
    expected_raw_dir_patterns = c(
      "Hjemmelevering Okt 2025-April 2026/*.xlsx"
    ),
    stored_excluded_raw_files = c(
      "Rådatafil_270326_TME.xlsx"
    )
  )
}

codezero_output_dirs <- function(config = codezero_config()) {
  root <- config$output_dir
  list(
    run_logs = file.path(root, "00_run_logs"),
    data_sources = file.path(root, "01_data_sources"),
    raw_data_quality = file.path(root, "02_raw_data_quality"),
    cleaned_data = file.path(root, "03_cleaned_data"),
    harmonized_data = file.path(root, "04_harmonized_data"),
    external_enrichment = file.path(root, "05_external_enrichment"),
    feature_engineering = file.path(root, "06_feature_engineering"),
    analysis_ready = file.path(root, "07_analysis_ready"),
    exploratory_analysis = file.path(root, "08_exploratory_analysis"),
    statistical_analysis = file.path(root, "09_statistical_analysis"),
    predictive_modeling = file.path(root, "10_predictive_modeling"),
    sensitivity_validation = file.path(root, "11_sensitivity_validation"),
    decision_outputs = file.path(root, "12_decision_outputs"),
    reports = file.path(root, "13_reports")
  )
}

codezero_output_stage_dir <- function(config, stage, subdir = NULL) {
  dirs <- codezero_output_dirs(config)
  if (!stage %in% names(dirs)) {
    stop("Unknown output stage: ", stage, call. = FALSE)
  }
  path <- dirs[[stage]]
  if (!is.null(subdir)) {
    path <- file.path(path, subdir)
  }
  path
}

ensure_codezero_output_stage <- function(config, stage, subdirs = c("data", "audit", "docs")) {
  stage_dir <- codezero_output_stage_dir(config, stage)
  dir.create(stage_dir, recursive = TRUE, showWarnings = FALSE)
  for (subdir in subdirs) {
    dir.create(file.path(stage_dir, subdir), recursive = TRUE, showWarnings = FALSE)
  }
  invisible(stage_dir)
}

codezero_analysis_ready_topic_dir <- function(config, subdir, topic) {
  path <- file.path(codezero_output_stage_dir(config, "analysis_ready", subdir), topic)
  dir.create(path, recursive = TRUE, showWarnings = FALSE)
  path
}
