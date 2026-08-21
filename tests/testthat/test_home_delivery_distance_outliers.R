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
source(file.path(project_root, "R", "15_pickup_area_coverage.R"))

central_distance_test_inputs <- function() {
  home_distances <- c(
    55, 60, 65, 70, 75, 80, 85, 90, 95, 100,
    105, 110, 115, 120, 125, 130, 135, 140, 350, 900
  )
  route_keys <- paste0("home_", seq_along(home_distances))
  routes <- data.frame(
    delivery_mode = c(rep("home_delivery", length(home_distances)), "ccny"),
    route_key = c(route_keys, "ccny_1"),
    route_slug = c(route_keys, "ccny_1"),
    route_id = seq_len(length(home_distances) + 1),
    route_date = "2026-01-01",
    completed_delivery_rows = 1,
    unique_orders = 1,
    unique_shipments = 1,
    delivery_address_count = 1,
    route_distance_km = c(home_distances, 5000),
    route_distance_source = "recorded",
    route_distance_quality = "observed_actual",
    driver_id = "driver",
    vehicle_type = "Van",
    vehicle_name = "van",
    stringsAsFactors = FALSE
  )
  target <- data.frame(
    route_key = route_keys,
    geography_track = "publishable_postcode_centroid_first_pass",
    pickup_point_group = "central_7_pickup_points",
    catchment_radius_m = 3000,
    route_classification = "all_stops_inside_selected_catchment",
    stringsAsFactors = FALSE
  )
  non_target <- target
  non_target$catchment_radius_m <- 1000
  list(routes = routes, classifications = rbind(target, non_target))
}

test_that("central 7 / 3 km classification quarantines the reviewed high tail", {
  inputs <- central_distance_test_inputs()
  result <- classify_central7_3km_home_delivery_distance_outliers(
    inputs$routes,
    inputs$classifications
  )

  expect_equal(result$summary$statistical_extreme_routes, 1)
  expect_equal(result$summary$unresolved_high_distance_routes, 1)
  expect_equal(result$summary$routes_temporarily_excluded, 2)
  expect_equal(result$summary$completed_deliveries_temporarily_excluded, 2)
  expect_true(result$summary$raw_outer_fence_km < 900)
  expect_true(result$summary$log_outer_fence_km < 900)
  expect_false(any(
    result$route_classifications$central7_3km_distance_excluded_from_analysis[
      result$route_classifications$catchment_radius_m == 1000
    ]
  ))
  excluded <- result$route_classifications[
    result$route_classifications$route_key == "home_20" &
      result$route_classifications$catchment_radius_m == 3000,
    ,
    drop = FALSE
  ]
  expect_true(excluded$central7_3km_distance_excluded_from_analysis)
  expect_true(excluded$central7_3km_distance_statistical_extreme)
})

test_that("central distance audit is privacy-safe and documents exclusion decisions", {
  inputs <- central_distance_test_inputs()
  result <- classify_central7_3km_home_delivery_distance_outliers(
    inputs$routes,
    inputs$classifications
  )

  expect_true(all(c(
    "central7_3km_distance_km",
    "central7_3km_distance_tail_status",
    "central7_3km_distance_excluded_from_analysis",
    "central7_3km_distance_exclusion_reason_code",
    "arguments_for_exclusion",
    "uncertainty_note",
    "analysis_treatment",
    "reinstatement_condition"
  ) %in% names(result$audit)))
  expect_false(any(c(
    "addresses", "postcodes", "driver_id", "vehicle_name"
  ) %in% names(result$audit)))
  expect_true(all(result$audit$central7_3km_distance_excluded_from_analysis))
  expect_true(any(
    result$audit$central7_3km_distance_tail_status ==
      "unresolved_high_distance_temporarily_excluded"
  ))
  expect_true(any(
    result$audit$central7_3km_distance_tail_status ==
      "isolated_extreme_error_temporarily_excluded"
  ))
  expect_true(any(grepl("not a confirmed data error", result$audit$uncertainty_note, fixed = TRUE)))
  expect_true(any(grepl("Reinstate", result$audit$reinstatement_condition, fixed = TRUE)))
  expect_true(any(grepl("Two Evidence Tiers", result$audit_note, fixed = TRUE)))
})
