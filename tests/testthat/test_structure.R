find_project_root <- function(start = getwd()) {
  path <- normalizePath(start, mustWork = TRUE)
  repeat {
    if (file.exists(file.path(path, "README.md")) && file.exists(file.path(path, "R", "00_config.R"))) {
      return(path)
    }
    parent <- dirname(path)
    if (identical(parent, path)) {
      stop("Could not find project root.", call. = FALSE)
    }
    path <- parent
  }
}

project_root <- find_project_root()

test_that("core project folders exist", {
  required_dirs <- c(
    "R",
    "data/raw",
    "data/metadata",
    "outputs/05_operational_efficiency",
    "outputs/06_customer_behavior",
    "outputs/07_emissions_scenarios",
    "outputs/08_implementation_improvements",
    "outputs/09_statistical_models",
    "vds",
    "reports",
    "analysis/exploratory"
  )

  expect_true(all(dir.exists(file.path(project_root, required_dirs))))
})

test_that("current raw source files are discoverable", {
  source(file.path(project_root, "R", "00_config.R"))
  source(file.path(project_root, "R", "01_load_raw_data.R"))
  cfg <- codezero_config(project_root)
  paths <- unlist(raw_source_paths(cfg), use.names = TRUE)

  expect_true(all(file.exists(paths)))
  expect_true(dir.exists(file.path(cfg$raw_dir, "Hjemmelevering Okt 2025-April 2026")))
})

test_that("load_raw_data loads actual data objects", {
  source(file.path(project_root, "R", "00_config.R"))
  source(file.path(project_root, "R", "01_load_raw_data.R"))

  raw_data <- load_raw_data(codezero_config(project_root))

  expect_s3_class(raw_data, "codezero_raw_data")
  expect_true(is.list(raw_data$source_paths))
  expect_gt(nrow(raw_data$ccny_orders), 0)
  expect_gt(nrow(raw_data$home_delivery), 0)
  expect_gt(nrow(raw_data$route_orders), 0)
  expect_gt(nrow(raw_data$survey), 0)
  expect_gt(nrow(raw_data$survey_order_match), 0)
  expect_gt(nrow(raw_data$pickup_context), 0)
  expect_gt(nrow(raw_data$driver_observations), 0)
})

test_that("first-pass outputs are still present", {
  expected_outputs <- c(
    "outputs/initial_exploration/CodeZero_initial_exploration.xlsx",
    "outputs/initial_exploration/initial_findings.md",
    "outputs/initial_exploration/route_comparison_oct_jan.csv",
    "outputs/initial_exploration/survey_summary.csv"
  )

  expect_true(all(file.exists(file.path(project_root, expected_outputs))))
})

test_that("extended raw inspection outputs are present", {
  expected_outputs <- c(
    "outputs/02_raw_profiles/raw_source_availability.csv",
    "outputs/02_raw_profiles/raw_object_profile.csv",
    "outputs/02_raw_profiles/raw_column_profile.csv",
    "outputs/02_raw_profiles/row_grain_profile.csv",
    "outputs/02_raw_profiles/join_key_overlap.csv",
    "outputs/02_raw_profiles/date_coverage.csv",
    "outputs/02_raw_profiles/route_distance_profile.csv",
    "outputs/02_raw_profiles/key_category_profile.csv",
    "outputs/02_raw_profiles/master_dataset_readiness.md"
  )

  expect_true(all(file.exists(file.path(project_root, expected_outputs))))
})
