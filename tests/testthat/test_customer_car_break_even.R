find_customer_car_break_even_root <- function(start = getwd()) {
  path <- normalizePath(start, mustWork = TRUE)
  repeat {
    if (file.exists(file.path(path, "README.md")) &&
        file.exists(file.path(path, "R", "21_customer_car_break_even.R"))) {
      return(path)
    }
    parent <- dirname(path)
    if (identical(parent, path)) stop("Could not find project root.", call. = FALSE)
    path <- parent
  }
}

customer_car_break_even_root <- find_customer_car_break_even_root()
source(file.path(customer_car_break_even_root, "R", "00_config.R"))
source(file.path(customer_car_break_even_root, "R", "21_customer_car_break_even.R"))

test_that("break-even formula reconciles share and marginal distance", {
  inputs <- data.frame(
    model_scope_id = c(
      "central7_3km_l3",
      "central7_ccny_vs_full_oslo_home_l3",
      "full_oslo_pilot_l3"
    ),
    model_scope_label = c("Central", "Central versus Oslo", "Historical"),
    scenario_id = "primary",
    n_mode_eligible = 100,
    n_any_car = 25,
    survey_any_car_share_pct = 25,
    marginal_customer_car_km_per_order = 1,
    mean_marginal_car_km_among_included_car_users = 4,
    observed_ccny_km_per_delivery = c(4, 4, 5),
    observed_home_km_per_delivery = c(8, 7, 7),
    current_ccny_footprint_km_per_delivery = c(5, 5, 6),
    stringsAsFactors = FALSE
  )

  checked <- validate_customer_car_break_even_inputs(inputs)
  scenarios <- build_customer_car_break_even_scenarios(checked)
  central_current <- scenarios[
    scenarios$model_scope_id == "central7_3km_l3" &
      scenarios$distance_scenario_id == "current_observed_profile",
    ,
    drop = FALSE
  ]
  full_current <- scenarios[
    scenarios$model_scope_id == "full_oslo_pilot_l3" &
      scenarios$distance_scenario_id == "current_observed_profile",
    ,
    drop = FALSE
  ]
  oslo_current <- scenarios[
    scenarios$model_scope_id == "central7_ccny_vs_full_oslo_home_l3" &
      scenarios$distance_scenario_id == "current_observed_profile",
    ,
    drop = FALSE
  ]
  central_8km <- scenarios[
    scenarios$model_scope_id == "central7_3km_l3" &
      scenarios$distance_scenario_id == "marginal_8km",
    ,
    drop = FALSE
  ]

  expect_equal(central_current$break_even_car_share_pct, 100)
  expect_equal(oslo_current$break_even_car_share_pct, 75)
  expect_equal(full_current$break_even_car_share_pct, 50)
  expect_equal(central_8km$break_even_car_share_pct, 50)
  expect_equal(central_current$ccny_total_km_per_order_at_current_share, 5)
})

test_that("current central threshold is generated from the reduced survey", {
  path <- file.path(
    customer_car_break_even_root,
    "outputs", "08_exploratory_analysis", "customer_behavior",
    "current_footprint_v2", "tables",
    "customer_current_footprint_level3_comparison.csv"
  )
  reporting_path <- file.path(
    customer_car_break_even_root,
    "outputs", "09_statistical_analysis",
    "home_delivery_stop_number_sensitivity", "tables",
    "level3_p3_reporting_summary.csv"
  )
  comparison <- build_customer_car_break_even_level3_comparison(
    read.csv(path, stringsAsFactors = FALSE, check.names = FALSE),
    read.csv(reporting_path, stringsAsFactors = FALSE, check.names = FALSE)
  )
  checked <- validate_customer_car_break_even_inputs(comparison)
  scenarios <- build_customer_car_break_even_scenarios(checked)
  summary <- summarize_customer_car_break_even(
    scenarios,
    checked,
    "central7_3km_l3"
  )

  expect_equal(summary$n_mode_eligible, 121)
  expect_equal(summary$current_car_using_orders, 25)
  expect_equal(summary$current_car_share_pct, 100 * 25 / 121)
  expect_equal(
    summary$customer_car_headroom_km_per_order,
    7.50792507204611 - 3.8396024691358,
    tolerance = 1e-10
  )
  expect_equal(
    summary$break_even_car_share_pct_at_current_trip_profile,
    100 * (7.50792507204611 - 3.8396024691358) / 5.266667,
    tolerance = 1e-8
  )
  expect_equal(
    summary$minimum_whole_car_using_orders_to_reach_or_exceed_break_even,
    85
  )
  oslo_summary <- summarize_customer_car_break_even(
    scenarios,
    checked,
    "central7_ccny_vs_full_oslo_home_l3"
  )
  expect_equal(oslo_summary$observed_home_km_per_delivery, 7.06526224156692)
  expect_equal(oslo_summary$observed_ccny_route_km_per_delivery, 3.8396024691358)
  expect_equal(
    oslo_summary$break_even_car_share_pct_at_current_trip_profile,
    100 * (7.06526224156692 - 3.8396024691358) / 5.266667,
    tolerance = 1e-8
  )

  zone_path <- file.path(
    customer_car_break_even_root,
    "outputs", "11_sensitivity_validation", "store_zone_access", "tables",
    "store_zone_access_comparison.csv"
  )
  zone_comparison <- read.csv(
    zone_path,
    stringsAsFactors = FALSE,
    check.names = FALSE
  )
  zone <- build_customer_car_break_even_zone_sensitivity(
    summary,
    zone_comparison
  )
  all_in_zone <- zone[
    zone$customer_car_km_inside_zone_fraction_assumption == 1,
    ,
    drop = FALSE
  ]
  expect_equal(
    all_in_zone$break_even_car_share_pct,
    100 * 3.84769931470409 / 5.266667,
    tolerance = 1e-8
  )
  expect_false(zone$break_even_feasible_at_or_below_100pct[
    zone$customer_car_km_inside_zone_fraction_assumption == 0.5
  ])
})

test_that("break-even input validation rejects non-reconciling survey arithmetic", {
  inputs <- data.frame(
    model_scope_id = c(
      "central7_3km_l3",
      "central7_ccny_vs_full_oslo_home_l3",
      "full_oslo_pilot_l3"
    ),
    model_scope_label = c("Central", "Central versus Oslo", "Historical"),
    scenario_id = "primary",
    n_mode_eligible = 100,
    n_any_car = 25,
    survey_any_car_share_pct = 25,
    marginal_customer_car_km_per_order = 2,
    mean_marginal_car_km_among_included_car_users = 4,
    observed_ccny_km_per_delivery = c(4, 4, 5),
    observed_home_km_per_delivery = c(8, 7, 7),
    current_ccny_footprint_km_per_delivery = c(6, 6, 7),
    stringsAsFactors = FALSE
  )

  expect_error(
    validate_customer_car_break_even_inputs(inputs),
    "do not reconcile",
    fixed = TRUE
  )
})
