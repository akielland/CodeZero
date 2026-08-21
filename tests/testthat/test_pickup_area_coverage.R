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

test_that("pickup area coverage estimates produce de-overlapped catchment areas", {
  source(file.path(project_root, "R", "00_config.R"))
  source(file.path(project_root, "R", "15_pickup_area_coverage.R"))
  old_disable_kartverket <- Sys.getenv("CODEZERO_DISABLE_KARTVERKET_POSTCODE_POLYGON_FETCH", unset = NA_character_)
  Sys.setenv(CODEZERO_DISABLE_KARTVERKET_POSTCODE_POLYGON_FETCH = "true")
  on.exit({
    if (is.na(old_disable_kartverket)) {
      Sys.unsetenv("CODEZERO_DISABLE_KARTVERKET_POSTCODE_POLYGON_FETCH")
    } else {
      Sys.setenv(CODEZERO_DISABLE_KARTVERKET_POSTCODE_POLYGON_FETCH = old_disable_kartverket)
    }
  }, add = TRUE)

  cfg <- codezero_config(project_root)
  pickup_context <- read.csv(
    file.path(codezero_output_stage_dir(cfg, "cleaned_data", "data"), "pickup_context_clean.csv"),
    check.names = FALSE
  )
  coverage <- pickup_area_coverage_estimates(
    analysis_tables = list(clean_survey = list(pickup_context_clean = pickup_context)),
    config = cfg
  )

  expected_outputs <- c(
    "outputs/07_analysis_ready/data/pickup_area_coverage/ccny_pickup_points_with_coordinates.csv",
    "outputs/07_analysis_ready/docs/pickup_area_coverage/README.md",
    "outputs/08_exploratory_analysis/pickup_area_coverage/tables/ccny_pickup_area_coverage.csv",
    "outputs/08_exploratory_analysis/pickup_area_coverage/tables/ccny_pickup_area_pairwise_distances.csv",
    "outputs/08_exploratory_analysis/pickup_area_coverage/tables/ccny_home_delivery_area_normalized_benchmark.csv",
    "outputs/08_exploratory_analysis/pickup_area_coverage/tables/ccny_home_delivery_area_normalized_summary.csv",
    "outputs/08_exploratory_analysis/pickup_area_coverage/tables/ccny_customer_pickup_vehicle_km_area_sensitivity.csv",
    "outputs/08_exploratory_analysis/pickup_area_coverage/tables/ccny_pickup_point_route_audit.csv",
    "outputs/08_exploratory_analysis/pickup_area_coverage/tables/home_delivery_route_filtering_summary.csv",
    "outputs/08_exploratory_analysis/pickup_area_coverage/tables/home_delivery_pickup_catchment_route_audit.csv",
    "outputs/08_exploratory_analysis/pickup_area_coverage/tables/home_delivery_pickup_catchment_route_classifications.csv",
    "outputs/08_exploratory_analysis/pickup_area_coverage/tables/home_delivery_geography_track_audit.csv",
    "outputs/08_exploratory_analysis/pickup_area_coverage/tables/home_delivery_postcode_inventory.csv",
    "outputs/08_exploratory_analysis/pickup_area_coverage/tables/home_delivery_postcode_centroids_kartverket.csv",
    "outputs/08_exploratory_analysis/pickup_area_coverage/tables/home_delivery_postcode_polygon_geography_audit.csv",
    "outputs/08_exploratory_analysis/pickup_area_coverage/docs/ccny_pickup_area_coverage_notes.md",
    "outputs/08_exploratory_analysis/pickup_area_coverage/docs/ccny_home_delivery_area_normalized_benchmark_notes.md",
    "outputs/08_exploratory_analysis/pickup_area_coverage/docs/ccny_area_benchmark_methodology_and_interpretation.md",
    "outputs/08_exploratory_analysis/pickup_area_coverage/docs/ccny_home_delivery_area_efficiency_results_summary.md",
    "outputs/08_exploratory_analysis/pickup_area_coverage/docs/ccny_pickup_point_placement_optimization_notes.md",
    "outputs/08_exploratory_analysis/pickup_area_coverage/figures/ccny_pickup_area_coverage_by_radius.png",
    "outputs/08_exploratory_analysis/pickup_area_coverage/figures/ccny_home_delivery_area_normalized_benchmark.png",
    "outputs/08_exploratory_analysis/pickup_area_coverage/figures/ccny_customer_pickup_vehicle_km_area_sensitivity.png",
    "outputs/08_exploratory_analysis/pickup_area_coverage/figures/home_delivery_route_filtering_summary.png",
    "outputs/08_exploratory_analysis/pickup_area_coverage/figures/ccny_pickup_area_map_1km.png",
    "outputs/08_exploratory_analysis/pickup_area_coverage/figures/ccny_pickup_area_map_3km.png",
    "outputs/08_exploratory_analysis/pickup_area_coverage/figures/ccny_pickup_area_osm_map_all_10_1km.png",
    "outputs/08_exploratory_analysis/pickup_area_coverage/figures/ccny_pickup_area_osm_map_all_10_3km.png",
    "outputs/08_exploratory_analysis/pickup_area_coverage/figures/ccny_pickup_area_osm_map_central_7_1km.png",
    "outputs/08_exploratory_analysis/pickup_area_coverage/figures/ccny_pickup_area_osm_map_central_7_3km.png"
  )
  excluded_from_central <- c("Ullern Idrettspark", "Rosenholm", "Hauketo stasjon parkering")
  coverage_notes <- readLines(
    file.path(
      project_root,
      "outputs/08_exploratory_analysis/pickup_area_coverage/docs/ccny_pickup_area_coverage_notes.md"
    )
  )
  optimization_notes <- readLines(
    file.path(
      project_root,
      "outputs/08_exploratory_analysis/pickup_area_coverage/docs/ccny_pickup_point_placement_optimization_notes.md"
    )
  )
  coverage_readme <- readLines(
    file.path(project_root, "outputs/07_analysis_ready/docs/pickup_area_coverage/README.md")
  )
  spatial_benchmark_notes <- readLines(
    file.path(
      project_root,
      "outputs/08_exploratory_analysis/pickup_area_coverage/docs/ccny_home_delivery_area_normalized_benchmark_notes.md"
    )
  )
  area_benchmark_interpretation_notes <- readLines(
    file.path(
      project_root,
      "outputs/08_exploratory_analysis/pickup_area_coverage/docs/ccny_area_benchmark_methodology_and_interpretation.md"
    )
  )
  area_efficiency_results_summary <- readLines(
    file.path(
      project_root,
      "outputs/08_exploratory_analysis/pickup_area_coverage/docs/ccny_home_delivery_area_efficiency_results_summary.md"
    )
  )
  spatial_benchmark <- read.csv(
    file.path(
      project_root,
      "outputs/08_exploratory_analysis/pickup_area_coverage/tables/ccny_home_delivery_area_normalized_benchmark.csv"
    ),
    check.names = FALSE
  )
  route_filtering_summary <- read.csv(
    file.path(
      project_root,
      "outputs/08_exploratory_analysis/pickup_area_coverage/tables/home_delivery_route_filtering_summary.csv"
    ),
    check.names = FALSE
  )
  area_normalized_summary <- read.csv(
    file.path(
      project_root,
      "outputs/08_exploratory_analysis/pickup_area_coverage/tables/ccny_home_delivery_area_normalized_summary.csv"
    ),
    check.names = FALSE
  )
  customer_car_sensitivity <- read.csv(
    file.path(
      project_root,
      "outputs/08_exploratory_analysis/pickup_area_coverage/tables/ccny_customer_pickup_vehicle_km_area_sensitivity.csv"
    ),
    check.names = FALSE
  )
  ccny_route_audit <- read.csv(
    file.path(
      project_root,
      "outputs/08_exploratory_analysis/pickup_area_coverage/tables/ccny_pickup_point_route_audit.csv"
    ),
    check.names = FALSE
  )
  home_route_audit <- read.csv(
    file.path(
      project_root,
      "outputs/08_exploratory_analysis/pickup_area_coverage/tables/home_delivery_pickup_catchment_route_audit.csv"
    ),
    check.names = FALSE
  )
  home_route_classifications <- read.csv(
    file.path(
      project_root,
      "outputs/08_exploratory_analysis/pickup_area_coverage/tables/home_delivery_pickup_catchment_route_classifications.csv"
    ),
    check.names = FALSE
  )
  geography_track_audit <- read.csv(
    file.path(
      project_root,
      "outputs/08_exploratory_analysis/pickup_area_coverage/tables/home_delivery_geography_track_audit.csv"
    ),
    check.names = FALSE
  )
  postcode_inventory <- read.csv(
    file.path(
      project_root,
      "outputs/08_exploratory_analysis/pickup_area_coverage/tables/home_delivery_postcode_inventory.csv"
    ),
    check.names = FALSE
  )
  postcode_centroids <- read.csv(
    file.path(
      project_root,
      "outputs/08_exploratory_analysis/pickup_area_coverage/tables/home_delivery_postcode_centroids_kartverket.csv"
    ),
    check.names = FALSE
  )
  postcode_polygon_audit <- read.csv(
    file.path(
      project_root,
      "outputs/08_exploratory_analysis/pickup_area_coverage/tables/home_delivery_postcode_polygon_geography_audit.csv"
    ),
    check.names = FALSE
  )

  expect_true(all(file.exists(file.path(project_root, expected_outputs))))
  expect_equal(nrow(coverage$pickup_sites), 10)
  expect_true(all(c(250, 500, 1000, 1500, 2000, 3000) %in% coverage$coverage_table$catchment_radius_m))
  expect_true(all(c("all_10_pickup_points", "central_7_pickup_points") %in% coverage$coverage_table$pickup_point_group))
  expect_equal(
    unique(coverage$coverage_table$pickup_point_count[
      coverage$coverage_table$pickup_point_group == "all_10_pickup_points"
    ]),
    10
  )
  expect_equal(
    unique(coverage$coverage_table$pickup_point_count[
      coverage$coverage_table$pickup_point_group == "central_7_pickup_points"
    ]),
    7
  )
  expect_false(any(
    coverage$pickup_sites$pickup_point_name[coverage$pickup_sites$included_in_central_7] %in%
      excluded_from_central
  ))
  expect_true(all(coverage$coverage_table$deoverlapped_union_area_km2 <= coverage$coverage_table$gross_circular_area_km2))
  expect_equal(
    coverage$coverage_table$deoverlapped_union_area_km2[
      coverage$coverage_table$pickup_point_group == "all_10_pickup_points" &
      coverage$coverage_table$catchment_radius_m == 250
    ],
    coverage$coverage_table$gross_circular_area_km2[
      coverage$coverage_table$pickup_point_group == "all_10_pickup_points" &
      coverage$coverage_table$catchment_radius_m == 250
    ]
  )
  expect_gt(
    coverage$coverage_table$overlap_removed_km2[
      coverage$coverage_table$pickup_point_group == "all_10_pickup_points" &
      coverage$coverage_table$catchment_radius_m == 1000
    ],
    0
  )
  expect_equal(nrow(coverage$pairwise_distances), 45)
  expect_true(any(coverage$pairwise_distances$overlaps_at_1km_radius))
  expect_true(any(coverage$pairwise_distances$overlaps_at_3km_radius))
  expect_true(all(coverage$coverage_table$oslo_boundary_clip_status == "not_clipped_to_official_oslo_boundary"))
  expect_true(any(grepl("25 m by 25 m cells", coverage_notes, fixed = TRUE)))
  expect_true(any(grepl("Each covered cell is counted once", coverage_notes, fixed = TRUE)))
  expect_true(any(grepl("official Oslo boundary polygon", coverage_notes, fixed = TRUE)))
  expect_true(any(grepl("ccny_pickup_point_placement_optimization_notes.md", coverage_readme, fixed = TRUE)))
  expect_true(any(grepl("ccny_home_delivery_area_normalized_benchmark.csv", coverage_readme, fixed = TRUE)))
  expect_true(any(grepl("ccny_home_delivery_area_normalized_summary.csv", coverage_readme, fixed = TRUE)))
  expect_true(any(grepl("ccny_customer_pickup_vehicle_km_area_sensitivity.csv", coverage_readme, fixed = TRUE)))
  expect_true(any(grepl("ccny_customer_pickup_vehicle_km_area_sensitivity.png", coverage_readme, fixed = TRUE)))
  expect_true(any(grepl("ccny_pickup_point_route_audit.csv", coverage_readme, fixed = TRUE)))
  expect_true(any(grepl("catchment_average_distance_sensitivity", coverage_readme, fixed = TRUE)))
  expect_true(any(grepl("CCNY central-7 rows include only routes where all CCNY pickup stops are in the central 7", coverage_readme, fixed = TRUE)))
  expect_true(any(grepl("Mixed central/excluded CCNY routes are audited and not partially allocated", coverage_readme, fixed = TRUE)))
  expect_true(any(grepl("Customer pickup car-km is handled in a separate exploratory sensitivity table", coverage_readme, fixed = TRUE)))
  expect_true(any(grepl("above3_tail_sensitivity", coverage_readme, fixed = TRUE)))
  expect_true(any(grepl("not an emissions claim", coverage_readme, fixed = TRUE)))
  expect_true(any(grepl("km_per_delivery_per_km2", coverage_readme, fixed = TRUE)))
  expect_true(any(grepl("preferred cross-study comparison metric", coverage_readme, fixed = TRUE)))
  expect_true(any(grepl("travel time plus pickup mode", coverage_readme, fixed = TRUE)))
  expect_true(any(grepl("survey_pickup_radius_support_summary.csv", coverage_readme, fixed = TRUE)))
  expect_true(any(grepl("survey_pickup_time_mode_radius_support_notes.md", coverage_readme, fixed = TRUE)))
  expect_true(any(grepl("straight-line-equivalent radius categories", coverage_readme, fixed = TRUE)))
  expect_true(any(grepl("conservative/local catchment", coverage_readme, fixed = TRUE)))
  expect_true(any(grepl("not walking-network catchments", coverage_readme, fixed = TRUE)))
  expect_true(any(grepl("home_delivery_route_filtering_summary.csv", coverage_readme, fixed = TRUE)))
  expect_true(any(grepl("home_delivery_route_filtering_summary.png", coverage_readme, fixed = TRUE)))
  expect_true(any(grepl("home_delivery_pickup_catchment_route_classifications.csv", coverage_readme, fixed = TRUE)))
  expect_true(any(grepl("which home-delivery routes are inside the CCNY pickup catchment areas", coverage_readme, fixed = TRUE)))
  expect_true(any(grepl("Mixed inside/outside routes are shown as sensitivity/audit rows", coverage_readme, fixed = TRUE)))
  expect_true(any(grepl("ccny_home_delivery_area_normalized_benchmark_notes.md", coverage_readme, fixed = TRUE)))
  expect_true(any(grepl("ccny_area_benchmark_methodology_and_interpretation.md", coverage_readme, fixed = TRUE)))
  expect_true(any(grepl("ccny_home_delivery_area_efficiency_results_summary.md", coverage_readme, fixed = TRUE)))
  expect_true(any(grepl("OpenStreetMap", coverage_readme, fixed = TRUE)))
  expect_true(any(grepl("© OpenStreetMap contributors", coverage_readme, fixed = TRUE)))
  expect_true(any(grepl("cache/osm_tiles", coverage_readme, fixed = TRUE)))
  expect_true(all(file.info(file.path(project_root, expected_outputs))$size > 0))
  expect_true(any(grepl("gross area", optimization_notes, fixed = TRUE)))
  expect_true(any(grepl("de-overlapped union area", optimization_notes, fixed = TRUE)))
  expect_true(any(grepl("overlap removed", optimization_notes, fixed = TRUE)))
  expect_true(any(grepl("Maximal Covering Location Problem", optimization_notes, fixed = TRUE)))
  expect_true(any(grepl("p-median", optimization_notes, fixed = TRUE)))
  expect_true(any(grepl("p-center", optimization_notes, fixed = TRUE)))
  expect_true(any(grepl("capacity", optimization_notes, fixed = TRUE)))
  expect_true(any(grepl("Oslo boundary", optimization_notes, fixed = TRUE)))
  expect_true(any(grepl("walking-network distance", optimization_notes, fixed = TRUE)))
  expect_true(all(c("ccny", "home_delivery") %in% spatial_benchmark$delivery_mode))
  expect_true(all(c("all_10_pickup_points", "central_7_pickup_points") %in% spatial_benchmark$pickup_point_group))
  expect_true(all(c(1000, 3000) %in% spatial_benchmark$catchment_radius_m))
  expect_true(all(spatial_benchmark$area_unit_m2 == 30000))
  expect_true(all(c(
    "internal_precision_not_for_public_address_disclosure",
    "publishable_postcode_centroid_first_pass"
  ) %in% spatial_benchmark$geography_track))
  expect_equal(nrow(area_normalized_summary), 8)
  expect_true(all(c("CCNY", "Home delivery") %in% area_normalized_summary$delivery_mode))
  expect_true(all(c("All 10 pickup points", "Central 7 pickup points") %in% area_normalized_summary$pickup_point_group))
  expect_true(all(c(1000, 3000) %in% area_normalized_summary$catchment_radius_m))
  ccny_summary <- area_normalized_summary[area_normalized_summary$delivery_mode == "CCNY", , drop = FALSE]
  ccny_all_10_1km <- ccny_summary[
    ccny_summary$pickup_point_group == "All 10 pickup points" &
      ccny_summary$catchment_radius_m == 1000,
    ,
    drop = FALSE
  ]
  ccny_central_7_1km <- ccny_summary[
    ccny_summary$pickup_point_group == "Central 7 pickup points" &
      ccny_summary$catchment_radius_m == 1000,
    ,
    drop = FALSE
  ]
  expect_lt(ccny_central_7_1km$route_count, ccny_all_10_1km$route_count)
  expect_lt(ccny_central_7_1km$delivery_count, ccny_all_10_1km$delivery_count)
  expect_lt(ccny_central_7_1km$total_route_km, ccny_all_10_1km$total_route_km)
  expect_true(any(ccny_route_audit$route_classification == "mixed_central_7_and_excluded"))
  expect_true(any(
    ccny_route_audit$pickup_point_group == "central_7_pickup_points" &
      ccny_route_audit$route_classification == "mixed_central_7_and_excluded" &
      !ccny_route_audit$primary_comparison_inclusion
  ))
  expect_false(any(grepl("Address|CustomerName|ShipmentId|OrderId|latitude|longitude", names(ccny_route_audit), ignore.case = TRUE)))
  expect_true(all(c(
    "delivery_mode",
    "pickup_point_group",
    "catchment_radius_m",
    "route_count",
    "delivery_count",
    "deliveries_per_route",
    "total_route_km",
    "covered_area_km2",
    "km_per_delivery",
    "route_km_per_km2",
    "deliveries_per_km2",
    "km_per_delivery_per_km2",
    "route_km_per_30000m2",
    "deliveries_per_30000m2",
    "km_per_delivery_per_30000m2"
  ) %in% names(area_normalized_summary)))
  expect_equal(
    area_normalized_summary$deliveries_per_route,
    round(area_normalized_summary$delivery_count / area_normalized_summary$route_count, 6)
  )
  expect_false(any(grepl("Address|CustomerName|ShipmentId|OrderId|latitude|longitude", names(area_normalized_summary), ignore.case = TRUE)))
  summary_key <- paste(
    ifelse(area_normalized_summary$delivery_mode == "CCNY", "ccny", "home_delivery"),
    ifelse(area_normalized_summary$pickup_point_group == "All 10 pickup points", "all_10_pickup_points", "central_7_pickup_points"),
    area_normalized_summary$catchment_radius_m
  )
  benchmark_comparable <- spatial_benchmark[
    spatial_benchmark$operational_scope == "full_oslo_pilot_scope" &
      (
        spatial_benchmark$delivery_mode == "ccny" &
          spatial_benchmark$route_inclusion_rule %in% c(
            "observed_ccny_routes_all_10_pickup_points",
            "all_ccny_pickup_stops_in_central_7"
          ) |
          spatial_benchmark$delivery_mode == "home_delivery" &
            spatial_benchmark$route_inclusion_rule == "all_stops_inside_selected_catchment" &
            spatial_benchmark$geography_track == "publishable_postcode_centroid_first_pass"
      ),
    ,
    drop = FALSE
  ]
  benchmark_key <- paste(benchmark_comparable$delivery_mode, benchmark_comparable$pickup_point_group, benchmark_comparable$catchment_radius_m)
  expect_equal(area_normalized_summary$route_count[match(benchmark_key, summary_key)], benchmark_comparable$route_count)
  expect_equal(area_normalized_summary$delivery_count[match(benchmark_key, summary_key)], benchmark_comparable$delivery_count)
  expect_equal(area_normalized_summary$total_route_km[match(benchmark_key, summary_key)], benchmark_comparable$total_route_km)
  expect_equal(area_normalized_summary$route_km_per_km2[match(benchmark_key, summary_key)], benchmark_comparable$route_km_per_covered_km2)
  expect_equal(area_normalized_summary$deliveries_per_km2[match(benchmark_key, summary_key)], benchmark_comparable$deliveries_per_covered_km2)
  expect_equal(area_normalized_summary$km_per_delivery_per_km2[match(benchmark_key, summary_key)], benchmark_comparable$km_per_delivery_per_covered_km2)
  expect_gt(nrow(route_filtering_summary), 0)
  expect_true(all(c(
    "operational_scope",
    "pickup_point_group",
    "catchment_radius_m",
    "route_inclusion_rule",
    "route_count",
    "delivery_count",
    "distance_eligible_route_count",
    "distance_eligible_delivery_count",
    "total_route_km",
    "share_of_all_home_delivery_routes",
    "share_of_all_home_delivery_deliveries",
    "covered_area_km2",
    "route_km_per_30000m2",
    "deliveries_per_30000m2"
  ) %in% names(route_filtering_summary)))
  expect_true(all(c("all_10_pickup_points", "central_7_pickup_points") %in% route_filtering_summary$pickup_point_group))
  expect_true(all(c(1000, 3000) %in% route_filtering_summary$catchment_radius_m))
  expect_true(any(route_filtering_summary$route_inclusion_rule == "all_stops_inside_selected_catchment"))
  expect_true(any(route_filtering_summary$route_inclusion_rule == "some_stops_inside_selected_catchment"))
  expect_false(any(grepl("Address|CustomerName|ShipmentId|OrderId|latitude|longitude", names(route_filtering_summary), ignore.case = TRUE)))
  summary_primary <- route_filtering_summary[
    route_filtering_summary$route_inclusion_rule == "all_stops_inside_selected_catchment" &
      route_filtering_summary$geography_track == "publishable_postcode_centroid_first_pass",
    ,
    drop = FALSE
  ]
  benchmark_primary <- spatial_benchmark[
    spatial_benchmark$delivery_mode == "home_delivery" &
      spatial_benchmark$route_inclusion_rule == "all_stops_inside_selected_catchment" &
      spatial_benchmark$geography_track == "publishable_postcode_centroid_first_pass",
    ,
    drop = FALSE
  ]
  summary_key <- paste(summary_primary$operational_scope, summary_primary$pickup_point_group, summary_primary$catchment_radius_m)
  benchmark_key <- paste(benchmark_primary$operational_scope, benchmark_primary$pickup_point_group, benchmark_primary$catchment_radius_m)
  expect_equal(
    summary_primary$distance_eligible_route_count[match(benchmark_key, summary_key)],
    benchmark_primary$route_count
  )
  expect_equal(
    summary_primary$distance_eligible_delivery_count[match(benchmark_key, summary_key)],
    benchmark_primary$delivery_count
  )
  central_summary <- summary_primary[
    summary_primary$operational_scope == "full_oslo_pilot_scope" &
      summary_primary$pickup_point_group == "central_7_pickup_points" &
      summary_primary$catchment_radius_m == 3000,
    ,
    drop = FALSE
  ]
  expect_equal(central_summary$route_count - central_summary$distance_eligible_route_count, 19)
  expect_equal(central_summary$delivery_count - central_summary$distance_eligible_delivery_count, 63)
  primary_home <- spatial_benchmark[
    spatial_benchmark$delivery_mode == "home_delivery" &
      spatial_benchmark$route_inclusion_rule == "all_stops_inside_selected_catchment",
    ,
    drop = FALSE
  ]
  expect_true(all(primary_home$route_classification == "all_stops_inside_selected_catchment"))
  expect_true(any(home_route_audit$route_classification == "missing_or_ambiguous_stop_geography"))
  expect_gt(nrow(home_route_classifications), 0)
  expect_true("route_key" %in% names(home_route_classifications))
  expect_true(any(
    home_route_classifications$geography_track == "publishable_postcode_centroid_first_pass" &
      home_route_classifications$pickup_point_group == "central_7_pickup_points" &
      home_route_classifications$catchment_radius_m == 3000 &
      home_route_classifications$route_classification == "all_stops_inside_selected_catchment"
  ))
  expect_false(any(grepl("Address|CustomerName|ShipmentId|OrderId|coordinate|latitude|longitude", names(home_route_classifications), ignore.case = TRUE)))
  expect_true(any(home_route_audit$spatial_geography_status %in% c(
    "postcode_values_available_centroid_file_not_found",
    "ors_api_key_missing",
    "ors_postcode_geocoding_disabled",
    "broad_result_without_postcode",
    "kartverket_postcode_polygon_fetch_disabled",
    "postcode_polygon_not_returned_by_kartverket_wfs",
    "coordinate_input_loaded"
  )))
  expect_true(all(c(
    "internal_precision_not_for_public_address_disclosure",
    "publishable_postcode_centroid_first_pass"
  ) %in% geography_track_audit$geography_track))
  expect_true(nrow(postcode_inventory) > 0)
  expect_true(all(c("postcode", "route_count_with_postcode", "stop_proxy_count") %in% names(postcode_inventory)))
  expect_false(any(grepl("Address", names(postcode_inventory), ignore.case = TRUE)))
  expect_false(any(grepl("latitude|longitude", names(postcode_inventory), ignore.case = TRUE)))
  expect_true(any(geography_track_audit$coordinate_input_status %in% c(
    "postcode_values_available_centroid_file_not_found",
    "ors_api_key_missing",
    "ors_postcode_geocoding_disabled",
    "broad_result_without_postcode",
    "kartverket_postcode_polygon_fetch_disabled",
    "postcode_polygon_not_returned_by_kartverket_wfs",
    "coordinate_input_loaded"
  )))
  expect_true(all(c("postcode", "latitude", "longitude", "source", "centroid_method", "status") %in% names(postcode_centroids)))
  expect_true(all(c("postcode", "latitude", "longitude", "source", "centroid_method", "status") %in% names(postcode_polygon_audit)))
  expect_true(any(postcode_polygon_audit$status %in% c(
    "kartverket_postcode_polygon_fetch_disabled",
    "postcode_polygon_not_returned_by_kartverket_wfs",
    "cached_coordinate_available",
    "ok"
  )))
  expect_true(any(postcode_centroids$source == "kartverket_geonorge_postnummeromrader_wfs", na.rm = TRUE))
  expect_true(any(postcode_centroids$centroid_method == "official_postcode_polygon_centroid", na.rm = TRUE))
  if (any(!is.na(postcode_centroids$latitude) & !is.na(postcode_centroids$longitude))) {
    expect_true(any(!is.na(spatial_benchmark$delivery_count[spatial_benchmark$delivery_mode == "home_delivery"])))
  }
  expect_false(any(grepl("Address|CustomerName|ShipmentId|OrderId", names(postcode_centroids), ignore.case = TRUE)))
  expect_false(any(grepl("Address|CustomerName|ShipmentId|OrderId", names(postcode_polygon_audit), ignore.case = TRUE)))
  expect_true(any(grepl("privacy", spatial_benchmark_notes, ignore.case = TRUE)))
  expect_true(any(grepl("postcode centroids", spatial_benchmark_notes, fixed = TRUE)))
  expect_true(any(grepl("raw and feature data already contain home-delivery postcodes", spatial_benchmark_notes, fixed = TRUE)))
  expect_true(any(grepl("Kartverket/Geonorge", spatial_benchmark_notes, fixed = TRUE)))
  expect_true(any(grepl("Postnummerområder", spatial_benchmark_notes, fixed = TRUE)))
  expect_true(any(grepl("postcode polygon centroids", spatial_benchmark_notes, fixed = TRUE)))
  expect_true(any(grepl("edge-sensitive", spatial_benchmark_notes, fixed = TRUE)))
  expect_true(any(grepl("straight-line circles", spatial_benchmark_notes, fixed = TRUE)))
  expect_true(any(grepl("Oslo boundary", spatial_benchmark_notes, fixed = TRUE)))
  expect_true(any(grepl("30,000 m2", spatial_benchmark_notes, fixed = TRUE)))
  expect_true(any(grepl("Plain `km_per_delivery` is retained in the table", spatial_benchmark_notes, fixed = TRUE)))
  expect_true(any(grepl("route-only", spatial_benchmark_notes, fixed = TRUE)))
  expect_true(any(grepl("Customer pickup car-km", spatial_benchmark_notes, fixed = TRUE)))
  expect_true(any(grepl("above3_tail_sensitivity", spatial_benchmark_notes, fixed = TRUE)))
  expect_true(any(grepl("not a new 5 km catchment", spatial_benchmark_notes, fixed = TRUE)))
  expect_true(any(grepl("emissions estimates", spatial_benchmark_notes, fixed = TRUE)))
  expect_true(any(grepl("Data Sources Used", area_benchmark_interpretation_notes, fixed = TRUE)))
  expect_true(any(grepl("No generated benchmark output contains raw home addresses", area_benchmark_interpretation_notes, fixed = TRUE)))
  expect_true(any(grepl("Key Route-Only Values", area_benchmark_interpretation_notes, fixed = TRUE)))
  expect_true(any(grepl("Customer Pickup Car-Km Sensitivity", area_benchmark_interpretation_notes, fixed = TRUE)))
  expect_true(any(grepl("above_3km", area_benchmark_interpretation_notes, fixed = TRUE)))
  expect_true(any(grepl("not as a final net-impact or emissions claim", area_benchmark_interpretation_notes, fixed = TRUE)))
  expect_true(any(grepl("does not overturn the broad route-efficiency pattern", area_benchmark_interpretation_notes, fixed = TRUE)))
  expect_true(any(grepl("Raw Data To Final Values: Calculation Lineage", area_benchmark_interpretation_notes, fixed = TRUE)))
  expect_true(any(grepl("var101", area_benchmark_interpretation_notes, fixed = TRUE)))
  expect_true(any(grepl("var109", area_benchmark_interpretation_notes, fixed = TRUE)))
  expect_true(any(grepl("var86", area_benchmark_interpretation_notes, fixed = TRUE)))
  expect_true(any(grepl("var88", area_benchmark_interpretation_notes, fixed = TRUE)))
  expect_true(any(grepl("customer_travel_assumption_review.csv", area_benchmark_interpretation_notes, fixed = TRUE)))
  expect_true(any(grepl("customer_travel_assumption_decisions.csv", area_benchmark_interpretation_notes, fixed = TRUE)))
  expect_true(any(grepl("ccny_customer_pickup_vehicle_km_first_pass.csv", area_benchmark_interpretation_notes, fixed = TRUE)))
  expect_true(any(grepl("customer_pickup_car_trips", area_benchmark_interpretation_notes, fixed = TRUE)))
  expect_true(any(grepl("customer_pickup_car_km", area_benchmark_interpretation_notes, fixed = TRUE)))
  expect_true(any(grepl("effective_marginal_trip_factor", area_benchmark_interpretation_notes, fixed = TRUE)))
  expect_true(any(grepl("covered_area_km2", area_benchmark_interpretation_notes, fixed = TRUE)))
  expect_true(any(grepl("above3_tail_sensitivity", area_benchmark_interpretation_notes, fixed = TRUE)))
  expect_true(any(grepl("Worked Example: All 10 Pickup Points, 1 Km, Baseline", area_benchmark_interpretation_notes, fixed = TRUE)))
  expect_true(any(grepl("manual `1/3/6 km`", area_benchmark_interpretation_notes, fixed = TRUE)))
  expect_true(any(grepl("2/3 * catchment_radius", area_benchmark_interpretation_notes, fixed = TRUE)))
  expect_true(any(grepl("car_circuity_factor", area_benchmark_interpretation_notes, fixed = TRUE)))
  expect_true(any(grepl("1.8 km", area_benchmark_interpretation_notes, fixed = TRUE)))
  expect_true(any(grepl("5.4 km", area_benchmark_interpretation_notes, fixed = TRUE)))
  expect_true(any(grepl("deliveries per tour", area_efficiency_results_summary, fixed = TRUE)))
  expect_true(any(grepl("route km per km2", area_efficiency_results_summary, fixed = TRUE)))
  expect_true(any(grepl("km per delivery", area_efficiency_results_summary, fixed = TRUE)))
  expect_true(any(grepl("all 10 pickup points", area_efficiency_results_summary, fixed = TRUE)))
  expect_true(any(grepl("central 7 pickup points", area_efficiency_results_summary, fixed = TRUE)))
  expect_true(any(grepl("1 km", area_efficiency_results_summary, fixed = TRUE)))
  expect_true(any(grepl("3 km", area_efficiency_results_summary, fixed = TRUE)))
  expect_true(any(grepl("postcode centroids", area_efficiency_results_summary, fixed = TRUE)))
  expect_true(any(grepl("straight-line catchments", area_efficiency_results_summary, fixed = TRUE)))
  expect_true(any(grepl("not emissions", area_efficiency_results_summary, fixed = TRUE)))
  expect_false(any(grepl("Address", names(spatial_benchmark), ignore.case = TRUE)))
  expect_false(any(grepl("latitude|longitude", names(spatial_benchmark), ignore.case = TRUE)))
  expect_false(any(grepl("Address", names(home_route_audit), ignore.case = TRUE)))
  expect_false(any(grepl("latitude|longitude", names(home_route_audit), ignore.case = TRUE)))
  expect_gt(nrow(customer_car_sensitivity), 0)
  expect_equal(nrow(customer_car_sensitivity), 24)
  expect_true(all(c("all_10_pickup_points", "central_7_pickup_points") %in% customer_car_sensitivity$pickup_point_group))
  expect_true(all(c(1000, 3000) %in% customer_car_sensitivity$catchment_radius_m))
  expect_true(all(c(
    "route_only",
    "low",
    "baseline",
    "catchment_average_distance_sensitivity",
    "high",
    "above3_tail_sensitivity"
  ) %in% customer_car_sensitivity$customer_car_scenario))
  expect_true(all(c(
    "completed_delivery_count",
    "unique_order_count",
    "total_vehicle_km_per_completed_delivery",
    "total_vehicle_km_per_unique_order",
    "customer_pickup_car_km_per_unique_order",
    "total_vehicle_km_per_km2",
    "total_vehicle_km_per_30000m2"
  ) %in% names(customer_car_sensitivity)))
  sensitivity_key <- paste(
    customer_car_sensitivity$pickup_point_group,
    customer_car_sensitivity$catchment_radius_m,
    customer_car_sensitivity$customer_car_scenario
  )
  route_only_key <- paste("all_10_pickup_points", 1000, "route_only")
  baseline_key <- paste("all_10_pickup_points", 1000, "baseline")
  catchment_1km_key <- paste("all_10_pickup_points", 1000, "catchment_average_distance_sensitivity")
  catchment_3km_key <- paste("all_10_pickup_points", 3000, "catchment_average_distance_sensitivity")
  central_catchment_1km_key <- paste("central_7_pickup_points", 1000, "catchment_average_distance_sensitivity")
  central_catchment_3km_key <- paste("central_7_pickup_points", 3000, "catchment_average_distance_sensitivity")
  above3_key <- paste("all_10_pickup_points", 1000, "above3_tail_sensitivity")
  central_route_only_key <- paste("central_7_pickup_points", 1000, "route_only")
  expect_gt(
    customer_car_sensitivity$total_vehicle_km[match(baseline_key, sensitivity_key)],
    customer_car_sensitivity$total_vehicle_km[match(route_only_key, sensitivity_key)]
  )
  expect_gt(
    customer_car_sensitivity$total_vehicle_km[match(above3_key, sensitivity_key)],
    customer_car_sensitivity$total_vehicle_km[match(route_only_key, sensitivity_key)]
  )
  expect_false(any(is.na(match(
    c(catchment_1km_key, catchment_3km_key, central_catchment_1km_key, central_catchment_3km_key),
    sensitivity_key
  ))))
  expect_equal(
    customer_car_sensitivity$customer_pickup_car_roundtrip_km[match(catchment_1km_key, sensitivity_key)],
    1.8
  )
  expect_equal(
    customer_car_sensitivity$customer_pickup_car_roundtrip_km[match(catchment_3km_key, sensitivity_key)],
    5.4
  )
  expect_equal(
    customer_car_sensitivity$customer_pickup_car_roundtrip_km[match(central_catchment_1km_key, sensitivity_key)],
    1.8
  )
  expect_equal(
    customer_car_sensitivity$customer_pickup_car_roundtrip_km[match(central_catchment_3km_key, sensitivity_key)],
    5.4
  )
  expect_gt(
    customer_car_sensitivity$total_vehicle_km[match(catchment_1km_key, sensitivity_key)],
    customer_car_sensitivity$total_vehicle_km[match(route_only_key, sensitivity_key)]
  )
  expect_equal(
    customer_car_sensitivity$route_count[match(central_route_only_key, sensitivity_key)],
    ccny_central_7_1km$route_count
  )
  expect_equal(
    customer_car_sensitivity$completed_delivery_count[match(central_route_only_key, sensitivity_key)],
    ccny_central_7_1km$delivery_count
  )
  expect_true(any(customer_car_sensitivity$above3_car_respondent_count > 0))
  expect_true(all(!customer_car_sensitivity$ready_for_emissions_claim))
  expect_false(any(grepl("Address|CustomerName|ShipmentId|OrderId|latitude|longitude", names(customer_car_sensitivity), ignore.case = TRUE)))
})
