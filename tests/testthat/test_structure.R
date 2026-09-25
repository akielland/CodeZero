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
    "outputs/01_data_sources",
    "outputs/02_raw_data_quality",
    "outputs/03_cleaned_data",
    "outputs/04_harmonized_data",
    "outputs/05_external_enrichment",
    "outputs/06_feature_engineering",
    "outputs/07_analysis_ready",
    "outputs/08_exploratory_analysis",
    "outputs/09_statistical_analysis",
    "outputs/10_predictive_modeling",
    "outputs/11_sensitivity_validation",
    "outputs/12_decision_outputs",
    "outputs/13_reports",
    "vds",
    "reports",
    "ad_hoc/exploratory"
  )

  expect_true(all(dir.exists(file.path(project_root, required_dirs))))
})

test_that("current raw source files are discoverable", {
  source(file.path(project_root, "R", "00_config.R"))
  source(file.path(project_root, "R", "01_load_raw_data.R"))
  cfg <- codezero_config(project_root)
  paths <- unlist(raw_source_paths(cfg), use.names = TRUE)
  expected_file_paths <- file.path(cfg$raw_dir, cfg$expected_raw_files)
  expected_dir_paths <- file.path(cfg$raw_dir, cfg$expected_raw_dirs)
  home_delivery_files <- list.files(
    file.path(cfg$raw_dir, "Hjemmelevering Okt 2025-April 2026"),
    pattern = "\\.xlsx$",
    full.names = TRUE
  )

  expect_true(all(file.exists(paths)))
  expect_true(all(file.exists(expected_file_paths)))
  expect_true(all(dir.exists(expected_dir_paths)))
  expect_gt(length(home_delivery_files), 0)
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
  expect_equal(nrow(raw_data$survey_order_linkage), 157)
  expect_gt(nrow(raw_data$pickup_context), 0)
  expect_gt(nrow(raw_data$driver_observations), 0)
  expect_true(all(c("Response ID", "Status", "Leveringspunkt", "OrderId") %in% names(raw_data$survey_order_linkage)))
})

test_that("first-pass outputs are still present", {
  expected_outputs <- c(
    "outputs/08_exploratory_analysis/initial_exploration/CodeZero_initial_exploration.xlsx",
    "outputs/08_exploratory_analysis/initial_exploration/initial_findings.md",
    "outputs/08_exploratory_analysis/initial_exploration/route_comparison_oct_jan.csv",
    "outputs/08_exploratory_analysis/initial_exploration/survey_summary.csv"
  )

  expect_true(all(file.exists(file.path(project_root, expected_outputs))))
})

test_that("survey labels and checkbox groups are analysis-ready before interpretation", {
  source(file.path(project_root, "R", "00_config.R"))
  source(file.path(project_root, "R", "01_load_raw_data.R"))
  source(file.path(project_root, "R", "02_inspect_raw_data.R"))
  source(file.path(project_root, "R", "03_clean_orders.R"))
  source(file.path(project_root, "R", "04_clean_survey.R"))
  source(file.path(project_root, "R", "05_build_analysis_tables.R"))
  source(file.path(project_root, "R", "06_operational_efficiency.R"))
  source(file.path(project_root, "R", "07_customer_behavior.R"))

  cfg <- codezero_config(project_root)
  raw_data <- load_raw_data(cfg)
  clean_survey_data <- clean_survey(raw_data, cfg)
  clean_orders_data <- clean_orders(raw_data, cfg)
  analysis_tables <- build_analysis_tables(clean_orders_data, clean_survey_data, cfg)
  operational <- operational_efficiency_metrics(analysis_tables, cfg)
  customer_behavior <- customer_behavior_metrics(analysis_tables, cfg, operational)

  expected_outputs <- c(
    "outputs/03_cleaned_data/audit/survey_question_map.csv",
    "outputs/03_cleaned_data/audit/survey_checkbox_group_profile.csv",
    "outputs/03_cleaned_data/audit/survey_central7_scope_audit.csv",
    "outputs/03_cleaned_data/audit/survey_central7_scope_counts.csv",
    "outputs/03_cleaned_data/audit/survey_central7_linkage_checks.csv",
    "outputs/03_cleaned_data/docs/survey_cleaning_readiness.md",
    "outputs/07_analysis_ready/data/customer_behavior/customer_survey_respondent_themes.csv",
    "outputs/07_analysis_ready/data/customer_behavior/customer_survey_checkbox_long.csv",
    "outputs/07_analysis_ready/data/customer_behavior/customer_travel_scenario_inputs.csv",
    "outputs/07_analysis_ready/data/customer_behavior/customer_travel_assumption_review.csv",
    "outputs/07_analysis_ready/data/customer_behavior/customer_travel_counterfactual_allocation_review.csv",
    "outputs/07_analysis_ready/data/customer_behavior/customer_travel_assumption_decisions.csv",
    "outputs/07_analysis_ready/data/customer_behavior/customer_travel_arithmetic_spec.csv",
    "outputs/07_analysis_ready/audit/customer_behavior/customer_survey_analysis_table_audit.csv",
    "outputs/07_analysis_ready/audit/customer_behavior/customer_survey_label_review.csv",
    "outputs/07_analysis_ready/audit/customer_behavior/customer_survey_checkbox_denominator_audit.csv",
    "outputs/07_analysis_ready/docs/customer_behavior/customer_survey_analysis_table_notes.md",
    "outputs/07_analysis_ready/docs/customer_behavior/customer_travel_assumption_review_notes.md",
    "outputs/07_analysis_ready/docs/customer_behavior/customer_travel_assumption_decisions.md",
    "outputs/07_analysis_ready/docs/customer_behavior/customer_travel_arithmetic_notes.md",
    "outputs/08_exploratory_analysis/customer_behavior/docs/survey_source_quality_memo.md",
    "outputs/08_exploratory_analysis/customer_behavior/docs/survey_theme_descriptive_notes.md",
    "outputs/08_exploratory_analysis/customer_behavior/docs/survey_pickup_time_mode_radius_support_notes.md",
    "outputs/08_exploratory_analysis/customer_behavior/tables/survey_theme_distributions.csv",
    "outputs/08_exploratory_analysis/customer_behavior/tables/survey_car_access_pickup_mode_crosstab.csv",
    "outputs/08_exploratory_analysis/customer_behavior/tables/survey_pickup_time_mode_radius_support.csv",
    "outputs/08_exploratory_analysis/customer_behavior/tables/survey_pickup_radius_support_summary.csv",
    "outputs/08_exploratory_analysis/customer_behavior/figures/survey_pickup_time_mode_radius_support_unadjusted.png",
    "outputs/08_exploratory_analysis/customer_behavior/figures/survey_pickup_time_mode_radius_support.png",
    "outputs/08_exploratory_analysis/customer_behavior/figures/survey_pickup_radius_support_adjustment_comparison.png",
    "outputs/08_exploratory_analysis/customer_behavior/tables/counterfactual_choice_summary.csv",
    "outputs/08_exploratory_analysis/customer_behavior/tables/survey_driver_transport_reconciliation.csv",
    "outputs/08_exploratory_analysis/customer_behavior/tables/ccny_customer_pickup_vehicle_km_first_pass.csv",
    "outputs/08_exploratory_analysis/customer_behavior/docs/ccny_customer_pickup_vehicle_km_first_pass_notes.md",
    "outputs/08_exploratory_analysis/customer_behavior/tables/ccny_home_delivery_vehicle_km_per_order_comparison.csv",
    "outputs/08_exploratory_analysis/customer_behavior/tables/ccny_home_delivery_vehicle_km_per_order_sensitivity_span.csv",
    "outputs/08_exploratory_analysis/customer_behavior/docs/ccny_home_delivery_vehicle_km_per_order_comparison_notes.md",
    "outputs/08_exploratory_analysis/customer_behavior/tables/counterfactual_vehicle_km_first_pass.csv",
    "outputs/08_exploratory_analysis/customer_behavior/tables/counterfactual_store_trip_distance_audit.csv",
    "outputs/08_exploratory_analysis/customer_behavior/tables/ccny_vs_counterfactual_vehicle_km_comparison.csv",
    "outputs/08_exploratory_analysis/customer_behavior/docs/counterfactual_vehicle_km_first_pass_notes.md",
    "outputs/12_decision_outputs/briefs/customer_behavior_counterfactual_vehicle_km_first_pass.md"
  )

  question_map <- clean_survey_data$survey_question_map
  checkbox_groups <- clean_survey_data$survey_checkbox_group_profile
  respondent_themes <- customer_behavior$survey_respondent_themes
  checkbox_long <- customer_behavior$survey_checkbox_long
  theme_distributions <- customer_behavior$survey_theme_distributions
  radius_support <- customer_behavior$survey_pickup_time_mode_radius_support
  radius_support_summary <- customer_behavior$survey_pickup_radius_support_summary
  radius_support_data <- customer_behavior$survey_pickup_radius_support_data
  counterfactual <- customer_behavior$counterfactual_choice_summary
  reconciliation <- customer_behavior$survey_driver_transport_reconciliation
  scenario_inputs <- customer_behavior$customer_travel_scenario_inputs
  assumption_review <- customer_behavior$customer_travel_assumption_review
  allocation_review <- customer_behavior$customer_travel_counterfactual_allocation_review
  assumption_decisions <- customer_behavior$customer_travel_assumption_decisions
  arithmetic_spec <- customer_behavior$customer_travel_arithmetic_spec
  first_pass_vehicle_km <- customer_behavior$ccny_customer_pickup_vehicle_km_first_pass
  vehicle_km_per_order_comparison <- customer_behavior$ccny_home_delivery_vehicle_km_per_order_comparison
  vehicle_km_per_order_span <- customer_behavior$ccny_home_delivery_vehicle_km_per_order_sensitivity_span
  counterfactual_vehicle_km <- customer_behavior$counterfactual_vehicle_km_first_pass
  counterfactual_store_trip_distance_audit <- customer_behavior$counterfactual_store_trip_distance_audit
  ccny_counterfactual_comparison <- customer_behavior$ccny_vs_counterfactual_vehicle_km_comparison
  counterfactual_notes <- readLines(
    file.path(
      project_root,
      "outputs/08_exploratory_analysis/customer_behavior/docs/counterfactual_vehicle_km_first_pass_notes.md"
    )
  )
  customer_behavior_notes <- readLines(
    file.path(
      project_root,
      "outputs/08_exploratory_analysis/customer_behavior/docs/customer_behavior_descriptive_notes.md"
    )
  )
  radius_support_notes <- readLines(
    file.path(
      project_root,
      "outputs/08_exploratory_analysis/customer_behavior/docs/survey_pickup_time_mode_radius_support_notes.md"
    )
  )
  counterfactual_brief <- readLines(
    file.path(
      project_root,
      "outputs/12_decision_outputs/briefs/customer_behavior_counterfactual_vehicle_km_first_pass.md"
    )
  )

  expect_true(all(file.exists(file.path(project_root, expected_outputs))))
  expect_equal(nrow(question_map), ncol(raw_data$survey))
  expect_true(all(c(
    "satisfaction_nps_experience",
    "transport_to_pickup",
    "counterfactual_choice",
    "communication_message_recall",
    "environmental_belief_choice_motives",
    "demographics_car_access",
    "survey_admin_provenance"
  ) %in% question_map$theme))
  expect_false("unclassified_review" %in% question_map$theme)
  expect_true(all(c("var97", "var98", "var99", "var100", "var101", "var103") %in% checkbox_groups$question_group))
  expect_equal(nrow(respondent_themes), nrow(clean_survey_data$survey_analysis))
  expect_equal(nrow(respondent_themes), 122)
  expect_equal(sum(!clean_survey_data$survey_central7_scope_audit$included_in_central_7), 19)
  expect_true(all(clean_survey_data$survey_central7_linkage_checks$passed))
  expect_true(all(c(
    "respondent_id",
    "satisfaction_score",
    "nps_category",
    "pickup_used_any_car",
    "pickup_used_low_car_mode",
    "counterfactual_home_delivery",
    "counterfactual_ikea_store"
  ) %in% names(respondent_themes)))
  expect_gt(nrow(checkbox_long), 0)
  expect_true(all(checkbox_long$checked == 1))
  expect_true(all(c(
    "satisfaction_nps_experience",
    "transport_to_pickup",
    "counterfactual_choice",
    "communication_message_recall",
    "environmental_belief_choice_motives",
    "demographics_car_access"
  ) %in% theme_distributions$theme))
  expect_gt(nrow(radius_support), 0)
  expect_gt(nrow(radius_support_summary), 0)
  expect_true(all(c(
    "mode_group",
    "travel_time_bin",
    "radius_support_category",
    "circuity_factor",
    "estimated_path_distance_midpoint_km",
    "straight_line_equivalent_midpoint_km",
    "unadjusted_path_radius_category",
    "straight_line_equivalent_radius_category",
    "n",
    "pct_of_answered",
    "boundary_sensitive_n"
  ) %in% names(radius_support)))
  expect_true(all(c("within_1km", "between_1_and_3km", "above_3km") %in% radius_support_summary$radius_support_category))
  answered_travel_time_n <- sum(!is.na(respondent_themes$pickup_travel_time) & respondent_themes$pickup_travel_time != "")
  expect_equal(sum(radius_support_summary$n), answered_travel_time_n)
  expect_equal(sum(radius_support$n), answered_travel_time_n)
  expect_equal(
    radius_support_data$mode_group[
      radius_support_data$pickup_used_any_car == 1 &
        radius_support_data$pickup_used_walk == 1
    ],
    rep(
      "car",
      sum(
        radius_support_data$pickup_used_any_car == 1 &
          radius_support_data$pickup_used_walk == 1
      )
    )
  )
  expect_equal(
    radius_support_data$mode_group[
      radius_support_data$pickup_used_any_car != 1 &
        radius_support_data$pickup_used_public_transport == 1 &
        radius_support_data$pickup_used_walk == 1
    ],
    rep(
      "public_transport",
      sum(
        radius_support_data$pickup_used_any_car != 1 &
          radius_support_data$pickup_used_public_transport == 1 &
          radius_support_data$pickup_used_walk == 1
      )
    )
  )
  private_columns <- c("email", "ip", "customer", "address", "order", "shipment", "latitude", "longitude", "lat", "lon")
  expect_false(any(grepl(paste(private_columns, collapse = "|"), names(radius_support), ignore.case = TRUE)))
  expect_false(any(grepl(paste(private_columns, collapse = "|"), names(radius_support_summary), ignore.case = TRUE)))
  expect_true(all(radius_support$radius_support_category == radius_support$straight_line_equivalent_radius_category))
  complete_radius_rows <- !is.na(radius_support$straight_line_equivalent_midpoint_km)
  expect_equal(
    radius_support$straight_line_equivalent_radius_category[complete_radius_rows],
    classify_survey_pickup_radius_support(radius_support$straight_line_equivalent_midpoint_km[complete_radius_rows])
  )
  expect_equal(
    radius_support$straight_line_equivalent_midpoint_km[complete_radius_rows],
    round(radius_support$estimated_path_distance_midpoint_km[complete_radius_rows] / radius_support$circuity_factor[complete_radius_rows], 6)
  )
  expect_true(any(radius_support$unadjusted_path_radius_category != radius_support$straight_line_equivalent_radius_category))
  expect_true(any(radius_support$boundary_sensitive_n > 0))
  expect_true(file.info(file.path(project_root, "outputs/08_exploratory_analysis/customer_behavior/figures/survey_pickup_time_mode_radius_support_unadjusted.png"))$size > 0)
  expect_true(file.info(file.path(project_root, "outputs/08_exploratory_analysis/customer_behavior/figures/survey_pickup_time_mode_radius_support.png"))$size > 0)
  expect_true(file.info(file.path(project_root, "outputs/08_exploratory_analysis/customer_behavior/figures/survey_pickup_radius_support_adjustment_comparison.png"))$size > 0)
  expect_true(any(grepl("travel time", customer_behavior_notes, fixed = TRUE)))
  expect_true(any(grepl("not direct distance in kilometers", customer_behavior_notes, fixed = TRUE)))
  expect_true(any(grepl("mode-plus-time", customer_behavior_notes, fixed = TRUE)))
  expect_true(any(grepl("not walking-network catchments", customer_behavior_notes, fixed = TRUE)))
  expect_true(any(grepl("boundary-sensitive", customer_behavior_notes, fixed = TRUE)))
  expect_true(any(grepl("estimated one-way travel-path distance proxy", radius_support_notes, fixed = TRUE)))
  expect_true(any(grepl("straight-line-equivalent estimate", radius_support_notes, fixed = TRUE)))
  expect_true(any(grepl("straight_line_equivalent_km = estimated_path_distance_km / circuity_factor", radius_support_notes, fixed = TRUE)))
  expect_true(any(grepl("1 km straight-line walking catchment can correspond to about 1.2 km", radius_support_notes, fixed = TRUE)))
  expect_true(any(grepl("not model the actual street network", radius_support_notes, fixed = TRUE)))
  expect_true(any(grepl("survey_pickup_time_mode_radius_support_unadjusted.png", radius_support_notes, fixed = TRUE)))
  expect_true(any(grepl("survey_pickup_radius_support_adjustment_comparison.png", radius_support_notes, fixed = TRUE)))
  expect_true(any(grepl("walking-network, cycling-network, public-transport, and driving", radius_support_notes, fixed = TRUE)))
  expect_true(all(c("IKEA store trip", "Home delivery") %in% counterfactual$counterfactual_option))
  expect_true(all(c("walk", "bicycle", "walk_or_bicycle", "car_any_fuel", "unknown", "not_picked_up") %in% reconciliation$transport_comparison))
  expect_true(all(c(
    "pickup_active_mode_share",
    "pickup_any_car_share",
    "own_trip_share",
    "combined_trip_share",
    "counterfactual_ikea_store_share",
    "counterfactual_home_delivery_share"
  ) %in% scenario_inputs$input_name))
  expect_true(all(!scenario_inputs$ready_for_emissions_claim))
  expect_equal(nrow(assumption_review), nrow(scenario_inputs))
  expect_true(all(assumption_review$human_decision_status == "proposed_not_approved"))
  expect_true(all(!assumption_review$ready_for_emissions_claim))
  expect_true("midpoint_between_survey_and_driver_for_review" %in% assumption_review$proposed_baseline_rule)
  expect_true("excluded_from_first_pass_customer_emissions" %in% assumption_review$first_pass_customer_emissions_role)
  expect_true(all(c("IKEA store trip", "Home delivery") %in% allocation_review$counterfactual_option))
  expect_true(all(allocation_review$allocation_status == "candidate_not_approved"))
  expect_true(all(!allocation_review$ready_for_emissions_claim))
  expect_equal(round(sum(allocation_review$normalized_checked_allocation_pct, na.rm = TRUE), 0), 100)
  expect_true("fractional_allocation_pct" %in% names(allocation_review))
  expect_equal(sum(allocation_review$fractional_allocation_pct, na.rm = TRUE), 100, tolerance = 1e-5)
  expect_gt(sum(allocation_review$raw_response_share_pct, na.rm = TRUE), 100)
  expect_true(all(allocation_review$allocation_method == "respondent_fractional_multiresponse_allocation"))
  counterfactual_columns <- c(
    counterfactual_ikea_store = "IKEA store trip",
    counterfactual_home_delivery = "Home delivery",
    counterfactual_post_or_parcel = "Post/parcel pickup",
    counterfactual_no_ikea_purchase = "No IKEA purchase",
    counterfactual_other = "Other"
  )
  respondent_checked_counts <- rowSums(respondent_themes[names(counterfactual_columns)] == 1, na.rm = TRUE)
  expect_true(all(respondent_checked_counts > 0))
  respondent_fractional_totals <- rowSums(as.data.frame(lapply(names(counterfactual_columns), function(column) {
    ifelse(respondent_themes[[column]] == 1, 1 / respondent_checked_counts, 0)
  })))
  expect_equal(respondent_fractional_totals, rep(1, nrow(respondent_themes)))
  expected_fractional_weights <- vapply(names(counterfactual_columns), function(column) {
    sum(ifelse(respondent_themes[[column]] == 1, 1 / respondent_checked_counts, 0), na.rm = TRUE)
  }, numeric(1))
  matched_allocation <- allocation_review[match(unname(counterfactual_columns), allocation_review$counterfactual_option), ]
  expect_equal(matched_allocation$fractional_allocation_weight, unname(round(expected_fractional_weights, 6)))
  expect_false(isTRUE(all.equal(
    allocation_review$normalized_checked_allocation_pct,
    allocation_review$fractional_allocation_pct
  )))
  expect_true(all(c(
    "d_pickup_car_roundtrip",
    "marginal_trip_factor_combined_extra_time",
    "d_store_trip_car",
    "d_home_delivery_equivalent",
    "d_post_parcel_equivalent",
    "pickup_car_fuel_split"
  ) %in% assumption_decisions$assumption_id))
  expect_equal(
    assumption_decisions$baseline_value[assumption_decisions$assumption_id == "d_pickup_car_roundtrip"],
    3
  )
  expect_equal(
    assumption_decisions$baseline_value[assumption_decisions$assumption_id == "marginal_trip_factor_combined_extra_time"],
    0.5
  )
  expect_true(all(!assumption_decisions$ready_for_emissions_claim))
  expect_true(all(c(
    "p_pickup_car",
    "p_pickup_active_mode",
    "p_pickup_public_transport",
    "d_pickup_car_roundtrip",
    "marginal_trip_factor_combined_extra_time",
    "customer_pickup_car_km",
    "counterfactual_vehicle_km",
    "delta_vehicle_km_vs_counterfactual"
  ) %in% arithmetic_spec$variable_name))
  expect_true(any(arithmetic_spec$approved_for_calculation))
  expect_true(all(!arithmetic_spec$ready_for_emissions_claim))
  expect_equal(
    arithmetic_spec$current_value[arithmetic_spec$variable_name == "d_post_parcel_equivalent"],
    0
  )
  expect_true(arithmetic_spec$first_pass_treatment[
    arithmetic_spec$variable_name == "p_pickup_public_transport"
  ] == "excluded_from_first_pass_customer_emissions")
  expect_equal(first_pass_vehicle_km$scenario, c("low", "baseline", "high"))
  expect_true(all(!first_pass_vehicle_km$ready_for_emissions_claim))
  expect_true(all(first_pass_vehicle_km$ccny_total_vehicle_km > first_pass_vehicle_km$ikea_ccny_route_km))
  expect_true(all(first_pass_vehicle_km$effective_marginal_trip_factor > 0))
  expect_true(all(first_pass_vehicle_km$effective_marginal_trip_factor <= 1))
  expect_equal(
    first_pass_vehicle_km$ccny_total_vehicle_km,
    round(first_pass_vehicle_km$ikea_ccny_route_km + first_pass_vehicle_km$customer_pickup_car_km, 3)
  )
  expect_true(first_pass_vehicle_km$customer_pickup_car_km[1] < first_pass_vehicle_km$customer_pickup_car_km[2])
  expect_true(first_pass_vehicle_km$customer_pickup_car_km[2] < first_pass_vehicle_km$customer_pickup_car_km[3])
  expect_true(all(c(
    "home_delivery_route_only",
    "ccny_route_only",
    "ccny_with_customer_pickup_low",
    "ccny_with_customer_pickup_baseline",
    "ccny_with_customer_pickup_high"
  ) %in% vehicle_km_per_order_comparison$comparison_row))
  expect_true(all(!vehicle_km_per_order_comparison$ready_for_emissions_claim))
  expect_true(all(vehicle_km_per_order_comparison$vehicle_km_per_order > 0))
  expect_equal(
    vehicle_km_per_order_comparison$vehicle_km_per_order,
    round(vehicle_km_per_order_comparison$total_vehicle_km / vehicle_km_per_order_comparison$n_orders, 6)
  )
  expect_equal(
    vehicle_km_per_order_comparison$customer_pickup_vehicle_km[
      vehicle_km_per_order_comparison$comparison_row == "home_delivery_route_only"
    ],
    0
  )
  expect_gt(
    vehicle_km_per_order_comparison$vehicle_km_per_order[
      vehicle_km_per_order_comparison$comparison_row == "ccny_with_customer_pickup_baseline"
    ],
    vehicle_km_per_order_comparison$vehicle_km_per_order[
      vehicle_km_per_order_comparison$comparison_row == "ccny_route_only"
    ]
  )
  expect_true(all(c(
    "pickup_car_share_pct",
    "pickup_car_roundtrip_km",
    "total_ccny_vehicle_km",
    "vehicle_km_per_order"
  ) %in% vehicle_km_per_order_span$metric))
  expect_true(all(!vehicle_km_per_order_span$ready_for_emissions_claim))
  expect_true(all(vehicle_km_per_order_span$high_minus_low >= 0))
  expect_equal(
    vehicle_km_per_order_span$high_minus_low,
    round(vehicle_km_per_order_span$high_value - vehicle_km_per_order_span$low_value, 6)
  )
  expect_true(grepl(
    "Driver-observed car share",
    vehicle_km_per_order_span$low_assumption[
      vehicle_km_per_order_span$metric == "pickup_car_share_pct"
    ]
  ))
  expect_true(grepl(
    "Survey any-car share",
    vehicle_km_per_order_span$high_assumption[
      vehicle_km_per_order_span$metric == "pickup_car_share_pct"
    ]
  ))
  expect_true("evidence_or_decision_source" %in% names(vehicle_km_per_order_span))
  expect_true(grepl(
    "customer_travel_assumption_review.csv",
    vehicle_km_per_order_span$evidence_or_decision_source[
      vehicle_km_per_order_span$metric == "pickup_car_share_pct"
    ],
    fixed = TRUE
  ))
  expect_true(grepl(
    "customer_travel_assumption_decisions.csv",
    vehicle_km_per_order_span$evidence_or_decision_source[
      vehicle_km_per_order_span$metric == "pickup_car_roundtrip_km"
    ],
    fixed = TRUE
  ))
  expect_true(all(c("low", "baseline", "high") %in% counterfactual_vehicle_km$scenario))
  expect_true(all(c(
    "IKEA store trip",
    "Home delivery",
    "Post/parcel pickup",
    "No IKEA purchase",
    "Other",
    "Total counterfactual"
  ) %in% counterfactual_vehicle_km$counterfactual_option))
  expect_true(all(!counterfactual_vehicle_km$ready_for_emissions_claim))
  expect_true(all(!ccny_counterfactual_comparison$ready_for_emissions_claim))
  expect_equal(
    counterfactual_vehicle_km$normalized_checked_allocation_pct[
      counterfactual_vehicle_km$counterfactual_option == "Total counterfactual"
    ],
    rep(100, 3)
  )
  expect_equal(
    counterfactual_vehicle_km$fractional_allocation_pct[
      counterfactual_vehicle_km$counterfactual_option == "Total counterfactual"
    ],
    rep(100, 3)
  )
  component_rows <- counterfactual_vehicle_km[
    counterfactual_vehicle_km$counterfactual_option != "Total counterfactual",
  ]
  total_counterfactual_rows <- counterfactual_vehicle_km[
    counterfactual_vehicle_km$counterfactual_option == "Total counterfactual",
  ]
  expect_true("n_original_ccny_deliveries" %in% names(counterfactual_vehicle_km))
  expect_true("vehicle_km_per_original_ccny_delivery" %in% names(counterfactual_vehicle_km))
  expect_true("delivery_equivalent_denominator_rule" %in% names(counterfactual_vehicle_km))
  expect_equal(counterfactual_vehicle_km$n_original_ccny_deliveries, counterfactual_vehicle_km$n_ccny_orders)
  expect_true(all(grepl(
    "original CCNY order/respondent",
    counterfactual_vehicle_km$delivery_equivalent_denominator_rule,
    fixed = TRUE
  )))
  expect_equal(
    component_rows$allocated_orders,
    round(component_rows$n_ccny_orders * component_rows$fractional_allocation_pct / 100, 3)
  )
  expect_equal(
    component_rows$vehicle_km_per_original_ccny_delivery,
    component_rows$weighted_distance_km_per_ccny_order
  )
  expect_equal(
    total_counterfactual_rows$vehicle_km_per_original_ccny_delivery,
    round(total_counterfactual_rows$counterfactual_vehicle_km / total_counterfactual_rows$n_original_ccny_deliveries, 6),
    tolerance = 0.001
  )
  expect_equal(
    counterfactual_vehicle_km$counterfactual_vehicle_km[
      counterfactual_vehicle_km$counterfactual_option == "Total counterfactual"
    ],
    round(
      counterfactual_vehicle_km$n_ccny_orders[
        counterfactual_vehicle_km$counterfactual_option == "Total counterfactual"
      ] *
        counterfactual_vehicle_km$weighted_distance_km_per_ccny_order[
          counterfactual_vehicle_km$counterfactual_option == "Total counterfactual"
        ],
      3
    ),
    tolerance = 0.001
  )
  expect_true(all(
    counterfactual_vehicle_km$distance_km_per_counterfactual_order[
      counterfactual_vehicle_km$counterfactual_option %in% c("Post/parcel pickup", "No IKEA purchase", "Other")
    ] == 0
  ))
  expect_true(all(
    counterfactual_vehicle_km$counterfactual_vehicle_km[
      counterfactual_vehicle_km$counterfactual_option %in% c("Post/parcel pickup", "No IKEA purchase", "Other")
    ] == 0
  ))
  store_rows <- counterfactual_vehicle_km[
    counterfactual_vehicle_km$counterfactual_option == "IKEA store trip",
  ]
  expect_true(store_rows$distance_km_per_counterfactual_order[store_rows$scenario == "low"] <
    store_rows$distance_km_per_counterfactual_order[store_rows$scenario == "baseline"])
  expect_true(store_rows$distance_km_per_counterfactual_order[store_rows$scenario == "baseline"] <
    store_rows$distance_km_per_counterfactual_order[store_rows$scenario == "high"])
  expect_equal(unique(counterfactual_vehicle_km$pickup_point_count), 10)
  expect_equal(nrow(counterfactual_store_trip_distance_audit), 10)
  expect_true(all(!counterfactual_store_trip_distance_audit$ready_for_emissions_claim))
  expect_true(all(counterfactual_store_trip_distance_audit$distance_method == "openrouteservice_driving_car_routed_roundtrip"))
  expect_true(all(counterfactual_store_trip_distance_audit$distance_provider == "openrouteservice"))
  expect_true(all(counterfactual_store_trip_distance_audit$route_profile == "driving-car"))
  expect_false(any(grepl("haversine", counterfactual_store_trip_distance_audit$distance_method, ignore.case = TRUE)))
  expect_true(all(c(
    "low_shortest_routed_roundtrip",
    "high_longest_routed_roundtrip"
  ) %in% counterfactual_store_trip_distance_audit$scenario_role))
  expect_true(any(grepl("postcode centroids", counterfactual_store_trip_distance_audit$postcode_not_used_reason)))
  expect_equal(
    unique(counterfactual_vehicle_km$home_delivery_km_per_order),
    vehicle_km_per_order_comparison$vehicle_km_per_order[
      vehicle_km_per_order_comparison$comparison_row == "home_delivery_route_only"
    ]
  )
  expect_equal(ccny_counterfactual_comparison$scenario, c("low", "baseline", "high"))
  expect_true("n_original_ccny_deliveries" %in% names(ccny_counterfactual_comparison))
  expect_true("ccny_vehicle_km_per_original_ccny_delivery" %in% names(ccny_counterfactual_comparison))
  expect_true("counterfactual_vehicle_km_per_original_ccny_delivery" %in% names(ccny_counterfactual_comparison))
  expect_true("exploratory_delta_vehicle_km_per_original_ccny_delivery" %in% names(ccny_counterfactual_comparison))
  expect_equal(
    ccny_counterfactual_comparison$n_original_ccny_deliveries,
    ccny_counterfactual_comparison$n_ccny_orders
  )
  expect_equal(
    ccny_counterfactual_comparison$exploratory_delta_vehicle_km_per_original_ccny_delivery,
    round(
      ccny_counterfactual_comparison$ccny_vehicle_km_per_original_ccny_delivery -
        ccny_counterfactual_comparison$counterfactual_vehicle_km_per_original_ccny_delivery,
      6
    )
  )
  expect_equal(
    ccny_counterfactual_comparison$exploratory_delta_vehicle_km_ccny_minus_counterfactual,
    round(
      ccny_counterfactual_comparison$ccny_total_vehicle_km -
        ccny_counterfactual_comparison$counterfactual_vehicle_km,
      3
    )
  )
  expect_true(all(grepl(
    "not_emissions_or_final_net_impact_claim",
    ccny_counterfactual_comparison$comparison_status,
    fixed = TRUE
  )))
  expect_true(any(grepl("respondent-level fractional allocation", counterfactual_notes, fixed = TRUE)))
  expect_true(any(grepl("Each respondent contributes total weight 1", counterfactual_notes, fixed = TRUE)))
  expect_true(any(grepl("original CCNY delivery-equivalent", counterfactual_notes, fixed = TRUE)))
  expect_true(any(grepl("vehicle_km_per_original_ccny_delivery", counterfactual_notes, fixed = TRUE)))
  expect_true(any(grepl("customer-origin proxies", counterfactual_notes, fixed = TRUE)))
  expect_true(any(grepl("OpenRouteService/OpenStreetMap", counterfactual_notes, fixed = TRUE)))
  expect_true(any(grepl("Customer postcodes are not used", counterfactual_notes, fixed = TRUE)))
  expect_true(any(grepl("ready_for_emissions_claim = FALSE", counterfactual_notes, fixed = TRUE)))
  expect_true(any(grepl(
    "outputs/12_decision_outputs/briefs/customer_behavior_counterfactual_vehicle_km_first_pass.md",
    counterfactual_notes,
    fixed = TRUE
  )))
  expect_true(any(grepl("IKEA store trips", counterfactual_brief, fixed = TRUE)))
  expect_true(any(grepl("Baseline counterfactual vehicle-km per original CCNY delivery: 20.089114", counterfactual_brief, fixed = TRUE)))
  expect_true(any(grepl("Baseline CCNY vehicle-km per original CCNY delivery: 4.830221", counterfactual_brief, fixed = TRUE)))
  expect_true(any(grepl("Baseline store-trip component", counterfactual_brief, fixed = TRUE)))
  expect_true(any(grepl("16.622748 vehicle-km per original CCNY delivery", counterfactual_brief, fixed = TRUE)))
  expect_true(any(grepl("Baseline home-delivery component", counterfactual_brief, fixed = TRUE)))
  expect_true(any(grepl("3.466366 vehicle-km per original CCNY delivery", counterfactual_brief, fixed = TRUE)))
  expect_true(any(grepl("original CCNY delivery-equivalent", counterfactual_brief, fixed = TRUE)))
  expect_true(any(grepl("ready_for_emissions_claim = FALSE", counterfactual_brief, fixed = TRUE)))
  expect_true(any(grepl(
    "outputs/08_exploratory_analysis/customer_behavior/tables/counterfactual_vehicle_km_first_pass.csv",
    counterfactual_brief,
    fixed = TRUE
  )))
  expect_true(any(grepl(
    "outputs/08_exploratory_analysis/customer_behavior/tables/ccny_vs_counterfactual_vehicle_km_comparison.csv",
    counterfactual_brief,
    fixed = TRUE
  )))
  expect_true(any(grepl(
    "outputs/08_exploratory_analysis/customer_behavior/tables/counterfactual_store_trip_distance_audit.csv",
    counterfactual_brief,
    fixed = TRUE
  )))
  expect_true(any(grepl(
    "outputs/08_exploratory_analysis/customer_behavior/docs/counterfactual_vehicle_km_first_pass_notes.md",
    counterfactual_brief,
    fixed = TRUE
  )))
})

test_that("extended raw inspection outputs are present", {
  expected_outputs <- c(
    "outputs/01_data_sources/data/raw_source_availability.csv",
    "outputs/02_raw_data_quality/audit/raw_object_profile.csv",
    "outputs/02_raw_data_quality/audit/raw_column_profile.csv",
    "outputs/02_raw_data_quality/audit/row_grain_profile.csv",
    "outputs/02_raw_data_quality/audit/join_key_overlap.csv",
    "outputs/02_raw_data_quality/audit/date_coverage.csv",
    "outputs/02_raw_data_quality/audit/route_distance_profile.csv",
    "outputs/02_raw_data_quality/audit/key_category_profile.csv",
    "outputs/02_raw_data_quality/audit/ccny_structure_profile.csv",
    "outputs/02_raw_data_quality/audit/missing_shipmentid_summary.csv",
    "outputs/02_raw_data_quality/audit/missing_shipmentid_audit.csv",
    "outputs/02_raw_data_quality/docs/shipmentid_identifier_policy.md",
    "outputs/02_raw_data_quality/audit/home_delivery_structure_profile.csv",
    "outputs/02_raw_data_quality/audit/home_delivery_repeated_orderid_profile.csv",
    "outputs/02_raw_data_quality/audit/home_delivery_duplicate_key_check.csv",
    "outputs/02_raw_data_quality/audit/home_delivery_route_distance_grain_check.csv",
    "outputs/02_raw_data_quality/audit/home_delivery_repeated_orderid_examples.csv",
    "outputs/02_raw_data_quality/audit/home_delivery_missing_orderid_audit.csv",
    "outputs/02_raw_data_quality/audit/home_delivery_missing_orderid_route_match.csv",
    "outputs/02_raw_data_quality/docs/home_delivery_cleaning_readiness.md",
    "outputs/02_raw_data_quality/docs/master_dataset_readiness.md"
  )

  expect_true(all(file.exists(file.path(project_root, expected_outputs))))
})

test_that("home-delivery structure inspection explains repeated IDs and route-distance grain", {
  source(file.path(project_root, "R", "00_config.R"))
  source(file.path(project_root, "R", "01_load_raw_data.R"))
  source(file.path(project_root, "R", "02_inspect_raw_data.R"))

  cfg <- codezero_config(project_root)
  raw_data <- load_raw_data(cfg)
  raw_profiles <- inspect_raw_data(raw_data, cfg)

  structure_profile <- raw_profiles$home_delivery_structure_profile
  repeated_orderid_profile <- raw_profiles$home_delivery_repeated_orderid_profile
  duplicate_key_check <- raw_profiles$home_delivery_duplicate_key_check
  route_distance_grain_check <- raw_profiles$home_delivery_route_distance_grain_check
  repeated_orderid_examples <- raw_profiles$home_delivery_repeated_orderid_examples
  missing_shipmentid_summary <- raw_profiles$missing_shipmentid_summary
  missing_shipmentid_audit <- raw_profiles$missing_shipmentid_audit
  missing_orderid_audit <- raw_profiles$home_delivery_missing_orderid_audit
  missing_orderid_route_match <- raw_profiles$home_delivery_missing_orderid_route_match

  expect_true(all(c("all_source_rows", "delivery_rows_only", "completed_delivery_rows_only") %in% structure_profile$scope))
  expect_true(all(
    paste0("stop_type_rows__", c("Delivery", "Pickup", "Return", "Break", "Charging")) %in% structure_profile$metric
  ))

  expect_true(any(repeated_orderid_profile$is_repeated_orderid))
  expect_gt(max(repeated_orderid_profile$distinct_shipmentid, na.rm = TRUE), 1)
  expect_gt(max(repeated_orderid_profile$distinct_routeid, na.rm = TRUE), 1)
  expect_gt(nrow(repeated_orderid_examples), 0)

  expect_true("exact_duplicate_key_rows" %in% names(duplicate_key_check))
  expect_true(!is.na(duplicate_key_check$exact_duplicate_key_rows[duplicate_key_check$row_type == "summary"]))

  expect_true("has_multiple_distance_values" %in% names(route_distance_grain_check))
  expect_equal(sum(route_distance_grain_check$has_multiple_distance_values, na.rm = TRUE), 0)

  expect_true(all(c("ccny_orders", "home_delivery", "route_orders") %in% missing_shipmentid_summary$dataset))
  expect_true(all(c("analysis_record_id", "ShipmentId", "policy_note") %in% names(missing_shipmentid_audit)))
  expect_true(all(is.na(missing_shipmentid_audit$ShipmentId)))
  expect_true(all(grepl("^.+:[0-9]+$", missing_shipmentid_audit$analysis_record_id)))
  expect_gt(sum(missing_shipmentid_audit$route_distance_context_candidate, na.rm = TRUE), 0)
  expect_gt(sum(
    missing_shipmentid_audit$dataset == "home_delivery" &
      missing_shipmentid_audit$StopType == "Delivery" &
      missing_shipmentid_audit$is_ccny_like_route_tag,
    na.rm = TRUE
  ), 0)

  expect_true(all(c("ccny_like_route_context", "non_ccny_operational_or_unclassified") %in% missing_orderid_audit$missing_orderid_class))
  expect_gt(sum(missing_orderid_audit$route_distance_enrichment_candidate, na.rm = TRUE), 0)
  expect_true("match_quality" %in% names(missing_orderid_route_match))
  expect_gt(sum(missing_orderid_route_match$matches_route_orders_ccny_routeid, na.rm = TRUE), 0)
})

test_that("metadata overview tables are present", {
  expected_outputs <- c(
    "data/metadata/source_file_manifest.csv",
    "data/metadata/data_inventory.csv",
    "data/metadata/variable_dictionary.csv",
    "data/metadata/row_grain_dictionary.csv",
    "data/metadata/key_category_values.csv",
    "data/metadata/metadata_review.xlsx"
  )

  expect_true(all(file.exists(file.path(project_root, expected_outputs))))
})

test_that("CCNY cleaning outputs reconcile raw rows", {
  source(file.path(project_root, "R", "00_config.R"))
  source(file.path(project_root, "R", "01_load_raw_data.R"))
  source(file.path(project_root, "R", "02_inspect_raw_data.R"))
  source(file.path(project_root, "R", "03_clean_orders.R"))

  cfg <- codezero_config(project_root)
  raw_data <- load_raw_data(cfg)
  cleaned <- clean_orders(raw_data, cfg)

  expect_true(file.exists(file.path(project_root, "outputs/03_cleaned_data/data/ccny_orders_clean.csv")))
  expect_true(file.exists(file.path(project_root, "outputs/03_cleaned_data/data/ccny_route_blocks.csv")))
  expect_true(file.exists(file.path(project_root, "outputs/04_harmonized_data/data/ikea_delivery_shipments.csv")))
  expect_true(file.exists(file.path(project_root, "outputs/03_cleaned_data/audit/ccny_cleaning_reconciliation.csv")))
  expect_true(file.exists(file.path(project_root, "outputs/03_cleaned_data/audit/ccny_removed_rows.csv")))
  expect_true(file.exists(file.path(project_root, "outputs/03_cleaned_data/audit/ccny_date_week_check.csv")))
  expect_true(file.exists(file.path(project_root, "outputs/03_cleaned_data/docs/ccny_cleaning_notes.md")))
  expect_true(file.exists(file.path(project_root, "outputs/04_harmonized_data/audit/ikea_delivery_shipments_reconciliation.csv")))
  expect_true(file.exists(file.path(project_root, "outputs/04_harmonized_data/audit/ikea_delivery_shipments_excluded_rows.csv")))
  expect_true(file.exists(file.path(project_root, "outputs/04_harmonized_data/audit/ikea_delivery_shipments_duplicate_shipmentid_check.csv")))
  expect_true(file.exists(file.path(project_root, "outputs/04_harmonized_data/audit/ikea_delivery_shipments_source_mode_check.csv")))
  expect_true(file.exists(file.path(project_root, "outputs/04_harmonized_data/audit/ccny_home_source_overlap_audit.csv")))
  expect_true(file.exists(file.path(project_root, "outputs/04_harmonized_data/audit/ccny_home_source_overlap_summary.csv")))
  expect_true(file.exists(file.path(project_root, "outputs/04_harmonized_data/docs/ccny_home_source_overlap_notes.md")))

  expect_false(any(cleaned$ccny_orders_clean$is_summary_row))
  expect_false(any(cleaned$ccny_orders_clean$is_blank_separator))
  expect_false(any(is.na(cleaned$ccny_orders_clean$OrderId)))
  expect_true(all(c("route_distance_source", "route_actual_distance_km", "route_distance_quality") %in% names(cleaned$ccny_orders_clean)))
  expect_true(all(c("route_distance_source", "route_actual_distance_km", "route_distance_quality") %in% names(cleaned$ccny_route_blocks)))

  accounted_rows <- sum(cleaned$ccny_cleaning_reconciliation$rows[
    cleaned$ccny_cleaning_reconciliation$cleaning_status %in% c(
      "kept_order_row",
      "removed_blank_separator",
      "removed_missing_order_id",
      "separated_summary_row"
    )
  ])
  expect_equal(accounted_rows, nrow(raw_data$ccny_orders))

  expect_equal(extract_week_num(c("Uke5", "Uke 5")), c(5L, 5L))
  expect_equal(nrow(cleaned$ccny_removed_rows), nrow(raw_data$ccny_orders) - nrow(cleaned$ccny_orders_clean))
  expect_true(all(c("RouteStart", "RouteEnd", "Pickup", "EstStart", "EstEnd") %in% unique(cleaned$ccny_date_week_check$date_column)))
  expect_equal(sum(cleaned$ccny_date_week_check$week_year_matches_source == FALSE, na.rm = TRUE), 0)
})

test_that("IKEA delivery shipments preserve source fields and primary comparison rules", {
  source(file.path(project_root, "R", "00_config.R"))
  source(file.path(project_root, "R", "01_load_raw_data.R"))
  source(file.path(project_root, "R", "02_inspect_raw_data.R"))
  source(file.path(project_root, "R", "03_clean_orders.R"))

  cfg <- codezero_config(project_root)
  raw_data <- load_raw_data(cfg)
  cleaned <- clean_orders(raw_data, cfg)
  shipments <- cleaned$ikea_delivery_shipments

  standard_columns <- c(
    "analysis_record_id",
    "delivery_mode",
    "source_dataset",
    "source_file_or_sheet",
    "source_row_number",
    "shipment_id",
    "order_id",
    "route_id",
    "route_slug",
    "delivery_date",
    "status",
    "stop_type",
    "postcode",
    "city",
    "volume_m3",
    "weight_kg",
    "included_in_primary_shipment_comparison",
    "comparison_exclusion_reason",
    "route_distance_km_source_value",
    "route_distance_is_route_level"
  )

  expect_true(all(standard_columns %in% names(shipments)))
  expect_true(any(grepl("^ccny_", names(shipments))))
  expect_true(any(grepl("^home_", names(shipments))))
  expect_true(all(c("ccny_ShipmentId", "home_ShipmentId") %in% names(shipments)))

  expect_equal(
    nrow(shipments),
    nrow(cleaned$ccny_orders_clean) + nrow(raw_data$home_delivery)
  )
  expect_true(all(c("ccny", "home_delivery", "ccny_like_home_source") %in% unique(shipments$delivery_mode)))

  primary_rows <- shipments[shipments$included_in_primary_shipment_comparison, ]
  expect_false(any(is.na(primary_rows$shipment_id) | primary_rows$shipment_id == ""))
  expect_true(all(primary_rows$stop_type == "Delivery"))
  expect_true(all(primary_rows$status == "Completed"))
  expect_false(any(primary_rows$delivery_mode == "ccny_like_home_source"))

  source_shipment <- ifelse(
    shipments$source_dataset == "ccny_orders",
    shipments$ccny_ShipmentId,
    shipments$home_ShipmentId
  )
  expect_true(all(
    is.na(shipments$shipment_id) == is.na(source_shipment) |
      (shipments$shipment_id == "" & is.na(source_shipment))
  ))

  ccny_like_home <- shipments[shipments$delivery_mode == "ccny_like_home_source", ]
  expect_gt(nrow(ccny_like_home), 0)
  expect_false(any(ccny_like_home$included_in_primary_shipment_comparison))
  expect_true(all(ccny_like_home$source_dataset == "home_delivery"))

  overlap_audit <- cleaned$ccny_home_source_overlap_audit
  overlap_summary <- cleaned$ccny_home_source_overlap_summary
  expected_overlap_classes <- c(
    "duplicate/context evidence",
    "route context without shipment",
    "return/non-delivery context",
    "possible missing CCNY delivery",
    "unresolved"
  )

  expect_equal(nrow(overlap_audit), nrow(ccny_like_home))
  expect_true(all(c(
    "overlap_class",
    "matches_pure_ccny_by_shipment_id",
    "matches_pure_ccny_by_order_id",
    "matches_pure_ccny_by_route_slug",
    "pure_ccny_shipment_match_rows",
    "pure_ccny_order_match_rows",
    "pure_ccny_route_match_rows"
  ) %in% names(overlap_audit)))
  expect_true(all(overlap_audit$overlap_class %in% expected_overlap_classes))
  expect_true(all(expected_overlap_classes %in% overlap_summary$overlap_class))
  expect_equal(sum(overlap_summary$rows), nrow(overlap_audit))
  expect_gt(sum(overlap_audit$matches_pure_ccny_by_shipment_id), 0)
  expect_gt(sum(overlap_audit$matches_pure_ccny_by_order_id), 0)
  expect_gt(sum(overlap_audit$matches_pure_ccny_by_route_slug), 0)

  expect_true(all(shipments$route_distance_is_route_level))
  expect_gt(nrow(cleaned$ikea_delivery_shipments_excluded_rows), 0)
  expect_true("duplicate_shipmentid_values" %in% names(cleaned$ikea_delivery_shipments_duplicate_shipmentid_check))
})

test_that("analysis table builder creates variable review and readable candidate table", {
  source(file.path(project_root, "R", "00_config.R"))
  source(file.path(project_root, "R", "01_load_raw_data.R"))
  source(file.path(project_root, "R", "02_inspect_raw_data.R"))
  source(file.path(project_root, "R", "03_clean_orders.R"))
  source(file.path(project_root, "R", "05_build_analysis_tables.R"))

  cfg <- codezero_config(project_root)
  raw_data <- load_raw_data(cfg)
  cleaned <- clean_orders(raw_data, cfg)
  analysis_tables <- build_analysis_tables(cleaned, clean_survey_data = NULL, cfg)

  expect_true(file.exists(file.path(project_root, "outputs/04_harmonized_data/audit/ikea_delivery_shipments_variable_review.csv")))
  expect_true(file.exists(file.path(project_root, "outputs/04_harmonized_data/data/ikea_delivery_shipments_analysis_candidate.csv")))
  expect_true(file.exists(file.path(project_root, "outputs/04_harmonized_data/docs/README.md")))
  expect_true(file.exists(file.path(project_root, "outputs/04_harmonized_data/audit/ikea_delivery_shipments_missingness_by_mode.csv")))
  expect_true(file.exists(file.path(project_root, "outputs/04_harmonized_data/docs/ikea_delivery_shipments_variable_review_notes.md")))
  expect_true(file.exists(file.path(project_root, "outputs/04_harmonized_data/audit/harmonized_tables_control_summary.csv")))

  shipments <- analysis_tables$ikea_delivery_shipments
  ccny_route_blocks <- analysis_tables$ccny_route_blocks
  candidate <- analysis_tables$ikea_delivery_shipments_analysis_candidate
  variable_review <- analysis_tables$ikea_delivery_shipments_variable_review
  missingness <- analysis_tables$ikea_delivery_shipments_missingness_by_mode
  control_summary <- analysis_tables$harmonized_tables_control_summary
  harmonized_readme <- analysis_tables$harmonized_tables_readme
  expected_harmonized_files <- c(
    "ccny_orders_clean.csv",
    "ccny_route_blocks.csv",
    "ikea_delivery_shipments.csv",
    "ikea_delivery_shipments_analysis_candidate.csv",
    "ikea_delivery_shipments_variable_review.csv"
  )

  expect_equal(nrow(candidate), nrow(shipments))
  expect_lt(ncol(candidate), ncol(shipments))
  expect_true(all(c("delivery_year", "delivery_iso_week", "delivery_month", "delivery_year_week") %in% names(candidate)))
  expect_gt(sum(!is.na(candidate$delivery_iso_week)), 0)
  expect_equal(dplyr::n_distinct(shipments$analysis_record_id), nrow(shipments))
  expect_equal(dplyr::n_distinct(candidate$analysis_record_id), nrow(candidate))

  keyed_route_blocks <- ccny_route_blocks |>
    dplyr::filter(!is.na(route_slug), route_slug != "")
  expect_equal(
    nrow(dplyr::distinct(keyed_route_blocks, source_sheet, ccny_block_id, route_slug)),
    nrow(keyed_route_blocks)
  )

  expect_true(all(names(shipments) %in% variable_review$column))
  expect_true(all(c(
    "core_analysis",
    "derived_analysis",
    "audit_provenance",
    "source_preservation",
    "source_specific",
    "redundant_harmonized_source"
  ) %in% variable_review$role))
  expect_true(all(c("ccny", "home_delivery", "ccny_like_home_source") %in% missingness$delivery_mode))

  expect_true(all(expected_harmonized_files %in% control_summary$file_name))
  expect_equal(nrow(control_summary), length(expected_harmonized_files))
  expect_true(all(control_summary$control_status == "pass"))
  readme_text <- paste(harmonized_readme, collapse = "\n")
  expect_true(all(vapply(expected_harmonized_files, grepl, logical(1), x = readme_text, fixed = TRUE)))

  duplicate_shipments <- shipments |>
    dplyr::filter(!is.na(shipment_id), shipment_id != "") |>
    dplyr::count(shipment_id) |>
    dplyr::filter(n > 1)
  expect_gt(nrow(duplicate_shipments), 0)
  expect_true(file.exists(file.path(project_root, "outputs/04_harmonized_data/audit/ikea_delivery_shipments_duplicate_shipmentid_check.csv")))
})

test_that("operational efficiency builds route-distance and vehicle-fuel outputs", {
  source(file.path(project_root, "R", "00_config.R"))
  source(file.path(project_root, "R", "01_load_raw_data.R"))
  source(file.path(project_root, "R", "02_inspect_raw_data.R"))
  source(file.path(project_root, "R", "03_clean_orders.R"))
  source(file.path(project_root, "R", "05_build_analysis_tables.R"))
  source(file.path(project_root, "R", "06_operational_efficiency.R"))

  cfg <- codezero_config(project_root)
  raw_data <- load_raw_data(cfg)
  cleaned <- clean_orders(raw_data, cfg)
  analysis_tables <- build_analysis_tables(cleaned, clean_survey_data = NULL, cfg)
  operational <- operational_efficiency_metrics(analysis_tables, cfg)

  expect_true(file.exists(file.path(project_root, "outputs/06_feature_engineering/data/route_effort_by_mode.csv")))
  expect_true(file.exists(file.path(project_root, "outputs/07_analysis_ready/data/operational_efficiency/operational_efficiency_routes_all.csv")))
  expect_true(file.exists(file.path(project_root, "outputs/07_analysis_ready/data/operational_efficiency/operational_efficiency_routes.csv")))
  expect_true(file.exists(file.path(project_root, "outputs/07_analysis_ready/audit/operational_efficiency/operational_efficiency_pilot_scope_audit.csv")))
  expect_true(file.exists(file.path(project_root, "outputs/07_analysis_ready/audit/operational_efficiency/duplicate_shipment_id_audit.csv")))
  expect_true(file.exists(file.path(project_root, "outputs/08_exploratory_analysis/tables/distance_efficiency_by_mode.csv")))
  expect_true(file.exists(file.path(project_root, "outputs/08_exploratory_analysis/tables/vehicle_fuel_mix_by_mode.csv")))
  expect_true(file.exists(file.path(project_root, "outputs/05_external_enrichment/audit/ccny_like_home_route_distance_evidence.csv")))
  expect_true(file.exists(file.path(project_root, "outputs/08_exploratory_analysis/docs/operational_efficiency_notes.md")))
  expect_true(file.exists(file.path(project_root, "outputs/06_feature_engineering/data/ccny_delivery_master.csv")))
  expect_true(file.exists(file.path(project_root, "outputs/06_feature_engineering/data/ccny_route_summary.csv")))
  expect_true(file.exists(file.path(project_root, "outputs/05_external_enrichment/data/ccny_route_google_distance_inputs.csv")))
  expect_true(file.exists(file.path(project_root, "outputs/05_external_enrichment/data/ccny_unique_route_patterns.csv")))
  expect_true(file.exists(file.path(project_root, "outputs/05_external_enrichment/audit/ccny_route_distance_evidence.csv")))
  expect_true(file.exists(file.path(project_root, "outputs/05_external_enrichment/audit/ccny_collection_address_audit.csv")))
  expect_true(file.exists(file.path(project_root, "outputs/03_cleaned_data/audit/ccny_non_delivery_payload_rows.csv")))
  expect_true(file.exists(file.path(project_root, "outputs/05_external_enrichment/docs/ccny_route_distance_notes.md")))
  expect_true(file.exists(file.path(project_root, "outputs/07_analysis_ready/docs/operational_efficiency/README.md")))

  route_effort <- operational$route_effort_by_mode
  analysis_master_all <- operational$operational_efficiency_analysis_master_all
  analysis_master <- operational$operational_efficiency_analysis_master
  pilot_scope_audit <- operational$pilot_scope_audit
  duplicate_shipment_audit <- operational$duplicate_shipment_id_audit
  distance_summary <- operational$distance_efficiency_by_mode
  fuel_mix <- operational$vehicle_fuel_mix_by_mode
  ccny_master <- operational$ccny_delivery_master
  ccny_routes <- operational$ccny_route_summary
  google_inputs <- operational$ccny_route_google_distance_inputs
  route_patterns <- operational$ccny_unique_route_patterns
  address_audit <- operational$ccny_collection_address_audit
  non_delivery_payload <- operational$ccny_non_delivery_payload_rows

  expect_true(all(c(
    "delivery_mode",
    "route_slug",
    "route_distance_km",
    "route_distance_source",
    "route_distance_quality",
    "route_distance_is_observed",
    "route_distance_km_for_analysis",
    "route_distance_source_for_analysis",
    "route_distance_quality_for_analysis",
    "route_distance_is_modelled_for_analysis",
    "completed_delivery_rows",
    "delivery_address_count",
    "addresses",
    "pilot_scope_status",
    "pilot_scope_reason",
    "fuel_type",
    "vehicle_type",
    "km_per_completed_delivery",
    "deliveries_per_route_km"
  ) %in% names(route_effort)))
  expect_true(all(c("ccny", "home_delivery") %in% unique(route_effort$delivery_mode)))
  expect_gt(sum(route_effort$delivery_mode == "ccny" & route_effort$route_distance_quality == "observed_context_route_distance"), 0)
  expect_gt(sum(route_effort$delivery_mode == "ccny" & grepl("^imputed_", route_effort$route_distance_quality)), 0)
  expect_true(all(route_effort$completed_delivery_rows > 0))
  expect_equal(nrow(analysis_master_all), nrow(route_effort))
  expect_lt(nrow(analysis_master), nrow(route_effort))
  expect_true(all(analysis_master$pilot_scope_status == "in_pilot_scope"))
  expect_true(all(c("ccny", "home_delivery") %in% unique(pilot_scope_audit$delivery_mode)))
  expect_true(all(c("in_pilot_scope", "out_of_pilot_scope") %in% unique(pilot_scope_audit$pilot_scope_status)))
  expect_gt(sum(pilot_scope_audit$delivery_mode == "ccny" & pilot_scope_audit$pilot_scope_status == "out_of_pilot_scope"), 0)
  expect_gt(sum(pilot_scope_audit$delivery_mode == "home_delivery" & pilot_scope_audit$pilot_scope_status == "out_of_pilot_scope"), 0)
  expect_true(all(c(
    "delivery_mode",
    "route_key",
    "route_distance_km",
    "route_distance_source",
    "route_distance_quality",
    "route_distance_is_modelled",
    "completed_delivery_rows",
    "unique_orders",
    "unique_shipments",
    "total_weight_kg",
    "total_volume_m3",
    "vehicle_type",
    "vehicle_class",
    "fuel_type",
    "pilot_scope_status",
    "pilot_scope_reason",
    "km_per_completed_delivery",
    "km_per_order",
    "km_per_shipment",
    "km_per_kg",
    "km_per_m3",
    "deliveries_per_route_km"
  ) %in% names(analysis_master)))
  expect_false(any(c("addresses", "postcodes") %in% names(analysis_master)))
  expect_false(any(is.na(analysis_master$route_distance_km[analysis_master$delivery_mode == "ccny"])))
  expect_true(all(analysis_master$route_distance_source[analysis_master$delivery_mode == "ccny"] == "ors_route_pattern"))
  expect_gt(nrow(duplicate_shipment_audit), 0)
  expect_true(all(c(
    "shipment_id",
    "rows",
    "delivery_modes",
    "order_count",
    "route_count",
    "duplicate_pattern"
  ) %in% names(duplicate_shipment_audit)))
  expect_true(all(duplicate_shipment_audit$rows > 1))

  primary_counts <- analysis_tables$ikea_delivery_shipments_analysis_candidate |>
    dplyr::filter(included_in_primary_shipment_comparison) |>
    dplyr::group_by(delivery_mode) |>
    dplyr::summarise(rows = dplyr::n(), .groups = "drop")
  route_counts <- route_effort |>
    dplyr::group_by(delivery_mode) |>
    dplyr::summarise(rows = sum(completed_delivery_rows), .groups = "drop")

  expect_equal(
    route_counts$rows[match(primary_counts$delivery_mode, route_counts$delivery_mode)],
    primary_counts$rows
  )
  expect_gt(nrow(distance_summary), 0)
  expect_gt(nrow(fuel_mix), 0)

  expect_equal(nrow(ccny_master) + nrow(non_delivery_payload), nrow(cleaned$ccny_orders_clean))
  expect_true(all(c(
    "Address",
    "StartAddress",
    "RouteSlug",
    "ccny_route_id",
    "start_address_for_routing",
    "start_address_source",
    "route_collection_addresses_raw",
    "route_collection_addresses_for_routing",
    "same_route_shipment_count",
    "same_route_order_count",
    "same_route_shipment_ids",
    "route_distance_km",
    "route_distance_source",
    "route_distance_quality",
    "route_distance_is_observed",
    "ccny_route_pattern_id",
    "route_distance_km_for_analysis",
    "route_distance_source_for_analysis",
    "route_distance_quality_for_analysis",
    "route_distance_is_modelled_for_analysis",
    "recorded_route_distance_km",
    "recorded_minus_modelled_distance_km",
    "recorded_vs_modelled_distance_flag",
    "RouteStart",
    "RouteEnd",
    "OrderTags",
    "ccny_delivery_row_type",
    "included_in_ccny_delivery_analysis",
    "order_tag_cc_code",
    "order_tag_sender",
    "order_tag_store",
    "order_tag_shipment_type",
    "order_tag_work_order",
    "order_tag_has_ev",
    "order_tag_has_parcel",
    "order_tag_has_mobile",
    "order_tag_has_sms"
  ) %in% names(ccny_master)))
  expect_true(all(ccny_master$included_in_ccny_delivery_analysis == (
    ccny_master$Status == "Completed" &
      ccny_master$StopType == "Delivery" &
      !is.na(ccny_master$ShipmentId) &
      ccny_master$ShipmentId != ""
  )))
  expect_gt(sum(!is.na(ccny_master$order_tag_cc_code)), 0)
  expect_gt(sum(ccny_master$order_tag_has_ev, na.rm = TRUE), 0)
  expect_false(any(c("CustomerName", "Phone") %in% names(ccny_master)))
  expect_false(any(grepl("missing_route_slug", ccny_master$ccny_route_id)))
  expect_false(any(grepl("missing_route_slug", ccny_routes$ccny_route_id)))
  expect_true(all(grepl("missing_route_slug", non_delivery_payload$ccny_route_id)))
  expect_gt(sum(ccny_routes$start_address_was_inferred), 0)
  expect_false(any(is.na(ccny_routes$start_address_for_routing) | ccny_routes$start_address_for_routing == ""))
  expect_gt(sum(ccny_routes$route_distance_quality == "invalid_zero_distance"), 0)
  expect_true(all(is.na(ccny_routes$route_distance_km[ccny_routes$route_distance_quality == "invalid_zero_distance"])))
  expect_true(all(c(
    "ccny_route_pattern_id",
    "route_distance_km_for_analysis",
    "route_distance_source_for_analysis",
    "route_distance_quality_for_analysis",
    "route_distance_is_modelled_for_analysis",
    "recorded_route_distance_km",
    "recorded_minus_modelled_distance_km",
    "recorded_vs_modelled_distance_flag"
  ) %in% names(ccny_routes)))
  expect_false(any(is.na(ccny_routes$route_distance_km_for_analysis)))
  expect_true(all(ccny_routes$route_distance_source_for_analysis == "ors_route_pattern"))
  expect_true(all(ccny_routes$route_distance_quality_for_analysis == "modelled_clean_route_pattern"))
  expect_true(all(ccny_routes$route_distance_is_modelled_for_analysis))
  expect_true(all(c(
    "origin_address",
    "stop_addresses",
    "return_to_origin_assumed",
    "google_distance_ready"
  ) %in% names(google_inputs)))
  expect_true(all(c(
    "ccny_route_pattern_id",
    "route_pattern_count",
    "origin_address",
    "stop_addresses",
    "return_to_origin_assumed",
    "route_distance_km_current_median",
    "route_distance_km_current_q25",
    "route_distance_km_current_q75",
    "route_distance_km_current_range",
    "route_distance_km_current_iqr",
    "route_distance_km_current_cv",
    "current_distance_reliability_flag",
    "osm_route_distance_km",
    "osm_route_duration_min",
    "osm_route_status",
    "current_median_vs_osm_abs_diff_km",
    "current_median_vs_osm_pct_diff",
    "current_vs_osm_distance_flag",
    "distance_quality_mix",
    "route_ids"
  ) %in% names(route_patterns)))
  expect_equal(sum(route_patterns$route_pattern_count), nrow(google_inputs))
  expect_lte(nrow(route_patterns), nrow(google_inputs))
  expect_true(all(google_inputs$return_to_origin_assumed))
  expect_true(all(route_patterns$return_to_origin_assumed))

  route_consistency <- ccny_master |>
    dplyr::group_by(ccny_route_id) |>
    dplyr::summarise(
      start_addresses = dplyr::n_distinct(start_address_for_routing, na.rm = TRUE),
      address_sets = dplyr::n_distinct(route_collection_addresses_for_routing, na.rm = TRUE),
      distance_values = dplyr::n_distinct(route_distance_km, na.rm = TRUE),
      analysis_distance_values = dplyr::n_distinct(route_distance_km_for_analysis, na.rm = TRUE),
      analysis_source_values = dplyr::n_distinct(route_distance_source_for_analysis, na.rm = TRUE),
      shipment_lists = dplyr::n_distinct(same_route_shipment_ids, na.rm = TRUE),
      .groups = "drop"
    )
  expect_true(all(route_consistency$start_addresses <= 1))
  expect_true(all(route_consistency$address_sets <= 1))
  expect_true(all(route_consistency$distance_values <= 1))
  expect_true(all(route_consistency$analysis_distance_values <= 1))
  expect_true(all(route_consistency$analysis_source_values <= 1))
  expect_true(all(route_consistency$shipment_lists <= 1))
  expect_equal(nrow(ccny_routes), dplyr::n_distinct(ccny_master$ccny_route_id))
  expect_true(all(ccny_routes$collection_addresses_for_routing %in% unique(ccny_master$route_collection_addresses_for_routing)))
  expect_true(all(c("raw_address", "street_key", "raw_postcode", "routing_address", "corrected_postcode") %in% names(address_audit)))
})

test_that("exploratory operational-efficiency analysis creates comparison tables and plots", {
  source(file.path(project_root, "R", "00_config.R"))
  source(file.path(project_root, "R", "13_exploratory_analysis.R"))

  cfg <- codezero_config(project_root)
  result <- run_exploratory_analysis(operational_efficiency = NULL, cfg)

  expected_outputs <- c(
    "outputs/08_exploratory_analysis/tables/operational_efficiency_mode_summary.csv",
    "outputs/08_exploratory_analysis/tables/operational_efficiency_distribution_summary.csv",
    "outputs/08_exploratory_analysis/tables/operational_efficiency_outlier_influence_summary.csv",
    "outputs/08_exploratory_analysis/audit/operational_efficiency_outlier_routes.csv",
    "outputs/08_exploratory_analysis/audit/operational_efficiency_top_extreme_routes.csv",
    "outputs/08_exploratory_analysis/docs/operational_efficiency_exploration_notes.md",
    "outputs/08_exploratory_analysis/figures/operational_efficiency_distribution_plot_data.csv",
    "outputs/08_exploratory_analysis/figures/operational_efficiency_route_distance_distribution.png",
    "outputs/08_exploratory_analysis/figures/operational_efficiency_km_per_delivery_distribution.png",
    "outputs/08_exploratory_analysis/figures/operational_efficiency_metric_boxplots.png",
    "outputs/08_exploratory_analysis/figures/operational_efficiency_deliveries_per_route_distribution.png"
  )

  expect_true(all(file.exists(file.path(project_root, expected_outputs))))
  expect_true(all(file.info(file.path(project_root, expected_outputs))$size > 0))

  routes <- read.csv(
    file.path(project_root, "outputs/07_analysis_ready/data/operational_efficiency/operational_efficiency_routes.csv"),
    check.names = FALSE
  )
  mode_summary <- result$mode_summary
  distribution_summary <- result$distribution_summary
  influence_summary <- result$outlier_influence_summary
  outliers <- result$outlier_routes

  expect_equal(sum(mode_summary$route_count), nrow(routes))
  expect_true(all(c("ccny", "home_delivery") %in% mode_summary$delivery_mode))
  expect_true(all(c(
    "aggregate_km_per_delivery",
    "aggregate_km_per_order",
    "aggregate_km_per_shipment",
    "aggregate_km_per_kg",
    "aggregate_km_per_m3"
  ) %in% names(mode_summary)))
  expect_true(all(c(
    "route_distance_km",
    "completed_delivery_rows",
    "km_per_completed_delivery",
    "km_per_order",
    "km_per_shipment",
    "km_per_kg",
    "km_per_m3",
    "deliveries_per_route_km"
  ) %in% distribution_summary$metric))
  expect_true(all(c("all_routes", "excluding_iqr_extreme_routes") %in% influence_summary$scenario))
  expect_gt(nrow(outliers), 0)
})

test_that("payload comparability exploration creates route features and diagnostics", {
  source(file.path(project_root, "R", "00_config.R"))
  source(file.path(project_root, "R", "14_payload_comparability_exploration.R"))

  cfg <- codezero_config(project_root)
  result <- run_payload_comparability_exploration(
    analysis_tables = NULL,
    operational_efficiency = NULL,
    config = cfg
  )

  expected_outputs <- c(
    "outputs/07_analysis_ready/data/payload_comparability/operational_efficiency_routes_payload_features.csv",
    "outputs/07_analysis_ready/data/payload_harmonized/operational_efficiency_routes_payload_harmonized_ccny_p95.csv",
    "outputs/07_analysis_ready/audit/payload_comparability/payload_route_join_audit.csv",
    "outputs/07_analysis_ready/audit/payload_harmonized/payload_harmonization_audit_ccny_p95.csv",
    "outputs/07_analysis_ready/docs/payload_harmonized/payload_harmonization_notes_ccny_p95.md",
    "outputs/08_exploratory_analysis/payload_comparability/tables/payload_delivery_summary_by_mode.csv",
    "outputs/08_exploratory_analysis/payload_comparability/tables/payload_delivery_band_distribution_by_mode.csv",
    "outputs/08_exploratory_analysis/payload_comparability/tables/payload_route_summary_by_mode.csv",
    "outputs/08_exploratory_analysis/payload_comparability/tables/payload_route_band_distribution_by_mode.csv",
    "outputs/08_exploratory_analysis/payload_comparability/tables/payload_common_support_candidates.csv",
    "outputs/08_exploratory_analysis/payload_comparability/tables/payload_harmonized_mode_comparison_ccny_p95.csv",
    "outputs/08_exploratory_analysis/payload_comparability/docs/payload_comparability_exploration_notes.md",
    "outputs/08_exploratory_analysis/payload_comparability/figures/payload_delivery_weight_distribution.png",
    "outputs/08_exploratory_analysis/payload_comparability/figures/payload_delivery_volume_distribution.png",
    "outputs/08_exploratory_analysis/payload_comparability/figures/payload_route_max_weight_distribution.png",
    "outputs/12_decision_outputs/briefs/operational_efficiency_payload_harmonized_milestone_ccny_p95.md",
    "outputs/12_decision_outputs/figures/operational_efficiency_full_vs_payload_harmonized_ccny_p95.png",
    "outputs/12_decision_outputs/figures/payload_distribution_difference_by_mode.png",
    "outputs/12_decision_outputs/figures/payload_route_count_histogram_by_mode.png",
    "outputs/12_decision_outputs/figures/payload_common_support_retention_by_rule.png",
    "outputs/12_decision_outputs/figures/payload_harmonization_scope_counts_ccny_p95.png",
    "outputs/12_decision_outputs/tables/operational_efficiency_payload_harmonized_milestone_ccny_p95.csv",
    "outputs/12_decision_outputs/tables/operational_efficiency_descriptive_summary_ccny_p95.csv"
  )

  expect_true(all(file.exists(file.path(project_root, expected_outputs))))
  expect_true(all(file.info(file.path(project_root, expected_outputs))$size > 0))

  scoped_routes <- read.csv(
    file.path(project_root, "outputs/07_analysis_ready/data/operational_efficiency/operational_efficiency_routes.csv"),
    check.names = FALSE
  )
  route_payload_features <- result$route_payload_features
  delivery_summary <- result$delivery_summary
  common_support_candidates <- result$common_support_candidates
  payload_harmonized_routes <- result$payload_harmonized_routes
  payload_harmonization_audit <- result$payload_harmonization_audit
  payload_harmonized_mode_comparison <- result$payload_harmonized_mode_comparison
  decision_descriptive_summary <- result$decision_descriptive_summary

  expect_equal(nrow(route_payload_features), nrow(scoped_routes))
  expect_true(all(route_payload_features$payload_route_join_status == "matched_delivery_rows"))
  expect_true(all(c(
    "payload_total_weight_kg",
    "payload_total_volume_m3",
    "payload_max_delivery_weight_kg",
    "payload_max_delivery_volume_m3",
    "payload_max_weight_band",
    "payload_max_volume_band"
  ) %in% names(route_payload_features)))
  expect_true(all(c("ccny", "home_delivery") %in% delivery_summary$delivery_mode))
  expect_true(all(c("weight_kg", "volume_m3") %in% delivery_summary$metric))
  expect_true(all(c("ccny_p90", "ccny_p95", "ccny_p99", "ccny_max") %in% common_support_candidates$candidate_rule))
  expect_true(all(common_support_candidates$retained_routes <= common_support_candidates$total_routes))
  expect_gt(nrow(payload_harmonized_routes), 0)
  expect_lt(nrow(payload_harmonized_routes), nrow(scoped_routes))
  expect_true(all(payload_harmonized_routes$payload_harmonization_status == "in_payload_harmonized_scope"))
  expect_true(all(c("in_payload_harmonized_scope", "out_of_payload_harmonized_scope") %in% payload_harmonization_audit$payload_harmonization_status))
  expect_true(all(c("full_oslo_pilot_scope", "payload_harmonized_scope") %in% payload_harmonized_mode_comparison$scenario))
  expect_true(all(c("full_oslo_pilot_scope", "payload_harmonized_scope") %in% decision_descriptive_summary$scenario))
  expect_true(all(c(
    "mean_delivery_weight_kg",
    "median_delivery_weight_kg",
    "mean_route_distance_km",
    "median_route_distance_km",
    "mean_km_per_delivery",
    "median_km_per_delivery",
    "aggregate_km_per_delivery"
  ) %in% names(decision_descriptive_summary)))
})

test_that("openrouteservice helper functions prepare CCNY route-pattern API inputs without network calls", {
  source(file.path(project_root, "R", "07_route_pattern_osm.R"))

  route_patterns <- read.csv(
    file.path(project_root, "outputs/05_external_enrichment/data/ccny_unique_route_patterns.csv"),
    stringsAsFactors = FALSE
  )
  address_list <- build_ccny_route_pattern_address_list(route_patterns)

  expect_gt(nrow(address_list), 0)
  expect_true(all(c("address_id", "address") %in% names(address_list)))
  expect_true(any(grepl("Billingstad", address_list$address)))
  expect_true(any(grepl("Oslo", address_list$address)))

  stops <- split_route_stop_addresses(route_patterns$stop_addresses[route_patterns$unique_stop_count > 1][1])
  expect_gt(length(stops), 1)

  key_status <- openrouteservice_key_status()
  expect_true(all(c("env_var", "key_found", "key_character_count") %in% names(key_status)))
})

test_that("visualization step creates CCNY route-distance validation figures", {
  source(file.path(project_root, "R", "00_config.R"))
  source(file.path(project_root, "R", "11_visualizations.R"))

  result <- build_ccny_route_distance_validation_figures(codezero_config(project_root))
  figure_paths <- c(
    file.path(project_root, "outputs/05_external_enrichment/audit/figures/ccny_recorded_vs_osm_route_distance.png"),
    file.path(project_root, "outputs/05_external_enrichment/audit/figures/ccny_current_minus_osm_route_distance.png"),
    file.path(project_root, "outputs/05_external_enrichment/audit/figures/ccny_recorded_iqr_with_osm_distance.png"),
    file.path(project_root, "outputs/05_external_enrichment/audit/figures/ccny_distance_reliability_vs_osm_difference.png"),
    file.path(project_root, "outputs/05_external_enrichment/audit/figures/ccny_route_distance_validation_plot_data.csv"),
    file.path(project_root, "outputs/05_external_enrichment/audit/figures/ccny_route_distance_validation_figures.md")
  )

  expect_equal(result$status, "created")
  expect_true(all(file.exists(figure_paths)))
  expect_true(all(file.info(figure_paths)$size > 0))
})
