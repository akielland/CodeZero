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
source(file.path(project_root, "R", "06_operational_efficiency.R"))
source(file.path(project_root, "R", "14_payload_comparability_exploration.R"))

test_that("vehicle load-factor arithmetic uses the 950 kg capacity assumption", {
  routes <- data.frame(
    delivery_mode = c("ccny", "home_delivery", "home_delivery"),
    completed_delivery_rows = c(1, 2, 3),
    total_weight_kg = c(712.5, 950, 1000),
    stringsAsFactors = FALSE
  )

  with_load <- add_vehicle_load_factor_fields(routes)

  expect_equal(with_load$vehicle_capacity_kg, c(950, 950, 950))
  expect_equal(with_load$loaded_tonnes, c(0.7125, 0.95, 1))
  expect_equal(with_load$load_factor, c(0.75, 1, 1000 / 950))
  expect_true(all(with_load$load_factor_at_or_above_75pct))
  expect_equal(with_load$load_factor_over_capacity, c(FALSE, FALSE, TRUE))
  expect_equal(vehicle_load_factor_threshold_kg(), 712.5)
})

test_that("load-factor summaries include overloads in main result and exclude them in conservative result", {
  routes <- data.frame(
    delivery_mode = c("ccny", "ccny", "home_delivery", "home_delivery"),
    completed_delivery_rows = c(1, 1, 1, 1),
    total_weight_kg = c(100, 800, 800, 1000),
    stringsAsFactors = FALSE
  )
  routes <- add_vehicle_load_factor_fields(routes)

  main_summary <- build_vehicle_load_factor_summary(routes, scenario = "full_scoped_routes")
  conservative_summary <- build_vehicle_load_factor_summary(
    routes[!routes$load_factor_over_capacity, ],
    scenario = "full_scoped_routes_excluding_over_capacity"
  )

  home_main <- main_summary[main_summary$delivery_mode == "home_delivery", ]
  home_conservative <- conservative_summary[conservative_summary$delivery_mode == "home_delivery", ]

  expect_equal(home_main$route_departures, 2)
  expect_equal(home_main$at_or_above_75_capacity_routes, 2)
  expect_equal(home_main$over_capacity_routes, 1)
  expect_equal(home_conservative$route_departures, 1)
  expect_equal(home_conservative$at_or_above_75_capacity_routes, 1)
  expect_equal(home_conservative$over_capacity_routes, 0)
})

test_that("over-capacity audit identifies single-delivery and cumulative overloads", {
  route_payload_features <- data.frame(
    delivery_mode = c("home_delivery", "home_delivery"),
    route_key = c("single", "cumulative"),
    route_slug = c("single", "cumulative"),
    route_id = c(1, 2),
    route_date = c("2026-01-01", "2026-01-02"),
    vehicle_name = c("A", "B"),
    vehicle_class = c("V4.25E", "V4.25E"),
    fuel_type = c("Electric", "Electric"),
    completed_delivery_rows = c(1, 3),
    unique_orders = c(1, 3),
    unique_shipments = c(1, 3),
    total_weight_kg = c(1000, 1100),
    payload_max_delivery_weight_kg = c(1000, 500),
    payload_total_weight_kg = c(1000, 1100),
    payload_deliveries_with_weight = c(1, 3),
    payload_delivery_rows = c(1, 3),
    payload_weight_matches_route_total = c(TRUE, TRUE),
    stringsAsFactors = FALSE
  )

  audit <- build_vehicle_load_factor_over_capacity_audit(route_payload_features)

  expect_equal(nrow(audit), 2)
  expect_true("single_delivery_over_capacity" %in% audit$over_capacity_driver)
  expect_true("cumulative_route_load_over_capacity" %in% audit$over_capacity_driver)
  expect_true(all(audit$payload_total_match_status == "route_total_matches_delivery_payload"))
})
