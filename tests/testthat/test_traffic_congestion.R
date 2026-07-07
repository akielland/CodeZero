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
source(file.path(project_root, "R", "17_traffic_congestion.R"))

test_that("vehicle occupancy assumptions use footprint arithmetic", {
  assumptions <- vehicle_occupancy_assumptions()
  baseline <- assumptions[assumptions$occupancy_scenario == "baseline_delivery_van", , drop = FALSE]

  expect_equal(baseline$length_m, 6.0)
  expect_equal(baseline$width_m, 2.1)
  expect_equal(baseline$occv_m2, baseline$length_m * baseline$width_m)
  expect_true(all(assumptions$occv_m2 == round(assumptions$length_m * assumptions$width_m, 6)))
})

test_that("congestion pressure uses Ti times OccV and normalizes by deliveries", {
  comparison <- data.frame(
    delivery_mode = c("home_delivery", "ccny"),
    comparison_scope = c("home_scope", "ccny_scope"),
    time_metric_source = c("home_time", "ccny_time"),
    area_context_km2 = c(10, 10),
    customer_time_included = c(FALSE, FALSE),
    route_count_before_time_filter = c(3, 2),
    completed_deliveries_before_time_filter = c(100, 50),
    routes_with_delivery_company_time = c(2, 2),
    completed_deliveries_with_delivery_company_time = c(100, 50),
    time_route_coverage_share = c(0.67, 1),
    total_delivery_company_vehicle_minutes = c(1000, 250),
    aggregate_minutes_per_completed_delivery = c(10, 5),
    interpretation_status = c("home_exploratory", "ccny_exploratory"),
    stringsAsFactors = FALSE
  )

  pressure <- build_delivery_vehicle_congestion_pressure(comparison, vehicle_occupancy_assumptions())
  baseline <- pressure[pressure$occupancy_scenario == "baseline_delivery_van", , drop = FALSE]
  home <- baseline[baseline$delivery_mode == "home_delivery", , drop = FALSE]
  ccny <- baseline[baseline$delivery_mode == "ccny", , drop = FALSE]
  pressure_comparison <- build_delivery_vehicle_congestion_pressure_comparison(pressure)

  expect_equal(home$congestion_pressure_m2_min, 1000 * 12.6)
  expect_equal(home$congestion_pressure_m2_min_per_delivery, 126)
  expect_equal(home$congestion_pressure_m2_min_per_km2, 1260)
  expect_equal(home$congestion_pressure_sqm_hour, 210)
  expect_equal(home$congestion_pressure_sqm_hour_per_delivery, 2.1)
  expect_equal(ccny$congestion_pressure_m2_min, 250 * 12.6)
  expect_equal(ccny$congestion_pressure_m2_min_per_delivery, 63)
  expect_equal(ccny$congestion_pressure_sqm_hour_per_delivery, 1.05)
  expect_equal(pressure_comparison$home_vs_ccny_congestion_pressure_ratio, 2)
  expect_equal(
    pressure_comparison$home_vs_ccny_congestion_pressure_ratio,
    pressure_comparison$home_vs_ccny_minutes_per_delivery_ratio
  )
})

test_that("unmapped non-van vehicle types are audited", {
  vehicle_scope <- data.frame(
    delivery_mode = c("home_delivery", "home_delivery", "ccny"),
    route_key = c("h1", "h2", "c1"),
    vehicle_type = c("Van", "Cargo bike", NA),
    completed_delivery_rows = c(10, 3, 4),
    traffic_scope_source = c("home_scope", "home_scope", "ccny_scope"),
    stringsAsFactors = FALSE
  )

  audit <- build_unmapped_vehicle_type_audit(vehicle_scope, vehicle_occupancy_assumptions())

  expect_equal(nrow(audit), 2)
  expect_true("Cargo bike" %in% audit$vehicle_type)
  expect_true("missing_vehicle_type" %in% audit$vehicle_type)
  expect_true("unmapped_nonvan_vehicle_type_excluded_from_congestion_headline" %in% audit$audit_status)
  expect_true("missing_vehicle_type_retained_under_delivery_van_scope_assumption" %in% audit$audit_status)
})

test_that("delivery-vehicle congestion pressure writes expected outputs", {
  cfg <- codezero_config(project_root)
  result <- delivery_vehicle_congestion_pressure(NULL, cfg)

  expected_outputs <- c(
    "outputs/08_exploratory_analysis/traffic_congestion/tables/delivery_vehicle_congestion_pressure_central7.csv",
    "outputs/08_exploratory_analysis/traffic_congestion/tables/vehicle_occupancy_assumptions.csv",
    "outputs/08_exploratory_analysis/traffic_congestion/tables/delivery_vehicle_congestion_pressure_comparison.csv",
    "outputs/08_exploratory_analysis/traffic_congestion/audit/unmapped_vehicle_type_audit.csv",
    "outputs/08_exploratory_analysis/traffic_congestion/docs/delivery_vehicle_congestion_pressure_notes.md",
    "outputs/12_decision_outputs/briefs/delivery_vehicle_congestion_pressure_first_pass.md"
  )

  pressure <- result$delivery_vehicle_congestion_pressure
  comparison <- result$delivery_vehicle_congestion_pressure_comparison
  baseline <- pressure[pressure$occupancy_scenario == "baseline_delivery_van", , drop = FALSE]
  home <- baseline[baseline$delivery_mode == "home_delivery", , drop = FALSE]
  ccny <- baseline[baseline$delivery_mode == "ccny", , drop = FALSE]

  expect_true(all(file.exists(file.path(project_root, expected_outputs))))
  expect_true(all(file.info(file.path(project_root, expected_outputs))$size > 0))
  expect_true(all(c("home_delivery", "ccny") %in% pressure$delivery_mode))
  expect_equal(nrow(comparison), 1)
  expect_equal(home$occv_m2, 12.6)
  expect_equal(ccny$occv_m2, 12.6)
  expect_equal(round(home$congestion_pressure_m2_min_per_delivery, 2), 887.04)
  expect_equal(round(ccny$congestion_pressure_m2_min_per_delivery, 2), 327.77)
  expect_equal(round(home$congestion_pressure_sqm_hour_per_delivery, 2), 14.78)
  expect_equal(round(ccny$congestion_pressure_sqm_hour_per_delivery, 2), 5.46)
  expect_equal(round(comparison$home_congestion_pressure_sqm_hour_per_delivery, 2), 14.78)
  expect_equal(round(comparison$ccny_congestion_pressure_sqm_hour_per_delivery, 2), 5.46)
  expect_equal(
    comparison$home_vs_ccny_congestion_pressure_ratio,
    comparison$home_vs_ccny_minutes_per_delivery_ratio
  )
  expect_equal(round(comparison$home_vs_ccny_congestion_pressure_ratio, 2), 2.71)
  expect_false(comparison$ready_for_final_network_congestion_claim)
})
