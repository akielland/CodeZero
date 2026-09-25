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
      "Rådatafil_270326_TME.xlsx",
      "Pick up point context.csv",
      "Sjåfør registrering av kunder CCNY Code Zero (Oct 2025- April 2026).xlsx"
    ),
    expected_raw_dirs = c(
      "Hjemmelevering Okt 2025-April 2026"
    ),
    expected_raw_dir_patterns = c(
      "Hjemmelevering Okt 2025-April 2026/*.xlsx"
    ),
    stored_excluded_raw_files = character()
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

# Shared pickup-point classifier used by both the operational central-seven
# scope and the survey eligibility audit. Keeping one mapping prevents the two
# workstreams from silently defining the seven central sites differently.
classify_pickup_area_ccny_collection_address <- function(address) {
  normalized <- normalize_pickup_area_ccny_collection_address(address)
  matched <- function(name, included_in_central_7, status = "matched_ccny_pickup_point") {
    data.frame(
      pickup_point_name = name,
      included_in_central_7 = included_in_central_7,
      match_status = status,
      stringsAsFactors = FALSE
    )
  }

  if (is.na(normalized) || normalized == "") {
    return(matched(NA_character_, NA, "missing_collection_address"))
  }
  if (grepl("lysehagan", normalized)) {
    return(matched("Ullern Idrettspark", FALSE))
  }
  if (grepl("holmliaveien", normalized)) {
    return(matched("Rosenholm", FALSE))
  }
  if (grepl("nedre prinsdals|jernbanesvingen", normalized)) {
    return(matched("Hauketo stasjon parkering", FALSE, "matched_or_related_excluded_pickup_point"))
  }
  if (grepl("bjolsen|bjolsengata", normalized)) {
    return(matched("Bjølsen", TRUE))
  }
  if (grepl("middelthuns", normalized)) {
    return(matched("Frognerbadet parkering", TRUE))
  }
  if (grepl("hollendergata", normalized)) {
    return(matched("Grønland", TRUE))
  }
  if (grepl("sofienberggata", normalized)) {
    return(matched("Grûnerløkka", TRUE))
  }
  if (grepl("vogts", normalized)) {
    return(matched("Torshov", TRUE))
  }
  if (grepl("bogstadveien", normalized)) {
    return(matched("Majorstuen", TRUE))
  }
  if (grepl("stortorvet|mollergata", normalized)) {
    return(matched("Stortorvet", TRUE))
  }
  matched(NA_character_, NA, "unmatched_collection_address")
}

normalize_pickup_area_ccny_collection_address <- function(address) {
  value <- trimws(as.character(address))
  if (length(value) == 0 || is.na(value) || value == "") {
    return(NA_character_)
  }
  value <- iconv(value, to = "ASCII//TRANSLIT")
  tolower(value)
}

pickup_area_central_excluded_names <- function() {
  c("Ullern Idrettspark", "Rosenholm", "Hauketo stasjon parkering")
}
