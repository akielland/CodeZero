find_report_helpers_root <- function(start = getwd()) {
  path <- normalizePath(start, mustWork = TRUE)
  repeat {
    if (file.exists(file.path(path, "README.md")) &&
        file.exists(file.path(path, "R", "12_report_helpers.R"))) {
      return(path)
    }
    parent <- dirname(path)
    if (identical(parent, path)) {
      stop("Could not find project root.")
    }
    path <- parent
  }
}

report_helpers_root <- find_report_helpers_root()
source(file.path(report_helpers_root, "R", "00_config.R"))
source(file.path(report_helpers_root, "R", "12_report_helpers.R"))
report_helpers_config <- codezero_config(report_helpers_root)

test_that("report route comparison separates the central and Oslo-wide benchmarks", {
  result <- build_codezero_report_route_km_comparison(report_helpers_config)

  expect_equal(nrow(result), 4L)
  expect_setequal(
    unique(result$scope),
    c("Central 7 pickup points / 3 km", "Central 7 / full Oslo home")
  )
  expect_false(any(grepl("Payload-harmonized", result$scope, fixed = TRUE)))

  central_home <- result[
    result$scope_role == "main_urban_core_case" & result$delivery_mode == "home_delivery",
    ,
    drop = FALSE
  ]
  full_home <- result[
    result$scope_role == "oslo_wide_benchmark" & result$delivery_mode == "home_delivery",
    ,
    drop = FALSE
  ]

  expect_equal(central_home$route_count, 48)
  expect_equal(central_home$delivery_count, 347)
  expect_equal(central_home$km_per_delivery, 7.50792507204611, tolerance = 1e-12)
  expect_equal(full_home$route_count, 487)
  expect_equal(full_home$delivery_count, 4595)
  expect_equal(full_home$km_per_delivery, 7.06526224156692, tolerance = 1e-12)
  expect_setequal(unique(result[result$delivery_mode == "ccny", "route_count"]), 204)
  expect_false(any(result$route_count == 270))
  expect_false(any(result$route_count %in% c(495, 2995)))
})

test_that("central report KPIs use the selected Level 3 service population", {
  result <- build_codezero_report_central7_kpis(report_helpers_config)

  expect_setequal(
    unique(result$metric_id),
    c(
      "route_km_per_delivery",
      "vehicle_minutes_per_delivery",
      "driver_week_units_per_100_deliveries",
      "vehicle_week_units_per_100_deliveries"
    )
  )
  expect_false(any(result$metric_id %in% c(
    "delivery_van_pm_per_delivery",
    "delivery_vehicle_footprint_minutes"
  )))

  central_home_km <- result[
    result$metric_id == "route_km_per_delivery" & result$delivery_mode == "home_delivery",
    "value"
  ]
  central_home_time <- result[
    result$metric_id == "vehicle_minutes_per_delivery" & result$delivery_mode == "home_delivery",
    "value"
  ]
  central_ccny_time <- result[
    result$metric_id == "vehicle_minutes_per_delivery" & result$delivery_mode == "ccny",
    "value"
  ]

  expect_equal(central_home_km, 7.50792507204611, tolerance = 1e-12)
  expect_equal(central_home_time, 40.8400900900901, tolerance = 1e-12)
  expect_equal(central_ccny_time, 26.0132016460906, tolerance = 1e-12)
})
