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

source(file.path(project_root, "R", "00_config.R"))
source(file.path(project_root, "R", "10_modeling.R"))

test_that("central route-km eligibility is independent of route-time validity", {
  route_payload_features <- data.frame(
    delivery_mode = c("ccny", "ccny", "home_delivery"),
    route_key = c("ccny_invalid_time", "ccny_valid_time", "home_inside"),
    route_date = c("2026-01-05", "2026-01-06", "2026-01-07"),
    completed_delivery_rows = c(4, 5, 3),
    route_distance_km = c(10, 12, 15),
    total_weight_kg = c(80, 100, 90),
    payload_max_delivery_weight_kg = c(30, 35, 40),
    stringsAsFactors = FALSE
  )
  ccny_route_time_diagnostic <- data.frame(
    route_key = c("ccny_invalid_time", "ccny_valid_time"),
    valid_route_start_end_pair = c(FALSE, TRUE),
    ccny_pickup_point_group_classification = rep("all_pickup_stops_in_central_7", 2),
    ccny_route_elapsed_min = c(NA_real_, 60),
    completed_delivery_count = c(4, 5),
    stringsAsFactors = FALSE
  )
  home_delivery_route_classifications <- data.frame(
    route_key = "home_inside",
    geography_track = "publishable_postcode_centroid_first_pass",
    pickup_point_group = "central_7_pickup_points",
    catchment_radius_m = 3000,
    route_classification = "all_stops_inside_selected_catchment",
    stringsAsFactors = FALSE
  )

  model_data <- build_central7_3km_model_dataset(
    route_payload_features = route_payload_features,
    pickup_area_coverage = list(
      home_delivery_route_classifications = home_delivery_route_classifications
    ),
    delivery_time = list(
      ccny_route_time_diagnostic = ccny_route_time_diagnostic
    )
  )

  expect_setequal(
    model_data$route_key,
    c("ccny_invalid_time", "ccny_valid_time", "home_inside")
  )
  expect_true("ccny_invalid_time" %in% model_data$route_key)

  home_time_detail <- data.frame(
    geography_track = "publishable_postcode_centroid_first_pass",
    pickup_point_group = "central_7_pickup_points",
    catchment_radius_m = 3000,
    route_classification = "all_stops_inside_selected_catchment",
    primary_time_route = TRUE,
    pickup_to_return_elapsed_min_primary = 75,
    completed_delivery_count = 3,
    stringsAsFactors = FALSE
  )
  time_data <- build_central7_3km_time_bootstrap_dataset(
    delivery_time = list(
      home_delivery_time_by_area_route_detail = home_time_detail,
      ccny_route_time_diagnostic = ccny_route_time_diagnostic
    )
  )

  ccny_time_data <- time_data[time_data$delivery_mode == "ccny", , drop = FALSE]
  expect_equal(nrow(ccny_time_data), 1)
  expect_equal(ccny_time_data$value, 60)
  expect_equal(ccny_time_data$denominator, 5)
})

build_synthetic_central_model_data <- function() {
  delivery_count <- rep(1:6, times = 4)
  delivery_mode <- rep(
    c("home_delivery", "ccny", "home_delivery", "ccny"),
    each = 6
  )
  mode_indicator <- as.integer(delivery_mode == "ccny")
  average_weight <- 12 + 1.5 * delivery_count + 3 * mode_indicator
  average_volume <- 0.08 + 0.01 * delivery_count + 0.015 * mode_indicator
  route_distance <- ifelse(
    mode_indicator == 1,
    4 + 2.2 * delivery_count,
    12 + 5.5 * delivery_count
  ) * rep(c(0.95, 1.05), each = 12)

  data.frame(
    delivery_mode = delivery_mode,
    route_key = paste0("synthetic_", seq_along(delivery_count)),
    route_date = as.character(as.Date("2026-01-01") + seq_along(delivery_count)),
    route_year_week = rep(c("2026-W01", "2026-W02"), each = 12),
    completed_delivery_rows = delivery_count,
    route_distance_km = route_distance,
    km_per_completed_delivery = route_distance / delivery_count,
    primary_model_weight = delivery_count,
    avg_weight_per_delivery_kg = average_weight,
    max_delivery_weight_kg = average_weight + 5,
    avg_volume_per_delivery_m3 = average_volume,
    max_delivery_volume_m3 = average_volume + 0.03,
    log_km_per_completed_delivery = log(route_distance / delivery_count),
    log_avg_weight_per_delivery_kg = log1p(average_weight),
    log_max_delivery_weight_kg = log1p(average_weight + 5),
    log_avg_volume_per_delivery_m3 = log1p(average_volume),
    log_max_delivery_volume_m3 = log1p(average_volume + 0.03),
    route_distance_is_modelled = mode_indicator == 1,
    ccny_route_pattern_id = ifelse(mode_indicator == 1, "pattern_a", NA_character_),
    ccny_indicator = mode_indicator,
    stringsAsFactors = FALSE
  )
}

test_that("central P0 reproduces the delivery-weighted descriptive KPI", {
  model_data <- build_synthetic_central_model_data()
  results <- fit_central7_3km_kpi_aligned_models(model_data)
  p0 <- results$comparison[
    results$comparison$model_id == "P0_mode_only",
    ,
    drop = FALSE
  ]
  aggregate_km_per_delivery <- tapply(
    model_data$route_distance_km,
    model_data$delivery_mode,
    sum
  ) / tapply(
    model_data$completed_delivery_rows,
    model_data$delivery_mode,
    sum
  )
  expected_ratio <- unname(
    aggregate_km_per_delivery[["ccny"]] /
      aggregate_km_per_delivery[["home_delivery"]]
  )

  expect_setequal(
    results$comparison$model_id,
    c(
      "P0_mode_only",
      "P1_mode_plus_average_weight",
      "P2_mode_plus_average_volume",
      "P3_mode_plus_weight_volume_primary",
      "P4_primary_plus_week_sensitivity"
    )
  )
  expect_equal(p0$ccny_home_ratio, expected_ratio, tolerance = 1e-6)
  expect_true(all(results$comparison$weighted_deliveries == sum(model_data$completed_delivery_rows)))
  expect_true(all(results$comparison$n_routes == nrow(model_data)))
})

test_that("central R1 is an equal-route interaction model on shared count support", {
  model_data <- build_synthetic_central_model_data()
  results <- fit_central7_3km_route_size_model(model_data)

  expect_equal(
    sort(results$support_audit$completed_delivery_rows[
      results$support_audit$supported_by_both_modes
    ]),
    1:6
  )
  expect_equal(results$fit$weights, rep(1, nrow(model_data)))
  expect_equal(results$interaction_test$df, 3)
  expect_true(all(results$contrasts$completed_delivery_rows %in% 1:6))
  expect_match(
    results$fit$rhs,
    "ccny_indicator * (count_spline_1 + count_spline_2 + count_spline_3)",
    fixed = TRUE
  )
  expect_match(results$fit$rhs, "log_avg_volume_per_delivery_m3", fixed = TRUE)
})

test_that("former central OLS model is explicitly labelled as legacy sensitivity", {
  results <- fit_central7_3km_route_model(build_synthetic_central_model_data())

  expect_true(all(
    results$coefficients$model_id ==
      "central7_3km_legacy_weight_max_week_ols_sensitivity"
  ))
  expect_true(all(
    results$coefficients$model_family ==
      "legacy_equal_route_log_linear_ols"
  ))
})

test_that("strict home-record rule requires a continuous pickup-to-return sequence", {
  central_model_dataset <- data.frame(
    delivery_mode = c(
      "ccny", "home_delivery", "home_delivery", "home_delivery", "home_delivery"
    ),
    route_key = c("ccny_1", "home_complete", "home_multi_pickup", "home_gap", "home_no_return"),
    route_date = rep("2026-01-05", 5),
    completed_delivery_rows = c(3, 1, 2, 1, 1),
    route_distance_km = c(20, 30, 40, 50, 60),
    stringsAsFactors = FALSE
  )
  shipments <- data.frame(
    delivery_mode = "home_delivery",
    route_slug = c(
      rep("home_complete", 3),
      rep("home_multi_pickup", 5),
      rep("home_gap", 3),
      rep("home_no_return", 2)
    ),
    stop_type = c(
      "Pickup", "Delivery", "Return",
      "Pickup", "Delivery", "Pickup", "Delivery", "Return",
      "Pickup", "Delivery", "Return",
      "Pickup", "Delivery"
    ),
    home_StopNumber = c(
      1, 2, 3,
      1, 2, 3, 4, 5,
      1, 3, 4,
      1, 2
    ),
    home_RouteTag = c(
      rep("Sender:095", 8),
      rep("Sender:091", 5)
    ),
    stringsAsFactors = FALSE
  )

  audit <- build_central7_3km_home_record_completeness_audit(
    central_model_dataset,
    shipments
  )
  strict_keys <- audit$route_key[audit$strict_record_inclusion]

  expect_setequal(strict_keys, c("home_complete", "home_multi_pickup"))
  expect_equal(
    audit$strict_record_exclusion_reason[audit$route_key == "home_gap"],
    "internal_stop_number_gap"
  )
  expect_equal(
    audit$strict_record_exclusion_reason[audit$route_key == "home_no_return"],
    "return_not_visible"
  )
  expect_equal(
    audit$internal_missing_stop_number_count[audit$route_key == "home_gap"],
    1
  )

  plot_data <- build_central7_3km_home_record_completeness_plot_data(
    central_model_dataset,
    audit
  )
  expect_setequal(
    plot_data$record_completeness_status,
    c("certifiably_complete", "incomplete_or_unverifiable")
  )
  expect_equal(
    plot_data$km_per_visible_completed_delivery[plot_data$route_key == "home_complete"],
    30
  )

  strict_dataset <- build_central7_3km_strict_record_dataset(
    central_model_dataset,
    audit
  )
  expect_setequal(
    strict_dataset$route_key,
    c("ccny_1", "home_complete", "home_multi_pickup")
  )
  expect_true(all(strict_dataset$strict_record_analysis_inclusion))
})

test_that("terminal Return reconstruction is an optimistic bound rather than an imputation", {
  routes <- data.frame(
    delivery_mode = c("ccny", "home_delivery", "home_delivery", "home_delivery"),
    route_key = c("ccny_1", "complete", "gap_with_failed", "no_return"),
    route_date = rep("2026-01-05", 4),
    completed_delivery_rows = c(2, 1, 1, 1),
    route_distance_km = c(8, 9, 20, 12),
    stringsAsFactors = FALSE
  )
  shipments <- data.frame(
    delivery_mode = "home_delivery",
    route_slug = c(
      rep("complete", 3),
      rep("gap_with_failed", 5),
      rep("no_return", 2)
    ),
    stop_type = c(
      "Pickup", "Delivery", "Return",
      "Pickup", "Break", "Delivery", "Delivery", "Return",
      "Pickup", "Delivery"
    ),
    status = c(
      "Completed", "Completed", "Completed",
      "Completed", "Completed", "Completed", "Failed", "Completed",
      "Completed", "Completed"
    ),
    home_StopNumber = c(
      1, 2, 3,
      1, 2, 3, 4, 6,
      1, 2
    ),
    home_RouteTag = "Sender:095",
    stringsAsFactors = FALSE
  )

  audit <- build_home_delivery_stop_number_reconstruction_audit(
    routes,
    shipments,
    scope_id = "synthetic"
  )
  gap <- audit[audit$route_key == "gap_with_failed", , drop = FALSE]

  # Positions 1:6 contain three known non-delivery positions (1, 2, 6).
  # The failed delivery at position 4 is also removed from the completed upper bound.
  expect_equal(gap$potential_delivery_stop_count, 3)
  expect_equal(gap$potential_completed_delivery_upper_count, 2)
  expect_equal(gap$missing_numbered_positions_to_last_return, 1)
  expect_true(gap$terminal_return_reconstruction_eligible)
  expect_false(gap$strict_continuous_record_eligible)
  expect_false(
    audit$terminal_return_reconstruction_eligible[audit$route_key == "no_return"]
  )
  expect_true(
    audit$strict_continuous_record_eligible[audit$route_key == "complete"]
  )

  summary <- build_home_delivery_stop_number_sensitivity_summary(
    audit,
    routes,
    scope_id = "synthetic"
  )
  expect_setequal(
    summary$comparison_role,
    c(
      "reference", "primary_level", "matched_sample_diagnostic",
      "historical_analysis_table_diagnostic",
      "user_proposed_potential_stop_bound",
      "preferred_completed_delivery_bound"
    )
  )
  expect_match(
    gap$interpretation_guardrail,
    "optimistic upper bounds",
    fixed = TRUE
  )
})
