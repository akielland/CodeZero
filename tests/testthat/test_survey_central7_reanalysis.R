find_survey_central7_root <- function(start = getwd()) {
  path <- normalizePath(start, mustWork = TRUE)
  repeat {
    if (file.exists(file.path(path, "README.md")) &&
        file.exists(file.path(path, "R", "19_survey_central7_reanalysis.R"))) {
      return(path)
    }
    parent <- dirname(path)
    if (identical(parent, path)) stop("Could not find project root.", call. = FALSE)
    path <- parent
  }
}

survey_central7_root <- find_survey_central7_root()
source(file.path(survey_central7_root, "R", "00_config.R"))
source(file.path(survey_central7_root, "R", "01_load_raw_data.R"))
source(file.path(survey_central7_root, "R", "04_clean_survey.R"))

test_that("survey linkage yields the fixed 122/19 central-seven scope", {
  cfg <- codezero_config(survey_central7_root)
  raw <- load_raw_data(cfg)
  scope <- build_survey_central7_scope(raw$survey, raw$survey_order_linkage)

  expect_equal(nrow(scope$survey_analysis), 122)
  expect_equal(sum(scope$scope_audit$included_in_central_7 %in% FALSE), 19)
  expect_equal(
    setNames(scope$scope_counts$survey_respondents, scope$scope_counts$pickup_point_name)[
      c("Ullern Idrettspark", "Rosenholm", "Hauketo stasjon parkering")
    ],
    c("Ullern Idrettspark" = 5L, "Rosenholm" = 7L, "Hauketo stasjon parkering" = 7L)
  )
  expect_true(all(scope$linkage_checks$passed))
  expect_false(any(c("Hjemmeadresse", "Postnummer", "OrderId") %in% names(scope$scope_audit)))
})

test_that("central-seven manuscript package is present and reports revised values", {
  package_dir <- file.path(
    survey_central7_root,
    "outputs",
    "12_decision_outputs",
    "customer_behavior_central7_survey_reanalysis"
  )
  expected <- c(
    file.path(package_dir, "README.md"),
    file.path(package_dir, "docs", "manuscript_update.md"),
    file.path(package_dir, "tables", "descriptive_statistics_change_after_exclusion.csv"),
    file.path(package_dir, "tables", "current_footprint_full141_vs_central122.csv"),
    file.path(package_dir, "tables", "counterfactual_v2_full141_vs_central122.csv"),
    file.path(package_dir, "audit", "respondent_scope_audit.csv"),
    file.path(package_dir, "audit", "survey_linkage_checks.csv")
  )
  expect_true(all(file.exists(expected)))

  note <- paste(readLines(expected[[2]], warn = FALSE), collapse = "\n")
  expect_match(note, "122 respondents", fixed = TRUE)
  expect_match(note, "1.088154", fixed = TRUE)
  expect_match(note, "6.558626", fixed = TRUE)
  expect_match(note, "operational Level 3 route results were unchanged", fixed = TRUE)
})
