test_that("home-delivery Pickup-to-Return diagnostic writes expected outputs", {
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
  source(file.path(project_root, "R", "03_clean_orders.R"))
  source(file.path(project_root, "R", "06_operational_efficiency.R"))
  source(file.path(project_root, "R", "15_pickup_area_coverage.R"))
  source(file.path(project_root, "R", "16_delivery_time_diagnostic.R"))

  cfg <- codezero_config(project_root)
  route_classification_path <- file.path(
    project_root,
    "outputs/08_exploratory_analysis/pickup_area_coverage/tables/home_delivery_pickup_catchment_route_classifications.csv"
  )
  if (!file.exists(route_classification_path)) {
    old_disable_kartverket <- Sys.getenv("CODEZERO_DISABLE_KARTVERKET_POSTCODE_POLYGON_FETCH", unset = NA_character_)
    Sys.setenv(CODEZERO_DISABLE_KARTVERKET_POSTCODE_POLYGON_FETCH = "true")
    on.exit({
      if (is.na(old_disable_kartverket)) {
        Sys.unsetenv("CODEZERO_DISABLE_KARTVERKET_POSTCODE_POLYGON_FETCH")
      } else {
        Sys.setenv(CODEZERO_DISABLE_KARTVERKET_POSTCODE_POLYGON_FETCH = old_disable_kartverket)
      }
    }, add = TRUE)
    pickup_context <- read.csv(
      file.path(codezero_output_stage_dir(cfg, "cleaned_data", "data"), "pickup_context_clean.csv"),
      check.names = FALSE,
      stringsAsFactors = FALSE
    )
    invisible(pickup_area_coverage_estimates(
      analysis_tables = list(clean_survey = list(pickup_context_clean = pickup_context)),
      config = cfg
    ))
  }

  result <- delivery_time_diagnostic(NULL, cfg)

  expected_outputs <- c(
    "outputs/08_exploratory_analysis/delivery_time/tables/home_delivery_route_time_diagnostic.csv",
    "outputs/08_exploratory_analysis/delivery_time/tables/home_delivery_pickup_return_feasibility_summary.csv",
    "outputs/08_exploratory_analysis/delivery_time/tables/home_delivery_time_by_area.csv",
    "outputs/08_exploratory_analysis/delivery_time/tables/home_delivery_time_by_area_route_detail.csv",
    "outputs/08_exploratory_analysis/delivery_time/tables/ccny_route_time_diagnostic.csv",
    "outputs/08_exploratory_analysis/delivery_time/tables/delivery_company_time_comparison_central7.csv",
    "outputs/08_exploratory_analysis/delivery_time/docs/home_delivery_pickup_return_time_diagnostic_notes.md",
    "outputs/08_exploratory_analysis/delivery_time/docs/home_delivery_time_by_area_notes.md",
    "outputs/08_exploratory_analysis/delivery_time/docs/delivery_company_time_comparison_central7_notes.md",
    "outputs/08_exploratory_analysis/delivery_time/figures/home_delivery_stop_type_sequence_examples.png",
    "outputs/08_exploratory_analysis/delivery_time/figures/home_delivery_pickup_return_coverage.png",
    "outputs/08_exploratory_analysis/delivery_time/figures/home_delivery_pickup_return_duration_distribution.png",
    "outputs/08_exploratory_analysis/delivery_time/figures/home_delivery_pickup_return_vs_stop_time_sum.png",
    "outputs/08_exploratory_analysis/delivery_time/figures/home_delivery_pickup_return_vs_delivery_count.png",
    "outputs/08_exploratory_analysis/delivery_time/figures/home_delivery_time_by_area_filter_waterfall.png",
    "outputs/08_exploratory_analysis/delivery_time/figures/home_delivery_time_per_delivery_central7_3km.png",
    "outputs/08_exploratory_analysis/delivery_time/figures/delivery_company_minutes_per_delivery_central7.png"
  )

  diagnostic <- result$home_delivery_route_time_diagnostic
  feasibility <- result$home_delivery_pickup_return_feasibility_summary
  area_summary <- result$home_delivery_time_by_area
  area_detail <- result$home_delivery_time_by_area_route_detail
  ccny_diagnostic <- result$ccny_route_time_diagnostic
  delivery_company_comparison <- result$delivery_company_time_comparison_central7
  notes <- readLines(
    file.path(
      project_root,
      "outputs/08_exploratory_analysis/delivery_time/docs/home_delivery_pickup_return_time_diagnostic_notes.md"
    )
  )
  area_notes <- readLines(
    file.path(
      project_root,
      "outputs/08_exploratory_analysis/delivery_time/docs/home_delivery_time_by_area_notes.md"
    )
  )
  delivery_company_notes <- readLines(
    file.path(
      project_root,
      "outputs/08_exploratory_analysis/delivery_time/docs/delivery_company_time_comparison_central7_notes.md"
    )
  )

  expect_true(all(file.exists(file.path(project_root, expected_outputs))))
  expect_true(all(file.info(file.path(project_root, expected_outputs))$size > 0))
  expect_gt(nrow(diagnostic), 0)
  expect_true(all(diagnostic$completed_delivery_count > 0))
  expect_true(all(c(
    "valid_pickup_return_pair",
    "strict_primary_candidate",
    "pickup_to_return_elapsed_min",
    "stop_time_sum_completed_status_min"
  ) %in% names(diagnostic)))
  expect_false(any(grepl("address|coordinate|latitude|longitude", names(diagnostic), ignore.case = TRUE)))
  expect_true("valid_pickup_return_pair" %in% feasibility$metric)
  expect_true("strict_primary_candidate" %in% feasibility$metric)
  expect_true(any(grepl("How Routes Enter The Two Pickup-to-Return Groups", notes, fixed = TRUE)))
  expect_true(any(grepl("valid_pickup_return_pair =", notes, fixed = TRUE)))
  expect_true(any(grepl("strict_primary_candidate =", notes, fixed = TRUE)))
  expect_true(any(grepl("does not require exactly one Pickup and one Return", notes, fixed = TRUE)))

  expect_equal(nrow(area_summary), 1)
  expect_equal(area_summary$area_route_count_before_time_filter, area_summary$benchmark_route_count)
  expect_equal(area_summary$area_delivery_count_before_time_filter, area_summary$benchmark_delivery_count)
  expect_true(area_summary$route_count_reconciles_to_pickup_area_benchmark)
  expect_true(area_summary$delivery_count_reconciles_to_pickup_area_benchmark)
  expect_true(all(c(
    "covered_area_km2",
    "default_D_completed_deliveries",
    "default_X_area_km2",
    "default_D_per_km2",
    "estimated_vehicle_minutes_for_default_D",
    "estimated_driver_hours_for_default_D",
    "strict_time_D_completed_deliveries",
    "strict_time_D_per_km2",
    "unique_vehicle_name_count_area",
    "unique_vehicle_name_count_strict_time"
  ) %in% names(area_summary)))
  expect_true(all(c("vehicle_type", "vehicle_name", "vehicle_class", "fuel_type") %in% names(area_detail)))
  expect_false(any(grepl("address|coordinate|latitude|longitude", names(area_detail), ignore.case = TRUE)))
  expect_true(all(area_detail$strict_primary_candidate[area_detail$primary_time_route]))
  primary_area_routes <- area_detail[area_detail$primary_time_route, , drop = FALSE]
  expect_gt(nrow(primary_area_routes), 0)
  aggregate_minutes_per_delivery <- sum(primary_area_routes$pickup_to_return_elapsed_min, na.rm = TRUE) /
    sum(primary_area_routes$completed_delivery_count, na.rm = TRUE)
  expect_equal(
    area_summary$aggregate_minutes_per_completed_delivery,
    round(aggregate_minutes_per_delivery, 6)
  )
  route_filtering_summary <- read.csv(
    file.path(
      project_root,
      "outputs/08_exploratory_analysis/pickup_area_coverage/tables/home_delivery_route_filtering_summary.csv"
    ),
    check.names = FALSE
  )
  benchmark_area <- route_filtering_summary[
    route_filtering_summary$operational_scope == "full_oslo_pilot_scope" &
      route_filtering_summary$geography_track == "publishable_postcode_centroid_first_pass" &
      route_filtering_summary$pickup_point_group == "central_7_pickup_points" &
      route_filtering_summary$catchment_radius_m == 3000 &
      route_filtering_summary$route_inclusion_rule == "all_stops_inside_selected_catchment",
    ,
    drop = FALSE
  ][1, , drop = FALSE]
  expect_equal(area_summary$covered_area_km2, benchmark_area$covered_area_km2)
  expect_equal(area_summary$default_X_area_km2, area_summary$covered_area_km2)
  expect_equal(area_summary$default_D_completed_deliveries, area_summary$area_delivery_count_before_time_filter)
  expect_equal(area_summary$default_D_completed_deliveries, 2589)
  expect_equal(
    area_summary$estimated_vehicle_minutes_for_default_D,
    round(area_summary$aggregate_minutes_per_completed_delivery * area_summary$default_D_completed_deliveries, 6)
  )
  expect_equal(
    area_summary$estimated_driver_hours_for_default_D,
    round(area_summary$estimated_vehicle_minutes_for_default_D / 60, 6)
  )
  expect_equal(area_summary$strict_time_D_completed_deliveries, sum(primary_area_routes$completed_delivery_count, na.rm = TRUE))
  expect_equal(area_summary$unique_vehicle_name_count_area, length(unique(area_detail$vehicle_name[!is.na(area_detail$vehicle_name) & area_detail$vehicle_name != ""])))
  expect_equal(area_summary$unique_vehicle_name_count_strict_time, length(unique(primary_area_routes$vehicle_name[!is.na(primary_area_routes$vehicle_name) & primary_area_routes$vehicle_name != ""])))
  expect_true(any(grepl("central-7, 3 km postcode-centroid catchment", area_notes, fixed = TRUE)))
  expect_true(any(grepl("Analysis Logic In Plain Language", area_notes, fixed = TRUE)))
  expect_true(any(grepl("The analysis has two filters", area_notes, fixed = TRUE)))
  expect_true(any(grepl("applied to the full observed area demand", area_notes, fixed = TRUE)))
  expect_true(any(grepl("strict Pickup-to-Return routes only", area_notes, fixed = TRUE)))
  expect_true(any(grepl("vehicle/driver time, not wall-clock completion time", area_notes, fixed = TRUE)))
  expect_true(any(grepl("estimated_vehicle_minutes = aggregate_minutes_per_completed_delivery * D", area_notes, fixed = TRUE)))
  expect_true(any(grepl("clock_hours = driver_hours / number_of_parallel_vehicles", area_notes, fixed = TRUE)))

  expect_gt(nrow(ccny_diagnostic), 0)
  expect_true(all(c(
    "route_key",
    "first_route_start",
    "last_route_end",
    "ccny_route_elapsed_min",
    "valid_route_start_end_pair",
    "ccny_pickup_point_group_classification"
  ) %in% names(ccny_diagnostic)))
  expect_false(any(grepl("address|phone|coordinate|latitude|longitude", names(ccny_diagnostic), ignore.case = TRUE)))

  operational_routes <- read.csv(
    file.path(
      project_root,
      "outputs/07_analysis_ready/data/operational_efficiency/operational_efficiency_routes.csv"
    ),
    check.names = FALSE
  )
  ccny_operational_route_keys <- operational_routes$route_key[operational_routes$delivery_mode == "ccny"]
  ccny_primary_routes <- ccny_diagnostic[
    ccny_diagnostic$route_key %in% ccny_operational_route_keys &
      ccny_diagnostic$ccny_pickup_point_group_classification == "all_pickup_stops_in_central_7",
    ,
    drop = FALSE
  ]
  expect_gt(nrow(ccny_primary_routes), 0)
  expect_true(all(!is.na(ccny_primary_routes$first_route_start)))
  expect_true(all(!is.na(ccny_primary_routes$last_route_end)))
  expected_elapsed <- as.numeric(difftime(
    as.POSIXct(ccny_primary_routes$last_route_end, tz = "Europe/Oslo"),
    as.POSIXct(ccny_primary_routes$first_route_start, tz = "Europe/Oslo"),
    units = "mins"
  ))
  expect_equal(ccny_primary_routes$ccny_route_elapsed_min, expected_elapsed, tolerance = 1e-6)
  expect_true(all(ccny_primary_routes$valid_route_start_end_pair))
  expect_true(all(ccny_primary_routes$ccny_route_elapsed_min > 0))
  expect_true(all(ccny_primary_routes$ccny_route_elapsed_min <= 720))

  expect_equal(nrow(delivery_company_comparison), 2)
  expect_true(all(c("home_delivery", "ccny") %in% delivery_company_comparison$delivery_mode))
  expect_true(all(c("metric_unit", "area_normalization_status", "area_context_km2") %in% names(delivery_company_comparison)))
  expect_true(all(delivery_company_comparison$metric_unit == "vehicle_minutes_per_completed_delivery"))
  expect_true(all(delivery_company_comparison$area_normalization_status == "not_area_normalized"))
  expect_true(all(delivery_company_comparison$area_context_km2 == area_summary$covered_area_km2))
  expect_true(all(!delivery_company_comparison$customer_time_included))
  expect_true(any(delivery_company_comparison$time_metric_source == "ccny_RouteStart_to_ccny_RouteEnd"))
  expect_false(any(grepl("address|phone|coordinate|latitude|longitude", names(delivery_company_comparison), ignore.case = TRUE)))
  ccny_comparison <- delivery_company_comparison[
    delivery_company_comparison$delivery_mode == "ccny",
    ,
    drop = FALSE
  ]
  ccny_route_audit <- read.csv(
    file.path(
      project_root,
      "outputs/08_exploratory_analysis/pickup_area_coverage/tables/ccny_pickup_point_route_audit.csv"
    ),
    check.names = FALSE
  )
  ccny_central7_audit <- ccny_route_audit[
    ccny_route_audit$operational_scope == "full_oslo_pilot_scope" &
      ccny_route_audit$pickup_point_group == "central_7_pickup_points" &
      ccny_route_audit$route_inclusion_rule == "all_ccny_pickup_stops_in_central_7" &
      ccny_route_audit$route_classification == "all_pickup_stops_in_central_7" &
      ccny_route_audit$primary_comparison_inclusion,
    ,
    drop = FALSE
  ][1, , drop = FALSE]
  expect_equal(ccny_comparison$route_count_before_time_filter, ccny_central7_audit$route_count)
  expect_equal(ccny_comparison$completed_deliveries_before_time_filter, ccny_central7_audit$delivery_count)
  expect_true(ccny_comparison$route_count_reconciles_to_benchmark)
  expect_true(ccny_comparison$delivery_count_reconciles_to_benchmark)
  expect_equal(
    ccny_comparison$aggregate_minutes_per_completed_delivery,
    round(
      ccny_comparison$total_delivery_company_vehicle_minutes /
        ccny_comparison$completed_deliveries_with_delivery_company_time,
      6
    )
  )
  expect_true(any(grepl("Customer pickup travel time", delivery_company_notes, fixed = TRUE)))
  expect_true(any(grepl("ccny_RouteStart` and `ccny_RouteEnd", delivery_company_notes, fixed = TRUE)))
  expect_true(any(grepl("customer time is excluded", delivery_company_notes, ignore.case = TRUE)))
  expect_true(any(grepl("Measurement Unit", delivery_company_notes, fixed = TRUE)))
  expect_true(any(grepl("total_delivery_company_vehicle_minutes / completed_deliveries_with_delivery_company_time", delivery_company_notes, fixed = TRUE)))
  expect_true(any(grepl("not square kilometres", delivery_company_notes, fixed = TRUE)))
  expect_true(any(grepl("not minutes per km2", delivery_company_notes, fixed = TRUE)))
  expect_true(any(grepl("delivery_company_vehicle_minutes_per_km2", delivery_company_notes, fixed = TRUE)))
})
