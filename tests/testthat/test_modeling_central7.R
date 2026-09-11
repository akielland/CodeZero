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

test_that("Level 3 operational summary uses one reconciled record definition", {
  route_audit <- data.frame(
    route_key = c("home_full", "home_central", "home_central"),
    scope_id = c(
      "full_oslo_pilot_visible_scope",
      "full_oslo_pilot_visible_scope",
      "central7_3km_visible_scope"
    ),
    route_distance_km = c(30, 20, 20),
    visible_completed_delivery_position_count = c(2, 1, 1),
    strict_continuous_record_eligible = TRUE,
    distance_analysis_eligible = TRUE,
    stringsAsFactors = FALSE
  )
  shipments <- data.frame(
    delivery_mode = "home_delivery",
    route_slug = c("home_full", "home_full", "home_central"),
    stop_type = "Delivery",
    status = "Completed",
    home_StopNumber = c(2, 3, 2),
    weight_kg = c(10, NA, 30),
    stringsAsFactors = FALSE
  )
  central_model_dataset <- data.frame(
    delivery_mode = "ccny",
    route_key = "ccny_1",
    route_distance_km = 12,
    completed_delivery_rows = 2,
    stringsAsFactors = FALSE
  )
  ccny_delivery_master <- data.frame(
    ccny_route_id = c("ccny_1", "ccny_1"),
    included_in_ccny_delivery_analysis = TRUE,
    Act_kg = c(5, 15),
    stringsAsFactors = FALSE
  )

  summary <- build_level3_operational_summary(
    route_audit,
    shipments,
    central_model_dataset,
    ccny_delivery_master
  )
  full_home <- summary[grepl("Full Oslo", summary$delivery_mode_scope), ]
  central_home <- summary[grepl("Central 7 / 3 km", summary$delivery_mode_scope), ]
  ccny <- summary[summary$evidence_level == "CCNY_reference", ]

  expect_equal(full_home$route_count, 2)
  expect_equal(full_home$delivery_count, 3)
  expect_equal(full_home$total_route_km, 50)
  expect_equal(full_home$aggregate_km_per_delivery, 50 / 3)
  expect_equal(full_home$mean_deliveries_per_route, 1.5)
  expect_equal(full_home$median_deliveries_per_route, 1.5)
  expect_equal(full_home$median_delivery_weight_kg, 20)
  expect_equal(full_home$median_total_route_weight_kg, 30)
  expect_equal(full_home$routes_with_complete_payload, 1)
  expect_equal(full_home$complete_route_payload_coverage, 0.5)
  expect_equal(central_home$delivery_count, 1)
  expect_equal(ccny$aggregate_km_per_delivery, 6)
  expect_equal(ccny$median_delivery_weight_kg, 10)
  expect_equal(ccny$median_total_route_weight_kg, 20)
})

test_that("Level 3 reporting distinguishes the latest KPI from the older P3 fit", {
  level3_summary <- data.frame(
    delivery_mode_scope = c(
      "Home Delivery (Central 7 / 3 km; Level 3)",
      "CCNY (Central 7 pickup points)"
    ),
    evidence_level = c("L3_strict_continuous", "CCNY_reference"),
    route_count = c(48, 204),
    delivery_count = c(347, 2025),
    aggregate_km_per_delivery = c(7.507925, 3.839602),
    stringsAsFactors = FALSE
  )
  model_audit <- data.frame(
    delivery_mode = c("home_delivery", "ccny"),
    completed_deliveries = c(345, 2025),
    stringsAsFactors = FALSE
  )
  model_comparison <- data.frame(
    model_id = "P3_mode_plus_weight_volume_primary",
    ccny_home_ratio = 0.684688,
    robust_conf_low = 0.520596,
    robust_conf_high = 0.900503,
    stringsAsFactors = FALSE
  )
  standardized <- data.frame(
    model_id = "P3_mode_plus_weight_volume_primary",
    standardized_ccny_km_per_delivery = 4.014479,
    standardized_home_km_per_delivery = 5.863220,
    stringsAsFactors = FALSE
  )

  section <- build_level3_p3_reporting_section(
    level3_summary,
    model_audit,
    model_comparison,
    standardized
  )
  text <- paste(section, collapse = "\n")

  expect_match(text, "48 home routes / 347")
  expect_match(text, "uses 345 home deliveries, 2 fewer")
  expect_match(text, "adjusted ratio of 0.685")
  expect_match(text, "95% route-robust CI 0.521 to 0.901")
  expect_match(text, "must not be described as a formal fit to the latest 347-delivery")
  expect_match(text, "primary auditable stakeholder KPI")
  expect_match(text, "must not be interpreted causally")
})

test_that("Level 3 P0-P4 models keep fixed comparison populations and P0 reconciliation", {
  make_scope <- function(scope_id, start_index) {
    delivery_mode <- rep(c("ccny", "home_delivery"), each = 5)
    completed <- c(2, 4, 6, 8, 10, 3, 5, 7, 9, 11)
    avg_weight <- c(12, 18, 25, 31, 38, 20, 29, 35, 44, 52) + start_index
    avg_volume <- c(0.10, 0.16, 0.22, 0.29, 0.36, 0.14, 0.20, 0.27, 0.34, 0.43)
    intensity <- ifelse(delivery_mode == "ccny", 4.2, 7.4) *
      exp(0.05 * log1p(avg_weight) + 0.03 * log1p(avg_volume))
    data.frame(
      model_scope_id = scope_id,
      model_scope_label = scope_id,
      delivery_mode = delivery_mode,
      evidence_level = ifelse(
        delivery_mode == "ccny", "CCNY_reference", "L3_strict_continuous"
      ),
      route_record_id = paste(scope_id, seq_along(delivery_mode), sep = "::"),
      route_key = paste0("route_", start_index + seq_along(delivery_mode)),
      route_date = rep(c("2026-01-05", "2026-01-12"), length.out = 10),
      route_year_week = rep(c("2026-W02", "2026-W03"), length.out = 10),
      route_origin_context = ifelse(delivery_mode == "ccny", "Billingstad", "Furuset"),
      completed_delivery_rows = completed,
      route_distance_km = completed * intensity,
      route_distance_source = "test",
      route_distance_quality = "test",
      route_distance_is_modelled = delivery_mode == "ccny",
      ccny_route_pattern_id = ifelse(delivery_mode == "ccny", "pattern", NA),
      payload_delivery_positions = completed,
      payload_positions_with_weight = completed,
      payload_positions_with_volume = completed,
      payload_weight_complete = TRUE,
      payload_volume_complete = TRUE,
      total_route_weight_kg = completed * avg_weight,
      total_route_volume_m3 = completed * avg_volume,
      avg_weight_per_delivery_kg = avg_weight,
      avg_volume_per_delivery_m3 = avg_volume,
      comparator_status = "test",
      km_per_completed_delivery = intensity,
      primary_model_weight = completed,
      ccny_indicator = as.integer(delivery_mode == "ccny"),
      log_avg_weight_per_delivery_kg = log1p(avg_weight),
      log_avg_volume_per_delivery_m3 = log1p(avg_volume),
      model_eligible = TRUE,
      model_specification = "test",
      analysis_status = "test",
      stringsAsFactors = FALSE
    )
  }
  dataset <- rbind(
    make_scope("central7_3km_l3", 0),
    make_scope("central7_ccny_vs_full_oslo_home_l3", 100),
    make_scope("full_oslo_pilot_l3", 200)
  )

  result <- fit_level3_p0_p4_models(dataset)

  expect_setequal(
    result$reporting_summary$model_scope_id,
    c(
      "central7_3km_l3",
      "central7_ccny_vs_full_oslo_home_l3",
      "full_oslo_pilot_l3"
    )
  )
  expect_equal(nrow(result$comparison), 15)
  expect_equal(nrow(result$reporting_summary), 3)
  expect_equal(
    result$reporting_summary$p0_ccny_home_ratio,
    result$reporting_summary$observed_ccny_home_ratio,
    tolerance = 1e-5
  )
  expect_true(all(result$reporting_summary$model_routes == 10))
  expect_true(all(result$dataset_audit$model_eligible_routes == 5))
  expect_true(all(result$comparison$converged))
  benchmark <- result$reporting_summary[
    result$reporting_summary$model_scope_id == "central7_ccny_vs_full_oslo_home_l3",
    ,
    drop = FALSE
  ]
  expect_equal(benchmark$comparison_role, "secondary_oslo_wide_benchmark")
  expect_equal(benchmark$publication_status, "supporting_benchmark")
  expect_match(benchmark$geography_match_status, "deliberately unmatched")
})

test_that("Level 3 comparison rationale separates primary, benchmark, and historical scopes", {
  rationale <- level3_p3_comparison_scope_rationale()

  expect_equal(nrow(rationale), 3L)
  expect_equal(rationale$publication_status, c(
    "primary", "supporting_benchmark", "historical_context"
  ))
  expect_match(
    rationale$main_limitation[
      rationale$model_scope_id == "central7_ccny_vs_full_oslo_home_l3"
    ],
    "P3 adjusts weight and volume but not geography"
  )
  expect_match(
    rationale$main_limitation[rationale$model_scope_id == "full_oslo_pilot_l3"],
    "cross-boundary catchments"
  )
})

test_that("Level 3 service summary keeps driver, load, and time guardrails", {
  routes <- data.frame(
    analysis_group_id = c("home_l3", "home_l3", "ccny_ref"),
    analysis_group_label = c("Home L3", "Home L3", "CCNY reference"),
    delivery_mode = c("home_delivery", "home_delivery", "ccny"),
    evidence_level = c("L3_strict_continuous", "L3_strict_continuous", "CCNY_reference"),
    route_year_week = c("2026-W01", "2026-W02", "2026-W01"),
    analysis_delivery_count = c(2, 3, 4),
    route_distance_km = c(10, 15, 8),
    driver_ids = c("driver_a", "driver_a | driver_b", ""),
    observed_driver_id_count = c(1, 2, NA),
    vehicle_name = c("vehicle_a", "vehicle_b", "context_route_label"),
    delivery_weight_complete = TRUE,
    route_total_load_factor_arithmetic = c(0.5, 1.2, 0.25),
    headline_load_factor_eligible = c(TRUE, FALSE, TRUE),
    headline_load_factor = c(0.5, NA, 0.25),
    delivery_company_time_eligible = c(TRUE, FALSE, TRUE),
    delivery_company_elapsed_min = c(20, NA, 40),
    delivery_company_minutes_per_delivery = c(10, NA, 10),
    stringsAsFactors = FALSE
  )

  weekly <- build_level3_driver_week_summary(routes)
  vehicle_weekly <- build_level3_vehicle_week_summary(routes)
  summary <- build_level3_operational_service_summary(routes, weekly, vehicle_weekly)
  home <- summary[summary$analysis_group_id == "home_l3", ]
  ccny <- summary[summary$analysis_group_id == "ccny_ref", ]

  expect_equal(home$full_period_distinct_driver_units, 2)
  expect_equal(home$total_driver_week_units, 3)
  expect_equal(home$driver_week_units_per_100_deliveries, mean(c(50, 200 / 3)))
  expect_equal(home$pooled_driver_week_units_per_100_deliveries, 60)
  expect_equal(home$mean_deliveries_per_tour, 2.5)
  expect_equal(home$headline_load_factor_routes, 1)
  expect_equal(home$median_headline_load_factor, 0.5)
  expect_equal(home$aggregate_delivery_company_minutes_per_delivery, 10)
  expect_equal(home$time_route_coverage_share, 0.5)
  expect_true(is.na(ccny$full_period_distinct_driver_units))
  expect_true(is.na(ccny$driver_week_units_per_100_deliveries))
  expect_match(ccny$full_period_driver_basis, "two vehicles is not a driver count")
  expect_equal(home$full_period_distinct_vehicle_units, 2)
  expect_equal(home$vehicle_week_units_per_100_deliveries, mean(c(50, 100 / 3)))
  expect_equal(home$pooled_vehicle_week_units_per_100_deliveries, 40)
  expect_equal(ccny$full_period_distinct_vehicle_units, 2)
  expect_equal(ccny$vehicle_week_units_per_100_deliveries, 50)
  expect_match(ccny$full_period_vehicle_basis, "contextual vehicle labels")
  expect_equal(ccny$contextual_route_vehicle_label_count, 1)
  expect_false(ccny$contextual_vehicle_labels_used_for_kpi)
})

test_that("Level 3 75% load KPI uses the confirmed 950 kg capacity", {
  routes <- data.frame(
    analysis_group_id = c("home_l3", "home_l3", "home_l3", "ccny_ref", "ccny_ref"),
    analysis_group_label = c("Home L3", "Home L3", "Home L3", "CCNY", "CCNY"),
    delivery_mode = c("home_delivery", "home_delivery", "home_delivery", "ccny", "ccny"),
    evidence_level = c(rep("L3_strict_continuous", 3), rep("CCNY_reference", 2)),
    delivery_weight_complete = c(TRUE, TRUE, TRUE, TRUE, FALSE),
    total_route_weight_kg = c(720, 680, 800, 700, NA),
    headline_load_factor_eligible = c(TRUE, TRUE, FALSE, TRUE, FALSE),
    pickup_position_count = c(1, 1, 2, 1, 1),
    stringsAsFactors = FALSE
  )

  summary <- build_level3_load_factor_75pct_summary(routes)
  home_950 <- summary[
    summary$analysis_group_id == "home_l3" & summary$capacity_scenario == "confirmed_950kg",
  ]
  ccny_950 <- summary[
    summary$analysis_group_id == "ccny_ref" & summary$capacity_scenario == "confirmed_950kg",
  ]

  expect_equal(nrow(summary), 2)
  expect_equal(home_950$threshold_payload_kg, 712.5)
  expect_equal(home_950$eligible_departure_records, 2)
  expect_equal(home_950$excluded_complete_multiple_pickup_records, 1)
  expect_equal(home_950$at_or_above_threshold_departure_records, 1)
  expect_equal(home_950$share_eligible_departures_at_or_above_threshold, 0.5)
  expect_equal(ccny_950$excluded_incomplete_payload_records, 1)
  expect_equal(ccny_950$share_eligible_departures_at_or_above_threshold, 0)
  expect_match(home_950$capacity_evidence_status, "confirmed project definition")
  expect_match(home_950$interpretation_status, "not share of distinct physical vehicles")
})

test_that("Level 3 time KPI uses pooled timed-route minutes and matching deliveries", {
  service <- data.frame(
    analysis_group_id = c("home_l3", "ccny_ref"),
    analysis_group_label = c("Home L3", "CCNY"),
    delivery_mode = c("home_delivery", "ccny"),
    evidence_level = c("L3_strict_continuous", "CCNY_reference"),
    route_count = c(3, 2),
    completed_deliveries = c(6, 3),
    routes_with_delivery_company_time = c(2, 2),
    time_route_coverage_share = c(2 / 3, 1),
    completed_deliveries_on_timed_routes = c(4, 3),
    time_delivery_coverage_share = c(2 / 3, 1),
    total_delivery_company_vehicle_minutes = c(100, 60),
    aggregate_delivery_company_minutes_per_delivery = c(25, 20),
    median_route_minutes_per_delivery = c(27, 21),
    median_route_elapsed_minutes = c(50, 30),
    stringsAsFactors = FALSE
  )

  summary <- build_level3_time_per_delivery_summary(service)
  home <- summary[summary$analysis_group_id == "home_l3", ]
  ccny <- summary[summary$analysis_group_id == "ccny_ref", ]

  expect_equal(home$time_needed_per_completed_delivery_minutes, 25)
  expect_equal(home$timed_route_records, 2)
  expect_equal(home$completed_deliveries_on_timed_routes, 4)
  expect_equal(home$time_window_definition, "strict first-Pickup-to-final-Return elapsed time")
  expect_equal(ccny$time_needed_per_completed_delivery_minutes, 20)
  expect_equal(ccny$time_window_definition, "valid positive RouteStart-to-RouteEnd elapsed time")
  expect_match(home$metric_formula, "sum eligible route-window minutes")
  expect_match(home$interpretation_status, "not customer time")

  service$aggregate_delivery_company_minutes_per_delivery[[1]] <- 99
  expect_error(
    build_level3_time_per_delivery_summary(service),
    "numerator/denominator audit"
  )
})

test_that("Level 3 payload p95 audit is contextual and does not apply a cutoff", {
  routes <- data.frame(
    analysis_group_id = c("ccny_central7_reference", "ccny_central7_reference"),
    route_key = c("route_1", "route_2"),
    max_delivery_weight_kg = c(100, 300),
    max_delivery_volume_m3 = c(1, 3),
    stringsAsFactors = FALSE
  )
  deliveries <- data.frame(
    ccny_route_id = c("route_1", "route_2"),
    included_in_ccny_delivery_analysis = c(TRUE, TRUE),
    Act_kg = c(10, 20),
    Act_m3 = c(0.2, 0.4),
    stringsAsFactors = FALSE
  )

  audit <- build_level3_payload_p95_context_audit(routes, deliveries)

  expect_equal(nrow(audit), 6)
  expect_false(any(audit$used_as_level3_cutoff))
  expect_true(all(audit$level3_payload_filter_rule == "no p95 weight or volume exclusion"))
  expect_equal(
    audit$value[audit$context_id == "established_ccny_p95_route_max_weight"],
    224.864
  )
  expect_equal(
    audit$value[audit$context_id == "level3_central_ccny_route_max_weight_p95"],
    290
  )
  expect_equal(
    audit$value[audit$context_id == "level3_central_ccny_delivery_volume_p95"],
    0.39
  )
})

test_that("Level 3 weight-overlap analysis uses central delivery and route-max grains", {
  routes <- data.frame(
    analysis_group_id = c("home_central7_3km_l3", "home_central7_3km_l3", "ccny_central7_reference", "ccny_central7_reference"),
    analysis_group_label = c("Home", "Home", "CCNY", "CCNY"),
    delivery_mode = c("home_delivery", "home_delivery", "ccny", "ccny"),
    evidence_level = c("L3_strict_continuous", "L3_strict_continuous", "CCNY_reference", "CCNY_reference"),
    route_record_id = c("home::h1", "home::h2", "ccny::c1", "ccny::c2"),
    route_key = c("h1", "h2", "c1", "c2"),
    max_delivery_weight_kg = c(120, 300, 50, 100),
    stringsAsFactors = FALSE
  )
  shipments <- data.frame(
    delivery_mode = rep("home_delivery", 4),
    route_slug = c("h1", "h1", "h2", "h2"),
    home_StopNumber = c(1, 2, 1, 2),
    stop_type = rep("Delivery", 4),
    status = c("Completed", "Completed", "Completed", "Failed"),
    weight_kg = c(60, 120, 300, 999),
    stringsAsFactors = FALSE
  )
  ccny <- data.frame(
    ccny_route_id = c("c1", "c1", "c2", "c2"),
    included_in_ccny_delivery_analysis = TRUE,
    Act_kg = c(10, 20, 50, 100),
    .source_row = 1:4,
    stringsAsFactors = FALSE
  )

  result <- build_level3_weight_overlap_analysis(
    route_dataset = routes,
    shipments = shipments,
    ccny_delivery_master = ccny,
    figures_dir = tempdir()
  )
  delivery_home <- result$summary[
    result$summary$record_grain == "individual_delivery" &
      result$summary$delivery_mode == "home_delivery",
  ]
  delivery_ccny <- result$summary[
    result$summary$record_grain == "individual_delivery" &
      result$summary$delivery_mode == "ccny",
  ]
  route_home <- result$summary[
    result$summary$record_grain == "route_maximum" &
      result$summary$delivery_mode == "home_delivery",
  ]

  expect_equal(delivery_home$selected_records, 3)
  expect_equal(delivery_ccny$selected_records, 4)
  expect_equal(delivery_ccny$central_ccny_p95_threshold_kg, 92.5)
  expect_equal(delivery_home$share_above_central_ccny_p95, 2 / 3)
  expect_equal(route_home$share_above_central_ccny_p95, 1)
  expect_equal(nrow(result$plot_data), 11)
  expect_true(file.exists(result$figure))
  expect_match(route_home$threshold_status, "not applied as a Level 3")
})
