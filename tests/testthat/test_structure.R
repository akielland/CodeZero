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
    "outputs/05_operational_efficiency",
    "outputs/06_customer_behavior",
    "outputs/07_emissions_scenarios",
    "outputs/08_implementation_improvements",
    "outputs/09_statistical_models",
    "vds",
    "reports",
    "analysis/exploratory"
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
  expect_gt(nrow(raw_data$pickup_context), 0)
  expect_gt(nrow(raw_data$driver_observations), 0)
  expect_null(raw_data$survey_order_match)
})

test_that("first-pass outputs are still present", {
  expected_outputs <- c(
    "outputs/initial_exploration/CodeZero_initial_exploration.xlsx",
    "outputs/initial_exploration/initial_findings.md",
    "outputs/initial_exploration/route_comparison_oct_jan.csv",
    "outputs/initial_exploration/survey_summary.csv"
  )

  expect_true(all(file.exists(file.path(project_root, expected_outputs))))
})

test_that("extended raw inspection outputs are present", {
  expected_outputs <- c(
    "outputs/02_raw_profiles/raw_source_availability.csv",
    "outputs/02_raw_profiles/raw_object_profile.csv",
    "outputs/02_raw_profiles/raw_column_profile.csv",
    "outputs/02_raw_profiles/row_grain_profile.csv",
    "outputs/02_raw_profiles/join_key_overlap.csv",
    "outputs/02_raw_profiles/date_coverage.csv",
    "outputs/02_raw_profiles/route_distance_profile.csv",
    "outputs/02_raw_profiles/key_category_profile.csv",
    "outputs/02_raw_profiles/ccny_structure_profile.csv",
    "outputs/02_raw_profiles/missing_shipmentid_summary.csv",
    "outputs/02_raw_profiles/missing_shipmentid_audit.csv",
    "outputs/02_raw_profiles/shipmentid_identifier_policy.md",
    "outputs/02_raw_profiles/home_delivery_structure_profile.csv",
    "outputs/02_raw_profiles/home_delivery_repeated_orderid_profile.csv",
    "outputs/02_raw_profiles/home_delivery_duplicate_key_check.csv",
    "outputs/02_raw_profiles/home_delivery_route_distance_grain_check.csv",
    "outputs/02_raw_profiles/home_delivery_repeated_orderid_examples.csv",
    "outputs/02_raw_profiles/home_delivery_missing_orderid_audit.csv",
    "outputs/02_raw_profiles/home_delivery_missing_orderid_route_match.csv",
    "outputs/02_raw_profiles/home_delivery_cleaning_readiness.md",
    "outputs/02_raw_profiles/master_dataset_readiness.md"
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

  expect_true(file.exists(file.path(project_root, "outputs/04_canonical_tables/ccny_orders_clean.csv")))
  expect_true(file.exists(file.path(project_root, "outputs/04_canonical_tables/ccny_route_blocks.csv")))
  expect_true(file.exists(file.path(project_root, "outputs/04_canonical_tables/ikea_delivery_shipments.csv")))
  expect_true(file.exists(file.path(project_root, "outputs/03_cleaning_checks/ccny_cleaning_reconciliation.csv")))
  expect_true(file.exists(file.path(project_root, "outputs/03_cleaning_checks/ccny_removed_rows.csv")))
  expect_true(file.exists(file.path(project_root, "outputs/03_cleaning_checks/ccny_date_week_check.csv")))
  expect_true(file.exists(file.path(project_root, "outputs/03_cleaning_checks/ccny_cleaning_notes.md")))
  expect_true(file.exists(file.path(project_root, "outputs/03_cleaning_checks/ikea_delivery_shipments_reconciliation.csv")))
  expect_true(file.exists(file.path(project_root, "outputs/03_cleaning_checks/ikea_delivery_shipments_excluded_rows.csv")))
  expect_true(file.exists(file.path(project_root, "outputs/03_cleaning_checks/ikea_delivery_shipments_duplicate_shipmentid_check.csv")))
  expect_true(file.exists(file.path(project_root, "outputs/03_cleaning_checks/ikea_delivery_shipments_source_mode_check.csv")))
  expect_true(file.exists(file.path(project_root, "outputs/03_cleaning_checks/ccny_home_source_overlap_audit.csv")))
  expect_true(file.exists(file.path(project_root, "outputs/03_cleaning_checks/ccny_home_source_overlap_summary.csv")))
  expect_true(file.exists(file.path(project_root, "outputs/03_cleaning_checks/ccny_home_source_overlap_notes.md")))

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

  expect_true(file.exists(file.path(project_root, "outputs/04_canonical_tables/ikea_delivery_shipments_variable_review.csv")))
  expect_true(file.exists(file.path(project_root, "outputs/04_canonical_tables/ikea_delivery_shipments_analysis_candidate.csv")))
  expect_true(file.exists(file.path(project_root, "outputs/03_cleaning_checks/ikea_delivery_shipments_missingness_by_mode.csv")))
  expect_true(file.exists(file.path(project_root, "outputs/03_cleaning_checks/ikea_delivery_shipments_variable_review_notes.md")))

  shipments <- analysis_tables$ikea_delivery_shipments
  candidate <- analysis_tables$ikea_delivery_shipments_analysis_candidate
  variable_review <- analysis_tables$ikea_delivery_shipments_variable_review
  missingness <- analysis_tables$ikea_delivery_shipments_missingness_by_mode

  expect_equal(nrow(candidate), nrow(shipments))
  expect_lt(ncol(candidate), ncol(shipments))
  expect_true(all(c("delivery_year", "delivery_iso_week", "delivery_month", "delivery_year_week") %in% names(candidate)))
  expect_gt(sum(!is.na(candidate$delivery_iso_week)), 0)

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
})
