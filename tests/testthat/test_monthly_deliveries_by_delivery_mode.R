find_monthly_deliveries_root <- function(start = getwd()) {
  path <- normalizePath(start, mustWork = TRUE)
  repeat {
    if (file.exists(file.path(path, "README.md")) &&
        file.exists(file.path(path, "R", "22_monthly_deliveries_by_delivery_mode.R"))) {
      return(path)
    }
    parent <- dirname(path)
    if (identical(parent, path)) stop("Could not find project root.", call. = FALSE)
    path <- parent
  }
}

monthly_deliveries_root <- find_monthly_deliveries_root()
source(file.path(monthly_deliveries_root, "R", "00_config.R"))
source(file.path(
  monthly_deliveries_root,
  "R",
  "22_monthly_deliveries_by_delivery_mode.R"
))

monthly_delivery_test_routes <- function() {
  data.frame(
    analysis_group_id = c(
      "ccny_central7_reference",
      "ccny_central7_reference",
      "home_full_oslo_pilot_l3",
      "home_full_oslo_pilot_l3",
      "home_full_oslo_pilot_l3",
      "home_central7_3km_l3",
      "home_central7_3km_l3"
    ),
    analysis_group_label = c(
      rep("CCNY (Central 7 reference)", 2),
      rep("Home Delivery (Full Oslo pilot; Level 3)", 3),
      rep("Home Delivery (Central 7 / 3 km; Level 3)", 2)
    ),
    delivery_mode = c(
      "ccny", "ccny",
      "home_delivery", "home_delivery", "home_delivery",
      "home_delivery", "home_delivery"
    ),
    evidence_level = c(
      "CCNY_reference", "CCNY_reference",
      rep("L3_strict_continuous", 5)
    ),
    route_record_id = c(
      "ccny::c1", "ccny::c2",
      "full::h1", "full::h2", "full::h3",
      "central::h1", "central::h3"
    ),
    route_key = c("c1", "c2", "h1", "h2", "h3", "h1", "h3"),
    route_date = c(
      "2025-10-05", "2025-11-05",
      "2025-10-06", "2025-10-07", "2025-11-06",
      "2025-10-06", "2025-11-06"
    ),
    analysis_delivery_count = c(5, 7, 10, 4, 8, 10, 8),
    stringsAsFactors = FALSE
  )
}

test_that("monthly bars preserve the nested home population", {
  monthly <- build_monthly_deliveries_by_delivery_mode(
    monthly_delivery_test_routes()
  )

  expect_equal(monthly$analysis_month, c("2025-10", "2025-11"))
  expect_equal(monthly$ccny_central7_completed_deliveries, c(5L, 7L))
  expect_equal(monthly$home_full_oslo_completed_deliveries, c(14L, 8L))
  expect_equal(monthly$home_central7_3km_completed_deliveries, c(10L, 8L))
  expect_equal(monthly$home_full_remainder_completed_deliveries, c(4L, 0L))
  expect_equal(
    monthly$home_central7_3km_completed_deliveries +
      monthly$home_full_remainder_completed_deliveries,
    monthly$home_full_oslo_completed_deliveries
  )
})

test_that("current monthly counts reconcile to the canonical Level 3 populations", {
  route_path <- file.path(
    monthly_deliveries_root,
    "outputs", "09_statistical_analysis",
    "home_delivery_stop_number_sensitivity", "data",
    "level3_operational_route_dataset.csv"
  )
  routes <- read.csv(route_path, stringsAsFactors = FALSE, check.names = FALSE)
  monthly <- build_monthly_deliveries_by_delivery_mode(routes)
  summary <- summarize_monthly_deliveries_by_delivery_mode(monthly)

  expect_equal(
    setNames(summary$completed_deliveries, summary$population),
    c(
      "CCNY: central seven pickup points" = 2025,
      "Home: central 7 / 3 km route subset" = 347,
      "Home: remainder of full Oslo/pilot Level 3" = 4248,
      "Home: full Oslo/pilot Level 3 total" = 4595
    )
  )
  expect_equal(monthly$analysis_month, c(
    "2025-10", "2025-11", "2025-12", "2026-01",
    "2026-02", "2026-03", "2026-04", "2026-05"
  ))
  expect_equal(
    monthly$ccny_central7_completed_deliveries[monthly$analysis_month == "2026-05"],
    15L
  )
  expect_false(
    monthly$home_full_oslo_observed[monthly$analysis_month == "2026-05"]
  )
})

test_that("simpler CCNY figure data exclude the partial May observations", {
  route_path <- file.path(
    monthly_deliveries_root,
    "outputs", "09_statistical_analysis",
    "home_delivery_stop_number_sensitivity", "data",
    "level3_operational_route_dataset.csv"
  )
  routes <- read.csv(route_path, stringsAsFactors = FALSE, check.names = FALSE)
  monthly <- build_monthly_deliveries_by_delivery_mode(routes)
  ccny_only <- build_monthly_ccny_only_plot_data(monthly)

  expect_equal(ccny_only$analysis_month, c(
    "2025-10", "2025-11", "2025-12", "2026-01",
    "2026-02", "2026-03", "2026-04"
  ))
  expect_equal(
    ccny_only$completed_deliveries,
    c(204L, 222L, 252L, 352L, 242L, 320L, 418L)
  )
  expect_false("2026-05" %in% ccny_only$analysis_month)
})

test_that("monthly analysis rejects a non-nested central home route", {
  routes <- monthly_delivery_test_routes()
  routes$route_key[routes$route_record_id == "central::h1"] <- "not-in-full"

  expect_error(
    build_monthly_deliveries_by_delivery_mode(routes),
    "must be nested within the full home population",
    fixed = TRUE
  )
})
