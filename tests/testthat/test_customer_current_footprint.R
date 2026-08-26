find_customer_current_footprint_root <- function(start = getwd()) {
  path <- normalizePath(start, mustWork = TRUE)
  repeat {
    if (file.exists(file.path(path, "README.md")) &&
        file.exists(file.path(path, "R", "07_customer_behavior.R"))) {
      return(path)
    }
    parent <- dirname(path)
    if (identical(parent, path)) {
      stop("Could not find project root.", call. = FALSE)
    }
    path <- parent
  }
}

customer_current_footprint_root <- find_customer_current_footprint_root()
source(file.path(customer_current_footprint_root, "R", "00_config.R"))
source(file.path(customer_current_footprint_root, "R", "07_customer_behavior.R"))

synthetic_current_footprint_survey <- function() {
  n <- 5
  survey <- as.data.frame(
    setNames(
      replicate(28, rep(0, n), simplify = FALSE),
      c(paste0("var101O", 322:335), paste0("var100O", 306:319))
    ),
    stringsAsFactors = FALSE
  )
  survey$var86 <- c(1, 2, 2, 1, 0)
  survey$var88 <- c(NA, 2, 2, NA, NA)
  survey$var109 <- c(4, 1, 3, 1, 3)

  survey$var101O322[c(1, 3, 5)] <- 1
  survey$var101O323[2] <- 1
  survey$var100O306[c(1, 5)] <- 1
  survey$var100O307[2] <- 1
  survey$var100O317[c(3, 4)] <- 1
  survey$var101O333[4] <- 1
  survey
}

synthetic_level3_reporting_summary <- function() {
  data.frame(
    model_scope_id = c("full_oslo_pilot_l3", "central7_3km_l3"),
    model_scope_label = c("Full", "Central"),
    ccny_deliveries = c(200, 100),
    home_deliveries = c(300, 80),
    observed_ccny_km_per_delivery = c(4, 3.5),
    observed_home_km_per_delivery = c(7, 7.5),
    observed_ccny_home_ratio = c(4 / 7, 3.5 / 7.5),
    p3_adjusted_ccny_km_per_delivery = c(5.5, 4),
    p3_adjusted_home_km_per_delivery = c(6, 6),
    p3_ccny_home_ratio = c(5.5 / 6, 4 / 6),
    p3_robust_conf_low = c(0.8, 0.5),
    p3_robust_conf_high = c(1.1, 0.9),
    p3_robust_p_value = c(0.2, 0.01),
    stringsAsFactors = FALSE
  )
}

test_that("respondent-level current footprint uses approved car-leg and trip-chain rules", {
  scenarios <- build_customer_current_footprint_survey_scenarios(
    synthetic_current_footprint_survey()
  )
  primary <- scenarios[scenarios$scenario_id == "primary", , drop = FALSE]

  expect_equal(primary$n_survey_records, 5)
  expect_equal(primary$n_mode_eligible, 5)
  expect_equal(primary$n_analysis_eligible, 4)
  expect_equal(primary$n_any_car, 4)
  expect_equal(primary$n_car_both_legs, 3)
  expect_equal(primary$n_car_one_leg, 1)
  expect_equal(primary$n_dedicated_car, 1)
  expect_equal(primary$n_combined_car, 2)
  expect_equal(primary$n_unknown_trip_car, 1)
  expect_equal(primary$n_mixed_mode_combined_car, 1)
  expect_equal(primary$n_car_with_corrected_21_40_time_code, 1)

  expected_total_km <- (30.5 * 20 / 60 * 2) + (5 * 20 / 60) + (5 * 20 / 60 * 0.5)
  expect_equal(primary$total_marginal_customer_car_km_in_survey, expected_total_km, tolerance = 1e-6)
  expect_equal(primary$marginal_customer_car_km_per_order, expected_total_km / 4, tolerance = 1e-6)
})

test_that("approved correction and one-factor sensitivities remain auditable", {
  scenarios <- build_customer_current_footprint_survey_scenarios(
    synthetic_current_footprint_survey()
  )
  primary <- scenarios[scenarios$scenario_id == "primary", , drop = FALSE]
  literal <- scenarios[scenarios$scenario_id == "literal_21_30_label", , drop = FALSE]
  mixed_low <- scenarios[scenarios$scenario_id == "mixed_mode_car_share_0pct", , drop = FALSE]
  mixed_high <- scenarios[scenarios$scenario_id == "mixed_mode_car_share_100pct", , drop = FALSE]
  unknown_dedicated <- scenarios[scenarios$scenario_id == "unknown_trip_as_dedicated", , drop = FALSE]

  expect_equal(primary$time_code4_midpoint_min, 30.5)
  expect_equal(literal$time_code4_midpoint_min, 25.5)
  expect_lt(literal$marginal_customer_car_km_per_order, primary$marginal_customer_car_km_per_order)
  expect_lt(mixed_low$marginal_customer_car_km_per_order, primary$marginal_customer_car_km_per_order)
  expect_gt(mixed_high$marginal_customer_car_km_per_order, primary$marginal_customer_car_km_per_order)
  expect_equal(unknown_dedicated$n_analysis_eligible, 5)
  expect_gt(unknown_dedicated$marginal_customer_car_km_per_order, primary$marginal_customer_car_km_per_order)

  assumptions <- build_customer_current_footprint_assumption_audit()
  correction <- assumptions[
    assumptions$assumption_id == "travel_time_code4_correction",
    ,
    drop = FALSE
  ]
  expect_match(correction$primary_rule, "21-40 minutes", fixed = TRUE)
  expect_match(correction$sensitivity_rule, "21-30-minute", fixed = TRUE)
})

test_that("Level 3 integration adds customer km only to the observed KPI", {
  scenarios <- build_customer_current_footprint_survey_scenarios(
    synthetic_current_footprint_survey()
  )
  level3 <- synthetic_level3_reporting_summary()
  level3_before <- level3
  comparison <- build_customer_current_footprint_level3_comparison(scenarios, level3)
  primary <- comparison[comparison$scenario_id == "primary", , drop = FALSE]

  expect_equal(level3, level3_before)
  expect_equal(nrow(primary), 2)
  expect_equal(
    primary$current_ccny_footprint_km_per_delivery,
    round(primary$observed_ccny_km_per_delivery + primary$marginal_customer_car_km_per_order, 6)
  )
  expect_equal(primary$p3_adjusted_ccny_km_per_delivery, c(5.5, 4))
  expect_true(all(!primary$operational_level3_baseline_modified))
  expect_true(all(!primary$p3_modified_or_refit))

  private_columns <- c("respondent_id", "email", "ip", "address", "latitude", "longitude")
  expect_false(any(names(comparison) %in% private_columns))
  expect_false(any(names(scenarios) %in% private_columns))
})

test_that("formal current-footprint outputs are aggregate and preserve Level 3 values", {
  exploratory_root <- file.path(
    customer_current_footprint_root,
    "outputs",
    "08_exploratory_analysis",
    "customer_behavior",
    "current_footprint_v2"
  )
  sensitivity_root <- file.path(
    customer_current_footprint_root,
    "outputs",
    "11_sensitivity_validation",
    "customer_behavior",
    "current_footprint_v2"
  )
  expected_outputs <- c(
    file.path(exploratory_root, "audit", "customer_current_footprint_assumption_audit.csv"),
    file.path(exploratory_root, "docs", "customer_current_footprint_level3_notes.md"),
    file.path(exploratory_root, "tables", "customer_current_footprint_level3_comparison.csv"),
    file.path(exploratory_root, "tables", "customer_current_footprint_survey_scenarios.csv"),
    file.path(sensitivity_root, "tables", "customer_current_footprint_level3_sensitivity.csv")
  )
  expect_true(all(file.exists(expected_outputs)))

  comparison <- read.csv(
    file.path(exploratory_root, "tables", "customer_current_footprint_level3_comparison.csv"),
    check.names = FALSE
  )
  scenarios <- read.csv(
    file.path(exploratory_root, "tables", "customer_current_footprint_survey_scenarios.csv"),
    check.names = FALSE
  )
  primary <- comparison[comparison$scenario_id == "primary", , drop = FALSE]
  primary <- primary[match(c("full_oslo_pilot_l3", "central7_3km_l3"), primary$model_scope_id), ]

  expect_equal(nrow(scenarios), 10)
  expect_equal(nrow(primary), 2)
  expect_equal(primary$observed_ccny_km_per_delivery, c(4.34726038903625, 3.8396024691358))
  expect_equal(primary$observed_home_km_per_delivery, c(7.06526224156692, 7.50792507204611))
  expect_equal(primary$p3_ccny_home_ratio, c(0.904132756965976, 0.680533763145512))
  expect_true(all(!primary$operational_level3_baseline_modified))
  expect_true(all(!primary$p3_modified_or_refit))

  private_patterns <- c("respondent_id", "email", "ip", "address", "latitude", "longitude")
  expect_false(any(tolower(names(comparison)) %in% private_patterns))
  expect_false(any(tolower(names(scenarios)) %in% private_patterns))
})
