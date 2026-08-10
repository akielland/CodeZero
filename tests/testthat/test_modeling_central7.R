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
