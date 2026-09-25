find_weekly_orders_root <- function(start = getwd()) {
  path <- normalizePath(start, mustWork = TRUE)
  repeat {
    if (file.exists(file.path(path, "README.md")) &&
        file.exists(file.path(path, "R", "20_weekly_orders_by_delivery_mode.R"))) {
      return(path)
    }
    parent <- dirname(path)
    if (identical(parent, path)) stop("Could not find project root.", call. = FALSE)
    path <- parent
  }
}

weekly_orders_root <- find_weekly_orders_root()
source(file.path(weekly_orders_root, "R", "00_config.R"))
source(file.path(weekly_orders_root, "R", "20_weekly_orders_by_delivery_mode.R"))

test_that("weekly order counts preserve missing selected mode-weeks", {
  routes <- data.frame(
    analysis_group_id = c(
      "ccny_central7_reference",
      "ccny_central7_reference",
      "home_central7_3km_l3",
      "home_central7_3km_l3"
    ),
    analysis_group_label = c(
      "CCNY (Central 7 reference)",
      "CCNY (Central 7 reference)",
      "Home Delivery (Central 7 / 3 km; Level 3)",
      "Home Delivery (Central 7 / 3 km; Level 3)"
    ),
    delivery_mode = c("ccny", "ccny", "home_delivery", "home_delivery"),
    evidence_level = c(
      "CCNY_reference", "CCNY_reference",
      "L3_strict_continuous", "L3_strict_continuous"
    ),
    route_record_id = c("c1", "c2", "h1", "h2"),
    route_date = c("2026-01-05", "2026-01-19", "2026-01-05", "2026-01-12"),
    route_year_week = c("2026-W02", "2026-W04", "2026-W02", "2026-W03"),
    analysis_delivery_count = c(5, 7, 3, 4),
    stringsAsFactors = FALSE
  )

  weekly <- build_weekly_orders_by_delivery_mode(routes)
  wide <- build_weekly_orders_wide_table(weekly)

  expect_equal(nrow(wide), 3)
  expect_equal(wide$ccny_completed_order_count, c(5L, NA_integer_, 7L))
  expect_equal(wide$home_delivery_completed_order_count, c(3L, 4L, NA_integer_))
  expect_false(wide$ccny_observed_in_selected_scope[[2]])
  expect_false(wide$home_delivery_observed_in_selected_scope[[3]])
  expect_match(wide$blank_cell_interpretation[[1]], "not zero service", fixed = TRUE)
})

test_that("current weekly table reconciles to the Level 3 primary sample", {
  route_path <- file.path(
    weekly_orders_root,
    "outputs", "09_statistical_analysis",
    "home_delivery_stop_number_sensitivity", "data",
    "level3_operational_route_dataset.csv"
  )
  routes <- read.csv(route_path, stringsAsFactors = FALSE, check.names = FALSE)
  weekly <- build_weekly_orders_by_delivery_mode(routes)
  summary <- summarize_weekly_orders_by_delivery_mode(weekly)

  expect_equal(
    setNames(summary$total_completed_orders, summary$delivery_mode),
    c("ccny" = 2025, "home_delivery" = 347)
  )
  expect_equal(
    setNames(summary$observed_week_count, summary$delivery_mode),
    c("ccny" = 29L, "home_delivery" = 21L)
  )
})

test_that("CCNY weekly trend models use the consecutive observed series", {
  route_path <- file.path(
    weekly_orders_root,
    "outputs", "09_statistical_analysis",
    "home_delivery_stop_number_sensitivity", "data",
    "level3_operational_route_dataset.csv"
  )
  routes <- read.csv(route_path, stringsAsFactors = FALSE, check.names = FALSE)
  weekly <- build_weekly_orders_by_delivery_mode(routes)
  trend <- fit_ccny_weekly_delivery_trend(weekly)
  primary <- trend$model_summary[
    trend$model_summary$model_id == "negative_binomial_unadjusted",
    ,
    drop = FALSE
  ]
  holiday <- trend$model_summary[
    trend$model_summary$model_id == "negative_binomial_holiday_adjusted",
    ,
    drop = FALSE
  ]
  linear <- trend$model_summary[
    trend$model_summary$model_id == "linear_unadjusted",
    ,
    drop = FALSE
  ]

  expect_equal(nrow(trend$weekly_data), 29L)
  expect_equal(trend$weekly_data$week_index, 0:28)
  expect_equal(sum(trend$weekly_data$completed_deliveries), 2025L)
  expect_equal(
    trend$weekly_data$week_start[trend$weekly_data$holiday_affected_week],
    as.Date(c("2025-12-22", "2025-12-29", "2026-03-30", "2026-04-06"))
  )
  expect_equal(primary$weekly_rate_ratio, 1.0137973, tolerance = 1e-6)
  expect_equal(primary$trend_p_value, 0.0630257, tolerance = 1e-6)
  expect_equal(holiday$weekly_rate_ratio, 1.0170700, tolerance = 1e-6)
  expect_equal(linear$additive_deliveries_per_week, 1.0344828, tolerance = 1e-6)
  expect_match(primary$claim_status, "not unique-customer adoption", fixed = TRUE)
})

test_that("CCNY weekly trend does not convert an unobserved week to zero", {
  routes <- data.frame(
    analysis_group_id = c(
      "ccny_central7_reference", "ccny_central7_reference",
      "home_central7_3km_l3"
    ),
    analysis_group_label = c(
      "CCNY (Central 7 reference)", "CCNY (Central 7 reference)",
      "Home Delivery (Central 7 / 3 km; Level 3)"
    ),
    delivery_mode = c("ccny", "ccny", "home_delivery"),
    evidence_level = c("CCNY_reference", "CCNY_reference", "L3_strict_continuous"),
    route_record_id = c("c1", "c2", "h1"),
    route_date = c("2026-01-05", "2026-01-19", "2026-01-05"),
    route_year_week = c("2026-W02", "2026-W04", "2026-W02"),
    analysis_delivery_count = c(5, 7, 3),
    stringsAsFactors = FALSE
  )
  weekly <- build_weekly_orders_by_delivery_mode(routes)

  expect_error(
    build_ccny_weekly_delivery_trend_data(weekly),
    "cannot be modelled as zero",
    fixed = TRUE
  )
})

test_that("weekly order analysis rejects inconsistent stored ISO weeks", {
  routes <- data.frame(
    analysis_group_id = c("ccny_central7_reference", "home_central7_3km_l3"),
    analysis_group_label = c(
      "CCNY (Central 7 reference)",
      "Home Delivery (Central 7 / 3 km; Level 3)"
    ),
    delivery_mode = c("ccny", "home_delivery"),
    evidence_level = c("CCNY_reference", "L3_strict_continuous"),
    route_record_id = c("c1", "h1"),
    route_date = c("2026-01-05", "2026-01-05"),
    route_year_week = c("2026-W99", "2026-W02"),
    analysis_delivery_count = c(5, 3),
    stringsAsFactors = FALSE
  )

  expect_error(
    build_weekly_orders_by_delivery_mode(routes),
    "Stored and date-derived ISO weeks do not reconcile",
    fixed = TRUE
  )
})
