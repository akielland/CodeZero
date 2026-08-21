pickup_area_coverage_estimates <- function(analysis_tables = NULL,
                                           customer_behavior = NULL,
                                           config = codezero_config(),
                                           radii_m = c(250, 500, 1000, 1500, 2000, 3000),
                                           grid_cell_size_m = 25) {
  ensure_codezero_output_stage(config, "analysis_ready", subdirs = c("data", "audit", "docs"))
  ensure_codezero_output_stage(config, "exploratory_analysis", subdirs = c("tables", "figures", "docs"))

  analysis_ready_data_dir <- codezero_analysis_ready_topic_dir(config, "data", "pickup_area_coverage")
  analysis_ready_docs_dir <- codezero_analysis_ready_topic_dir(config, "docs", "pickup_area_coverage")
  coverage_dir <- file.path(codezero_output_stage_dir(config, "exploratory_analysis"), "pickup_area_coverage")
  tables_dir <- file.path(coverage_dir, "tables")
  audit_dir <- file.path(coverage_dir, "audit")
  figures_dir <- file.path(coverage_dir, "figures")
  docs_dir <- file.path(coverage_dir, "docs")
  dir.create(tables_dir, recursive = TRUE, showWarnings = FALSE)
  dir.create(audit_dir, recursive = TRUE, showWarnings = FALSE)
  dir.create(figures_dir, recursive = TRUE, showWarnings = FALSE)
  dir.create(docs_dir, recursive = TRUE, showWarnings = FALSE)

  pickup_context <- load_pickup_area_context(analysis_tables, customer_behavior, config)
  pickup_sites <- build_pickup_area_site_coordinates(pickup_context)
  projected_sites <- project_pickup_area_sites(pickup_sites)
  coverage_table <- build_pickup_area_coverage_table(projected_sites, radii_m, grid_cell_size_m)
  pairwise_distances <- build_pickup_area_pairwise_distances(projected_sites)
  operational_routes <- load_pickup_area_operational_route_inputs(config)
  home_delivery_postcode_stops <- build_pickup_area_route_postcode_stops(
    operational_routes$route_effort_by_mode[operational_routes$route_effort_by_mode$delivery_mode == "home_delivery", , drop = FALSE]
  )
  home_delivery_postcode_inventory <- build_pickup_area_home_delivery_postcode_inventory(home_delivery_postcode_stops)
  postcode_centroid_outputs <- build_pickup_area_home_delivery_postcode_centroid_outputs(
    config = config,
    postcode_inventory = home_delivery_postcode_inventory,
    projected_sites = projected_sites,
    tables_dir = tables_dir
  )
  write.csv(
    postcode_centroid_outputs$centroids,
    postcode_centroid_outputs$centroid_path,
    row.names = FALSE
  )
  write.csv(
    postcode_centroid_outputs$audit,
    postcode_centroid_outputs$audit_path,
    row.names = FALSE
  )
  home_spatial_inputs <- load_pickup_area_home_delivery_spatial_inputs(
    config,
    generated_postcode_centroid_path = postcode_centroid_outputs$centroid_path
  )
  spatial_benchmark <- build_pickup_area_spatial_efficiency_benchmark(
    projected_sites = projected_sites,
    coverage_table = coverage_table,
    operational_routes = operational_routes,
    home_spatial_inputs = home_spatial_inputs,
    home_delivery_postcode_stops = home_delivery_postcode_stops,
    home_delivery_postcode_inventory = home_delivery_postcode_inventory,
    home_delivery_shipments = if (
      !is.null(analysis_tables) && !is.null(analysis_tables$ikea_delivery_shipments)
    ) {
      analysis_tables$ikea_delivery_shipments
    } else {
      NULL
    },
    benchmark_radii_m = c(1000, 3000),
    area_unit_m2 = 30000
  )
  home_delivery_route_filtering_summary <- build_pickup_area_home_delivery_route_filtering_summary(
    benchmark_table = spatial_benchmark$benchmark_table,
    operational_routes = operational_routes,
    distance_outlier_summary = spatial_benchmark$home_delivery_distance_outlier_summary,
    area_unit_m2 = 30000
  )
  area_normalized_summary <- build_pickup_area_ccny_home_delivery_area_normalized_summary(
    spatial_benchmark$benchmark_table
  )
  ccny_customer_pickup_vehicle_km_area_sensitivity <- build_pickup_area_ccny_customer_pickup_vehicle_km_area_sensitivity(
    coverage_table = coverage_table,
    operational_routes = operational_routes,
    customer_behavior = customer_behavior,
    config = config,
    benchmark_radii_m = c(1000, 3000),
    area_unit_m2 = 30000
  )
  coverage_notes <- build_pickup_area_coverage_notes(coverage_table, pairwise_distances)
  spatial_benchmark_notes <- build_pickup_area_spatial_benchmark_notes(spatial_benchmark)
  area_benchmark_interpretation_notes <- build_pickup_area_benchmark_interpretation_notes(
    area_normalized_summary = area_normalized_summary,
    customer_car_sensitivity = ccny_customer_pickup_vehicle_km_area_sensitivity,
    ccny_route_audit = spatial_benchmark$ccny_pickup_point_route_audit
  )
  area_efficiency_results_summary <- build_pickup_area_efficiency_results_summary(area_normalized_summary)
  placement_optimization_notes <- build_pickup_point_placement_optimization_notes()
  coverage_figure <- build_pickup_area_coverage_figure(coverage_table, figures_dir)
  spatial_benchmark_figure <- build_pickup_area_spatial_benchmark_figure(
    spatial_benchmark$benchmark_table,
    figures_dir
  )
  ccny_customer_pickup_vehicle_km_area_sensitivity_figure <- build_pickup_area_ccny_customer_pickup_vehicle_km_area_sensitivity_figure(
    ccny_customer_pickup_vehicle_km_area_sensitivity,
    figures_dir
  )
  home_delivery_route_filtering_figure <- build_pickup_area_home_delivery_route_filtering_figure(
    home_delivery_route_filtering_summary,
    figures_dir
  )
  coverage_maps <- build_pickup_area_coverage_maps(
    projected_sites,
    radii_m = c(1000, 3000),
    grid_cell_size_m = grid_cell_size_m,
    figures_dir = figures_dir
  )

  write.csv(
    projected_sites,
    file.path(analysis_ready_data_dir, "ccny_pickup_points_with_coordinates.csv"),
    row.names = FALSE
  )
  osm_coverage_maps <- build_pickup_area_osm_coverage_maps(
    config = config,
    figures_dir = figures_dir,
    cache_dir = file.path(coverage_dir, "cache", "osm_tiles")
  )
  write.csv(
    coverage_table,
    file.path(tables_dir, "ccny_pickup_area_coverage.csv"),
    row.names = FALSE
  )
  write.csv(
    pairwise_distances,
    file.path(tables_dir, "ccny_pickup_area_pairwise_distances.csv"),
    row.names = FALSE
  )
  write.csv(
    spatial_benchmark$benchmark_table,
    file.path(tables_dir, "ccny_home_delivery_area_normalized_benchmark.csv"),
    row.names = FALSE
  )
  write.csv(
    area_normalized_summary,
    file.path(tables_dir, "ccny_home_delivery_area_normalized_summary.csv"),
    row.names = FALSE
  )
  write.csv(
    ccny_customer_pickup_vehicle_km_area_sensitivity,
    file.path(tables_dir, "ccny_customer_pickup_vehicle_km_area_sensitivity.csv"),
    row.names = FALSE
  )
  write.csv(
    home_delivery_route_filtering_summary,
    file.path(tables_dir, "home_delivery_route_filtering_summary.csv"),
    row.names = FALSE
  )
  write.csv(
    spatial_benchmark$ccny_pickup_point_route_audit,
    file.path(tables_dir, "ccny_pickup_point_route_audit.csv"),
    row.names = FALSE
  )
  write.csv(
    spatial_benchmark$home_delivery_route_spatial_audit,
    file.path(tables_dir, "home_delivery_pickup_catchment_route_audit.csv"),
    row.names = FALSE
  )
  write.csv(
    spatial_benchmark$home_delivery_route_classifications,
    file.path(tables_dir, "home_delivery_pickup_catchment_route_classifications.csv"),
    row.names = FALSE
  )
  write.csv(
    spatial_benchmark$home_delivery_distance_outlier_audit,
    file.path(audit_dir, "home_delivery_distance_outlier_audit_central7_3km.csv"),
    row.names = FALSE
  )
  write.csv(
    spatial_benchmark$home_delivery_distance_outlier_audit,
    file.path(audit_dir, "home_delivery_distance_exclusion_review_central7_3km.csv"),
    row.names = FALSE
  )
  write.csv(
    spatial_benchmark$home_delivery_distance_outlier_summary,
    file.path(audit_dir, "home_delivery_distance_outlier_summary_central7_3km.csv"),
    row.names = FALSE
  )
  writeLines(
    spatial_benchmark$home_delivery_distance_exclusion_audit_note,
    file.path(audit_dir, "home_delivery_distance_exclusion_audit_note_central7_3km.md")
  )
  write.csv(
    spatial_benchmark$home_delivery_geography_track_audit,
    file.path(tables_dir, "home_delivery_geography_track_audit.csv"),
    row.names = FALSE
  )
  write.csv(
    spatial_benchmark$home_delivery_postcode_inventory,
    file.path(tables_dir, "home_delivery_postcode_inventory.csv"),
    row.names = FALSE
  )
  write.csv(
    postcode_centroid_outputs$centroids,
    file.path(tables_dir, "home_delivery_postcode_centroids_kartverket.csv"),
    row.names = FALSE
  )
  write.csv(
    postcode_centroid_outputs$audit,
    file.path(tables_dir, "home_delivery_postcode_polygon_geography_audit.csv"),
    row.names = FALSE
  )
  writeLines(
    coverage_notes,
    file.path(docs_dir, "ccny_pickup_area_coverage_notes.md")
  )
  writeLines(
    spatial_benchmark_notes,
    file.path(docs_dir, "ccny_home_delivery_area_normalized_benchmark_notes.md")
  )
  writeLines(
    area_benchmark_interpretation_notes,
    file.path(docs_dir, "ccny_area_benchmark_methodology_and_interpretation.md")
  )
  writeLines(
    area_efficiency_results_summary,
    file.path(docs_dir, "ccny_home_delivery_area_efficiency_results_summary.md")
  )
  writeLines(
    placement_optimization_notes,
    file.path(docs_dir, "ccny_pickup_point_placement_optimization_notes.md")
  )
  writeLines(
    c(
      "# CCNY Pickup Area Coverage",
      "",
      "The analysis-ready site table stores parsed latitude/longitude and local projected metre coordinates used by the first-pass circular catchment estimate.",
      "",
      "- `outputs/07_analysis_ready/data/pickup_area_coverage/ccny_pickup_points_with_coordinates.csv`: one row per CCNY pickup point.",
      "- `outputs/08_exploratory_analysis/pickup_area_coverage/tables/ccny_pickup_area_coverage.csv`: gross and de-overlapped circular catchment areas.",
      "- `outputs/08_exploratory_analysis/pickup_area_coverage/tables/ccny_pickup_area_pairwise_distances.csv`: pairwise straight-line distances between pickup points.",
      "- `outputs/08_exploratory_analysis/pickup_area_coverage/tables/ccny_home_delivery_area_normalized_benchmark.csv`: CCNY and home-delivery distance/delivery/area benchmark table.",
      "- `outputs/08_exploratory_analysis/pickup_area_coverage/tables/ccny_home_delivery_area_normalized_summary.csv`: stakeholder-ready 8-row summary of CCNY versus filtered home delivery at 1 km and 3 km.",
      "- `outputs/08_exploratory_analysis/pickup_area_coverage/tables/ccny_customer_pickup_vehicle_km_area_sensitivity.csv`: exploratory CCNY route-plus-customer-pickup-car-km sensitivity table; the route-only benchmark is unchanged.",
      "- `outputs/08_exploratory_analysis/pickup_area_coverage/tables/ccny_pickup_point_route_audit.csv`: audit of CCNY route inclusion by pickup-point group, including central-only, mixed, and excluded pickup-point routes.",
      "- `outputs/08_exploratory_analysis/pickup_area_coverage/tables/home_delivery_route_filtering_summary.csv`: simple summary of home-delivery routes inside the CCNY pickup catchment areas.",
      "- `outputs/08_exploratory_analysis/pickup_area_coverage/tables/home_delivery_pickup_catchment_route_audit.csv`: home-delivery route counts by pickup-catchment spatial classification.",
      "- `outputs/08_exploratory_analysis/pickup_area_coverage/tables/home_delivery_pickup_catchment_route_classifications.csv`: route-level home-delivery pickup-catchment classification without addresses or coordinates.",
      "- `outputs/08_exploratory_analysis/pickup_area_coverage/audit/home_delivery_distance_outlier_audit_central7_3km.csv`: privacy-safe review of high and excluded recorded home-delivery distances in the central-7 / 3 km all-stops-inside scope.",
      "- `outputs/08_exploratory_analysis/pickup_area_coverage/audit/home_delivery_distance_exclusion_review_central7_3km.csv`: canonical 19-route decision dataset with statistical and operational evidence, uncertainty, treatment, and reinstatement conditions.",
      "- `outputs/08_exploratory_analysis/pickup_area_coverage/audit/home_delivery_distance_outlier_summary_central7_3km.csv`: area-specific distribution, fences, tail gap, and exclusion totals.",
      "- `outputs/08_exploratory_analysis/pickup_area_coverage/audit/home_delivery_distance_exclusion_audit_note_central7_3km.md`: decision record explaining why the 19 reviewed routes are temporarily excluded, what remains uncertain, and how a route can be reinstated.",
      "- `outputs/08_exploratory_analysis/pickup_area_coverage/tables/home_delivery_geography_track_audit.csv`: availability audit for internal exact-coordinate and publishable postcode-centroid geography tracks.",
      "- `outputs/08_exploratory_analysis/pickup_area_coverage/tables/home_delivery_postcode_inventory.csv`: non-address inventory of home-delivery postcodes available for centroid matching.",
      "- `outputs/08_exploratory_analysis/pickup_area_coverage/tables/home_delivery_postcode_centroids_kartverket.csv`: official Kartverket/Geonorge postcode-polygon centroid cache; no home addresses.",
      "- `outputs/08_exploratory_analysis/pickup_area_coverage/tables/home_delivery_postcode_polygon_geography_audit.csv`: audit for postcode-polygon centroid matching and missing postcodes.",
      "- `outputs/08_exploratory_analysis/pickup_area_coverage/figures/ccny_home_delivery_area_normalized_benchmark.png`: area-normalized benchmark figure for route km, deliveries, and km per delivery per 30,000 m2.",
      "- `outputs/08_exploratory_analysis/pickup_area_coverage/figures/ccny_customer_pickup_vehicle_km_area_sensitivity.png`: exploratory figure comparing route-only CCNY km with route-plus-customer-pickup-car-km sensitivity scenarios.",
      "- `outputs/08_exploratory_analysis/pickup_area_coverage/figures/home_delivery_route_filtering_summary.png`: simple stakeholder figure showing home-delivery route and delivery counts inside each CCNY catchment area.",
      "- `outputs/08_exploratory_analysis/pickup_area_coverage/figures/ccny_pickup_area_map_1km.png`: primary 1 km coverage map.",
      "- `outputs/08_exploratory_analysis/pickup_area_coverage/figures/ccny_pickup_area_map_3km.png`: 3 km sensitivity coverage map.",
      "- `outputs/08_exploratory_analysis/pickup_area_coverage/figures/ccny_pickup_area_osm_map_all_10_1km.png`: stakeholder map with OpenStreetMap basemap, all 10 pickup points, 1 km radius.",
      "- `outputs/08_exploratory_analysis/pickup_area_coverage/figures/ccny_pickup_area_osm_map_all_10_3km.png`: stakeholder map with OpenStreetMap basemap, all 10 pickup points, 3 km radius.",
      "- `outputs/08_exploratory_analysis/pickup_area_coverage/figures/ccny_pickup_area_osm_map_central_7_1km.png`: stakeholder map with OpenStreetMap basemap, central 7 pickup points, 1 km radius.",
      "- `outputs/08_exploratory_analysis/pickup_area_coverage/figures/ccny_pickup_area_osm_map_central_7_3km.png`: stakeholder map with OpenStreetMap basemap, central 7 pickup points, 3 km radius.",
      "- `outputs/08_exploratory_analysis/pickup_area_coverage/docs/ccny_pickup_area_coverage_notes.md`: interpretation caveats and next steps.",
      "- `outputs/08_exploratory_analysis/pickup_area_coverage/docs/ccny_home_delivery_area_normalized_benchmark_notes.md`: methodology note for the CCNY/home-delivery distance, delivery, and area benchmark.",
      "- `outputs/08_exploratory_analysis/pickup_area_coverage/docs/ccny_area_benchmark_methodology_and_interpretation.md`: plain-language explanation of data sources, assumptions, values, and cautious conclusions for the area-normalized benchmark and customer pickup car-km sensitivity.",
      "- `outputs/08_exploratory_analysis/pickup_area_coverage/docs/ccny_home_delivery_area_efficiency_results_summary.md`: stakeholder-readable results summary for route-only CCNY versus filtered home delivery efficiency by area definition.",
      "- `outputs/08_exploratory_analysis/pickup_area_coverage/docs/ccny_pickup_point_placement_optimization_notes.md`: methodology note for interpreting overlap metrics and planning future pickup-point placement optimization.",
      "",
      "The area-normalized benchmark uses de-overlapped pickup catchment area as the shared area denominator. Home-delivery catchment filtering uses two privacy-aware geography tracks when local inputs are available: internal exact/geocoded stop coordinates and publishable postcode centroids. No generated benchmark output contains raw home addresses or exact home coordinates.",
      "",
      "The 8-row area-normalized summary is the simplest comparison table for stakeholders. CCNY all-10 rows use all observed CCNY routes, while CCNY central-7 rows include only routes where all CCNY pickup stops are in the central 7 pickup-point group. Mixed central/excluded CCNY routes are audited and not partially allocated. Home-delivery rows change because routes are filtered to the selected catchment area before calculating the benchmark.",
      "",
      "The route-only area-normalized summary is not replaced by customer travel assumptions. Customer pickup car-km is handled in a separate exploratory sensitivity table. That table keeps the existing low/baseline/high customer car assumptions, adds a `catchment_average_distance_sensitivity` row derived from the selected 1 km or 3 km radius, and includes an `above3_tail_sensitivity` row based on survey car-mode responses classified as `above_3km`. It is vehicle-km arithmetic only, not an emissions claim.",
      "",
      "`km_per_delivery_per_km2` is the preferred cross-study comparison metric for km/delivery/area because km2 is a standard area unit. The 30,000 m2 columns are retained as a local readability scale, but compound values per 30,000 m2 can be very small.",
      "",
      "The simple route-filtering summary answers: which home-delivery routes are inside the CCNY pickup catchment areas? Postcode centroids are approximate, not exact home addresses. Mixed inside/outside routes are shown as sensitivity/audit rows and are not used in the primary comparison.",
      "",
      "The customer survey supports the 1 km versus 3 km interpretation through travel time plus pickup mode, not direct distance in kilometers. See `outputs/08_exploratory_analysis/customer_behavior/tables/survey_pickup_radius_support_summary.csv`, `survey_pickup_time_mode_radius_support.csv`, and `outputs/08_exploratory_analysis/customer_behavior/docs/survey_pickup_time_mode_radius_support_notes.md`. These mode-plus-time estimates are adjusted with first-pass city-circuity factors to produce straight-line-equivalent radius categories. They support 1 km as a conservative/local catchment and 3 km as an extended-access sensitivity; they are not exact customer distances and not walking-network catchments.",
      "",
      "If neither geography input is available, the benchmark still writes CCNY rows and an explicit home-delivery geography audit showing that home-delivery area-normalized rows are pending rather than estimated from fabricated coordinates.",
      "",
      "Home-delivery raw and feature tables already contain postcodes. The publishable benchmark needs a postcode-to-coordinate centroid lookup before those postcodes can be tested against the pickup catchment circles.",
      "",
      "Optional local geography inputs:",
      "",
      "- `data/raw/private_home_delivery_stop_coordinates.csv`: internal-only exact/geocoded delivery-stop coordinates. Expected columns include route key or route slug plus latitude and longitude.",
      "- `data/raw/oslo_postcode_centroids.csv` or `data/metadata/oslo_postcode_centroids.csv`: publishable postcode centroid file. Expected columns include postcode plus latitude and longitude.",
      "",
      "When no manual postcode-centroid file exists, the pipeline can generate `home_delivery_postcode_centroids_kartverket.csv` from official Kartverket/Geonorge `Postnummerområder` polygons. It uses only the non-address postcode inventory, computes one polygon centroid per matched postcode, and caches results to avoid repeated WFS requests.",
      "",
      "Kartverket/Geonorge polygon centroids are approximate postcode representative points, not exact delivery-stop coordinates. Postbox-only postcodes or postcodes not returned by the polygon service are audited and not silently fabricated.",
      "",
      "OpenStreetMap stakeholder maps use cached raster tiles under `outputs/08_exploratory_analysis/pickup_area_coverage/cache/osm_tiles/` and include visible `© OpenStreetMap contributors` attribution.",
      "",
      "These outputs are not clipped to an official Oslo municipality boundary and should be treated as exploratory."
    ),
    file.path(analysis_ready_docs_dir, "README.md")
  )

  list(
    claim_family = "pickup_area_coverage",
    purpose = "First-pass estimate of the geographic area covered by CCNY pickup-point catchments in Oslo.",
    pickup_sites = projected_sites,
    coverage_table = coverage_table,
    pairwise_distances = pairwise_distances,
    area_normalized_benchmark = spatial_benchmark$benchmark_table,
    area_normalized_summary = area_normalized_summary,
    ccny_customer_pickup_vehicle_km_area_sensitivity = ccny_customer_pickup_vehicle_km_area_sensitivity,
    ccny_pickup_point_route_audit = spatial_benchmark$ccny_pickup_point_route_audit,
    home_delivery_route_filtering_summary = home_delivery_route_filtering_summary,
    home_delivery_route_spatial_audit = spatial_benchmark$home_delivery_route_spatial_audit,
    home_delivery_route_classifications = spatial_benchmark$home_delivery_route_classifications,
    home_delivery_distance_outlier_audit = spatial_benchmark$home_delivery_distance_outlier_audit,
    home_delivery_distance_outlier_summary = spatial_benchmark$home_delivery_distance_outlier_summary,
    home_delivery_distance_exclusion_audit_note = spatial_benchmark$home_delivery_distance_exclusion_audit_note,
    home_delivery_geography_track_audit = spatial_benchmark$home_delivery_geography_track_audit,
    home_delivery_postcode_inventory = spatial_benchmark$home_delivery_postcode_inventory,
    home_delivery_postcode_centroids = postcode_centroid_outputs$centroids,
    home_delivery_postcode_polygon_geography_audit = postcode_centroid_outputs$audit,
    coverage_notes = coverage_notes,
    spatial_benchmark_notes = spatial_benchmark_notes,
    area_benchmark_interpretation_notes = area_benchmark_interpretation_notes,
    area_efficiency_results_summary = area_efficiency_results_summary,
    placement_optimization_notes = placement_optimization_notes,
    coverage_figure = coverage_figure,
    spatial_benchmark_figure = spatial_benchmark_figure,
    ccny_customer_pickup_vehicle_km_area_sensitivity_figure = ccny_customer_pickup_vehicle_km_area_sensitivity_figure,
    home_delivery_route_filtering_figure = home_delivery_route_filtering_figure,
    coverage_maps = coverage_maps,
    osm_coverage_maps = osm_coverage_maps,
    output_dir = coverage_dir
  )
}

load_pickup_area_context <- function(analysis_tables, customer_behavior, config) {
  if (!is.null(analysis_tables) && !is.null(analysis_tables$clean_survey$pickup_context_clean)) {
    return(analysis_tables$clean_survey$pickup_context_clean)
  }
  path <- file.path(codezero_output_stage_dir(config, "cleaned_data", "data"), "pickup_context_clean.csv")
  if (!file.exists(path)) {
    stop("Missing cleaned pickup context table: ", path, call. = FALSE)
  }
  read.csv(path, check.names = FALSE)
}

build_pickup_area_site_coordinates <- function(pickup_context) {
  required_columns <- c("site_id", "name", "coordinates")
  missing_columns <- setdiff(required_columns, names(pickup_context))
  if (length(missing_columns) > 0) {
    stop("Pickup context is missing required columns: ", paste(missing_columns, collapse = ", "), call. = FALSE)
  }

  parsed <- t(parse_pickup_area_coordinates(pickup_context$coordinates))
  sites <- data.frame(
    site_id = pickup_context$site_id,
    pickup_point_name = trimws(pickup_context$name),
    latitude = parsed[, "latitude"],
    longitude = parsed[, "longitude"],
    coordinate_source = "pickup_context_clean",
    stringsAsFactors = FALSE
  )
  excluded_from_central <- pickup_area_central_excluded_names()
  sites$central_7_role <- ifelse(
    sites$pickup_point_name %in% excluded_from_central,
    "excluded_from_central_7",
    "central_7_pickup_point"
  )
  sites$included_in_central_7 <- sites$central_7_role == "central_7_pickup_point"
  optional_columns <- intersect(
    c("population_within_250m", "population_within_1km", "dist_to_closest_PT", "dist_to_closest_pt_m", "parking_availability"),
    names(pickup_context)
  )
  if (length(optional_columns) > 0) {
    sites <- cbind(sites, pickup_context[, optional_columns, drop = FALSE])
  }
  sites
}

parse_pickup_area_coordinates <- function(coordinates) {
  vapply(coordinates, parse_single_pickup_area_coordinate, numeric(2))
}

parse_single_pickup_area_coordinate <- function(coordinate) {
  coordinate <- trimws(as.character(coordinate))
  if (is.na(coordinate) || coordinate == "") {
    return(c(latitude = NA_real_, longitude = NA_real_))
  }
  if (grepl(",", coordinate, fixed = TRUE) && !grepl("°", coordinate, fixed = TRUE)) {
    parts <- as.numeric(trimws(strsplit(coordinate, ",", fixed = TRUE)[[1]]))
    return(c(latitude = parts[[1]], longitude = parts[[2]]))
  }

  matches <- gregexpr("([0-9]+)°([0-9]+)'([0-9.]+)\"([NSEW])", coordinate, perl = TRUE)
  pieces <- regmatches(coordinate, matches)[[1]]
  if (length(pieces) != 2) {
    return(c(latitude = NA_real_, longitude = NA_real_))
  }
  parsed <- vapply(pieces, function(piece) {
    parts <- regmatches(piece, regexec("([0-9]+)°([0-9]+)'([0-9.]+)\"([NSEW])", piece, perl = TRUE))[[1]]
    value <- as.numeric(parts[[2]]) + as.numeric(parts[[3]]) / 60 + as.numeric(parts[[4]]) / 3600
    if (parts[[5]] %in% c("S", "W")) {
      value <- -value
    }
    value
  }, numeric(1))
  c(latitude = parsed[[1]], longitude = parsed[[2]])
}

project_pickup_area_sites <- function(sites) {
  if (any(is.na(sites$latitude) | is.na(sites$longitude))) {
    stop("Pickup site coordinates could not be parsed for all rows.", call. = FALSE)
  }
  earth_radius_m <- 6371000
  lat0 <- mean(sites$latitude)
  lon0 <- mean(sites$longitude)
  to_rad <- pi / 180
  sites$projection_origin_latitude <- lat0
  sites$projection_origin_longitude <- lon0
  sites$x_m <- earth_radius_m * (sites$longitude - lon0) * to_rad * cos(lat0 * to_rad)
  sites$y_m <- earth_radius_m * (sites$latitude - lat0) * to_rad
  sites$projection_method <- "local_equirectangular_oslo_origin"
  sites
}

build_pickup_area_coverage_table <- function(projected_sites, radii_m, grid_cell_size_m) {
  groups <- pickup_area_group_definitions(projected_sites)
  rows <- lapply(names(groups), function(group_name) {
    group_sites <- groups[[group_name]]
    group_table <- build_pickup_area_coverage_table_for_group(group_sites, radii_m, grid_cell_size_m)
    group_table$pickup_point_group <- group_name
    group_table$pickup_point_group_definition <- pickup_area_group_definition_label(group_name)
    group_table
  })
  dplyr::bind_rows(rows) |>
    dplyr::select(
      pickup_point_group,
      pickup_point_group_definition,
      dplyr::everything()
    )
}

build_pickup_area_coverage_table_for_group <- function(projected_sites, radii_m, grid_cell_size_m) {
  radii_m <- sort(unique(as.numeric(radii_m)))
  if (any(is.na(radii_m)) || any(radii_m <= 0)) {
    stop("`radii_m` must contain positive numeric radii.", call. = FALSE)
  }
  if (!is.numeric(grid_cell_size_m) || length(grid_cell_size_m) != 1 || is.na(grid_cell_size_m) || grid_cell_size_m <= 0) {
    stop("`grid_cell_size_m` must be a positive numeric scalar.", call. = FALSE)
  }

  max_radius <- max(radii_m)
  x_seq <- seq(
    floor((min(projected_sites$x_m) - max_radius) / grid_cell_size_m) * grid_cell_size_m + grid_cell_size_m / 2,
    ceiling((max(projected_sites$x_m) + max_radius) / grid_cell_size_m) * grid_cell_size_m - grid_cell_size_m / 2,
    by = grid_cell_size_m
  )
  y_seq <- seq(
    floor((min(projected_sites$y_m) - max_radius) / grid_cell_size_m) * grid_cell_size_m + grid_cell_size_m / 2,
    ceiling((max(projected_sites$y_m) + max_radius) / grid_cell_size_m) * grid_cell_size_m - grid_cell_size_m / 2,
    by = grid_cell_size_m
  )
  grid <- expand.grid(x_m = x_seq, y_m = y_seq)
  min_distance_m <- rep(Inf, nrow(grid))
  for (i in seq_len(nrow(projected_sites))) {
    distance_m <- sqrt((grid$x_m - projected_sites$x_m[[i]])^2 + (grid$y_m - projected_sites$y_m[[i]])^2)
    min_distance_m <- pmin(min_distance_m, distance_m)
  }

  site_count <- nrow(projected_sites)
  pairwise_distances <- build_pickup_area_pairwise_distances(projected_sites)
  rows <- lapply(radii_m, function(radius_m) {
    covered_cells <- min_distance_m <= radius_m
    grid_union_area_km2 <- sum(covered_cells) * grid_cell_size_m^2 / 1e6
    gross_area_km2 <- site_count * pi * radius_m^2 / 1e6
    has_overlap <- any(pairwise_distances$straight_line_distance_m < 2 * radius_m)
    union_area_km2 <- if (has_overlap) {
      min(grid_union_area_km2, gross_area_km2)
    } else {
      gross_area_km2
    }
    overlap_removed_km2 <- max(gross_area_km2 - union_area_km2, 0)
    data.frame(
      catchment_radius_m = radius_m,
      pickup_point_count = site_count,
      gross_circular_area_km2 = round(gross_area_km2, 3),
      deoverlapped_union_area_km2 = round(union_area_km2, 3),
      overlap_removed_km2 = round(overlap_removed_km2, 3),
      overlap_removed_pct_of_gross = round(100 * overlap_removed_km2 / gross_area_km2, 1),
      equivalent_single_circle_radius_m = round(sqrt((union_area_km2 * 1e6) / pi), 0),
      grid_cell_size_m = grid_cell_size_m,
      grid_cells_evaluated = nrow(grid),
      radius_has_overlapping_site_pairs = has_overlap,
      coverage_method = "union_of_straight_line_circular_pickup_catchments",
      oslo_boundary_clip_status = "not_clipped_to_official_oslo_boundary",
      interpretation_status = "exploratory_first_pass_not_network_service_area",
      stringsAsFactors = FALSE
    )
  })

  dplyr::bind_rows(rows)
}

build_pickup_area_pairwise_distances <- function(projected_sites) {
  pairs <- utils::combn(seq_len(nrow(projected_sites)), 2)
  rows <- lapply(seq_len(ncol(pairs)), function(i) {
    a <- pairs[1, i]
    b <- pairs[2, i]
    distance_m <- sqrt(
      (projected_sites$x_m[[a]] - projected_sites$x_m[[b]])^2 +
        (projected_sites$y_m[[a]] - projected_sites$y_m[[b]])^2
    )
    data.frame(
      site_id_a = projected_sites$site_id[[a]],
      pickup_point_a = projected_sites$pickup_point_name[[a]],
      central_7_role_a = projected_sites$central_7_role[[a]],
      site_id_b = projected_sites$site_id[[b]],
      pickup_point_b = projected_sites$pickup_point_name[[b]],
      central_7_role_b = projected_sites$central_7_role[[b]],
      straight_line_distance_m = round(distance_m, 0),
      overlaps_at_250m_radius = distance_m < 500,
      overlaps_at_500m_radius = distance_m < 1000,
      overlaps_at_1km_radius = distance_m < 2000,
      overlaps_at_3km_radius = distance_m < 6000,
      stringsAsFactors = FALSE
    )
  })
  dplyr::bind_rows(rows) |>
    dplyr::arrange(straight_line_distance_m)
}

load_pickup_area_operational_route_inputs <- function(config) {
  full_path <- file.path(
    codezero_output_stage_dir(config, "analysis_ready", "data"),
    "operational_efficiency",
    "operational_efficiency_routes.csv"
  )
  payload_path <- file.path(
    codezero_output_stage_dir(config, "analysis_ready", "data"),
    "payload_harmonized",
    "operational_efficiency_routes_payload_harmonized_ccny_p95.csv"
  )
  route_effort_path <- file.path(
    codezero_output_stage_dir(config, "feature_engineering", "data"),
    "route_effort_by_mode.csv"
  )
  ccny_route_summary_path <- file.path(
    codezero_output_stage_dir(config, "feature_engineering", "data"),
    "ccny_route_summary.csv"
  )
  if (!file.exists(full_path)) {
    stop("Missing operational route table for spatial benchmark: ", full_path, call. = FALSE)
  }
  if (!file.exists(route_effort_path)) {
    stop("Missing route effort table for home-delivery geography audit: ", route_effort_path, call. = FALSE)
  }
  inputs <- list(
    full_oslo_pilot_scope = read.csv(full_path, check.names = FALSE),
    route_effort_by_mode = read.csv(route_effort_path, check.names = FALSE),
    ccny_route_summary = if (file.exists(ccny_route_summary_path)) {
      read.csv(ccny_route_summary_path, check.names = FALSE)
    } else {
      empty_pickup_area_ccny_route_group_classifications()
    }
  )
  if (file.exists(payload_path)) {
    inputs$payload_harmonized_scope <- read.csv(payload_path, check.names = FALSE)
  }
  inputs
}

load_pickup_area_home_delivery_spatial_inputs <- function(config, generated_postcode_centroid_path = NULL) {
  postcode_paths <- c(
    file.path(config$raw_dir, "oslo_postcode_centroids.csv"),
    file.path(config$root, "data", "metadata", "oslo_postcode_centroids.csv"),
    generated_postcode_centroid_path
  )
  postcode_paths <- postcode_paths[!is.na(postcode_paths) & postcode_paths != ""]
  exact_paths <- c(
    file.path(config$raw_dir, "private_home_delivery_stop_coordinates.csv"),
    file.path(config$raw_dir, "home_delivery_stop_coordinates.csv")
  )

  list(
    publishable_postcode_centroid_first_pass = load_pickup_area_optional_coordinate_input(
      paths = postcode_paths,
      geography_track = "publishable_postcode_centroid_first_pass",
      required_id = "postcode"
    ),
    internal_precision_not_for_public_address_disclosure = load_pickup_area_optional_coordinate_input(
      paths = exact_paths,
      geography_track = "internal_precision_not_for_public_address_disclosure",
      required_id = NULL
    )
  )
}

build_pickup_area_home_delivery_postcode_centroid_outputs <- function(config,
                                                                      postcode_inventory,
                                                                      projected_sites,
                                                                      tables_dir,
                                                                      delay_seconds = 0.2) {
  centroid_path <- file.path(tables_dir, "home_delivery_postcode_centroids_kartverket.csv")
  audit_path <- file.path(tables_dir, "home_delivery_postcode_polygon_geography_audit.csv")
  manual_paths <- c(
    file.path(config$raw_dir, "oslo_postcode_centroids.csv"),
    file.path(config$root, "data", "metadata", "oslo_postcode_centroids.csv")
  )
  manual_path <- manual_paths[file.exists(manual_paths)][1]
  cached <- load_pickup_area_existing_postcode_centroid_cache(centroid_path)
  deprecated_ors_path <- file.path(tables_dir, "home_delivery_postcode_centroids_ors.csv")
  if (nrow(cached) == 0 && file.exists(deprecated_ors_path)) {
    cached <- load_pickup_area_existing_postcode_centroid_cache(deprecated_ors_path)
  }

  if (!is.na(manual_path)) {
    manual <- load_pickup_area_optional_coordinate_input(
      paths = manual_path,
      geography_track = "publishable_postcode_centroid_first_pass",
      required_id = "postcode"
    )
    audit <- data.frame(
      postcode = postcode_inventory$postcode,
      poststed = NA_character_,
      kommune = NA_character_,
      latitude = NA_real_,
      longitude = NA_real_,
      status = "manual_centroid_file_available",
      source = "manual_or_external_postcode_centroid_file",
      datauttaksdato = NA_character_,
      opphav = NA_character_,
      centroid_method = "manual_or_external_postcode_centroid",
      wfs_query = NA_character_,
      polygon_vertex_count = NA_integer_,
      polygon_area_m2 = NA_real_,
      audit_message = NA_character_,
      retrieved_at = NA_character_,
      privacy_status = "postcode_only_no_home_address_or_exact_coordinate",
      stringsAsFactors = FALSE
    )
    manual_centroids <- cached
    if (isTRUE(manual$available)) {
      audit <- dplyr::left_join(
        audit[, setdiff(names(audit), c("latitude", "longitude")), drop = FALSE],
        manual$data[, c("postcode", "latitude", "longitude"), drop = FALSE],
        by = "postcode"
      )
      manual_centroids <- merge_pickup_area_postcode_centroid_cache(postcode_inventory, manual$data)
      manual_centroids$coordinate_source <- "manual_or_external_postcode_centroid_file"
      manual_centroids$source <- "manual_or_external_postcode_centroid_file"
      manual_centroids$status <- "manual_centroid_file_available"
      manual_centroids$geocode_status <- "manual_centroid_file_available"
      manual_centroids$centroid_method <- "manual_or_external_postcode_centroid"
      manual_centroids$privacy_status <- "postcode_only_no_home_address_or_exact_coordinate"
    }
    return(list(
      centroid_path = manual_path,
      audit_path = audit_path,
      centroids = manual_centroids,
      audit = audit
    ))
  }

  if (nrow(postcode_inventory) == 0) {
    empty <- empty_pickup_area_postcode_centroids()
    return(list(
      centroid_path = centroid_path,
      audit_path = audit_path,
      centroids = empty,
      audit = empty_pickup_area_postcode_geocoding_audit(status = "no_home_delivery_postcodes_available")
    ))
  }

  cached_has_all_needed <- nrow(cached) > 0 &&
    all(postcode_inventory$postcode %in% cached$postcode[!is.na(cached$latitude) & !is.na(cached$longitude)])
  if (cached_has_all_needed) {
    centroids <- merge_pickup_area_postcode_centroid_cache(postcode_inventory, cached)
    audit <- build_pickup_area_postcode_polygon_audit(
      postcode_inventory,
      centroids,
      default_status = "cached_coordinate_available"
    )
    return(list(
      centroid_path = centroid_path,
      audit_path = audit_path,
      centroids = centroids,
      audit = audit
    ))
  }

  if (identical(Sys.getenv("CODEZERO_DISABLE_KARTVERKET_POSTCODE_POLYGON_FETCH", unset = ""), "true")) {
    centroids <- merge_pickup_area_postcode_centroid_cache(postcode_inventory, cached)
    missing_coordinates <- is.na(centroids$latitude) | is.na(centroids$longitude)
    missing_status <- missing_coordinates & (is.na(centroids$geocode_status) | centroids$geocode_status == "")
    centroids$status[missing_status] <- "kartverket_postcode_polygon_fetch_disabled"
    centroids$geocode_status[missing_status] <- "kartverket_postcode_polygon_fetch_disabled"
    centroids$source[missing_coordinates] <- "kartverket_geonorge_postnummeromrader_wfs"
    centroids$centroid_method[missing_coordinates] <- "official_postcode_polygon_centroid"
    centroids$privacy_status[missing_coordinates] <- "postcode_only_no_home_address_or_exact_coordinate"
    audit <- build_pickup_area_postcode_polygon_audit(
      postcode_inventory,
      centroids,
      default_status = "kartverket_postcode_polygon_fetch_disabled"
    )
    return(list(
      centroid_path = centroid_path,
      audit_path = audit_path,
      centroids = centroids,
      audit = audit
    ))
  }

  if (!requireNamespace("xml2", quietly = TRUE) || !requireNamespace("httr2", quietly = TRUE)) {
    centroids <- merge_pickup_area_postcode_centroid_cache(postcode_inventory, cached)
    missing_coordinates <- is.na(centroids$latitude) | is.na(centroids$longitude)
    missing_status <- missing_coordinates & (is.na(centroids$geocode_status) | centroids$geocode_status == "")
    centroids$status[missing_status] <- "kartverket_wfs_required_package_missing"
    centroids$geocode_status[missing_status] <- "kartverket_wfs_required_package_missing"
    centroids$source[missing_coordinates] <- "kartverket_geonorge_postnummeromrader_wfs"
    centroids$centroid_method[missing_coordinates] <- "official_postcode_polygon_centroid"
    centroids$privacy_status[missing_coordinates] <- "postcode_only_no_home_address_or_exact_coordinate"
    audit <- build_pickup_area_postcode_polygon_audit(
      postcode_inventory,
      centroids,
      default_status = "kartverket_wfs_required_package_missing"
    )
    return(list(
      centroid_path = centroid_path,
      audit_path = audit_path,
      centroids = centroids,
      audit = audit
    ))
  }

  polygon_result <- tryCatch(
    build_pickup_area_postcode_centroids_kartverket(
      postcode_inventory = postcode_inventory,
      cached = cached,
      projected_sites = projected_sites
    ),
    error = function(err) {
      list(error = conditionMessage(err))
    }
  )

  if (!is.null(polygon_result$error)) {
    centroids <- merge_pickup_area_postcode_centroid_cache(postcode_inventory, cached)
    missing_coordinates <- is.na(centroids$latitude) | is.na(centroids$longitude)
    missing_status <- missing_coordinates & (is.na(centroids$geocode_status) | centroids$geocode_status == "")
    centroids$status[missing_status] <- "kartverket_wfs_request_failed"
    centroids$geocode_status[missing_status] <- "kartverket_wfs_request_failed"
    centroids$source[missing_coordinates] <- "kartverket_geonorge_postnummeromrader_wfs"
    centroids$centroid_method[missing_coordinates] <- "official_postcode_polygon_centroid"
    centroids$audit_message[missing_coordinates] <- polygon_result$error
    centroids$privacy_status[missing_coordinates] <- "postcode_only_no_home_address_or_exact_coordinate"
    audit <- build_pickup_area_postcode_polygon_audit(
      postcode_inventory,
      centroids,
      default_status = "kartverket_wfs_request_failed"
    )
    audit$audit_message[is.na(audit$audit_message) | audit$audit_message == ""] <- polygon_result$error
    return(list(
      centroid_path = centroid_path,
      audit_path = audit_path,
      centroids = centroids,
      audit = audit
    ))
  }

  list(
    centroid_path = centroid_path,
    audit_path = audit_path,
    centroids = polygon_result$centroids,
    audit = polygon_result$audit
  )
}

empty_pickup_area_postcode_centroids <- function() {
  data.frame(
    postcode = character(),
    poststed = character(),
    kommune = character(),
    latitude = numeric(),
    longitude = numeric(),
    source = character(),
    coordinate_source = character(),
    status = character(),
    centroid_method = character(),
    datauttaksdato = character(),
    opphav = character(),
    wfs_query = character(),
    polygon_vertex_count = integer(),
    polygon_area_m2 = numeric(),
    audit_message = character(),
    retrieved_at = character(),
    geocode_status = character(),
    geocode_provider = character(),
    geocode_query = character(),
    ors_returned_label = character(),
    geocode_error = character(),
    geocoded_at = character(),
    privacy_status = character(),
    stringsAsFactors = FALSE
  )
}

empty_pickup_area_postcode_geocoding_audit <- function(status) {
  data.frame(
    postcode = character(),
    poststed = character(),
    kommune = character(),
    latitude = numeric(),
    longitude = numeric(),
    status = character(),
    source = character(),
    datauttaksdato = character(),
    opphav = character(),
    centroid_method = character(),
    wfs_query = character(),
    polygon_vertex_count = integer(),
    polygon_area_m2 = numeric(),
    audit_message = character(),
    retrieved_at = character(),
    geocode_query = character(),
    geocode_status = character(),
    geocode_provider = character(),
    ors_returned_label = character(),
    geocode_error = character(),
    privacy_status = character(),
    stringsAsFactors = FALSE
  )
}

load_pickup_area_existing_postcode_centroid_cache <- function(path) {
  if (!file.exists(path)) {
    return(empty_pickup_area_postcode_centroids())
  }
  data <- read.csv(path, check.names = FALSE, stringsAsFactors = FALSE)
  names(data) <- make.names(names(data))
  names(data) <- tolower(names(data))
  names(data) <- gsub("\\.", "_", names(data))
  data <- rename_pickup_area_coordinate_columns(data)
  required <- c("postcode", "latitude", "longitude")
  if (!all(required %in% names(data))) {
    return(empty_pickup_area_postcode_centroids())
  }
  data$postcode <- format_pickup_area_postcode(data$postcode)
  data$latitude <- suppressWarnings(as.numeric(data$latitude))
  data$longitude <- suppressWarnings(as.numeric(data$longitude))
  if ("polygon_vertex_count" %in% names(data)) {
    data$polygon_vertex_count <- suppressWarnings(as.integer(data$polygon_vertex_count))
  }
  if ("polygon_area_m2" %in% names(data)) {
    data$polygon_area_m2 <- suppressWarnings(as.numeric(data$polygon_area_m2))
  }
  if (!"status" %in% names(data) && "geocode_status" %in% names(data)) {
    data$status <- data$geocode_status
  }
  if (!"geocode_status" %in% names(data) && "status" %in% names(data)) {
    data$geocode_status <- data$status
  }
  if (!"source" %in% names(data) && "coordinate_source" %in% names(data)) {
    data$source <- data$coordinate_source
  }
  if (!"coordinate_source" %in% names(data) && "source" %in% names(data)) {
    data$coordinate_source <- data$source
  }
  if ("ors_returned_label" %in% names(data)) {
    label_has_postcode <- mapply(
      function(postcode, label) {
        !is.na(postcode) && !is.na(label) && grepl(postcode, label, fixed = TRUE)
      },
      data$postcode,
      data$ors_returned_label
    )
    openrouteservice_rows <- if ("geocode_provider" %in% names(data)) {
      data$geocode_provider == "openrouteservice"
    } else {
      rep(FALSE, nrow(data))
    }
    invalid_broad_rows <- openrouteservice_rows & !label_has_postcode & !is.na(data$ors_returned_label) & data$ors_returned_label != ""
    if (any(invalid_broad_rows, na.rm = TRUE)) {
      data$latitude[invalid_broad_rows] <- NA_real_
      data$longitude[invalid_broad_rows] <- NA_real_
      data$geocode_status[invalid_broad_rows] <- "broad_result_without_postcode"
      data$geocode_error[invalid_broad_rows] <- "ORS returned a broad label without the requested postcode."
    }
  }
  for (column in setdiff(names(empty_pickup_area_postcode_centroids()), names(data))) {
    data[[column]] <- NA_character_
  }
  if ("polygon_vertex_count" %in% names(data)) {
    data$polygon_vertex_count <- suppressWarnings(as.integer(data$polygon_vertex_count))
  }
  if ("polygon_area_m2" %in% names(data)) {
    data$polygon_area_m2 <- suppressWarnings(as.numeric(data$polygon_area_m2))
  }
  data[, names(empty_pickup_area_postcode_centroids()), drop = FALSE]
}

merge_pickup_area_postcode_centroid_cache <- function(postcode_inventory, cached) {
  if (nrow(postcode_inventory) == 0) {
    return(empty_pickup_area_postcode_centroids())
  }
  base <- data.frame(postcode = postcode_inventory$postcode, stringsAsFactors = FALSE)
  merged <- dplyr::left_join(base, cached, by = "postcode")
  for (column in setdiff(names(empty_pickup_area_postcode_centroids()), names(merged))) {
    merged[[column]] <- NA_character_
  }
  merged$latitude <- suppressWarnings(as.numeric(merged$latitude))
  merged$longitude <- suppressWarnings(as.numeric(merged$longitude))
  merged$polygon_vertex_count <- suppressWarnings(as.integer(merged$polygon_vertex_count))
  merged$polygon_area_m2 <- suppressWarnings(as.numeric(merged$polygon_area_m2))
  merged[, names(empty_pickup_area_postcode_centroids()), drop = FALSE]
}

build_pickup_area_postcode_centroids_kartverket <- function(postcode_inventory,
                                                            cached,
                                                            projected_sites) {
  centroids <- merge_pickup_area_postcode_centroid_cache(postcode_inventory, cached)
  retryable_status <- is.na(centroids$status) |
    centroids$status == "" |
    centroids$status %in% c(
      "kartverket_postcode_polygon_fetch_disabled",
      "kartverket_wfs_request_failed",
      "kartverket_wfs_required_package_missing",
      "ors_api_key_missing",
      "ors_postcode_geocoding_disabled",
      "httr2_package_missing",
      "broad_result_without_postcode",
      "no_result",
      "error"
    )
  needs_fetch <- (is.na(centroids$latitude) | is.na(centroids$longitude)) & retryable_status

  if (!any(needs_fetch)) {
    audit <- build_pickup_area_postcode_polygon_audit(
      postcode_inventory,
      centroids,
      default_status = "cached_coordinate_available"
    )
    return(list(centroids = centroids, audit = audit))
  }

  wfs_query <- build_pickup_area_kartverket_postcode_wfs_query()
  response <- httr2::request(wfs_query) |>
    httr2::req_user_agent("CodeZero postcode polygon centroid lookup") |>
    httr2::req_timeout(60) |>
    httr2::req_perform()
  xml_text <- httr2::resp_body_string(response)
  features <- parse_pickup_area_kartverket_postcode_wfs(
    xml_text = xml_text,
    projected_sites = projected_sites
  )
  needed_postcodes <- unique(centroids$postcode[needs_fetch])
  features <- features[features$postcode %in% needed_postcodes, , drop = FALSE]
  features <- choose_pickup_area_preferred_postcode_features(features)

  if (nrow(features) > 0) {
    match_index <- match(centroids$postcode, features$postcode)
    matched <- !is.na(match_index) & needs_fetch
    source_columns <- intersect(
      c(
        "poststed", "kommune", "latitude", "longitude", "source", "coordinate_source",
        "status", "centroid_method", "datauttaksdato", "opphav", "wfs_query",
        "polygon_vertex_count", "polygon_area_m2", "audit_message", "retrieved_at",
        "geocode_status", "geocode_provider", "geocode_query", "ors_returned_label",
        "geocode_error", "geocoded_at", "privacy_status"
      ),
      names(centroids)
    )
    for (column in source_columns) {
      if (column %in% names(features)) {
        centroids[[column]][matched] <- features[[column]][match_index[matched]]
      }
    }
  }

  missing_coordinates <- needs_fetch & (is.na(centroids$latitude) | is.na(centroids$longitude))
  centroids$status[missing_coordinates] <- "postcode_polygon_not_returned_by_kartverket_wfs"
  centroids$geocode_status[missing_coordinates] <- "postcode_polygon_not_returned_by_kartverket_wfs"
  centroids$source[missing_coordinates] <- "kartverket_geonorge_postnummeromrader_wfs"
  centroids$coordinate_source[missing_coordinates] <- "kartverket_geonorge_postnummeromrader_wfs"
  centroids$centroid_method[missing_coordinates] <- "official_postcode_polygon_centroid"
  centroids$wfs_query[missing_coordinates] <- wfs_query
  centroids$audit_message[missing_coordinates] <- "No matching official postcode polygon was returned for this postcode in the Oslo-area WFS extract."
  centroids$retrieved_at[missing_coordinates] <- format(Sys.time(), "%Y-%m-%d %H:%M:%S %Z")
  centroids$privacy_status[missing_coordinates] <- "postcode_only_no_home_address_or_exact_coordinate"

  audit <- build_pickup_area_postcode_polygon_audit(
    postcode_inventory,
    centroids,
    default_status = "postcode_polygon_not_returned_by_kartverket_wfs"
  )
  list(centroids = centroids, audit = audit)
}

build_pickup_area_kartverket_postcode_wfs_query <- function() {
  base_url <- "https://wfs.geonorge.no/skwms1/wfs.postnummeromrader"
  query <- paste0(
    "service=WFS",
    "&version=2.0.0",
    "&request=GetFeature",
    "&typeNames=app:Postnummeromr%C3%A5de",
    "&srsName=EPSG:4258",
    "&BBOX=10.45,59.78,11.00,60.16,EPSG:4258",
    "&count=10000"
  )
  paste(base_url, query, sep = "?")
}

parse_pickup_area_kartverket_postcode_wfs <- function(xml_text, projected_sites) {
  doc <- xml2::read_xml(xml_text)
  feature_nodes <- xml2::xml_find_all(doc, ".//*[local-name()='Postnummerområde']")
  if (length(feature_nodes) == 0) {
    return(empty_pickup_area_postcode_centroids())
  }
  retrieved_at <- format(Sys.time(), "%Y-%m-%d %H:%M:%S %Z")
  rows <- lapply(feature_nodes, function(feature_node) {
    postcode <- xml2::xml_text(xml2::xml_find_first(feature_node, ".//*[local-name()='postnummer']"))
    poststed <- xml2::xml_text(xml2::xml_find_first(feature_node, ".//*[local-name()='poststed']"))
    kommune <- xml2::xml_text(xml2::xml_find_first(feature_node, ".//*[local-name()='kommune']"))
    datauttaksdato <- xml2::xml_text(xml2::xml_find_first(feature_node, ".//*[local-name()='datauttaksdato']"))
    opphav <- xml2::xml_text(xml2::xml_find_first(feature_node, ".//*[local-name()='opphav']"))
    pos_lists <- xml2::xml_text(xml2::xml_find_all(feature_node, ".//*[local-name()='posList']"))
    centroid <- centroid_pickup_area_gml_pos_lists(pos_lists, projected_sites)
    status <- if (is.na(centroid$latitude) || is.na(centroid$longitude)) {
      "postcode_polygon_centroid_failed"
    } else {
      "ok"
    }
    data.frame(
      postcode = format_pickup_area_postcode(postcode),
      poststed = poststed,
      kommune = kommune,
      latitude = centroid$latitude,
      longitude = centroid$longitude,
      source = "kartverket_geonorge_postnummeromrader_wfs",
      coordinate_source = "kartverket_geonorge_postnummeromrader_wfs",
      status = status,
      centroid_method = "official_postcode_polygon_centroid",
      datauttaksdato = datauttaksdato,
      opphav = opphav,
      wfs_query = build_pickup_area_kartverket_postcode_wfs_query(),
      polygon_vertex_count = centroid$vertex_count,
      polygon_area_m2 = centroid$area_m2,
      audit_message = ifelse(status == "ok", NA_character_, "Could not compute centroid from returned GML polygon coordinates."),
      retrieved_at = retrieved_at,
      geocode_status = status,
      geocode_provider = "kartverket_geonorge_postnummeromrader_wfs",
      geocode_query = NA_character_,
      ors_returned_label = NA_character_,
      geocode_error = NA_character_,
      geocoded_at = NA_character_,
      privacy_status = "postcode_only_no_home_address_or_exact_coordinate",
      stringsAsFactors = FALSE
    )
  })
  dplyr::bind_rows(rows)
}

centroid_pickup_area_gml_pos_lists <- function(pos_lists, projected_sites) {
  rings <- lapply(pos_lists, function(pos_list) {
    values <- suppressWarnings(as.numeric(strsplit(trimws(pos_list), "\\s+", perl = TRUE)[[1]]))
    values <- values[!is.na(values)]
    if (length(values) < 6 || length(values) %% 2 != 0) {
      return(NULL)
    }
    coordinates <- matrix(values, ncol = 2, byrow = TRUE)
    colnames(coordinates) <- c("longitude", "latitude")
    coordinates
  })
  rings <- rings[!vapply(rings, is.null, logical(1))]
  if (length(rings) == 0) {
    return(data.frame(latitude = NA_real_, longitude = NA_real_, vertex_count = 0L, area_m2 = NA_real_))
  }

  centroids <- lapply(rings, function(ring) {
    polygon_centroid_pickup_area_ring(ring, projected_sites)
  })
  centroid_table <- dplyr::bind_rows(centroids)
  valid_area <- !is.na(centroid_table$area_m2) & centroid_table$area_m2 > 0
  if (any(valid_area)) {
    x_m <- stats::weighted.mean(centroid_table$x_m[valid_area], centroid_table$area_m2[valid_area])
    y_m <- stats::weighted.mean(centroid_table$y_m[valid_area], centroid_table$area_m2[valid_area])
  } else {
    all_coordinates <- do.call(rbind, rings)
    projected <- project_pickup_area_latlon(
      data.frame(latitude = all_coordinates[, "latitude"], longitude = all_coordinates[, "longitude"]),
      projected_sites
    )
    x_m <- mean(projected$x_m, na.rm = TRUE)
    y_m <- mean(projected$y_m, na.rm = TRUE)
  }
  latlon <- inverse_project_pickup_area_xy(
    x_m = x_m,
    y_m = y_m,
    projected_sites = projected_sites
  )
  data.frame(
    latitude = latlon$latitude,
    longitude = latlon$longitude,
    vertex_count = sum(vapply(rings, nrow, integer(1))),
    area_m2 = sum(centroid_table$area_m2, na.rm = TRUE),
    stringsAsFactors = FALSE
  )
}

polygon_centroid_pickup_area_ring <- function(ring, projected_sites) {
  projected <- project_pickup_area_latlon(
    data.frame(latitude = ring[, "latitude"], longitude = ring[, "longitude"]),
    projected_sites
  )
  x <- projected$x_m
  y <- projected$y_m
  if (length(x) < 3 || any(is.na(x)) || any(is.na(y))) {
    return(data.frame(x_m = mean(x, na.rm = TRUE), y_m = mean(y, na.rm = TRUE), area_m2 = NA_real_))
  }
  if (!identical(c(x[[1]], y[[1]]), c(x[[length(x)]], y[[length(y)]]))) {
    x <- c(x, x[[1]])
    y <- c(y, y[[1]])
  }
  cross <- x[-length(x)] * y[-1] - x[-1] * y[-length(y)]
  signed_area <- sum(cross) / 2
  if (is.na(signed_area) || abs(signed_area) < 1e-6) {
    return(data.frame(x_m = mean(x, na.rm = TRUE), y_m = mean(y, na.rm = TRUE), area_m2 = 0))
  }
  data.frame(
    x_m = sum((x[-length(x)] + x[-1]) * cross) / (6 * signed_area),
    y_m = sum((y[-length(y)] + y[-1]) * cross) / (6 * signed_area),
    area_m2 = abs(signed_area),
    stringsAsFactors = FALSE
  )
}

inverse_project_pickup_area_xy <- function(x_m, y_m, projected_sites) {
  earth_radius_m <- 6371000
  to_rad <- pi / 180
  lat0 <- projected_sites$projection_origin_latitude[[1]]
  lon0 <- projected_sites$projection_origin_longitude[[1]]
  data.frame(
    latitude = y_m / (earth_radius_m * to_rad) + lat0,
    longitude = x_m / (earth_radius_m * to_rad * cos(lat0 * to_rad)) + lon0,
    stringsAsFactors = FALSE
  )
}

choose_pickup_area_preferred_postcode_features <- function(features) {
  if (nrow(features) == 0) {
    return(features)
  }
  features |>
    dplyr::mutate(
      oslo_priority = ifelse(kommune == "0301", 0L, 1L),
      status_priority = ifelse(status == "ok", 0L, 1L)
    ) |>
    dplyr::arrange(postcode, oslo_priority, status_priority, dplyr::desc(polygon_area_m2)) |>
    dplyr::group_by(postcode) |>
    dplyr::slice(1) |>
    dplyr::ungroup() |>
    dplyr::select(-oslo_priority, -status_priority)
}

build_pickup_area_postcode_polygon_audit <- function(postcode_inventory,
                                                     centroids,
                                                     default_status) {
  merged <- merge_pickup_area_postcode_centroid_cache(postcode_inventory, centroids)
  status <- dplyr::coalesce(merged$status, merged$geocode_status, default_status)
  has_coordinates <- !is.na(merged$latitude) & !is.na(merged$longitude)
  status <- ifelse(has_coordinates & status %in% c(default_status, NA_character_), "cached_coordinate_available", status)
  data.frame(
    postcode = merged$postcode,
    poststed = merged$poststed,
    kommune = merged$kommune,
    latitude = merged$latitude,
    longitude = merged$longitude,
    status = status,
    source = dplyr::coalesce(merged$source, "kartverket_geonorge_postnummeromrader_wfs"),
    datauttaksdato = merged$datauttaksdato,
    opphav = merged$opphav,
    centroid_method = dplyr::coalesce(merged$centroid_method, "official_postcode_polygon_centroid"),
    wfs_query = merged$wfs_query,
    polygon_vertex_count = merged$polygon_vertex_count,
    polygon_area_m2 = merged$polygon_area_m2,
    audit_message = merged$audit_message,
    retrieved_at = merged$retrieved_at,
    geocode_query = merged$geocode_query,
    geocode_status = status,
    geocode_provider = dplyr::coalesce(merged$geocode_provider, "kartverket_geonorge_postnummeromrader_wfs"),
    ors_returned_label = merged$ors_returned_label,
    geocode_error = merged$geocode_error,
    privacy_status = "postcode_only_no_home_address_or_exact_coordinate",
    stringsAsFactors = FALSE
  )
}

build_pickup_area_postcode_centroid_missing_key_audit <- function(postcode_inventory,
                                                                  cached,
                                                                  status = "ors_api_key_missing") {
  centroids <- merge_pickup_area_postcode_centroid_cache(postcode_inventory, cached)
  missing_status <- ifelse(
    is.na(centroids$geocode_status) | centroids$geocode_status == "",
    status,
    centroids$geocode_status
  )
  data.frame(
    postcode = postcode_inventory$postcode,
    geocode_query = paste(postcode_inventory$postcode, "Oslo, Norway"),
    geocode_status = ifelse(!is.na(centroids$latitude) & !is.na(centroids$longitude), "cached_coordinate_available", missing_status),
    geocode_provider = "openrouteservice",
    latitude = centroids$latitude,
    longitude = centroids$longitude,
    ors_returned_label = centroids$ors_returned_label,
    geocode_error = ifelse(!is.na(centroids$latitude) & !is.na(centroids$longitude), NA_character_, dplyr::coalesce(centroids$geocode_error, status)),
    geocoded_at = centroids$geocoded_at,
    privacy_status = "postcode_only_no_home_address_or_exact_coordinate",
    stringsAsFactors = FALSE
  )
}

geocode_pickup_area_postcodes_openrouteservice <- function(postcode_inventory,
                                                           cached,
                                                           api_key,
                                                           delay_seconds = 0.2) {
  centroids <- merge_pickup_area_postcode_centroid_cache(postcode_inventory, cached)
  retryable_status <- is.na(centroids$geocode_status) |
    centroids$geocode_status == "" |
    centroids$geocode_status %in% c("ors_api_key_missing", "ors_postcode_geocoding_disabled", "httr2_package_missing")
  needs_geocoding <- (is.na(centroids$latitude) | is.na(centroids$longitude)) & retryable_status
  audit_rows <- vector("list", nrow(centroids))
  geocoded_at <- format(Sys.time(), "%Y-%m-%d %H:%M:%S %Z")

  for (i in seq_len(nrow(centroids))) {
    postcode <- centroids$postcode[[i]]
    query <- paste(postcode, "Oslo, Norway")
    if (!needs_geocoding[[i]]) {
      has_coordinates <- !is.na(centroids$latitude[[i]]) && !is.na(centroids$longitude[[i]])
      audit_status <- if (has_coordinates) "cached_coordinate_available" else centroids$geocode_status[[i]]
      audit_rows[[i]] <- data.frame(
        postcode = postcode,
        geocode_query = query,
        geocode_status = audit_status,
        geocode_provider = "openrouteservice",
        latitude = centroids$latitude[[i]],
        longitude = centroids$longitude[[i]],
        ors_returned_label = centroids$ors_returned_label[[i]],
        geocode_error = if (has_coordinates) NA_character_ else centroids$geocode_error[[i]],
        geocoded_at = centroids$geocoded_at[[i]],
        privacy_status = "postcode_only_no_home_address_or_exact_coordinate",
        stringsAsFactors = FALSE
      )
      next
    }

    result <- tryCatch(
      geocode_pickup_area_postcode_openrouteservice(query, api_key),
      error = function(err) {
        data.frame(
          longitude = NA_real_,
          latitude = NA_real_,
          geocode_status = "error",
          ors_returned_label = NA_character_,
          geocode_error = conditionMessage(err),
          stringsAsFactors = FALSE
        )
      }
    )
    centroids$latitude[[i]] <- result$latitude[[1]]
    centroids$longitude[[i]] <- result$longitude[[1]]
    centroids$coordinate_source[[i]] <- "openrouteservice_postcode_geocode"
    centroids$geocode_status[[i]] <- result$geocode_status[[1]]
    centroids$geocode_provider[[i]] <- "openrouteservice"
    centroids$geocode_query[[i]] <- query
    centroids$ors_returned_label[[i]] <- result$ors_returned_label[[1]]
    centroids$geocode_error[[i]] <- result$geocode_error[[1]]
    centroids$geocoded_at[[i]] <- geocoded_at
    centroids$privacy_status[[i]] <- "postcode_only_no_home_address_or_exact_coordinate"
    audit_rows[[i]] <- data.frame(
      postcode = postcode,
      geocode_query = query,
      geocode_status = result$geocode_status[[1]],
      geocode_provider = "openrouteservice",
      latitude = result$latitude[[1]],
      longitude = result$longitude[[1]],
      ors_returned_label = result$ors_returned_label[[1]],
      geocode_error = result$geocode_error[[1]],
      geocoded_at = geocoded_at,
      privacy_status = "postcode_only_no_home_address_or_exact_coordinate",
      stringsAsFactors = FALSE
    )
    if (delay_seconds > 0 && i < nrow(centroids)) {
      Sys.sleep(delay_seconds)
    }
  }

  list(
    centroids = centroids,
    audit = dplyr::bind_rows(audit_rows)
  )
}

geocode_pickup_area_postcode_openrouteservice <- function(query, api_key) {
  requested_postcode <- regmatches(query, regexpr("[0-9]{4}", query))
  response <- httr2::request("https://api.openrouteservice.org/geocode/search") |>
    httr2::req_url_query(
      api_key = api_key,
      text = query,
      size = 1,
      `boundary.country` = "NO"
    ) |>
    httr2::req_user_agent("CodeZero postcode centroid geocoding") |>
    httr2::req_perform()
  parsed <- httr2::resp_body_json(response, simplifyVector = FALSE)
  if (length(parsed$features) == 0) {
    return(data.frame(
      longitude = NA_real_,
      latitude = NA_real_,
      geocode_status = "no_result",
      ors_returned_label = NA_character_,
      geocode_error = NA_character_,
      stringsAsFactors = FALSE
    ))
  }
  feature <- parsed$features[[1]]
  label <- if (!is.null(feature$properties$label)) feature$properties$label else NA_character_
  if (length(requested_postcode) == 1 &&
      !is.na(label) &&
      !grepl(requested_postcode, label, fixed = TRUE)) {
    return(data.frame(
      longitude = NA_real_,
      latitude = NA_real_,
      geocode_status = "broad_result_without_postcode",
      ors_returned_label = label,
      geocode_error = "ORS returned a broad label without the requested postcode.",
      stringsAsFactors = FALSE
    ))
  }
  data.frame(
    longitude = feature$geometry$coordinates[[1]],
    latitude = feature$geometry$coordinates[[2]],
    geocode_status = "ok",
    ors_returned_label = label,
    geocode_error = NA_character_,
    stringsAsFactors = FALSE
  )
}

load_pickup_area_optional_coordinate_input <- function(paths, geography_track, required_id = NULL) {
  path <- paths[file.exists(paths)][1]
  if (is.na(path)) {
    return(list(
      geography_track = geography_track,
      available = FALSE,
      path = NA_character_,
      data = data.frame(),
      status = "coordinate_input_file_not_found"
    ))
  }

  data <- read.csv(path, check.names = FALSE, stringsAsFactors = FALSE)
  names(data) <- make.names(names(data))
  names(data) <- tolower(names(data))
  names(data) <- gsub("\\.", "_", names(data))
  data <- rename_pickup_area_coordinate_columns(data)
  required_columns <- c("latitude", "longitude")
  if (!is.null(required_id)) {
    required_columns <- c(required_id, required_columns)
  }
  missing_columns <- setdiff(required_columns, names(data))
  if (length(missing_columns) > 0) {
    return(list(
      geography_track = geography_track,
      available = FALSE,
      path = path,
      data = data.frame(),
      status = paste0("coordinate_input_missing_columns_", paste(missing_columns, collapse = "_"))
    ))
  }

  data$latitude <- suppressWarnings(as.numeric(data$latitude))
  data$longitude <- suppressWarnings(as.numeric(data$longitude))
  if ("postcode" %in% names(data)) {
    data$postcode <- format_pickup_area_postcode(data$postcode)
  }
  usable_coordinate_rows <- sum(!is.na(data$latitude) & !is.na(data$longitude))
  if (usable_coordinate_rows == 0) {
    status <- if ("geocode_status" %in% names(data)) {
      first_pickup_area_value(data$geocode_status)
    } else {
      "coordinate_input_no_usable_coordinate_rows"
    }
    return(list(
      geography_track = geography_track,
      available = FALSE,
      path = path,
      data = data.frame(),
      status = status
    ))
  }
  list(
    geography_track = geography_track,
    available = TRUE,
    path = path,
    data = data,
    status = "coordinate_input_loaded"
  )
}

rename_pickup_area_coordinate_columns <- function(data) {
  latitude_candidates <- intersect(c("latitude", "lat", "y", "breddegrad"), names(data))
  longitude_candidates <- intersect(c("longitude", "lon", "lng", "long", "x", "lengdegrad"), names(data))
  postcode_candidates <- intersect(c("postcode", "post_code", "postal_code", "postnr", "postnummer", "zip"), names(data))
  route_key_candidates <- intersect(c("route_key", "routekey"), names(data))
  route_slug_candidates <- intersect(c("route_slug", "routeslug", "routeslugs"), names(data))

  if (!"latitude" %in% names(data) && length(latitude_candidates) > 0) {
    names(data)[names(data) == latitude_candidates[[1]]] <- "latitude"
  }
  if (!"longitude" %in% names(data) && length(longitude_candidates) > 0) {
    names(data)[names(data) == longitude_candidates[[1]]] <- "longitude"
  }
  if (!"postcode" %in% names(data) && length(postcode_candidates) > 0) {
    names(data)[names(data) == postcode_candidates[[1]]] <- "postcode"
  }
  if (!"route_key" %in% names(data) && length(route_key_candidates) > 0) {
    names(data)[names(data) == route_key_candidates[[1]]] <- "route_key"
  }
  if (!"route_slug" %in% names(data) && length(route_slug_candidates) > 0) {
    names(data)[names(data) == route_slug_candidates[[1]]] <- "route_slug"
  }
  data
}

build_pickup_area_spatial_efficiency_benchmark <- function(projected_sites,
                                                           coverage_table,
                                                           operational_routes,
                                                           home_spatial_inputs,
                                                           home_delivery_postcode_stops,
                                                           home_delivery_postcode_inventory,
                                                           home_delivery_shipments = NULL,
                                                           benchmark_radii_m,
                                                           area_unit_m2) {
  route_scopes <- list(full_oslo_pilot_scope = operational_routes$full_oslo_pilot_scope)
  if (!is.null(operational_routes$payload_harmonized_scope)) {
    route_scopes$payload_harmonized_scope <- operational_routes$payload_harmonized_scope
  }

  benchmark_coverage <- coverage_table[
    coverage_table$catchment_radius_m %in% benchmark_radii_m,
    ,
    drop = FALSE
  ]
  ccny_route_group_classifications <- build_pickup_area_ccny_route_group_classifications(
    operational_routes$ccny_route_summary
  )
  ccny_rows <- build_pickup_area_ccny_benchmark_rows(
    route_scopes,
    benchmark_coverage,
    area_unit_m2,
    ccny_route_group_classifications
  )
  ccny_route_group_audit <- build_pickup_area_ccny_route_group_audit(
    route_scopes,
    ccny_route_group_classifications
  )
  home_classifications <- build_pickup_area_home_delivery_classifications(
    projected_sites = projected_sites,
    route_effort_by_mode = operational_routes$route_effort_by_mode,
    home_spatial_inputs = home_spatial_inputs,
    home_delivery_postcode_stops = home_delivery_postcode_stops,
    home_delivery_postcode_inventory = home_delivery_postcode_inventory,
    benchmark_coverage = benchmark_coverage
  )
  home_distance_quality <- classify_central7_3km_home_delivery_distance_outliers(
    routes = route_scopes$full_oslo_pilot_scope,
    route_classifications = home_classifications$route_classifications,
    home_delivery_shipments = home_delivery_shipments
  )
  home_classifications$route_classifications <- home_distance_quality$route_classifications
  home_rows <- build_pickup_area_home_delivery_benchmark_rows(
    route_scopes = route_scopes,
    benchmark_coverage = benchmark_coverage,
    home_classifications = home_classifications,
    area_unit_m2 = area_unit_m2
  )
  benchmark_table <- dplyr::bind_rows(ccny_rows, home_rows) |>
    dplyr::arrange(
      operational_scope,
      pickup_point_group,
      catchment_radius_m,
      delivery_mode,
      geography_track,
      route_inclusion_rule
    )

  list(
    benchmark_table = benchmark_table,
    ccny_pickup_point_route_audit = ccny_route_group_audit,
    home_delivery_route_classifications = home_classifications$route_classifications,
    home_delivery_distance_outlier_audit = home_distance_quality$audit,
    home_delivery_distance_outlier_summary = home_distance_quality$summary,
    home_delivery_distance_exclusion_audit_note = home_distance_quality$audit_note,
    home_delivery_route_spatial_audit = home_classifications$route_spatial_audit,
    home_delivery_geography_track_audit = home_classifications$geography_track_audit,
    home_delivery_postcode_inventory = home_classifications$postcode_inventory
  )
}

build_pickup_area_ccny_home_delivery_area_normalized_summary <- function(benchmark_table) {
  keep <- benchmark_table$operational_scope == "full_oslo_pilot_scope" &
    benchmark_table$catchment_radius_m %in% c(1000, 3000) &
    (
      benchmark_table$delivery_mode == "ccny" &
        benchmark_table$geography_track == "ccny_pickup_catchment_reference" &
        benchmark_table$route_inclusion_rule %in% c(
          "observed_ccny_routes_all_10_pickup_points",
          "all_ccny_pickup_stops_in_central_7"
        ) |
        benchmark_table$delivery_mode == "home_delivery" &
          benchmark_table$geography_track == "publishable_postcode_centroid_first_pass" &
          benchmark_table$route_inclusion_rule == "all_stops_inside_selected_catchment"
    )
  summary <- benchmark_table[keep, , drop = FALSE]
  if (nrow(summary) == 0) {
    return(empty_pickup_area_ccny_home_delivery_area_normalized_summary())
  }
  summary <- summary |>
    dplyr::mutate(
      delivery_mode_label = dplyr::recode(
        delivery_mode,
        ccny = "CCNY",
        home_delivery = "Home delivery",
        .default = delivery_mode
      ),
      pickup_point_group_label = dplyr::recode(
        pickup_point_group,
        all_10_pickup_points = "All 10 pickup points",
        central_7_pickup_points = "Central 7 pickup points",
        .default = pickup_point_group
      ),
      catchment_radius_label = paste0(catchment_radius_m / 1000, " km"),
      reporting_role = dplyr::case_when(
        delivery_mode == "ccny" & pickup_point_group == "all_10_pickup_points" ~
          "observed_ccny_routes_all_10_pickup_points",
        delivery_mode == "ccny" & pickup_point_group == "central_7_pickup_points" ~
          "all_ccny_pickup_stops_in_central_7",
        delivery_mode == "home_delivery" ~ "filtered_home_delivery_all_stops_inside",
        TRUE ~ route_inclusion_rule
      )
    ) |>
    dplyr::arrange(
      pickup_point_group,
      catchment_radius_m,
      delivery_mode
    )
  data.frame(
    delivery_mode = summary$delivery_mode_label,
    pickup_point_group = summary$pickup_point_group_label,
    catchment_radius_m = summary$catchment_radius_m,
    catchment_radius = summary$catchment_radius_label,
    reporting_role = summary$reporting_role,
    route_count = summary$route_count,
    delivery_count = summary$delivery_count,
    deliveries_per_route = round(safe_pickup_area_ratio(summary$delivery_count, summary$route_count), 6),
    total_route_km = summary$total_route_km,
    covered_area_km2 = summary$covered_area_km2,
    km_per_delivery = summary$km_per_delivery,
    route_km_per_km2 = summary$route_km_per_covered_km2,
    deliveries_per_km2 = summary$deliveries_per_covered_km2,
    km_per_delivery_per_km2 = summary$km_per_delivery_per_covered_km2,
    route_km_per_30000m2 = summary$route_km_per_30000m2,
    deliveries_per_30000m2 = summary$deliveries_per_30000m2,
    km_per_delivery_per_30000m2 = summary$km_per_delivery_per_30000m2,
    geography_note = dplyr::case_when(
      summary$delivery_mode == "ccny" & summary$pickup_point_group == "all_10_pickup_points" ~
        "Observed CCNY route totals for all 10 pickup points.",
      summary$delivery_mode == "ccny" & summary$pickup_point_group == "central_7_pickup_points" ~
        "Observed CCNY routes where all pickup stops are in the central 7; mixed central/excluded routes are audited but not partially allocated.",
      summary$delivery_mode == "home_delivery" ~ "Home-delivery routes filtered to all postcode-centroid stops inside the selected catchment.",
      TRUE ~ NA_character_
    ),
    interpretation_status = "exploratory_area_normalized_summary_not_boundary_clipped",
    stringsAsFactors = FALSE
  )
}

empty_pickup_area_ccny_home_delivery_area_normalized_summary <- function() {
  data.frame(
    delivery_mode = character(),
    pickup_point_group = character(),
    catchment_radius_m = numeric(),
    catchment_radius = character(),
    reporting_role = character(),
    route_count = integer(),
    delivery_count = numeric(),
    deliveries_per_route = numeric(),
    total_route_km = numeric(),
    covered_area_km2 = numeric(),
    km_per_delivery = numeric(),
    route_km_per_km2 = numeric(),
    deliveries_per_km2 = numeric(),
    km_per_delivery_per_km2 = numeric(),
    route_km_per_30000m2 = numeric(),
    deliveries_per_30000m2 = numeric(),
    km_per_delivery_per_30000m2 = numeric(),
    geography_note = character(),
    interpretation_status = character(),
    stringsAsFactors = FALSE
  )
}

build_pickup_area_ccny_customer_pickup_vehicle_km_area_sensitivity <- function(coverage_table,
                                                                               operational_routes,
                                                                               customer_behavior,
                                                                               config,
                                                                               benchmark_radii_m,
                                                                               area_unit_m2) {
  scenario_inputs <- build_pickup_area_customer_pickup_car_sensitivity_scenarios(customer_behavior, config)
  if (nrow(scenario_inputs) == 0) {
    return(empty_pickup_area_ccny_customer_pickup_vehicle_km_area_sensitivity())
  }

  benchmark_coverage <- coverage_table[
    coverage_table$catchment_radius_m %in% benchmark_radii_m &
      coverage_table$pickup_point_group %in% c("all_10_pickup_points", "central_7_pickup_points"),
    ,
    drop = FALSE
  ]
  route_scopes <- list(full_oslo_pilot_scope = operational_routes$full_oslo_pilot_scope)
  ccny_route_group_classifications <- build_pickup_area_ccny_route_group_classifications(
    operational_routes$ccny_route_summary
  )
  rows <- list()
  row_index <- 1L

  for (scope_name in names(route_scopes)) {
    ccny_routes <- route_scopes[[scope_name]][route_scopes[[scope_name]]$delivery_mode == "ccny", , drop = FALSE]
    ccny_routes <- attach_pickup_area_ccny_route_group_classification(
      ccny_routes,
      ccny_route_group_classifications
    )
    for (i in seq_len(nrow(benchmark_coverage))) {
      pickup_point_group <- benchmark_coverage$pickup_point_group[[i]]
      included_routes <- filter_pickup_area_ccny_routes_for_pickup_point_group(ccny_routes, pickup_point_group)
      route_summary <- summarize_pickup_area_routes_with_unique_orders(included_routes)
      covered_area_km2 <- benchmark_coverage$deoverlapped_union_area_km2[[i]]
      coverage_scenarios <- add_pickup_area_catchment_average_distance_scenario(
        scenario_inputs,
        benchmark_coverage$catchment_radius_m[[i]]
      )

      for (scenario_index in seq_len(nrow(coverage_scenarios))) {
        scenario <- coverage_scenarios[scenario_index, , drop = FALSE]
        customer_pickup_car_trips <- route_summary$unique_order_count * scenario$customer_pickup_car_share_pct / 100
        customer_pickup_car_km <- customer_pickup_car_trips *
          scenario$customer_pickup_car_roundtrip_km *
          scenario$effective_marginal_trip_factor
        total_vehicle_km <- route_summary$total_route_km + customer_pickup_car_km
        rows[[row_index]] <- data.frame(
          operational_scope = scope_name,
          pickup_point_group = pickup_point_group,
          catchment_radius_m = benchmark_coverage$catchment_radius_m[[i]],
          catchment_radius = paste0(benchmark_coverage$catchment_radius_m[[i]] / 1000, " km"),
          customer_car_scenario = scenario$customer_car_scenario,
          customer_car_scenario_label = scenario$customer_car_scenario_label,
          scenario_role = scenario$scenario_role,
          route_count = route_summary$route_count,
          completed_delivery_count = route_summary$completed_delivery_count,
          unique_order_count = route_summary$unique_order_count,
          ikea_route_km = round(route_summary$total_route_km, 3),
          customer_pickup_car_share_pct = scenario$customer_pickup_car_share_pct,
          customer_pickup_car_roundtrip_km = scenario$customer_pickup_car_roundtrip_km,
          effective_marginal_trip_factor = scenario$effective_marginal_trip_factor,
          customer_pickup_car_trips = round(customer_pickup_car_trips, 3),
          customer_pickup_car_km = round(customer_pickup_car_km, 3),
          total_vehicle_km = round(total_vehicle_km, 3),
          covered_area_km2 = covered_area_km2,
          area_unit_m2 = area_unit_m2,
          route_km_per_completed_delivery = round(
            safe_pickup_area_ratio(route_summary$total_route_km, route_summary$completed_delivery_count),
            6
          ),
          total_vehicle_km_per_completed_delivery = round(
            safe_pickup_area_ratio(total_vehicle_km, route_summary$completed_delivery_count),
            6
          ),
          total_vehicle_km_per_unique_order = round(
            safe_pickup_area_ratio(total_vehicle_km, route_summary$unique_order_count),
            6
          ),
          customer_pickup_car_km_per_unique_order = round(
            safe_pickup_area_ratio(customer_pickup_car_km, route_summary$unique_order_count),
            6
          ),
          total_vehicle_km_per_km2 = round(safe_pickup_area_ratio(total_vehicle_km, covered_area_km2), 6),
          total_vehicle_km_per_30000m2 = round(
            safe_pickup_area_ratio(total_vehicle_km, covered_area_km2) * (area_unit_m2 / 1e6),
            6
          ),
          total_vehicle_km_per_completed_delivery_per_km2 = round(
            safe_pickup_area_ratio(
              safe_pickup_area_ratio(total_vehicle_km, route_summary$completed_delivery_count),
              covered_area_km2
            ),
            9
          ),
          above3_car_respondent_count = scenario$above3_car_respondent_count,
          above3_car_share_basis = scenario$above3_car_share_basis,
          sensitivity_status = scenario$sensitivity_status,
          ready_for_emissions_claim = FALSE,
          interpretation_status = "exploratory_vehicle_km_sensitivity_not_emissions_claim",
          stringsAsFactors = FALSE
        )
        row_index <- row_index + 1L
      }
    }
  }

  dplyr::bind_rows(rows) |>
    dplyr::arrange(
      operational_scope,
      pickup_point_group,
      catchment_radius_m,
      match(customer_car_scenario, c(
        "route_only",
        "low",
        "baseline",
        "catchment_average_distance_sensitivity",
        "high",
        "above3_tail_sensitivity"
      ))
    )
}

empty_pickup_area_ccny_customer_pickup_vehicle_km_area_sensitivity <- function() {
  data.frame(
    operational_scope = character(),
    pickup_point_group = character(),
    catchment_radius_m = numeric(),
    catchment_radius = character(),
    customer_car_scenario = character(),
    customer_car_scenario_label = character(),
    scenario_role = character(),
    route_count = integer(),
    completed_delivery_count = numeric(),
    unique_order_count = numeric(),
    ikea_route_km = numeric(),
    customer_pickup_car_share_pct = numeric(),
    customer_pickup_car_roundtrip_km = numeric(),
    effective_marginal_trip_factor = numeric(),
    customer_pickup_car_trips = numeric(),
    customer_pickup_car_km = numeric(),
    total_vehicle_km = numeric(),
    covered_area_km2 = numeric(),
    area_unit_m2 = numeric(),
    route_km_per_completed_delivery = numeric(),
    total_vehicle_km_per_completed_delivery = numeric(),
    total_vehicle_km_per_unique_order = numeric(),
    customer_pickup_car_km_per_unique_order = numeric(),
    total_vehicle_km_per_km2 = numeric(),
    total_vehicle_km_per_30000m2 = numeric(),
    total_vehicle_km_per_completed_delivery_per_km2 = numeric(),
    above3_car_respondent_count = numeric(),
    above3_car_share_basis = character(),
    sensitivity_status = character(),
    ready_for_emissions_claim = logical(),
    interpretation_status = character(),
    stringsAsFactors = FALSE
  )
}

build_pickup_area_customer_pickup_car_sensitivity_scenarios <- function(customer_behavior, config) {
  first_pass <- load_pickup_area_ccny_customer_pickup_vehicle_km_first_pass(customer_behavior, config)
  survey_radius_support <- load_pickup_area_survey_pickup_time_mode_radius_support(customer_behavior, config)
  if (nrow(first_pass) == 0) {
    return(empty_pickup_area_customer_pickup_car_sensitivity_scenarios())
  }

  scenario_rows <- first_pass[
    first_pass$scenario %in% c("low", "baseline", "high"),
    ,
    drop = FALSE
  ]
  scenario_rows <- scenario_rows[match(c("low", "baseline", "high"), scenario_rows$scenario), , drop = FALSE]
  scenario_rows <- scenario_rows[!is.na(scenario_rows$scenario), , drop = FALSE]
  baseline_marginal_factor <- first_pickup_area_numeric(
    first_pass$effective_marginal_trip_factor[first_pass$scenario == "baseline"]
  )
  if (is.na(baseline_marginal_factor)) {
    baseline_marginal_factor <- first_pickup_area_numeric(first_pass$effective_marginal_trip_factor)
  }

  route_only <- data.frame(
    customer_car_scenario = "route_only",
    customer_car_scenario_label = "Route only",
    scenario_role = "route_only_benchmark",
    customer_pickup_car_share_pct = 0,
    customer_pickup_car_roundtrip_km = 0,
    effective_marginal_trip_factor = ifelse(is.na(baseline_marginal_factor), 0, baseline_marginal_factor),
    above3_car_respondent_count = 0,
    above3_car_share_basis = "not_applicable_route_only",
    sensitivity_status = "route_only_current_area_benchmark",
    stringsAsFactors = FALSE
  )
  low_high <- data.frame(
    customer_car_scenario = scenario_rows$scenario,
    customer_car_scenario_label = dplyr::recode(
      scenario_rows$scenario,
      low = "Low customer car-km",
      baseline = "Baseline customer car-km",
      high = "High customer car-km",
      .default = scenario_rows$scenario
    ),
    scenario_role = "existing_customer_pickup_car_assumption",
    customer_pickup_car_share_pct = scenario_rows$pickup_car_share_pct,
    customer_pickup_car_roundtrip_km = scenario_rows$pickup_car_roundtrip_km,
    effective_marginal_trip_factor = scenario_rows$effective_marginal_trip_factor,
    above3_car_respondent_count = 0,
    above3_car_share_basis = "not_applicable_existing_low_baseline_high_scenario",
    sensitivity_status = "exploratory_existing_customer_car_scenario_not_emissions_claim",
    stringsAsFactors = FALSE
  )
  above3 <- build_pickup_area_above3_tail_customer_car_scenario(
    survey_radius_support,
    baseline_marginal_factor
  )

  dplyr::bind_rows(route_only, low_high, above3)
}

add_pickup_area_catchment_average_distance_scenario <- function(scenario_inputs,
                                                               catchment_radius_m,
                                                               car_circuity_factor = 1.35) {
  baseline <- scenario_inputs[
    scenario_inputs$customer_car_scenario == "baseline",
    ,
    drop = FALSE
  ][1, , drop = FALSE]
  if (nrow(baseline) == 0 || is.na(catchment_radius_m)) {
    return(scenario_inputs)
  }

  catchment_radius_km <- catchment_radius_m / 1000
  average_one_way_straight_line_km <- (2 / 3) * catchment_radius_km
  catchment_roundtrip_km <- 2 * average_one_way_straight_line_km * car_circuity_factor
  catchment_scenario <- data.frame(
    customer_car_scenario = "catchment_average_distance_sensitivity",
    customer_car_scenario_label = "Catchment-average distance",
    scenario_role = "catchment_average_distance_sensitivity",
    customer_pickup_car_share_pct = baseline$customer_pickup_car_share_pct,
    customer_pickup_car_roundtrip_km = round(catchment_roundtrip_km, 6),
    effective_marginal_trip_factor = baseline$effective_marginal_trip_factor,
    above3_car_respondent_count = 0,
    above3_car_share_basis = paste0(
      "not_applicable_catchment_average_distance_",
      "average_one_way_straight_line_2_over_3_radius_car_circuity_factor_",
      car_circuity_factor
    ),
    sensitivity_status = "exploratory_catchment_average_distance_sensitivity_not_emissions_claim",
    stringsAsFactors = FALSE
  )

  dplyr::bind_rows(scenario_inputs, catchment_scenario)
}

empty_pickup_area_customer_pickup_car_sensitivity_scenarios <- function() {
  data.frame(
    customer_car_scenario = character(),
    customer_car_scenario_label = character(),
    scenario_role = character(),
    customer_pickup_car_share_pct = numeric(),
    customer_pickup_car_roundtrip_km = numeric(),
    effective_marginal_trip_factor = numeric(),
    above3_car_respondent_count = numeric(),
    above3_car_share_basis = character(),
    sensitivity_status = character(),
    stringsAsFactors = FALSE
  )
}

build_pickup_area_above3_tail_customer_car_scenario <- function(survey_radius_support,
                                                               baseline_marginal_factor) {
  if (nrow(survey_radius_support) == 0) {
    return(data.frame(
      customer_car_scenario = "above3_tail_sensitivity",
      customer_car_scenario_label = "Above-3km car tail",
      scenario_role = "above3_survey_tail_sensitivity",
      customer_pickup_car_share_pct = 0,
      customer_pickup_car_roundtrip_km = 0,
      effective_marginal_trip_factor = ifelse(is.na(baseline_marginal_factor), 0, baseline_marginal_factor),
      above3_car_respondent_count = 0,
      above3_car_share_basis = "survey_radius_support_missing",
      sensitivity_status = "pending_missing_survey_time_mode_radius_support",
      stringsAsFactors = FALSE
    ))
  }

  denominator <- sum(suppressWarnings(as.numeric(survey_radius_support$n)), na.rm = TRUE)
  above3_car <- survey_radius_support[
    survey_radius_support$mode_group == "car" &
      survey_radius_support$straight_line_equivalent_radius_category == "above_3km",
    ,
    drop = FALSE
  ]
  above3_n <- sum(suppressWarnings(as.numeric(above3_car$n)), na.rm = TRUE)
  weighted_one_way_path_km <- safe_pickup_area_ratio(
    sum(
      suppressWarnings(as.numeric(above3_car$n)) *
        suppressWarnings(as.numeric(above3_car$estimated_path_distance_midpoint_km)),
      na.rm = TRUE
    ),
    above3_n
  )
  data.frame(
    customer_car_scenario = "above3_tail_sensitivity",
    customer_car_scenario_label = "Above-3km car tail",
    scenario_role = "above3_survey_tail_sensitivity",
    customer_pickup_car_share_pct = round(100 * safe_pickup_area_ratio(above3_n, denominator), 6),
    customer_pickup_car_roundtrip_km = round(2 * weighted_one_way_path_km, 6),
    effective_marginal_trip_factor = ifelse(is.na(baseline_marginal_factor), 0, baseline_marginal_factor),
    above3_car_respondent_count = above3_n,
    above3_car_share_basis = "car_mode_rows_with_straight_line_equivalent_radius_category_above_3km_as_share_of_answered_time_mode_rows",
    sensitivity_status = "exploratory_above3_tail_vehicle_km_sensitivity_not_headline_catchment",
    stringsAsFactors = FALSE
  )
}

load_pickup_area_ccny_customer_pickup_vehicle_km_first_pass <- function(customer_behavior, config) {
  if (!is.null(customer_behavior) && !is.null(customer_behavior$ccny_customer_pickup_vehicle_km_first_pass)) {
    return(customer_behavior$ccny_customer_pickup_vehicle_km_first_pass)
  }
  path <- file.path(
    codezero_output_stage_dir(config, "exploratory_analysis"),
    "customer_behavior",
    "tables",
    "ccny_customer_pickup_vehicle_km_first_pass.csv"
  )
  if (!file.exists(path)) {
    return(data.frame())
  }
  read.csv(path, check.names = FALSE)
}

load_pickup_area_survey_pickup_time_mode_radius_support <- function(customer_behavior, config) {
  if (!is.null(customer_behavior) && !is.null(customer_behavior$survey_pickup_time_mode_radius_support)) {
    return(customer_behavior$survey_pickup_time_mode_radius_support)
  }
  path <- file.path(
    codezero_output_stage_dir(config, "exploratory_analysis"),
    "customer_behavior",
    "tables",
    "survey_pickup_time_mode_radius_support.csv"
  )
  if (!file.exists(path)) {
    return(data.frame())
  }
  read.csv(path, check.names = FALSE)
}

filter_pickup_area_ccny_routes_for_pickup_point_group <- function(ccny_routes, pickup_point_group) {
  if (pickup_point_group == "central_7_pickup_points") {
    return(ccny_routes[
      ccny_routes$ccny_pickup_point_group_classification == "all_pickup_stops_in_central_7",
      ,
      drop = FALSE
    ])
  }
  ccny_routes
}

summarize_pickup_area_routes_with_unique_orders <- function(routes) {
  data.frame(
    route_count = nrow(routes),
    completed_delivery_count = sum(suppressWarnings(as.numeric(routes$completed_delivery_rows)), na.rm = TRUE),
    unique_order_count = sum(suppressWarnings(as.numeric(routes$unique_orders)), na.rm = TRUE),
    total_route_km = sum(suppressWarnings(as.numeric(routes$route_distance_km)), na.rm = TRUE),
    stringsAsFactors = FALSE
  )
}

build_pickup_area_home_delivery_route_filtering_summary <- function(benchmark_table,
                                                                    operational_routes,
                                                                    distance_outlier_summary = NULL,
                                                                    area_unit_m2 = 30000) {
  publishable <- benchmark_table[
    benchmark_table$delivery_mode == "home_delivery" &
      benchmark_table$geography_track == "publishable_postcode_centroid_first_pass",
    ,
    drop = FALSE
  ]
  if (nrow(publishable) == 0) {
    return(empty_pickup_area_home_delivery_route_filtering_summary())
  }
  publishable$distance_eligible_route_count <- publishable$route_count
  publishable$distance_eligible_delivery_count <- publishable$delivery_count
  if (!is.null(distance_outlier_summary) && nrow(distance_outlier_summary) == 1) {
    restore_spatial_counts <-
      publishable$operational_scope == "full_oslo_pilot_scope" &
      publishable$pickup_point_group == "central_7_pickup_points" &
      publishable$catchment_radius_m == 3000 &
      publishable$route_inclusion_rule %in% c(
        "all_stops_inside_selected_catchment",
        "any_stop_inside_selected_catchment"
      )
    publishable$route_count[restore_spatial_counts] <-
      publishable$route_count[restore_spatial_counts] +
      distance_outlier_summary$routes_temporarily_excluded
    publishable$delivery_count[restore_spatial_counts] <-
      publishable$delivery_count[restore_spatial_counts] +
      distance_outlier_summary$completed_deliveries_temporarily_excluded
    publishable$deliveries_per_30000m2[restore_spatial_counts] <- round(
      safe_pickup_area_ratio(
        publishable$delivery_count[restore_spatial_counts],
        publishable$covered_area_km2[restore_spatial_counts]
      ) * (area_unit_m2 / 1e6),
      6
    )
  }

  scope_totals <- build_pickup_area_home_delivery_scope_totals(operational_routes)
  primary <- publishable[
    publishable$route_inclusion_rule == "all_stops_inside_selected_catchment",
    ,
    drop = FALSE
  ]
  any_inside <- publishable[
    publishable$route_inclusion_rule == "any_stop_inside_selected_catchment",
    ,
    drop = FALSE
  ]

  primary_summary <- format_pickup_area_home_delivery_route_filtering_rows(
    rows = primary,
    scope_totals = scope_totals,
    summary_route_inclusion_rule = "all_stops_inside_selected_catchment",
    summary_classification = "primary_all_stops_inside",
    primary_comparison_inclusion = TRUE
  )

  key_columns <- c("operational_scope", "pickup_point_group", "catchment_radius_m")
  mixed <- dplyr::left_join(
    any_inside,
    primary[, c(
      key_columns,
      "route_count", "delivery_count", "total_route_km",
      "distance_eligible_route_count", "distance_eligible_delivery_count"
    ), drop = FALSE],
    by = key_columns,
    suffix = c("_any", "_all")
  )
  if (nrow(mixed) > 0) {
    mixed$route_count <- pmax(mixed$route_count_any - mixed$route_count_all, 0)
    mixed$delivery_count <- pmax(mixed$delivery_count_any - mixed$delivery_count_all, 0)
    mixed$total_route_km <- pmax(mixed$total_route_km_any - mixed$total_route_km_all, 0)
    mixed$distance_eligible_route_count <- pmax(
      mixed$distance_eligible_route_count_any - mixed$distance_eligible_route_count_all,
      0
    )
    mixed$distance_eligible_delivery_count <- pmax(
      mixed$distance_eligible_delivery_count_any - mixed$distance_eligible_delivery_count_all,
      0
    )
    mixed$route_inclusion_rule <- "some_stops_inside_selected_catchment"
    mixed$route_classification <- "some_stops_inside_selected_catchment"
    mixed$route_km_per_30000m2 <- round(safe_pickup_area_ratio(mixed$total_route_km, mixed$covered_area_km2) * (area_unit_m2 / 1e6), 6)
    mixed$deliveries_per_30000m2 <- round(safe_pickup_area_ratio(mixed$delivery_count, mixed$covered_area_km2) * (area_unit_m2 / 1e6), 6)
  }
  mixed_summary <- format_pickup_area_home_delivery_route_filtering_rows(
    rows = mixed,
    scope_totals = scope_totals,
    summary_route_inclusion_rule = "some_stops_inside_selected_catchment",
    summary_classification = "sensitivity_mixed_inside_outside_route",
    primary_comparison_inclusion = FALSE
  )

  dplyr::bind_rows(primary_summary, mixed_summary) |>
    dplyr::arrange(
      operational_scope,
      pickup_point_group,
      catchment_radius_m,
      dplyr::desc(primary_comparison_inclusion),
      route_inclusion_rule
    )
}

empty_pickup_area_home_delivery_route_filtering_summary <- function() {
  data.frame(
    operational_scope = character(),
    geography_track = character(),
    pickup_point_group = character(),
    catchment_radius_m = numeric(),
    area_definition = character(),
    route_inclusion_rule = character(),
    route_classification_summary = character(),
    primary_comparison_inclusion = logical(),
    route_count = integer(),
    delivery_count = numeric(),
    distance_eligible_route_count = integer(),
    distance_eligible_delivery_count = numeric(),
    total_route_km = numeric(),
    all_home_delivery_route_count = integer(),
    all_home_delivery_delivery_count = numeric(),
    share_of_all_home_delivery_routes = numeric(),
    share_of_all_home_delivery_deliveries = numeric(),
    covered_area_km2 = numeric(),
    area_unit_m2 = numeric(),
    route_km_per_30000m2 = numeric(),
    deliveries_per_30000m2 = numeric(),
    spatial_geography_status = character(),
    privacy_status = character(),
    interpretation_status = character(),
    stringsAsFactors = FALSE
  )
}

build_pickup_area_home_delivery_scope_totals <- function(operational_routes) {
  route_scopes <- list(full_oslo_pilot_scope = operational_routes$full_oslo_pilot_scope)
  if (!is.null(operational_routes$payload_harmonized_scope)) {
    route_scopes$payload_harmonized_scope <- operational_routes$payload_harmonized_scope
  }
  rows <- lapply(names(route_scopes), function(scope_name) {
    home_routes <- route_scopes[[scope_name]][route_scopes[[scope_name]]$delivery_mode == "home_delivery", , drop = FALSE]
    summary <- summarize_pickup_area_routes(home_routes)
    data.frame(
      operational_scope = scope_name,
      all_home_delivery_route_count = summary$route_count,
      all_home_delivery_delivery_count = summary$delivery_count,
      all_home_delivery_total_route_km = summary$total_route_km,
      stringsAsFactors = FALSE
    )
  })
  dplyr::bind_rows(rows)
}

format_pickup_area_home_delivery_route_filtering_rows <- function(rows,
                                                                  scope_totals,
                                                                  summary_route_inclusion_rule,
                                                                  summary_classification,
                                                                  primary_comparison_inclusion) {
  if (is.null(rows) || nrow(rows) == 0) {
    return(empty_pickup_area_home_delivery_route_filtering_summary())
  }
  rows <- dplyr::left_join(rows, scope_totals, by = "operational_scope")
  rows$route_count <- suppressWarnings(as.integer(rows$route_count))
  rows$delivery_count <- suppressWarnings(as.numeric(rows$delivery_count))
  rows$distance_eligible_route_count <- suppressWarnings(as.integer(rows$distance_eligible_route_count))
  rows$distance_eligible_delivery_count <- suppressWarnings(as.numeric(rows$distance_eligible_delivery_count))
  rows$total_route_km <- suppressWarnings(as.numeric(rows$total_route_km))
  rows$route_count[is.na(rows$route_count)] <- 0L
  rows$delivery_count[is.na(rows$delivery_count)] <- 0
  rows$distance_eligible_route_count[is.na(rows$distance_eligible_route_count)] <- 0L
  rows$distance_eligible_delivery_count[is.na(rows$distance_eligible_delivery_count)] <- 0
  rows$total_route_km[is.na(rows$total_route_km)] <- 0
  data.frame(
    operational_scope = rows$operational_scope,
    geography_track = rows$geography_track,
    pickup_point_group = rows$pickup_point_group,
    catchment_radius_m = rows$catchment_radius_m,
    area_definition = paste0(rows$pickup_point_group, "_", rows$catchment_radius_m / 1000, "km"),
    route_inclusion_rule = summary_route_inclusion_rule,
    route_classification_summary = summary_classification,
    primary_comparison_inclusion = primary_comparison_inclusion,
    route_count = rows$route_count,
    delivery_count = rows$delivery_count,
    distance_eligible_route_count = rows$distance_eligible_route_count,
    distance_eligible_delivery_count = rows$distance_eligible_delivery_count,
    total_route_km = round(rows$total_route_km, 3),
    all_home_delivery_route_count = rows$all_home_delivery_route_count,
    all_home_delivery_delivery_count = rows$all_home_delivery_delivery_count,
    share_of_all_home_delivery_routes = round(safe_pickup_area_ratio(rows$route_count, rows$all_home_delivery_route_count), 6),
    share_of_all_home_delivery_deliveries = round(safe_pickup_area_ratio(rows$delivery_count, rows$all_home_delivery_delivery_count), 6),
    covered_area_km2 = rows$covered_area_km2,
    area_unit_m2 = rows$area_unit_m2,
    route_km_per_30000m2 = rows$route_km_per_30000m2,
    deliveries_per_30000m2 = rows$deliveries_per_30000m2,
    spatial_geography_status = rows$spatial_geography_status,
    privacy_status = "publishable_postcode_centroids_no_home_addresses",
    interpretation_status = "exploratory_route_filtering_not_boundary_clipped",
    stringsAsFactors = FALSE
  )
}

build_pickup_area_ccny_benchmark_rows <- function(route_scopes,
                                                 benchmark_coverage,
                                                 area_unit_m2,
                                                 ccny_route_group_classifications) {
  rows <- list()
  row_index <- 1L
  for (scope_name in names(route_scopes)) {
    scope_routes <- route_scopes[[scope_name]]
    ccny_routes <- scope_routes[scope_routes$delivery_mode == "ccny", , drop = FALSE]
    ccny_routes <- attach_pickup_area_ccny_route_group_classification(
      ccny_routes,
      ccny_route_group_classifications
    )
    for (i in seq_len(nrow(benchmark_coverage))) {
      pickup_point_group <- benchmark_coverage$pickup_point_group[[i]]
      if (pickup_point_group == "central_7_pickup_points") {
        included_routes <- ccny_routes[
          ccny_routes$ccny_pickup_point_group_classification == "all_pickup_stops_in_central_7",
          ,
          drop = FALSE
        ]
        route_inclusion_rule <- "all_ccny_pickup_stops_in_central_7"
        route_classification <- "all_pickup_stops_in_central_7"
      } else {
        included_routes <- ccny_routes
        route_inclusion_rule <- "observed_ccny_routes_all_10_pickup_points"
        route_classification <- "observed_all_10_ccny_routes"
      }
      route_summary <- summarize_pickup_area_routes(included_routes)
      rows[[row_index]] <- build_pickup_area_benchmark_row(
        delivery_mode = "ccny",
        operational_scope = scope_name,
        geography_track = "ccny_pickup_catchment_reference",
        pickup_point_group = pickup_point_group,
        catchment_radius_m = benchmark_coverage$catchment_radius_m[[i]],
        route_inclusion_rule = route_inclusion_rule,
        route_classification = route_classification,
        route_summary = route_summary,
        covered_area_km2 = benchmark_coverage$deoverlapped_union_area_km2[[i]],
        area_unit_m2 = area_unit_m2,
        spatial_geography_status = "ccny_pickup_point_group_classification_available",
        privacy_status = "no_home_address_geography_used"
      )
      row_index <- row_index + 1L
    }
  }
  dplyr::bind_rows(rows)
}

attach_pickup_area_ccny_route_group_classification <- function(ccny_routes,
                                                              ccny_route_group_classifications) {
  if (nrow(ccny_routes) == 0) {
    ccny_routes$ccny_pickup_point_group_classification <- character()
    return(ccny_routes)
  }
  if (is.null(ccny_route_group_classifications) || nrow(ccny_route_group_classifications) == 0) {
    ccny_routes$ccny_pickup_point_group_classification <- "missing_or_unknown_pickup_point"
    return(ccny_routes)
  }
  dplyr::left_join(
    ccny_routes,
    ccny_route_group_classifications[, c(
      "route_key",
      "ccny_pickup_point_group_classification",
      "ccny_pickup_point_count",
      "ccny_central_pickup_point_count",
      "ccny_excluded_pickup_point_count",
      "ccny_unknown_pickup_point_count"
    ), drop = FALSE],
    by = "route_key"
  ) |>
    dplyr::mutate(
      ccny_pickup_point_group_classification = dplyr::if_else(
        is.na(ccny_pickup_point_group_classification),
        "missing_or_unknown_pickup_point",
        ccny_pickup_point_group_classification
      )
    )
}

build_pickup_area_ccny_route_group_classifications <- function(ccny_route_summary) {
  if (is.null(ccny_route_summary) || nrow(ccny_route_summary) == 0) {
    return(empty_pickup_area_ccny_route_group_classifications())
  }
  if (!all(c("ccny_route_id", "collection_addresses_raw") %in% names(ccny_route_summary))) {
    return(empty_pickup_area_ccny_route_group_classifications())
  }

  route_rows <- lapply(seq_len(nrow(ccny_route_summary)), function(i) {
    addresses <- split_pickup_area_collapsed_values(ccny_route_summary$collection_addresses_raw[[i]])
    if (length(addresses) == 0) {
      addresses <- NA_character_
    }
    classified <- lapply(addresses, classify_pickup_area_ccny_collection_address)
    classified <- dplyr::bind_rows(classified)
    data.frame(
      route_key = ccny_route_summary$ccny_route_id[[i]],
      ccny_pickup_point_count = length(addresses),
      ccny_central_pickup_point_count = sum(classified$included_in_central_7 %in% TRUE, na.rm = TRUE),
      ccny_excluded_pickup_point_count = sum(classified$included_in_central_7 %in% FALSE, na.rm = TRUE),
      ccny_unknown_pickup_point_count = sum(is.na(classified$included_in_central_7)),
      ccny_pickup_point_names = paste(sort(unique(classified$pickup_point_name[!is.na(classified$pickup_point_name)])), collapse = " | "),
      ccny_pickup_point_match_status = paste(sort(unique(classified$match_status)), collapse = " | "),
      stringsAsFactors = FALSE
    )
  })

  dplyr::bind_rows(route_rows) |>
    dplyr::mutate(
      ccny_pickup_point_group_classification = dplyr::case_when(
        ccny_unknown_pickup_point_count > 0 ~ "missing_or_unknown_pickup_point",
        ccny_excluded_pickup_point_count == 0 ~ "all_pickup_stops_in_central_7",
        ccny_central_pickup_point_count == 0 ~ "no_pickup_stops_in_central_7",
        TRUE ~ "mixed_central_7_and_excluded"
      )
    )
}

empty_pickup_area_ccny_route_group_classifications <- function() {
  data.frame(
    route_key = character(),
    ccny_pickup_point_count = integer(),
    ccny_central_pickup_point_count = integer(),
    ccny_excluded_pickup_point_count = integer(),
    ccny_unknown_pickup_point_count = integer(),
    ccny_pickup_point_names = character(),
    ccny_pickup_point_match_status = character(),
    ccny_pickup_point_group_classification = character(),
    stringsAsFactors = FALSE
  )
}

classify_pickup_area_ccny_collection_address <- function(address) {
  normalized <- normalize_pickup_area_ccny_collection_address(address)
  matched <- function(name, included_in_central_7, status = "matched_ccny_pickup_point") {
    data.frame(
      pickup_point_name = name,
      included_in_central_7 = included_in_central_7,
      match_status = status,
      stringsAsFactors = FALSE
    )
  }

  if (is.na(normalized) || normalized == "") {
    return(matched(NA_character_, NA, "missing_collection_address"))
  }
  if (grepl("lysehagan", normalized)) {
    return(matched("Ullern Idrettspark", FALSE))
  }
  if (grepl("holmliaveien", normalized)) {
    return(matched("Rosenholm", FALSE))
  }
  if (grepl("nedre prinsdals|jernbanesvingen", normalized)) {
    return(matched("Hauketo stasjon parkering", FALSE, "matched_or_related_excluded_pickup_point"))
  }
  if (grepl("bjolsen|bjolsengata", normalized)) {
    return(matched("Bjølsen", TRUE))
  }
  if (grepl("middelthuns", normalized)) {
    return(matched("Frognerbadet parkering", TRUE))
  }
  if (grepl("hollendergata", normalized)) {
    return(matched("Grønland", TRUE))
  }
  if (grepl("sofienberggata", normalized)) {
    return(matched("Grûnerløkka", TRUE))
  }
  if (grepl("vogts", normalized)) {
    return(matched("Torshov", TRUE))
  }
  if (grepl("bogstadveien", normalized)) {
    return(matched("Majorstuen", TRUE))
  }
  if (grepl("stortorvet|mollergata", normalized)) {
    return(matched("Stortorvet", TRUE))
  }
  matched(NA_character_, NA, "unmatched_collection_address")
}

normalize_pickup_area_ccny_collection_address <- function(address) {
  value <- trimws(as.character(address))
  if (length(value) == 0 || is.na(value) || value == "") {
    return(NA_character_)
  }
  value <- iconv(value, to = "ASCII//TRANSLIT")
  tolower(value)
}

build_pickup_area_ccny_route_group_audit <- function(route_scopes,
                                                     ccny_route_group_classifications) {
  rows <- list()
  row_index <- 1L
  for (scope_name in names(route_scopes)) {
    scope_routes <- route_scopes[[scope_name]]
    ccny_routes <- scope_routes[scope_routes$delivery_mode == "ccny", , drop = FALSE]
    ccny_routes <- attach_pickup_area_ccny_route_group_classification(
      ccny_routes,
      ccny_route_group_classifications
    )
    for (pickup_point_group in c("all_10_pickup_points", "central_7_pickup_points")) {
      ccny_routes$primary_comparison_inclusion <- if (pickup_point_group == "all_10_pickup_points") {
        TRUE
      } else {
        ccny_routes$ccny_pickup_point_group_classification == "all_pickup_stops_in_central_7"
      }
      grouped <- ccny_routes |>
        dplyr::group_by(ccny_pickup_point_group_classification, primary_comparison_inclusion) |>
        dplyr::summarise(
          route_count = dplyr::n(),
          delivery_count = sum(suppressWarnings(as.numeric(completed_delivery_rows)), na.rm = TRUE),
          total_route_km = sum(suppressWarnings(as.numeric(route_distance_km)), na.rm = TRUE),
          .groups = "drop"
        )
      for (i in seq_len(nrow(grouped))) {
        rows[[row_index]] <- data.frame(
          operational_scope = scope_name,
          pickup_point_group = pickup_point_group,
          route_inclusion_rule = if (pickup_point_group == "all_10_pickup_points") {
            "observed_ccny_routes_all_10_pickup_points"
          } else {
            "all_ccny_pickup_stops_in_central_7"
          },
          route_classification = grouped$ccny_pickup_point_group_classification[[i]],
          primary_comparison_inclusion = grouped$primary_comparison_inclusion[[i]],
          route_count = grouped$route_count[[i]],
          delivery_count = grouped$delivery_count[[i]],
          total_route_km = round(grouped$total_route_km[[i]], 3),
          interpretation_status = "ccny_pickup_point_group_route_audit_no_partial_route_km_allocation",
          stringsAsFactors = FALSE
        )
        row_index <- row_index + 1L
      }
    }
  }
  dplyr::bind_rows(rows)
}

build_pickup_area_home_delivery_classifications <- function(projected_sites,
                                                           route_effort_by_mode,
                                                           home_spatial_inputs,
                                                           home_delivery_postcode_stops,
                                                           home_delivery_postcode_inventory,
                                                           benchmark_coverage) {
  home_routes <- route_effort_by_mode[route_effort_by_mode$delivery_mode == "home_delivery", , drop = FALSE]
  route_keys <- unique(home_routes$route_key)
  postcode_stops <- home_delivery_postcode_stops
  postcode_inventory <- home_delivery_postcode_inventory
  track_audit <- build_pickup_area_geography_track_audit(home_spatial_inputs, home_routes, postcode_stops)
  rows <- list()
  row_index <- 1L
  for (track_name in names(home_spatial_inputs)) {
    track <- home_spatial_inputs[[track_name]]
    input_status <- pickup_area_track_status_for_home_routes(track_name, track, postcode_stops)
    points <- build_pickup_area_home_delivery_points(home_routes, track_name, track)
    for (i in seq_len(nrow(benchmark_coverage))) {
      group_sites <- pickup_area_group_definitions(projected_sites)[[benchmark_coverage$pickup_point_group[[i]]]]
      classified_routes <- classify_pickup_area_home_routes_for_catchment(
        route_keys = route_keys,
        points = points,
        group_sites = group_sites,
        radius_m = benchmark_coverage$catchment_radius_m[[i]],
        geography_track = track_name,
        input_status = input_status
      )
      classified_routes$pickup_point_group <- benchmark_coverage$pickup_point_group[[i]]
      classified_routes$catchment_radius_m <- benchmark_coverage$catchment_radius_m[[i]]
      rows[[row_index]] <- classified_routes
      row_index <- row_index + 1L
    }
  }
  route_classifications <- dplyr::bind_rows(rows)
  route_spatial_audit <- route_classifications |>
    dplyr::group_by(geography_track, spatial_geography_status, pickup_point_group, catchment_radius_m, route_classification) |>
    dplyr::summarise(
      route_count = dplyr::n(),
      edge_sensitive_route_count = sum(route_edge_sensitivity == "edge_sensitive_within_100m", na.rm = TRUE),
      edge_sensitive_stop_proxy_count = sum(edge_sensitive_stop_proxy_count, na.rm = TRUE),
      .groups = "drop"
    ) |>
    dplyr::arrange(geography_track, pickup_point_group, catchment_radius_m, route_classification)

  list(
    route_classifications = route_classifications,
    route_spatial_audit = route_spatial_audit,
    geography_track_audit = track_audit,
    postcode_inventory = postcode_inventory
  )
}

build_pickup_area_geography_track_audit <- function(home_spatial_inputs, home_routes, postcode_stops) {
  rows <- lapply(names(home_spatial_inputs), function(track_name) {
    track <- home_spatial_inputs[[track_name]]
    data <- track$data
    data_rows <- if (is.data.frame(data)) nrow(data) else 0L
    usable_rows <- if (data_rows > 0 && all(c("latitude", "longitude") %in% names(data))) {
      sum(!is.na(data$latitude) & !is.na(data$longitude))
    } else {
      0L
    }
    data.frame(
      geography_track = track_name,
      coordinate_input_status = pickup_area_track_status_for_home_routes(track_name, track, postcode_stops),
      input_path = ifelse(is.na(track$path), NA_character_, track$path),
      input_rows = data_rows,
      usable_coordinate_rows = usable_rows,
      home_delivery_routes_available = length(unique(home_routes$route_key)),
      home_delivery_postcode_stop_proxies_available = nrow(postcode_stops),
      unique_home_delivery_postcodes_available = length(unique(postcode_stops$postcode)),
      privacy_status = dplyr::case_when(
        track_name == "internal_precision_not_for_public_address_disclosure" ~
          "internal_only_exact_coordinates_never_written_to_outputs",
        track_name == "publishable_postcode_centroid_first_pass" ~
          "publishable_postcode_centroids_no_home_addresses",
        TRUE ~ "not_applicable"
      ),
      stringsAsFactors = FALSE
    )
  })
  dplyr::bind_rows(rows)
}

pickup_area_track_status_for_home_routes <- function(track_name, track, postcode_stops) {
  if (track_name == "publishable_postcode_centroid_first_pass" &&
      !isTRUE(track$available) &&
      track$status == "coordinate_input_file_not_found" &&
      nrow(postcode_stops) > 0) {
    return("postcode_values_available_centroid_file_not_found")
  }
  track$status
}

build_pickup_area_home_delivery_points <- function(home_routes, track_name, track) {
  if (!isTRUE(track$available)) {
    return(data.frame(
      route_key = character(),
      route_slug = character(),
      stop_proxy_id = character(),
      latitude = numeric(),
      longitude = numeric(),
      geography_track = character(),
      stop_proxy_grain = character(),
      stringsAsFactors = FALSE
    ))
  }

  if (track_name == "publishable_postcode_centroid_first_pass") {
    postcode_stops <- build_pickup_area_route_postcode_stops(home_routes)
    if (nrow(postcode_stops) == 0) {
      return(postcode_stops)
    }
    centroids <- track$data[, c("postcode", "latitude", "longitude"), drop = FALSE]
    centroids <- centroids[!duplicated(centroids$postcode), , drop = FALSE]
    points <- dplyr::left_join(postcode_stops, centroids, by = "postcode")
    points$stop_proxy_id <- points$postcode
    points$geography_track <- track_name
    points$stop_proxy_grain <- "route_postcode_centroid"
    return(points[, c("route_key", "route_slug", "stop_proxy_id", "latitude", "longitude", "geography_track", "stop_proxy_grain"), drop = FALSE])
  }

  exact <- track$data
  if (!"route_key" %in% names(exact)) {
    exact$route_key <- NA_character_
  }
  if (!"route_slug" %in% names(exact)) {
    exact$route_slug <- NA_character_
  }
  if (all(is.na(exact$route_key)) && any(!is.na(exact$route_slug))) {
    route_lookup <- unique(home_routes[, c("route_key", "route_slug"), drop = FALSE])
    exact <- dplyr::left_join(
      exact[, setdiff(names(exact), "route_key"), drop = FALSE],
      route_lookup,
      by = "route_slug"
    )
  }
  if (!"stop_proxy_id" %in% names(exact)) {
    exact$stop_proxy_id <- paste0("internal_stop_", seq_len(nrow(exact)))
  }
  exact$geography_track <- track_name
  exact$stop_proxy_grain <- "internal_geocoded_delivery_stop"
  exact[, c("route_key", "route_slug", "stop_proxy_id", "latitude", "longitude", "geography_track", "stop_proxy_grain"), drop = FALSE]
}

build_pickup_area_route_postcode_stops <- function(home_routes) {
  rows <- lapply(seq_len(nrow(home_routes)), function(i) {
    postcodes <- split_pickup_area_collapsed_values(home_routes$postcodes[[i]])
    postcodes <- format_pickup_area_postcode(postcodes)
    postcodes <- postcodes[!is.na(postcodes) & postcodes != ""]
    postcodes <- unique(postcodes)
    if (length(postcodes) == 0) {
      return(data.frame())
    }
    data.frame(
      route_key = home_routes$route_key[[i]],
      route_slug = home_routes$route_slug[[i]],
      postcode = postcodes,
      stringsAsFactors = FALSE
    )
  })
  dplyr::bind_rows(rows)
}

build_pickup_area_home_delivery_postcode_inventory <- function(postcode_stops) {
  if (nrow(postcode_stops) == 0) {
    return(data.frame(
      postcode = character(),
      route_count_with_postcode = integer(),
      stop_proxy_count = integer(),
      postcode_source = character(),
      privacy_status = character(),
      stringsAsFactors = FALSE
    ))
  }
  postcode_stops |>
    dplyr::group_by(postcode) |>
    dplyr::summarise(
      route_count_with_postcode = dplyr::n_distinct(route_key),
      stop_proxy_count = dplyr::n(),
      .groups = "drop"
    ) |>
    dplyr::mutate(
      postcode_source = "home_delivery_route_effort_by_mode_postcodes",
      privacy_status = "postcode_only_no_home_address_or_exact_coordinate"
    ) |>
    dplyr::arrange(postcode)
}

classify_pickup_area_home_routes_for_catchment <- function(route_keys,
                                                           points,
                                                           group_sites,
                                                           radius_m,
                                                           geography_track,
                                                           input_status) {
  if (nrow(points) == 0) {
    return(data.frame(
      route_key = route_keys,
      geography_track = geography_track,
      spatial_geography_status = input_status,
      route_classification = "missing_or_ambiguous_stop_geography",
      classified_stop_proxy_count = 0L,
      inside_stop_proxy_count = 0L,
      outside_stop_proxy_count = 0L,
      missing_stop_proxy_count = 0L,
      edge_sensitive_stop_proxy_count = 0L,
      route_edge_sensitivity = "not_evaluated_missing_geography",
      stringsAsFactors = FALSE
    ))
  }

  projected_points <- project_pickup_area_latlon(points, group_sites)
  missing_point <- is.na(projected_points$x_m) | is.na(projected_points$y_m)
  min_distance_m <- rep(Inf, nrow(projected_points))
  for (i in seq_len(nrow(group_sites))) {
    distance_m <- sqrt((projected_points$x_m - group_sites$x_m[[i]])^2 + (projected_points$y_m - group_sites$y_m[[i]])^2)
    min_distance_m <- pmin(min_distance_m, distance_m)
  }
  projected_points$point_status <- dplyr::case_when(
    missing_point ~ "missing_or_ambiguous_geography",
    min_distance_m <= radius_m ~ "inside_selected_catchment",
    TRUE ~ "outside_selected_catchment"
  )
  projected_points$edge_sensitive <- !missing_point & abs(min_distance_m - radius_m) <= 100

  rows <- lapply(route_keys, function(route_key) {
    route_points <- projected_points[projected_points$route_key == route_key, , drop = FALSE]
    if (nrow(route_points) == 0) {
      return(data.frame(
        route_key = route_key,
        geography_track = geography_track,
        spatial_geography_status = input_status,
        route_classification = "missing_or_ambiguous_stop_geography",
        classified_stop_proxy_count = 0L,
        inside_stop_proxy_count = 0L,
        outside_stop_proxy_count = 0L,
        missing_stop_proxy_count = 0L,
        edge_sensitive_stop_proxy_count = 0L,
        route_edge_sensitivity = "not_evaluated_missing_geography",
        stringsAsFactors = FALSE
      ))
    }
    inside_count <- sum(route_points$point_status == "inside_selected_catchment")
    outside_count <- sum(route_points$point_status == "outside_selected_catchment")
    missing_count <- sum(route_points$point_status == "missing_or_ambiguous_geography")
    edge_count <- sum(route_points$edge_sensitive, na.rm = TRUE)
    route_classification <- dplyr::case_when(
      missing_count > 0 ~ "missing_or_ambiguous_stop_geography",
      inside_count > 0 && outside_count == 0 ~ "all_stops_inside_selected_catchment",
      inside_count > 0 && outside_count > 0 ~ "some_stops_inside_selected_catchment",
      outside_count > 0 && inside_count == 0 ~ "no_stops_inside_selected_catchment",
      TRUE ~ "missing_or_ambiguous_stop_geography"
    )
    route_edge_sensitivity <- ifelse(edge_count > 0, "edge_sensitive_within_100m", "not_edge_sensitive")
    data.frame(
      route_key = route_key,
      geography_track = geography_track,
      spatial_geography_status = input_status,
      route_classification = route_classification,
      classified_stop_proxy_count = nrow(route_points),
      inside_stop_proxy_count = inside_count,
      outside_stop_proxy_count = outside_count,
      missing_stop_proxy_count = missing_count,
      edge_sensitive_stop_proxy_count = edge_count,
      route_edge_sensitivity = route_edge_sensitivity,
      stringsAsFactors = FALSE
    )
  })
  dplyr::bind_rows(rows)
}

build_pickup_area_home_delivery_benchmark_rows <- function(route_scopes,
                                                           benchmark_coverage,
                                                           home_classifications,
                                                           area_unit_m2) {
  rows <- list()
  row_index <- 1L
  rules <- data.frame(
    route_inclusion_rule = c("all_stops_inside_selected_catchment", "any_stop_inside_selected_catchment"),
    included_classes = I(list(
      "all_stops_inside_selected_catchment",
      c("all_stops_inside_selected_catchment", "some_stops_inside_selected_catchment")
    )),
    stringsAsFactors = FALSE
  )

  for (scope_name in names(route_scopes)) {
    scope_routes <- route_scopes[[scope_name]]
    home_routes <- scope_routes[scope_routes$delivery_mode == "home_delivery", , drop = FALSE]
    for (i in seq_len(nrow(benchmark_coverage))) {
      for (track_name in unique(home_classifications$route_classifications$geography_track)) {
        route_class <- home_classifications$route_classifications[
          home_classifications$route_classifications$pickup_point_group == benchmark_coverage$pickup_point_group[[i]] &
            home_classifications$route_classifications$catchment_radius_m == benchmark_coverage$catchment_radius_m[[i]] &
            home_classifications$route_classifications$geography_track == track_name,
          ,
          drop = FALSE
        ]
        for (rule_index in seq_len(nrow(rules))) {
          included_route_keys <- route_class$route_key[
            route_class$route_classification %in% rules$included_classes[[rule_index]] &
              !(route_class$central7_3km_distance_excluded_from_analysis %in% TRUE)
          ]
          included_routes <- home_routes[home_routes$route_key %in% included_route_keys, , drop = FALSE]
          route_summary <- summarize_pickup_area_routes(included_routes)
          status <- if (nrow(route_class) == 0) {
            "coordinate_input_file_not_found"
          } else {
            first_pickup_area_value(route_class$spatial_geography_status)
          }
          rows[[row_index]] <- build_pickup_area_benchmark_row(
            delivery_mode = "home_delivery",
            operational_scope = scope_name,
            geography_track = track_name,
            pickup_point_group = benchmark_coverage$pickup_point_group[[i]],
            catchment_radius_m = benchmark_coverage$catchment_radius_m[[i]],
            route_inclusion_rule = rules$route_inclusion_rule[[rule_index]],
            route_classification = rules$route_inclusion_rule[[rule_index]],
            route_summary = route_summary,
            covered_area_km2 = benchmark_coverage$deoverlapped_union_area_km2[[i]],
            area_unit_m2 = area_unit_m2,
            spatial_geography_status = status,
            privacy_status = dplyr::case_when(
              track_name == "internal_precision_not_for_public_address_disclosure" ~
                "internal_only_exact_coordinates_not_written_to_outputs",
              track_name == "publishable_postcode_centroid_first_pass" ~
                "publishable_postcode_centroids_no_home_addresses",
              TRUE ~ "not_applicable"
            )
          )
          row_index <- row_index + 1L
        }
      }
    }
  }
  dplyr::bind_rows(rows)
}

build_central7_3km_home_distance_telemetry <- function(home_delivery_shipments) {
  empty <- data.frame(
    route_key = character(),
    source_row_count = integer(),
    planned_leg_distance_sum_km = numeric(),
    recorded_driving_time_sum_min = numeric(),
    recorded_total_time_sum_min = numeric(),
    pickup_row_count = integer(),
    return_row_count = integer(),
    sender_code = character(),
    route_origin_context = character(),
    telemetry_scope_status = character(),
    stringsAsFactors = FALSE
  )
  if (is.null(home_delivery_shipments) || nrow(home_delivery_shipments) == 0) {
    return(empty)
  }
  required <- c("delivery_mode", "route_slug")
  if (length(setdiff(required, names(home_delivery_shipments))) > 0) {
    return(empty)
  }

  home <- home_delivery_shipments[
    home_delivery_shipments$delivery_mode == "home_delivery" &
      !is.na(home_delivery_shipments$route_slug) &
      trimws(as.character(home_delivery_shipments$route_slug)) != "",
    ,
    drop = FALSE
  ]
  if (nrow(home) == 0) {
    return(empty)
  }

  numeric_field <- function(data, field) {
    if (!field %in% names(data)) {
      return(rep(NA_real_, nrow(data)))
    }
    suppressWarnings(as.numeric(data[[field]]))
  }
  character_field <- function(data, field) {
    if (!field %in% names(data)) {
      return(rep(NA_character_, nrow(data)))
    }
    as.character(data[[field]])
  }
  sum_or_na <- function(values) {
    values <- values[is.finite(values)]
    if (length(values) == 0) NA_real_ else sum(values)
  }
  first_text <- function(values) {
    values <- trimws(as.character(values))
    values <- values[!is.na(values) & values != ""]
    if (length(values) == 0) NA_character_ else values[[1]]
  }
  extract_sender_code <- function(values) {
    text <- paste(values[!is.na(values)], collapse = ",")
    match <- regmatches(text, regexpr("Sender:[0-9]{3}", text))
    if (length(match) == 0 || match == "") NA_character_ else sub("Sender:", "", match)
  }

  rows <- lapply(split(home, as.character(home$route_slug)), function(data) {
    planned <- numeric_field(data, "home_EstimatedDistance (km)")
    driving <- numeric_field(data, "home_ActualDrivingTime (min)")
    total_time <- numeric_field(data, "home_ActualTotalTime (min)")
    stop_type <- tolower(trimws(character_field(data, "home_StopType")))
    sender_code <- extract_sender_code(character_field(data, "home_RouteTag"))
    pickup_count <- sum(stop_type == "pickup", na.rm = TRUE)
    return_count <- sum(stop_type == "return", na.rm = TRUE)
    telemetry_scope_status <- if (pickup_count > 0 && return_count > 0) {
      "pickup_and_return_rows_present"
    } else if (pickup_count > 0) {
      "pickup_present_return_missing"
    } else if (return_count > 0) {
      "pickup_missing_return_present"
    } else {
      "pickup_and_return_rows_missing"
    }
    origin <- dplyr::case_when(
      sender_code == "091" ~ "IKEA Billingstad (sender 091)",
      sender_code == "095" ~ "IKEA Furuset (sender 095)",
      TRUE ~ "source origin not identified from route tag"
    )
    data.frame(
      route_key = first_text(data$route_slug),
      source_row_count = nrow(data),
      planned_leg_distance_sum_km = sum_or_na(planned),
      recorded_driving_time_sum_min = sum_or_na(driving),
      recorded_total_time_sum_min = sum_or_na(total_time),
      pickup_row_count = pickup_count,
      return_row_count = return_count,
      sender_code = sender_code,
      route_origin_context = origin,
      telemetry_scope_status = telemetry_scope_status,
      stringsAsFactors = FALSE
    )
  })
  dplyr::bind_rows(rows)
}

classify_central7_3km_home_delivery_distance_outliers <- function(routes,
                                                                   route_classifications,
                                                                   home_delivery_shipments = NULL) {
  required_route_columns <- c(
    "route_key", "delivery_mode", "route_distance_km", "completed_delivery_rows"
  )
  missing_route_columns <- setdiff(required_route_columns, names(routes))
  if (length(missing_route_columns) > 0) {
    stop(
      "Central 7 / 3 km distance outlier classification is missing route fields: ",
      paste(missing_route_columns, collapse = ", "),
      call. = FALSE
    )
  }

  central_rows <- route_classifications[
    route_classifications$geography_track == "publishable_postcode_centroid_first_pass" &
      route_classifications$pickup_point_group == "central_7_pickup_points" &
      route_classifications$catchment_radius_m == 3000 &
      route_classifications$route_classification == "all_stops_inside_selected_catchment",
    ,
    drop = FALSE
  ]
  central_keys <- unique(central_rows$route_key)
  central_routes <- routes[
    routes$delivery_mode == "home_delivery" & routes$route_key %in% central_keys,
    ,
    drop = FALSE
  ]
  distance_values <- suppressWarnings(as.numeric(central_routes$route_distance_km))
  positive <- is.finite(distance_values) & distance_values > 0
  reference_values <- distance_values[positive]
  if (length(reference_values) < 8) {
    stop(
      "At least eight positive-distance central 7 / 3 km home-delivery routes are required for outlier classification.",
      call. = FALSE
    )
  }

  raw_q1 <- as.numeric(stats::quantile(reference_values, 0.25, names = FALSE))
  raw_q3 <- as.numeric(stats::quantile(reference_values, 0.75, names = FALSE))
  raw_iqr <- stats::IQR(reference_values)
  raw_inner_fence_km <- raw_q3 + 1.5 * raw_iqr
  raw_outer_fence_km <- raw_q3 + 3 * raw_iqr

  log_values <- log(reference_values)
  log_q1 <- as.numeric(stats::quantile(log_values, 0.25, names = FALSE))
  log_q3 <- as.numeric(stats::quantile(log_values, 0.75, names = FALSE))
  log_iqr <- stats::IQR(log_values)
  log_outer_fence_km <- exp(log_q3 + 3 * log_iqr)

  central_routes$central7_3km_distance_km <- distance_values
  central_routes$central7_3km_distance_candidate_for_review <- positive &
    distance_values > raw_inner_fence_km
  central_routes$central7_3km_distance_statistical_extreme <- positive &
    distance_values > log_outer_fence_km
  central_routes$central7_3km_distance_excluded_from_analysis <- positive &
    distance_values > raw_inner_fence_km
  central_routes$central7_3km_distance_tail_status <- dplyr::case_when(
    !positive ~ "nonpositive_or_missing_not_assessed",
    central_routes$central7_3km_distance_statistical_extreme ~ "isolated_extreme_error_temporarily_excluded",
    central_routes$central7_3km_distance_candidate_for_review ~ "unresolved_high_distance_temporarily_excluded",
    TRUE ~ "within_central7_3km_distance_distribution"
  )
  central_routes$central7_3km_distance_exclusion_reason_code <- dplyr::case_when(
    central_routes$central7_3km_distance_statistical_extreme ~ "isolated_statistical_extreme_probable_reporting_error",
    central_routes$central7_3km_distance_candidate_for_review ~ "central_area_distance_scope_unresolved",
    TRUE ~ NA_character_
  )

  route_status <- central_routes[, c(
    "route_key",
    "central7_3km_distance_candidate_for_review",
    "central7_3km_distance_statistical_extreme",
    "central7_3km_distance_excluded_from_analysis",
    "central7_3km_distance_tail_status",
    "central7_3km_distance_exclusion_reason_code"
  ), drop = FALSE]
  route_classifications <- dplyr::left_join(
    route_classifications,
    route_status,
    by = "route_key"
  )
  target_classification <-
    route_classifications$geography_track == "publishable_postcode_centroid_first_pass" &
    route_classifications$pickup_point_group == "central_7_pickup_points" &
    route_classifications$catchment_radius_m == 3000 &
    route_classifications$route_classification == "all_stops_inside_selected_catchment"
  route_classifications$central7_3km_distance_candidate_for_review <-
    target_classification &
    (route_classifications$central7_3km_distance_candidate_for_review %in% TRUE)
  route_classifications$central7_3km_distance_statistical_extreme <-
    target_classification &
    (route_classifications$central7_3km_distance_statistical_extreme %in% TRUE)
  route_classifications$central7_3km_distance_excluded_from_analysis <-
    target_classification &
    (route_classifications$central7_3km_distance_excluded_from_analysis %in% TRUE)
  route_classifications$central7_3km_distance_tail_status[!target_classification] <-
    "not_applicable_outside_central7_3km_all_stops_scope"
  route_classifications$central7_3km_distance_candidate_for_review[
    is.na(route_classifications$central7_3km_distance_candidate_for_review)
  ] <- FALSE
  route_classifications$central7_3km_distance_statistical_extreme[
    is.na(route_classifications$central7_3km_distance_statistical_extreme)
  ] <- FALSE
  route_classifications$central7_3km_distance_excluded_from_analysis[
    is.na(route_classifications$central7_3km_distance_excluded_from_analysis)
  ] <- FALSE
  route_classifications$central7_3km_distance_tail_status[
    is.na(route_classifications$central7_3km_distance_tail_status)
  ] <- "not_applicable_outside_central7_3km_all_stops_scope"
  route_classifications$central7_3km_distance_exclusion_reason_code[!target_classification] <- NA_character_

  audit_columns <- intersect(c(
    "route_key", "route_slug", "route_id", "route_date",
    "completed_delivery_rows", "unique_orders", "unique_shipments",
    "delivery_address_count", "central7_3km_distance_km",
    "route_distance_source", "route_distance_quality", "vehicle_type",
    "central7_3km_distance_candidate_for_review",
    "central7_3km_distance_statistical_extreme",
    "central7_3km_distance_excluded_from_analysis",
    "central7_3km_distance_tail_status",
    "central7_3km_distance_exclusion_reason_code"
  ), names(central_routes))
  audit <- central_routes[
    central_routes$central7_3km_distance_candidate_for_review,
    audit_columns,
    drop = FALSE
  ]
  audit$central7_3km_raw_inner_fence_km <- raw_inner_fence_km
  audit$central7_3km_raw_outer_fence_km <- raw_outer_fence_km
  audit$central7_3km_log_outer_fence_km <- log_outer_fence_km
  telemetry <- build_central7_3km_home_distance_telemetry(home_delivery_shipments)
  audit <- dplyr::left_join(audit, telemetry, by = "route_key")
  audit$recorded_to_planned_leg_distance_ratio <- safe_pickup_area_ratio(
    audit$central7_3km_distance_km,
    audit$planned_leg_distance_sum_km
  )
  audit$distance_implied_speed_kmh <- safe_pickup_area_ratio(
    audit$central7_3km_distance_km,
    audit$recorded_driving_time_sum_min / 60
  )
  audit$statistical_evidence <- ifelse(
    audit$central7_3km_distance_statistical_extreme,
    paste0(
      "Recorded distance exceeds both outer-fence checks; log outer fence = ",
      round(log_outer_fence_km, 3), " km and raw outer fence = ",
      round(raw_outer_fence_km, 3), " km."
    ),
    paste0(
      "Recorded distance exceeds the central-area high-tail review fence Q3 + 1.5*IQR = ",
      round(raw_inner_fence_km, 3), " km."
    )
  )
  audit$operational_scope_evidence <- paste0(
    "Every classified delivery postcode centroid is inside the central-seven / 3 km catchment; recorded route distance = ",
    round(audit$central7_3km_distance_km, 2), " km."
  )
  telemetry_available <- is.finite(audit$planned_leg_distance_sum_km)
  audit$telemetry_evidence <- ifelse(
    telemetry_available,
    paste0(
      "Source stop rows sum to ", round(audit$planned_leg_distance_sum_km, 2),
      " planned leg km and ", round(audit$recorded_driving_time_sum_min, 2),
      " recorded driving minutes; pickup/return coverage = ", audit$telemetry_scope_status,
      ". These fields may omit unobserved route activity."
    ),
    "Stop-level planned-distance and driving-time telemetry was unavailable to this run."
  )
  audit$arguments_for_exclusion <- ifelse(
    audit$central7_3km_distance_statistical_extreme,
    "Isolated extreme relative to the area-specific distribution, incompatible with the central delivery geography, and treated as a probable reporting error pending source correction.",
    "High recorded distance is not adequately attributable to the observed central delivery task; temporarily quarantine it to avoid assigning possible whole-shift, unobserved-work, or source-system distance to the central pilot comparison."
  )
  audit$uncertainty_note <- ifelse(
    audit$central7_3km_distance_statistical_extreme,
    "A decimal-position or other source error is plausible but unconfirmed; no corrected value is imputed.",
    "This is an unresolved scope/provenance issue, not a confirmed data error. A genuine long tour or additional driver activity remains possible."
  )
  audit$audit_decision <- "temporarily_excluded_pending_source_verification"
  audit$analysis_treatment <- "exclude distance from central7_3km route-km calculations and modeling; retain route for non-distance analysis and recorded-distance sensitivity"
  audit$reinstatement_condition <- "Reinstate with the recorded or corrected distance only after source confirmation that it represents the complete attributable route for the observed central delivery task."
  audit <- audit[order(-audit$central7_3km_distance_km), , drop = FALSE]
  rownames(audit) <- NULL

  retained_values <- reference_values[reference_values <= raw_inner_fence_km]
  excluded_values <- reference_values[reference_values > raw_inner_fence_km]
  maximum_retained_distance_km <- if (length(retained_values) > 0) {
    max(retained_values)
  } else {
    NA_real_
  }
  minimum_excluded_distance_km <- if (length(excluded_values) > 0) {
    min(excluded_values)
  } else {
    NA_real_
  }
  raw_outer_excluded <- distance_values[positive & distance_values > raw_outer_fence_km]
  statistical_extreme_values <- distance_values[
    positive & distance_values > log_outer_fence_km
  ]
  cross_check <- if (identical(sort(statistical_extreme_values), sort(raw_outer_excluded))) {
    "raw-scale Q3 + 3 * IQR identifies the same excluded records"
  } else {
    "raw-scale and log-scale outer fences identify different records; review required"
  }
  summary <- data.frame(
    geography_track = "publishable_postcode_centroid_first_pass",
    pickup_point_group = "central_7_pickup_points",
    catchment_radius_m = 3000,
    route_inclusion_rule = "all_stops_inside_selected_catchment",
    central_home_routes = nrow(central_routes),
    positive_distance_routes = length(reference_values),
    median_distance_km = stats::median(reference_values),
    p95_distance_km = as.numeric(stats::quantile(reference_values, 0.95, names = FALSE)),
    p99_distance_km = as.numeric(stats::quantile(reference_values, 0.99, names = FALSE)),
    raw_q1_km = raw_q1,
    raw_q3_km = raw_q3,
    raw_iqr_km = raw_iqr,
    raw_inner_fence_km = raw_inner_fence_km,
    raw_outer_fence_km = raw_outer_fence_km,
    log_q1 = log_q1,
    log_q3 = log_q3,
    log_iqr = log_iqr,
    log_outer_fence_km = log_outer_fence_km,
    candidate_routes_reviewed = sum(central_routes$central7_3km_distance_candidate_for_review),
    statistical_extreme_routes = sum(central_routes$central7_3km_distance_statistical_extreme),
    statistical_extreme_completed_deliveries = sum(
      suppressWarnings(as.numeric(central_routes$completed_delivery_rows[
        central_routes$central7_3km_distance_statistical_extreme
      ])),
      na.rm = TRUE
    ),
    unresolved_high_distance_routes = sum(
      central_routes$central7_3km_distance_candidate_for_review &
        !central_routes$central7_3km_distance_statistical_extreme
    ),
    unresolved_high_distance_completed_deliveries = sum(
      suppressWarnings(as.numeric(central_routes$completed_delivery_rows[
        central_routes$central7_3km_distance_candidate_for_review &
          !central_routes$central7_3km_distance_statistical_extreme
      ])),
      na.rm = TRUE
    ),
    routes_temporarily_excluded = sum(central_routes$central7_3km_distance_excluded_from_analysis),
    completed_deliveries_temporarily_excluded = sum(
      suppressWarnings(as.numeric(central_routes$completed_delivery_rows[
        central_routes$central7_3km_distance_excluded_from_analysis
      ])),
      na.rm = TRUE
    ),
    route_km_temporarily_excluded = sum(
      central_routes$central7_3km_distance_km[
        central_routes$central7_3km_distance_excluded_from_analysis
      ],
      na.rm = TRUE
    ),
    maximum_retained_distance_km = maximum_retained_distance_km,
    minimum_excluded_distance_km = minimum_excluded_distance_km,
    retained_to_excluded_gap_km = minimum_excluded_distance_km - maximum_retained_distance_km,
    exclusion_rule = "temporarily exclude positive central7_3km distances above Q3 + 1.5 * IQR pending route-level source verification",
    exclusion_scope = "distance outcomes and modeling only; retain routes for non-distance analysis and recorded-distance sensitivity",
    reinstatement_rule = "source confirms the recorded distance is attributable to the observed central delivery task or supplies a corrected distance",
    cross_check = cross_check,
    stringsAsFactors = FALSE
  )

  audit_note <- build_central7_3km_home_distance_exclusion_audit_note(audit, summary)
  list(
    route_classifications = route_classifications,
    audit = audit,
    summary = summary,
    audit_note = audit_note
  )
}

build_central7_3km_home_distance_exclusion_audit_note <- function(audit, summary) {
  c(
    "# Central 7 / 3 km Home-Delivery Distance Exclusion Audit Note",
    "",
    "## Decision",
    "",
    paste0(
      "Temporarily exclude ", summary$routes_temporarily_excluded,
      " reviewed home-delivery routes representing ",
      summary$completed_deliveries_temporarily_excluded,
      " completed deliveries and ", round(summary$route_km_temporarily_excluded, 2),
      " recorded km from central-seven / 3 km distance arithmetic and modeling."
    ),
    "The routes remain in delivery counts, time, geography, driver-involvement, and other non-distance analyses. The original recorded values remain in this audit for sensitivity analysis and possible reinstatement.",
    "",
    "## Scope",
    "",
    "The reference population contains home-delivery routes for which every publishable postcode-centroid delivery-stop proxy lies inside the combined 3 km straight-line catchment around the seven central CCNY pickup points.",
    "This is an outcome-specific data-quality decision. It is not a global deletion from the source data or from the full Oslo/pilot route population.",
    "",
    "## Two Evidence Tiers",
    "",
    paste0(
      "- ", summary$statistical_extreme_routes,
      " isolated statistical extremes exceed both area-specific outer-fence checks. They are treated as probable reporting errors, but no decimal shift or replacement value is imputed without source confirmation."
    ),
    paste0(
      "- ", summary$unresolved_high_distance_routes,
      " additional routes exceed the high-tail review fence of ",
      round(summary$raw_inner_fence_km, 3),
      " km. They are not labelled confirmed errors. Their recorded distance cannot currently be attributed adequately to the observed central delivery task and may include unobserved work, whole-shift movement, unusual operations, or a source-system issue."
    ),
    "",
    "## Evidence Available Per Route",
    "",
    "The companion `home_delivery_distance_exclusion_review_central7_3km.csv` records the route identifier and date, completed-delivery count, recorded distance, statistical tier, source-distance provenance, planned-leg and driving-time telemetry when available, arguments for exclusion, uncertainty, treatment, and reinstatement condition.",
    "Stop telemetry is supporting evidence only because pickup/return and other route activity are incomplete for many routes. It must not be used as a complete reconstructed route distance.",
    "The public audit intentionally omits home addresses, postcodes, customer details, driver identifiers, and vehicle names.",
    "",
    "## Reinstatement",
    "",
    "A route can be reinstated with its recorded value if the source owner confirms that the value represents the complete distance attributable to the observed central delivery task. It can instead be reinstated with a corrected value if the correction is source-confirmed and documented. Until then, no replacement distance is imputed.",
    "",
    "## Guardrail",
    "",
    "Report both the temporarily quarantined primary distance result and a recorded-distance sensitivity when the distinction is decision-relevant. Do not describe all 19 routes as confirmed errors."
  )
}

summarize_pickup_area_routes <- function(routes) {
  data.frame(
    route_count = nrow(routes),
    delivery_count = sum(suppressWarnings(as.numeric(routes$completed_delivery_rows)), na.rm = TRUE),
    total_route_km = sum(suppressWarnings(as.numeric(routes$route_distance_km)), na.rm = TRUE),
    stringsAsFactors = FALSE
  )
}

build_pickup_area_benchmark_row <- function(delivery_mode,
                                            operational_scope,
                                            geography_track,
                                            pickup_point_group,
                                            catchment_radius_m,
                                            route_inclusion_rule,
                                            route_classification,
                                            route_summary,
                                            covered_area_km2,
                                            area_unit_m2,
                                            spatial_geography_status,
                                            privacy_status) {
  km_per_delivery <- safe_pickup_area_ratio(route_summary$total_route_km, route_summary$delivery_count)
  route_km_per_covered_km2 <- safe_pickup_area_ratio(route_summary$total_route_km, covered_area_km2)
  deliveries_per_covered_km2 <- safe_pickup_area_ratio(route_summary$delivery_count, covered_area_km2)
  km_per_delivery_per_covered_km2 <- safe_pickup_area_ratio(km_per_delivery, covered_area_km2)
  area_scale <- area_unit_m2 / 1e6
  geography_available <- !(delivery_mode == "home_delivery" && spatial_geography_status != "coordinate_input_loaded")
  delivery_count <- if (geography_available) route_summary$delivery_count else NA_real_
  total_route_km <- if (geography_available) route_summary$total_route_km else NA_real_
  km_per_delivery <- if (geography_available) km_per_delivery else NA_real_
  route_km_per_covered_km2 <- if (geography_available) route_km_per_covered_km2 else NA_real_
  deliveries_per_covered_km2 <- if (geography_available) deliveries_per_covered_km2 else NA_real_
  km_per_delivery_per_covered_km2 <- if (geography_available) km_per_delivery_per_covered_km2 else NA_real_
  data.frame(
    delivery_mode = delivery_mode,
    operational_scope = operational_scope,
    geography_track = geography_track,
    pickup_point_group = pickup_point_group,
    catchment_radius_m = catchment_radius_m,
    route_inclusion_rule = route_inclusion_rule,
    route_classification = route_classification,
    route_count = route_summary$route_count,
    delivery_count = delivery_count,
    total_route_km = round(total_route_km, 3),
    covered_area_km2 = covered_area_km2,
    covered_area_m2 = round(covered_area_km2 * 1e6, 0),
    area_unit_m2 = area_unit_m2,
    covered_area_units_30000m2 = round((covered_area_km2 * 1e6) / area_unit_m2, 3),
    km_per_delivery = round(km_per_delivery, 6),
    route_km_per_covered_km2 = round(route_km_per_covered_km2, 6),
    deliveries_per_covered_km2 = round(deliveries_per_covered_km2, 6),
    km_per_delivery_per_covered_km2 = round(km_per_delivery_per_covered_km2, 9),
    route_km_per_30000m2 = round(route_km_per_covered_km2 * area_scale, 6),
    deliveries_per_30000m2 = round(deliveries_per_covered_km2 * area_scale, 6),
    km_per_delivery_per_30000m2 = round(km_per_delivery_per_covered_km2 * area_scale, 9),
    spatial_geography_status = spatial_geography_status,
    privacy_status = privacy_status,
    interpretation_status = "exploratory_area_normalized_benchmark_not_boundary_clipped",
    stringsAsFactors = FALSE
  )
}

project_pickup_area_latlon <- function(points, projected_sites) {
  earth_radius_m <- 6371000
  to_rad <- pi / 180
  lat0 <- projected_sites$projection_origin_latitude[[1]]
  lon0 <- projected_sites$projection_origin_longitude[[1]]
  points$x_m <- earth_radius_m * (points$longitude - lon0) * to_rad * cos(lat0 * to_rad)
  points$y_m <- earth_radius_m * (points$latitude - lat0) * to_rad
  points
}

split_pickup_area_collapsed_values <- function(value) {
  if (length(value) == 0 || is.na(value) || trimws(as.character(value)) == "") {
    return(character())
  }
  trimws(strsplit(as.character(value), "\\s*\\|\\s*", perl = TRUE)[[1]])
}

format_pickup_area_postcode <- function(postcode) {
  raw <- gsub("[^0-9]", "", as.character(postcode))
  raw[raw == ""] <- NA_character_
  ifelse(is.na(raw), NA_character_, sprintf("%04d", suppressWarnings(as.integer(raw))))
}

safe_pickup_area_ratio <- function(numerator, denominator) {
  ifelse(is.na(denominator) | denominator <= 0, NA_real_, numerator / denominator)
}

first_pickup_area_value <- function(x) {
  x <- x[!is.na(x) & x != ""]
  if (length(x) == 0) {
    return(NA_character_)
  }
  x[[1]]
}

first_pickup_area_numeric <- function(x) {
  x <- suppressWarnings(as.numeric(x))
  x <- x[!is.na(x)]
  if (length(x) == 0) {
    return(NA_real_)
  }
  x[[1]]
}

build_pickup_area_coverage_notes <- function(coverage_table, pairwise_distances) {
  all_10_1000 <- coverage_table[
    coverage_table$pickup_point_group == "all_10_pickup_points" &
      coverage_table$catchment_radius_m == 1000,
    ,
    drop = FALSE
  ]
  all_10_3000 <- coverage_table[
    coverage_table$pickup_point_group == "all_10_pickup_points" &
      coverage_table$catchment_radius_m == 3000,
    ,
    drop = FALSE
  ]
  central_7_1000 <- coverage_table[
    coverage_table$pickup_point_group == "central_7_pickup_points" &
      coverage_table$catchment_radius_m == 1000,
    ,
    drop = FALSE
  ]
  central_7_3000 <- coverage_table[
    coverage_table$pickup_point_group == "central_7_pickup_points" &
      coverage_table$catchment_radius_m == 3000,
    ,
    drop = FALSE
  ]
  closest_pair <- pairwise_distances[1, , drop = FALSE]
  one_km_overlap_pairs <- sum(pairwise_distances$overlaps_at_1km_radius, na.rm = TRUE)
  three_km_overlap_pairs <- sum(pairwise_distances$overlaps_at_3km_radius, na.rm = TRUE)

  c(
    "# CCNY Pickup Area Coverage: First-Pass Estimate",
    "",
    "## Definition",
    "",
    "Coverage is estimated as the union of straight-line circular catchments around the ten CCNY pickup points. This is a geographic approximation, not a walking-network or driving-network service area.",
    "",
    "The primary reporting radius is 1 km. A 3 km sensitivity radius is included because some survey responses indicate longer pickup travel distances.",
    "",
    "## Headline Estimates",
    "",
    paste0("- All 10 pickup points, 1 km radius: ", all_10_1000$deoverlapped_union_area_km2, " km2 after removing overlap; gross circular area is ", all_10_1000$gross_circular_area_km2, " km2."),
    paste0("- All 10 pickup points, 3 km radius: ", all_10_3000$deoverlapped_union_area_km2, " km2 after removing overlap; gross circular area is ", all_10_3000$gross_circular_area_km2, " km2."),
    paste0("- Central 7 pickup points, 1 km radius: ", central_7_1000$deoverlapped_union_area_km2, " km2 after removing overlap; gross circular area is ", central_7_1000$gross_circular_area_km2, " km2."),
    paste0("- Central 7 pickup points, 3 km radius: ", central_7_3000$deoverlapped_union_area_km2, " km2 after removing overlap; gross circular area is ", central_7_3000$gross_circular_area_km2, " km2."),
    paste0("- For all 10 pickup points at 1 km radius, overlap removes ", all_10_1000$overlap_removed_km2, " km2, or ", all_10_1000$overlap_removed_pct_of_gross, "% of gross circular area."),
    paste0("- The closest pair is ", closest_pair$pickup_point_a, " and ", closest_pair$pickup_point_b, " at about ", closest_pair$straight_line_distance_m, " m straight-line distance."),
    paste0("- ", one_km_overlap_pairs, " pickup-point pairs have overlapping 1 km circular catchments."),
    paste0("- ", three_km_overlap_pairs, " pickup-point pairs have overlapping 3 km circular catchments."),
    "",
    "## Grid Algorithm",
    "",
    "- Pickup-point latitude/longitude coordinates are converted to local metre coordinates using an Oslo-centred equirectangular approximation.",
    "- The calculation creates a grid of 25 m by 25 m cells around the pickup points.",
    "- For each cell, the algorithm measures the distance from the cell centre to every pickup point in the current group.",
    "- A cell is marked as covered if its centre is within the selected radius of at least one pickup point.",
    "- Each covered cell is counted once, even when it falls inside multiple overlapping pickup-point circles.",
    "- De-overlapped union area is calculated as covered cells multiplied by 625 m2, converted to km2.",
    "- Gross circular area is calculated separately as number of pickup points times pi times radius squared; overlap removed is gross area minus de-overlapped union area.",
    "",
    "## Caveats",
    "",
    "- The estimate is not clipped to an official Oslo municipality or Oslo-region boundary. Edge catchments near Hauketo/Rosenholm can extend outside the municipality or outside the operational Oslo framing.",
    "- Subtracting areas outside Oslo would require an official Oslo boundary polygon and GIS clipping, for example with `sf::st_intersection()` after creating proper buffer polygons.",
    "- Straight-line circles overstate reachable walking area where barriers, water, rail corridors, or street layout matter.",
    "- Population counts in the pickup-context source are point-level counts and can double count people where catchments overlap; this coverage table only de-overlaps area.",
    "- The grid approximation uses 25 m cells by default. This is sufficient for first-pass area estimates, but not a cadastral/GIS-quality measurement.",
    "",
    "## Next Step For A Stronger Claim",
    "",
    "Use an official Oslo boundary polygon and a walking-network isochrone source, then compute clipped service-area unions with `sf` or an equivalent GIS workflow."
  )
}

build_pickup_area_spatial_benchmark_notes <- function(spatial_benchmark) {
  benchmark <- spatial_benchmark$benchmark_table
  geography_audit <- spatial_benchmark$home_delivery_geography_track_audit
  distance_outlier_summary <- spatial_benchmark$home_delivery_distance_outlier_summary
  publishable_status <- geography_audit$coordinate_input_status[
    geography_audit$geography_track == "publishable_postcode_centroid_first_pass"
  ]
  internal_status <- geography_audit$coordinate_input_status[
    geography_audit$geography_track == "internal_precision_not_for_public_address_disclosure"
  ]
  ccny_primary <- benchmark[
    benchmark$delivery_mode == "ccny" &
      benchmark$operational_scope == "full_oslo_pilot_scope" &
      benchmark$pickup_point_group == "all_10_pickup_points" &
      benchmark$catchment_radius_m == 1000,
    ,
    drop = FALSE
  ][1, , drop = FALSE]

  c(
    "# CCNY And Home Delivery Area-Normalized Benchmark",
    "",
    "## Purpose",
    "",
    "This note documents the first benchmark framework that combines distance, delivery volume, and covered area. The goal is to make the Oslo CCNY results easier to compare with other pickup-point, parcel-locker, microhub, and urban delivery studies.",
    "",
    "The core benchmark is distance per delivery within a defined service footprint. The table also reports route kilometres per covered km2, deliveries per covered km2, and the same values rescaled to 30,000 m2.",
    "",
    "Plain `km_per_delivery` is retained in the table for operational context. It does not change across 1 km versus 3 km radii within the same pickup-point group because the selected CCNY route kilometres and delivery count are unchanged by radius. It can differ between all 10 and central 7 because central-7 CCNY rows now filter to routes where all pickup stops are in the central 7. Area-sensitive comparison should use `route_km_per_covered_km2`, `deliveries_per_covered_km2`, `km_per_delivery_per_covered_km2`, or their 30,000 m2 rescaled versions.",
    "",
    "The current CCNY/home-delivery area-normalized benchmark is route-only: it includes IKEA route kilometres, not customer travel to collect CCNY orders. Customer pickup car-km is therefore reported separately in `ccny_customer_pickup_vehicle_km_area_sensitivity.csv` and should be treated as an exploratory sensitivity layer.",
    "",
    "The customer-car sensitivity table keeps completed delivery rows as the area-benchmark delivery denominator, but uses unique orders to estimate customer pickup car trips. It reports both completed-delivery and unique-order denominators so the two grains are not hidden.",
    "",
    "The `above3_tail_sensitivity` row is based on survey car-mode travel-time rows classified as `above_3km` after the straight-line-equivalent circuity adjustment. It is an upper-tail vehicle-km sensitivity, not a new 5 km catchment and not a replacement for the 1 km/3 km headline structure.",
    "",
    "None of the customer-pickup sensitivity rows are emissions estimates or claim-ready net-impact results.",
    "",
    "## Current CCNY Primary Benchmark",
    "",
    paste0("- Primary catchment: all 10 pickup points, 1 km straight-line radius."),
    paste0("- Covered area: ", ccny_primary$covered_area_km2, " km2, or ", ccny_primary$covered_area_units_30000m2, " units of 30,000 m2."),
    paste0("- CCNY route km per delivery: ", ccny_primary$km_per_delivery, "."),
    paste0("- CCNY route km per covered km2: ", ccny_primary$route_km_per_covered_km2, "."),
    paste0("- CCNY deliveries per covered km2: ", ccny_primary$deliveries_per_covered_km2, "."),
    "",
    "## CCNY Pickup-Point Group Filtering",
    "",
    "For all-10 CCNY rows, the numerator is the observed CCNY route set in the selected operational scope. For central-7 CCNY rows, the numerator is restricted to routes where every classified CCNY pickup stop belongs to the central 7 pickup points.",
    "",
    "Routes that mix central-7 and excluded pickup stops are audited in `ccny_pickup_point_route_audit.csv` and are not partially allocated in this first implementation. This mirrors the conservative home-delivery headline rule, where mixed inside/outside routes are not used in the primary comparison.",
    "",
    "## Home-Delivery Spatial Filtering",
    "",
    "Home delivery cannot be fairly area-normalized against the CCNY pickup footprint unless home-delivery routes are filtered to the same selected area coverage. The raw and feature data already contain home-delivery postcodes, which are sufficient as a non-address join key. The publishable track now uses official postcode polygon centroids before each postcode is tested against the pickup catchment circles.",
    "",
    "When no manual postcode-centroid file is available, the pipeline uses Kartverket/Geonorge `Postnummerområder` polygons from the official WFS service. It sends no IKEA home addresses: the only join key is the postcode inventory already present in the route feature data.",
    "",
    "Each matched `Postnummerområder` polygon is converted to the existing local Oslo metre projection, assigned a polygon centroid, and converted back to latitude/longitude for the reusable lookup. Postbox-only postcodes or postcodes not returned by the Oslo-area WFS extract are audited as missing rather than assigned fabricated coordinates.",
    "",
    "These postcode centroids are public, postcode-level representative points; they are not exact home-delivery coordinates.",
    "",
    "Routes with some stops inside and some stops outside the catchment are counted in the audit and in an `any_stop_inside_selected_catchment` sensitivity row, but the first implementation does not split route kilometres across individual stops.",
    "",
    "The route audit also reports edge-sensitive postcode classifications. A postcode centroid is edge-sensitive when it falls within 100 m of the selected catchment radius, because small centroid or address-location differences can flip the inside/outside classification.",
    "",
    "## Central 7 / 3 km Recorded-Distance Quality",
    "",
    paste0(
      "The distance-quality reference population is restricted to ",
      distance_outlier_summary$central_home_routes,
      " in-scope home-delivery routes whose publishable postcode-centroid stops all fall inside the central-7 / 3 km catchment; ",
      distance_outlier_summary$positive_distance_routes,
      " have positive recorded distance."
    ),
    paste0(
      "The median recorded distance is ", round(distance_outlier_summary$median_distance_km, 2),
      " km, p95 is ", round(distance_outlier_summary$p95_distance_km, 2),
      " km, and p99 is ", round(distance_outlier_summary$p99_distance_km, 2), " km."
    ),
    paste0(
      "The high-tail review fence is raw-scale `Q3 + 1.5 * IQR` = ",
      round(distance_outlier_summary$raw_inner_fence_km, 2),
      " km. All routes above it are temporarily quarantined from distance outcomes pending source verification. Of these, ",
      distance_outlier_summary$statistical_extreme_routes,
      " exceed both outer-fence checks and are treated as probable reporting errors; ",
      distance_outlier_summary$unresolved_high_distance_routes,
      " remain unresolved scope/provenance cases rather than confirmed errors."
    ),
    paste0(
      distance_outlier_summary$routes_temporarily_excluded,
      " routes representing ",
      distance_outlier_summary$completed_deliveries_temporarily_excluded,
      " completed deliveries and ",
      round(distance_outlier_summary$route_km_temporarily_excluded, 2),
      " recorded km are excluded only from central-7 / 3 km distance calculations. Their routes remain available for time, coverage, recorded-distance sensitivity, and other non-distance analyses."
    ),
    paste0(
      "The largest retained distance is ",
      round(distance_outlier_summary$maximum_retained_distance_km, 2),
      " km and the smallest excluded distance is ",
      round(distance_outlier_summary$minimum_excluded_distance_km, 2),
      " km, a gap of ", round(distance_outlier_summary$retained_to_excluded_gap_km, 2), " km."
    ),
    "The source values are not silently corrected. A route can be reinstated only after its recorded value is confirmed as attributable to the observed central delivery task or a corrected source value is supplied.",
    "",
    "## Geography Tracks",
    "",
    paste0("- Publishable postcode-centroid track status: `", first_pickup_area_value(publishable_status), "`. This track is intended for public or stakeholder reporting because it avoids home-address disclosure."),
    paste0("- Internal exact-coordinate track status: `", first_pickup_area_value(internal_status), "`. This track is internal only and is labelled `internal_precision_not_for_public_address_disclosure` when available."),
    "",
    "The privacy rule is that home addresses and exact home coordinates can be used only inside the local classification step and must not appear in generated outputs.",
    "",
    "The pipeline never writes raw home addresses, exact home coordinates, or address-level geocoding strings to the generated benchmark outputs. Exact/geocoded stop coordinates, if supplied locally, are used only for classification and are not exported.",
    "",
    "## Area Unit",
    "",
    "`30,000 m2` is a rescaling of the same area denominator, not a separate method. The internationally readable metric remains per km2; the 30,000 m2 version is included because it can be easier to discuss with stakeholders.",
    "",
    "## Caveats",
    "",
    "- The pickup catchments are straight-line circles, not walking-network service areas.",
    "- Areas are not clipped to an official Oslo boundary.",
    "- postcode polygon centroids are approximate: they can classify a route differently from exact delivery-stop coordinates, especially near the edge of a catchment.",
    "- Home-delivery route distance is route-level. Without a separate allocation model, mixed inside/outside routes should not have their kilometres split across stops.",
    "- If local postcode-centroid or internal coordinate inputs are missing, home-delivery area-normalized rows are written as pending/NA with an explicit geography status rather than inferred from fabricated coordinates.",
    "",
    "## Optional Local Inputs",
    "",
    "- `data/raw/private_home_delivery_stop_coordinates.csv`: internal-only exact/geocoded stop coordinates. Expected columns include route key or route slug plus latitude and longitude.",
    "- `data/raw/oslo_postcode_centroids.csv` or `data/metadata/oslo_postcode_centroids.csv`: optional manual postcode centroid coordinates. Expected columns include postcode, latitude, and longitude. The existing home-delivery `PostCode` values can be matched to this lookup without publishing home addresses.",
    "- `outputs/08_exploratory_analysis/pickup_area_coverage/tables/home_delivery_postcode_centroids_kartverket.csv`: generated Kartverket/Geonorge official postcode polygon centroid cache.",
    "",
    "## Recommended Next Step",
    "",
    "Review the audited postcodes not returned by the official polygon service and decide whether they are postbox-only, outside the Oslo-area extract, or need a manual centroid override. If address-level geocoding is used internally, compare exact-coordinate and postcode-centroid classifications to quantify the proxy error before using postcode results in stakeholder material."
  )
}

build_pickup_area_efficiency_results_summary <- function(area_normalized_summary) {
  fmt <- function(x, digits = 3) {
    if (length(x) == 0 || is.na(x[[1]])) {
      return("NA")
    }
    format(round(as.numeric(x[[1]]), digits), nsmall = digits, trim = TRUE)
  }
  fmt0 <- function(x) {
    if (length(x) == 0 || is.na(x[[1]])) {
      return("NA")
    }
    format(round(as.numeric(x[[1]]), 0), big.mark = ",", trim = TRUE)
  }
  row_for <- function(data, delivery_mode, pickup_point_group, radius) {
    data[
      data$delivery_mode == delivery_mode &
        data$pickup_point_group == pickup_point_group &
        data$catchment_radius_m == radius,
      ,
      drop = FALSE
    ][1, , drop = FALSE]
  }
  value_sentence <- function(group_label, radius_m) {
    ccny <- row_for(area_normalized_summary, "CCNY", group_label, radius_m)
    home <- row_for(area_normalized_summary, "Home delivery", group_label, radius_m)
    paste0(
      "- ", group_label, ", ", radius_m / 1000, " km: CCNY has ",
      fmt(ccny$km_per_delivery, 3), " km per delivery and ",
      fmt(ccny$deliveries_per_route, 2), " deliveries per tour; filtered home delivery has ",
      fmt(home$km_per_delivery, 3), " km per delivery and ",
      fmt(home$deliveries_per_route, 2), " deliveries per tour."
    )
  }
  if (nrow(area_normalized_summary) == 0) {
    return(c(
      "# CCNY vs Home Delivery Area Efficiency Results Summary",
      "",
      "No area-normalized summary rows were available when this note was generated."
    ))
  }

  table_rows <- apply(area_normalized_summary, 1, function(row) {
    paste(
      "|",
      row[["delivery_mode"]],
      "|",
      row[["pickup_point_group"]],
      "|",
      row[["catchment_radius"]],
      "|",
      fmt0(row[["route_count"]]),
      "|",
      fmt0(row[["delivery_count"]]),
      "|",
      fmt(row[["deliveries_per_route"]], 2),
      "|",
      fmt(row[["total_route_km"]], 3),
      "|",
      fmt(row[["covered_area_km2"]], 3),
      "|",
      fmt(row[["km_per_delivery"]], 3),
      "|",
      fmt(row[["route_km_per_km2"]], 3),
      "|",
      fmt(row[["deliveries_per_km2"]], 3),
      "|",
      fmt(row[["km_per_delivery_per_km2"]], 6),
      "|"
    )
  })

  c(
    "# CCNY vs Home Delivery Area Efficiency Results Summary",
    "",
    "## What This Table Answers",
    "",
    "This note summarizes the route-only efficiency comparison between CCNY and filtered home delivery. It asks how much travelled route distance is needed to complete deliveries inside the same pickup-area footprint.",
    "",
    "The four area definitions are all 10 pickup points with a 1 km catchment, all 10 pickup points with a 3 km catchment, central 7 pickup points with a 1 km catchment, and central 7 pickup points with a 3 km catchment.",
    "",
    "For CCNY, `route_count` is treated as tours. For home delivery, `route_count` is also treated as tours after filtering to routes where all postcode-centroid stops are inside the selected catchment. `deliveries_per_route` is therefore the average number of deliveries per tour.",
    "",
    "## Main Route-Only Results",
    "",
    "| Delivery mode | Pickup-point group | Radius | Routes/tours | Deliveries | Deliveries per tour | Route km | Covered km2 | Km per delivery | Route km per km2 | Deliveries per km2 | Km per delivery per km2 |",
    "|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|",
    table_rows,
    "",
    "## Result Highlights",
    "",
    value_sentence("All 10 pickup points", 1000),
    value_sentence("All 10 pickup points", 3000),
    value_sentence("Central 7 pickup points", 1000),
    value_sentence("Central 7 pickup points", 3000),
    "",
    "Across these route-only comparisons, CCNY has lower km per delivery than filtered home delivery. CCNY also has higher deliveries per tour in the current area definitions, which is another route-efficiency indicator.",
    "",
    "## How To Read The Efficiency Measures",
    "",
    "- `km per delivery`: total route km divided by completed deliveries. Lower values mean less route distance per delivery.",
    "- `deliveries per tour`: completed deliveries divided by routes/tours. Higher values mean more deliveries are completed per tour.",
    "- `route km per km2`: total route km divided by covered area. This shows route effort relative to the size of the service footprint.",
    "- `deliveries per km2`: completed deliveries divided by covered area. This shows delivery density inside the selected footprint.",
    "- `km per delivery per km2`: km per delivery divided by covered area. This is the compact distance/delivery/area benchmark.",
    "",
    "## Caveats",
    "",
    "- This is a route-only benchmark. Customer travel to collect CCNY orders is reported separately in `ccny_customer_pickup_vehicle_km_area_sensitivity.csv`.",
    "- Home-delivery filtering uses publishable postcode centroids, not exact home addresses.",
    "- Pickup catchments are straight-line catchments, not walking-network or driving-network service areas.",
    "- Catchments are not clipped to an official Oslo boundary.",
    "- The output is exploratory decision support, not emissions modelling and not a final net-impact claim."
  )
}

build_pickup_area_benchmark_interpretation_notes <- function(area_normalized_summary,
                                                            customer_car_sensitivity,
                                                            ccny_route_audit) {
  row_for <- function(data, delivery_mode = NULL, pickup_point_group = NULL, radius = NULL, scenario = NULL) {
    keep <- rep(TRUE, nrow(data))
    if (!is.null(delivery_mode)) {
      keep <- keep & data$delivery_mode == delivery_mode
    }
    if (!is.null(pickup_point_group)) {
      keep <- keep & data$pickup_point_group == pickup_point_group
    }
    if (!is.null(radius)) {
      keep <- keep & data$catchment_radius_m == radius
    }
    if (!is.null(scenario)) {
      keep <- keep & data$customer_car_scenario == scenario
    }
    data[keep, , drop = FALSE][1, , drop = FALSE]
  }
  fmt <- function(x, digits = 3) {
    if (length(x) == 0 || is.na(x[[1]])) {
      return("NA")
    }
    format(round(as.numeric(x[[1]]), digits), nsmall = digits, trim = TRUE)
  }
  fmt0 <- function(x) {
    if (length(x) == 0 || is.na(x[[1]])) {
      return("NA")
    }
    format(round(as.numeric(x[[1]]), 0), big.mark = ",", trim = TRUE)
  }

  all10_ccny_1km <- row_for(area_normalized_summary, "CCNY", "All 10 pickup points", 1000)
  all10_home_1km <- row_for(area_normalized_summary, "Home delivery", "All 10 pickup points", 1000)
  all10_ccny_3km <- row_for(area_normalized_summary, "CCNY", "All 10 pickup points", 3000)
  all10_home_3km <- row_for(area_normalized_summary, "Home delivery", "All 10 pickup points", 3000)
  central_ccny_1km <- row_for(area_normalized_summary, "CCNY", "Central 7 pickup points", 1000)
  central_home_1km <- row_for(area_normalized_summary, "Home delivery", "Central 7 pickup points", 1000)
  all10_route_only <- row_for(customer_car_sensitivity, pickup_point_group = "all_10_pickup_points", radius = 1000, scenario = "route_only")
  all10_low <- row_for(customer_car_sensitivity, pickup_point_group = "all_10_pickup_points", radius = 1000, scenario = "low")
  all10_baseline <- row_for(customer_car_sensitivity, pickup_point_group = "all_10_pickup_points", radius = 1000, scenario = "baseline")
  all10_catchment_1km <- row_for(customer_car_sensitivity, pickup_point_group = "all_10_pickup_points", radius = 1000, scenario = "catchment_average_distance_sensitivity")
  all10_catchment_3km <- row_for(customer_car_sensitivity, pickup_point_group = "all_10_pickup_points", radius = 3000, scenario = "catchment_average_distance_sensitivity")
  all10_high <- row_for(customer_car_sensitivity, pickup_point_group = "all_10_pickup_points", radius = 1000, scenario = "high")
  all10_above3 <- row_for(customer_car_sensitivity, pickup_point_group = "all_10_pickup_points", radius = 1000, scenario = "above3_tail_sensitivity")
  central_route_only <- row_for(customer_car_sensitivity, pickup_point_group = "central_7_pickup_points", radius = 1000, scenario = "route_only")
  central_baseline <- row_for(customer_car_sensitivity, pickup_point_group = "central_7_pickup_points", radius = 1000, scenario = "baseline")
  central_above3 <- row_for(customer_car_sensitivity, pickup_point_group = "central_7_pickup_points", radius = 1000, scenario = "above3_tail_sensitivity")
  mixed_routes <- ccny_route_audit[
    ccny_route_audit$operational_scope == "full_oslo_pilot_scope" &
      ccny_route_audit$pickup_point_group == "central_7_pickup_points" &
      ccny_route_audit$route_classification == "mixed_central_7_and_excluded",
    ,
    drop = FALSE
  ][1, , drop = FALSE]
  excluded_routes <- ccny_route_audit[
    ccny_route_audit$operational_scope == "full_oslo_pilot_scope" &
      ccny_route_audit$pickup_point_group == "central_7_pickup_points" &
      ccny_route_audit$route_classification == "no_pickup_stops_in_central_7",
    ,
    drop = FALSE
  ][1, , drop = FALSE]

  c(
    "# CCNY Area Benchmark: Methodology, Values, And Cautious Interpretation",
    "",
    "## Purpose",
    "",
    "This note explains the current area-normalized CCNY benchmark in plain language. The analysis combines operational route data, pickup-point geography, home-delivery postcode geography, customer survey evidence, and first-pass customer pickup car-km assumptions.",
    "",
    "The output is exploratory decision support. It helps compare CCNY and home delivery within the same pickup-area footprints, but it is not an emissions estimate, not a causal model, and not a final net-impact claim.",
    "",
    "## Data Sources Used",
    "",
    "- CCNY operational route data: route counts, completed delivery rows, unique orders, and route kilometres.",
    "- CCNY pickup-point geography: the 10 pickup-point coordinates and the central-7 grouping.",
    "- Home-delivery operational route data: route counts, completed delivery rows, postcodes, and route kilometres.",
    "- Kartverket/Geonorge postcode polygons: public postcode-level representative points for filtering home-delivery routes without publishing home addresses.",
    "- Customer survey time-plus-mode table: support for 1 km, 3 km, and `above_3km` pickup-distance interpretation.",
    "- Existing customer pickup car-km assumptions: low, baseline, and high car-share and roundtrip-distance scenarios.",
    "",
    "No generated benchmark output contains raw home addresses, customer names, order IDs, shipment IDs, exact home coordinates, or address-level geocoding strings.",
    "",
    "## What The Main Area Benchmark Does",
    "",
    "The main table `ccny_home_delivery_area_normalized_summary.csv` is route-only. It compares IKEA route kilometres and deliveries against the same de-overlapped pickup catchment area.",
    "",
    "The current catchment definitions are:",
    "",
    "- all 10 pickup points, 1 km radius",
    "- all 10 pickup points, 3 km radius",
    "- central 7 pickup points, 1 km radius",
    "- central 7 pickup points, 3 km radius",
    "",
    "For CCNY, all-10 rows use all observed CCNY routes. Central-7 rows include only routes where all CCNY pickup stops are in the central 7. Mixed central/excluded routes are audited and not partially allocated.",
    "",
    paste0("- Central-7 CCNY retained routes: ", fmt0(central_ccny_1km$route_count), " routes and ", fmt0(central_ccny_1km$delivery_count), " completed delivery rows."),
    paste0("- Mixed central/excluded CCNY routes excluded from the central-7 headline row: ", fmt0(mixed_routes$route_count), " routes, ", fmt0(mixed_routes$delivery_count), " deliveries, and ", fmt(mixed_routes$total_route_km, 3), " route km."),
    paste0("- Fully excluded pickup-point routes outside central 7: ", fmt0(excluded_routes$route_count), " routes, ", fmt0(excluded_routes$delivery_count), " deliveries, and ", fmt(excluded_routes$total_route_km, 3), " route km."),
    "",
    "For home delivery, routes are filtered with publishable postcode-polygon centroids. The primary rule includes only routes where all classified stop-proxy postcodes are inside the selected CCNY catchment. Mixed inside/outside routes are audit/sensitivity context, not the headline comparison.",
    "",
    "## Key Route-Only Values",
    "",
    paste0("- All 10, 1 km: CCNY has ", fmt(all10_ccny_1km$km_per_delivery, 3), " route km per delivery; filtered home delivery has ", fmt(all10_home_1km$km_per_delivery, 3), "."),
    paste0("- All 10, 3 km: CCNY has ", fmt(all10_ccny_3km$km_per_delivery, 3), " route km per delivery; filtered home delivery has ", fmt(all10_home_3km$km_per_delivery, 3), "."),
    paste0("- Central 7, 1 km: CCNY has ", fmt(central_ccny_1km$km_per_delivery, 3), " route km per delivery; filtered home delivery has ", fmt(central_home_1km$km_per_delivery, 3), "."),
    paste0("- All 10, 1 km area-normalized route km: CCNY has ", fmt(all10_ccny_1km$route_km_per_km2, 3), " route km per km2; filtered home delivery has ", fmt(all10_home_1km$route_km_per_km2, 3), "."),
    paste0("- Central 7, 1 km area-normalized route km: CCNY has ", fmt(central_ccny_1km$route_km_per_km2, 3), " route km per km2; filtered home delivery has ", fmt(central_home_1km$route_km_per_km2, 3), "."),
    "",
    "These values support the same broad operational pattern as earlier work: CCNY uses substantially fewer route kilometres per delivery than comparable filtered home-delivery routes. Area normalization does not remove that pattern.",
    "",
    "## Customer Pickup Car-Km Sensitivity",
    "",
    "The route-only benchmark does not include customers travelling to collect from CCNY. Because this matters, the pipeline writes a separate table, `ccny_customer_pickup_vehicle_km_area_sensitivity.csv`.",
    "",
    "This sensitivity uses unique orders to estimate customer pickup car trips, because customer pickup travel is order/customer-facing. It also keeps completed delivery rows as the area-benchmark delivery denominator, so both grains are visible.",
    "",
    "## Raw Data To Final Values: Calculation Lineage",
    "",
    "The customer pickup car-km sensitivity is built from aggregate operational route data, cleaned survey fields, driver-observation reconciliation, and explicit assumption-decision tables. It does not use respondent-level addresses or exact customer coordinates.",
    "",
    "| Source dataset or table | Raw field or survey variable | Original survey question text where relevant | Cleaned or derived field | Calculation role | Final output column affected |",
    "|---|---|---|---|---|---|",
    "| `operational_efficiency_routes.csv` / route summaries | route identifiers, delivery rows, unique orders, route distance | Not survey data | `route_count`, `completed_delivery_count`, `unique_order_count`, `ikea_route_km` | Observed CCNY route numerator and denominators | `route_count`, `completed_delivery_count`, `unique_order_count`, `ikea_route_km` |",
    "| `ccny_pickup_area_coverage.csv` | pickup-point coordinates and 25 m catchment grid | Not survey data | de-overlapped straight-line catchment area | Shared area denominator | `covered_area_km2`, `total_vehicle_km_per_km2`, `total_vehicle_km_per_30000m2` |",
    "| Customer survey via `customer_survey_respondent_themes.csv` | `var101` checkbox group | Da du skulle hente varene dine, hvilke(t) transportmiddel ble brukt for å komme til hentestedet? Sett flere kryss hvis du brukte mer enn ett transportmiddel | `pickup_used_fossil_car`, `pickup_used_electric_car`, `pickup_used_any_car`, public transport, bicycle, and walk flags | Defines pickup mode evidence and car-mode subset | `customer_pickup_car_share_pct`, `above3_car_respondent_count` |",
    "| Customer survey via `customer_survey_respondent_themes.csv` | `var109` | Kan du anslå omtrent reisetid til hentestedet? | `pickup_travel_time` | Combined with mode speed and circuity to classify straight-line-equivalent radius support | `above3_tail_sensitivity`, `above3_car_share_basis` |",
    "| Customer survey via `customer_survey_respondent_themes.csv` | `var86` | Var hentingen en egen tur eller kombinert tur med andre ærend? | `pickup_trip_type`, `own_trip_share`, `combined_trip_share` | Determines how much customer travel is marginal rather than part of another trip | `effective_marginal_trip_factor` |",
    "| Customer survey via `customer_survey_respondent_themes.csv` | `var88` | Du svarte at du kombinerte turen med andre ærend Hvor mye lengre ble reisen din for å hente bestillingen, sammenlignet med reisen du ville hatt uten stopp ved hentestedet? | `combined_trip_extra_time` | Separates combined trips with no extra travel from combined trips with extra travel | `effective_marginal_trip_factor` |",
    "| `customer_travel_assumption_review.csv` | survey and driver-observation reconciliation | Not a survey question; derived review table | `pickup_any_car_share`, low/baseline/high car-share inputs | Supplies low, baseline, and high car-share assumptions | `customer_pickup_car_share_pct` |",
    "| `customer_travel_assumption_decisions.csv` | `d_pickup_car_roundtrip`, `marginal_trip_factor_own_trip`, `marginal_trip_factor_combined_no_extra`, `marginal_trip_factor_combined_extra_time` | Not survey data; explicit assumption decisions | pickup car roundtrip range and marginal-trip allocation factors | Supplies distance and allocation assumptions | `customer_pickup_car_roundtrip_km`, `effective_marginal_trip_factor` |",
    "| `ccny_customer_pickup_vehicle_km_first_pass.csv` | low, baseline, high scenario rows | Not survey data; generated first-pass scenario table | scenario inputs reused by area benchmark | Carries reviewed customer car-km assumptions into the area table | `customer_car_scenario`, `customer_pickup_car_km`, `total_vehicle_km` |",
    "| `survey_pickup_time_mode_radius_support.csv` | mode plus travel-time groups | Derived from `var101` and `var109` | `straight_line_equivalent_radius_category`, `estimated_path_distance_midpoint_km` | Builds the above-3km car tail scenario | `above3_tail_sensitivity`, `above3_car_respondent_count` |",
    "",
    "## Customer Pickup Car-Km Scenario Arithmetic",
    "",
    "The same arithmetic is used for all customer-car scenarios in `ccny_customer_pickup_vehicle_km_area_sensitivity.csv`:",
    "",
    "```text",
    "customer_pickup_car_trips = unique_order_count * customer_pickup_car_share_pct / 100",
    "customer_pickup_car_km = customer_pickup_car_trips * customer_pickup_car_roundtrip_km * effective_marginal_trip_factor",
    "total_vehicle_km = ikea_route_km + customer_pickup_car_km",
    "total_vehicle_km_per_completed_delivery = total_vehicle_km / completed_delivery_count",
    "total_vehicle_km_per_km2 = total_vehicle_km / covered_area_km2",
    "```",
    "",
    "`effective_marginal_trip_factor` adjusts for whether a pickup trip was a separate customer journey or part of another journey. In the current first-pass assumptions, own pickup trips count as 1, combined trips with no extra time count as 0, and combined trips with extra time count as 0.5. The resulting aggregate factor is inherited from `ccny_customer_pickup_vehicle_km_first_pass.csv`.",
    "",
    "The original `low`, `baseline`, and `high` rows use manual first-pass `1/3/6 km` roundtrip assumptions from `customer_travel_assumption_decisions.csv`. Those rows are kept unchanged for audit continuity.",
    "",
    "The `catchment_average_distance_sensitivity` row is added as a safer area-linked sensitivity. It does not replace the manual `1/3/6 km` assumptions. It derives the customer pickup car roundtrip distance from the selected catchment radius:",
    "",
    "```text",
    "average one-way straight-line distance inside circle = 2/3 * catchment_radius",
    "catchment-derived car roundtrip path distance = 2 * average one-way straight-line distance * car_circuity_factor",
    "car_circuity_factor = 1.35",
    "```",
    "",
    paste0("- For a 1 km radius: `2 * (2/3 * 1) * 1.35 = ", fmt(all10_catchment_1km$customer_pickup_car_roundtrip_km, 1), " km` roundtrip."),
    paste0("- For a 3 km radius: `2 * (2/3 * 3) * 1.35 = ", fmt(all10_catchment_3km$customer_pickup_car_roundtrip_km, 1), " km` roundtrip."),
    "",
    "This catchment-derived row assumes customers are roughly distributed inside the circular pickup catchment. It is still exploratory because the catchments are straight-line circles, not routed street-network service areas.",
    "",
    "| Scenario | Calculation meaning |",
    "|---|---|",
    "| `route_only` | Adds no customer pickup car-km. `customer_pickup_car_share_pct = 0`, `customer_pickup_car_roundtrip_km = 0`, and `total_vehicle_km = ikea_route_km`. |",
    paste0("| `low` | Uses low customer-car assumptions: ", fmt(all10_low$customer_pickup_car_share_pct, 1), "% pickup car share and ", fmt(all10_low$customer_pickup_car_roundtrip_km, 1), " km roundtrip pickup distance. |"),
    paste0("| `baseline` | Uses the midpoint/default customer-car assumptions: ", fmt(all10_baseline$customer_pickup_car_share_pct, 1), "% pickup car share and ", fmt(all10_baseline$customer_pickup_car_roundtrip_km, 1), " km roundtrip pickup distance. |"),
    paste0("| `catchment_average_distance_sensitivity` | Uses the baseline customer-car share and marginal-trip factor, but derives roundtrip distance from the selected radius: ", fmt(all10_catchment_1km$customer_pickup_car_roundtrip_km, 1), " km for 1 km catchments and ", fmt(all10_catchment_3km$customer_pickup_car_roundtrip_km, 1), " km for 3 km catchments. |"),
    paste0("| `high` | Uses high customer-car assumptions: ", fmt(all10_high$customer_pickup_car_share_pct, 1), "% pickup car share and ", fmt(all10_high$customer_pickup_car_roundtrip_km, 1), " km roundtrip pickup distance. |"),
    paste0("| `above3_tail_sensitivity` | Uses survey car-mode rows classified as `above_3km`: ", fmt0(all10_above3$above3_car_respondent_count), " respondents, ", fmt(all10_above3$customer_pickup_car_share_pct, 3), "% of answered time-plus-mode rows, and ", fmt(all10_above3$customer_pickup_car_roundtrip_km, 3), " km roundtrip path-distance proxy. It is a tail sensitivity, not a new catchment radius. |"),
    "",
    "## Worked Example: All 10 Pickup Points, 1 Km, Baseline",
    "",
    paste0("- Inputs: ", fmt0(all10_baseline$unique_order_count), " unique orders, ", fmt(all10_baseline$customer_pickup_car_share_pct, 1), "% pickup car share, ", fmt(all10_baseline$customer_pickup_car_roundtrip_km, 1), " km roundtrip, and effective marginal-trip factor ", fmt(all10_baseline$effective_marginal_trip_factor, 6), "."),
    paste0("- Customer pickup car trips: ", fmt0(all10_baseline$unique_order_count), " * ", fmt(all10_baseline$customer_pickup_car_share_pct, 1), "% = ", fmt(all10_baseline$customer_pickup_car_trips, 3), " car pickup trips."),
    paste0("- Customer pickup car-km: ", fmt(all10_baseline$customer_pickup_car_trips, 3), " * ", fmt(all10_baseline$customer_pickup_car_roundtrip_km, 1), " * ", fmt(all10_baseline$effective_marginal_trip_factor, 6), " = ", fmt(all10_baseline$customer_pickup_car_km, 3), " vehicle-km."),
    paste0("- Total vehicle-km: ", fmt(all10_baseline$ikea_route_km, 3), " IKEA route-km + ", fmt(all10_baseline$customer_pickup_car_km, 3), " customer pickup car-km = ", fmt(all10_baseline$total_vehicle_km, 3), " vehicle-km."),
    paste0("- Per completed delivery: ", fmt(all10_baseline$total_vehicle_km, 3), " / ", fmt0(all10_baseline$completed_delivery_count), " = ", fmt(all10_baseline$total_vehicle_km_per_completed_delivery, 3), " vehicle-km per completed delivery."),
    paste0("- Per covered km2: ", fmt(all10_baseline$total_vehicle_km, 3), " / ", fmt(all10_baseline$covered_area_km2, 3), " = ", fmt(all10_baseline$total_vehicle_km_per_km2, 3), " vehicle-km per covered km2."),
    "",
    paste0("- All 10, 1 km route-only: ", fmt(all10_route_only$total_vehicle_km_per_completed_delivery, 3), " vehicle km per completed delivery."),
    paste0("- All 10, 1 km baseline customer-car sensitivity: ", fmt(all10_baseline$total_vehicle_km_per_completed_delivery, 3), " vehicle km per completed delivery."),
    paste0("- All 10, 1 km `above3_tail_sensitivity`: ", fmt(all10_above3$total_vehicle_km_per_completed_delivery, 3), " vehicle km per completed delivery."),
    paste0("- Central 7, 1 km route-only: ", fmt(central_route_only$total_vehicle_km_per_completed_delivery, 3), " vehicle km per completed delivery."),
    paste0("- Central 7, 1 km baseline customer-car sensitivity: ", fmt(central_baseline$total_vehicle_km_per_completed_delivery, 3), " vehicle km per completed delivery."),
    paste0("- Central 7, 1 km `above3_tail_sensitivity`: ", fmt(central_above3$total_vehicle_km_per_completed_delivery, 3), " vehicle km per completed delivery."),
    "",
    "The `above3_tail_sensitivity` is deliberately not a new headline radius. It uses survey car-mode rows classified as `above_3km` after the time-plus-mode and circuity adjustment. In the current table, it is based on 15 car-mode above-3km respondents.",
    "",
    "## Interpretation",
    "",
    "- The strongest current comparison remains route-only CCNY versus filtered home delivery, because both sides use observed operational route kilometres.",
    "- Customer pickup car-km increases CCNY vehicle-km, but in the current sensitivity rows it does not erase the route-km-per-delivery advantage relative to filtered home delivery.",
    "- The 1 km radius remains the conservative/local catchment. The 3 km radius remains an extended-access sensitivity. The `above_3km` survey evidence should be treated as tail risk and uncertainty around customer access, not as proof that the service area should be expanded to 5 km.",
    "- Central-7 results are now cleaner than earlier drafts because the CCNY numerator is filtered to central-7 routes instead of dividing all-10 operations by central-7 area.",
    "- Area-normalized values are useful for comparison across contexts, but they are sensitive to the straight-line catchment assumption and the lack of Oslo-boundary clipping.",
    "",
    "## Main Caveats",
    "",
    "- Pickup catchments are straight-line circles, not walking-network or driving-network service areas.",
    "- Catchments are not clipped to an official Oslo boundary.",
    "- Home-delivery geography uses postcode-polygon centroids, not exact home locations.",
    "- Customer pickup car-km uses survey and scenario assumptions, not observed respondent-level routes from home to pickup point.",
    "- Public transport, walking, cycling, and combined-trip behavior are simplified in the vehicle-km sensitivity.",
    "- No emissions factors are applied, so none of these outputs should be described as emissions reductions.",
    "",
    "## Current Practical Conclusion",
    "",
    "The area-normalized benchmark strengthens the descriptive finding that CCNY is operationally route-km efficient relative to filtered home delivery in the Oslo/pilot scope. The customer pickup car-km sensitivity is important because CCNY transfers some movement from IKEA vans to customers, especially car users and above-3km tail cases. Under the current assumptions, that added customer car-km raises CCNY vehicle-km but does not overturn the broad route-efficiency pattern.",
    "",
    "The result should be presented as exploratory evidence with transparent assumptions, not as a final net-impact or emissions claim."
  )
}

build_pickup_point_placement_optimization_notes <- function() {
  c(
    "# Pickup-Point Placement Optimization: Methodology Roadmap",
    "",
    "## Purpose",
    "",
    "This note explains why the current pickup-area coverage outputs report gross area, de-overlapped union area, and overlap removed. It also outlines how those descriptive metrics could become inputs to a future optimization analysis for CCNY pickup-point placement in Oslo.",
    "",
    "This is a methodology roadmap only. It does not recommend new pickup-point locations and does not run an optimization model.",
    "",
    "## Why Gross Area Is Calculated",
    "",
    "Gross circular area is the theoretical area covered if every pickup-point catchment were separate and did not overlap with any other pickup point.",
    "",
    "For a fixed catchment radius, the formula is:",
    "",
    "```text",
    "gross area = number of pickup points * pi * radius^2",
    "```",
    "",
    "This value is useful as a benchmark. It tells us the maximum possible geometric area from the chosen number of pickup points and catchment radius before accounting for clustering or overlap.",
    "",
    "## Why De-Overlapped Union Area Is Calculated",
    "",
    "De-overlapped union area is the estimated area covered by at least one pickup point. If a grid cell falls inside two or more pickup-point catchments, it is still counted only once.",
    "",
    "This is the better measure of actual geographic reach, because customers living in an overlapping area are not new area coverage for the second or third pickup point.",
    "",
    "## What Overlap Removed Means",
    "",
    "Overlap removed is calculated as:",
    "",
    "```text",
    "overlap removed = gross area - de-overlapped union area",
    "```",
    "",
    "This should be read as a redundancy or clustering indicator, not as a quality score by itself. A high overlap removed value means the pickup points are geographically close enough that part of their catchments serve the same area.",
    "",
    "Overlap is not automatically bad:",
    "",
    "- In central Oslo, overlap can be useful if demand density is high, customers walk or cycle, and multiple nearby pickup options reduce inconvenience.",
    "- In edge areas, overlap may be less useful if the goal is maximum geographic expansion.",
    "- If the goal is operational reliability, some overlap may provide resilience when one stop is unavailable or overloaded.",
    "- If the goal is broad access, high overlap can signal that some pickup points might be moved to increase coverage.",
    "",
    "The current overlap metrics therefore support discussion about placement, but they do not decide placement alone.",
    "",
    "## Optimization Methods To Consider",
    "",
    "### Maximal Covering Location Problem (MCLP)",
    "",
    "MCLP is the most natural first model for this project. It chooses a fixed number of pickup points to maximize weighted demand covered within a service radius, for example 1 km or 3 km.",
    "",
    "A simple version is:",
    "",
    "```text",
    "choose k pickup locations",
    "maximize sum of demand covered within radius R",
    "```",
    "",
    "This matches the current coverage logic, but upgrades grid cells from equal area units to weighted demand units. The model can compare the current CCNY layout with optimized alternatives for k = 7, k = 10, or k = 12.",
    "",
    "### p-Median",
    "",
    "The p-median problem chooses p facilities to minimize average demand-weighted travel distance. This is useful if the objective is not just coverage within a threshold, but reducing typical customer travel burden.",
    "",
    "### p-Center / k-Center",
    "",
    "The p-center or k-center problem chooses locations to minimize the worst-case distance from demand points to the nearest pickup point. This is useful for fairness or access guarantees, but it can place too much weight on remote low-demand areas unless demand and feasibility constraints are handled carefully.",
    "",
    "### Capacitated Facility Location",
    "",
    "A capacitated facility-location model adds operational constraints such as daily order capacity, van route time, loading feasibility, or service-window limits. This is more realistic for IKEA operations, but it requires more data and stronger assumptions.",
    "",
    "### Network Isochrone Analysis",
    "",
    "The current coverage estimate uses straight-line circular distance. A stronger future analysis should use walking-network distance or travel time, producing service areas based on the street network rather than circles. This matters because water, rail corridors, highways, steep terrain, and street layout can make straight-line distances misleading.",
    "",
    "## Data Needed For Future Optimization",
    "",
    "### Demand Data",
    "",
    "- Customer origins, postcode centroids, or population grid cells.",
    "- Weights for IKEA-relevant demand, not only total population.",
    "- Observed CCNY order volumes by pickup point.",
    "- Optional segmentation by order size, pickup mode, car access, or customer travel tolerance.",
    "",
    "### Candidate Location Data",
    "",
    "- Current pickup points.",
    "- Feasible van stopping and loading sites.",
    "- Potential future sites near transit, dense residential areas, high-order zones, or existing parking/loading infrastructure.",
    "- Site exclusion rules for unsafe, inaccessible, illegal, or operationally unsuitable stops.",
    "",
    "### Accessibility Data",
    "",
    "- Walking-network distances or travel times.",
    "- Public transport proximity.",
    "- Cycling accessibility if cycling is a relevant pickup mode.",
    "- Barriers such as water, rail, highways, steep terrain, and disconnected street networks.",
    "",
    "### Operational Constraints",
    "",
    "- Van route time and route sequencing constraints.",
    "- Daily order capacity at each pickup point.",
    "- Parking and loading feasibility.",
    "- Allowed service windows.",
    "- Staff/driver time and stop setup requirements.",
    "",
    "### Boundary And Geography Data",
    "",
    "- Official Oslo municipality or Oslo-region boundary.",
    "- Optional clipping of coverage areas outside the target region.",
    "- A documented rule for whether edge locations outside Oslo should count if they serve Oslo customers.",
    "",
    "## Suggested Analysis Roadmap",
    "",
    "### Phase 1: Improve Current Descriptive Coverage",
    "",
    "- Add Oslo boundary clipping.",
    "- Add population or demand weighting to grid cells.",
    "- Compare all 10 pickup points versus the central 7 at 1 km and 3 km.",
    "- Keep overlap removed as a descriptive redundancy metric, not as a standalone success metric.",
    "",
    "### Phase 2: Build A Simple Optimization Prototype",
    "",
    "- Define a candidate set of feasible pickup locations.",
    "- Use weighted grid cells or postcode centroids as demand points.",
    "- Run MCLP for k = 7, k = 10, and possibly k = 12.",
    "- Compare optimized layouts against the current CCNY layout using covered demand, area covered, overlap removed, and changes in central versus edge access.",
    "",
    "### Phase 3: Upgrade Realism",
    "",
    "- Replace straight-line distance with walking-network distance.",
    "- Add van feasibility and capacity constraints.",
    "- Run sensitivity analysis for 1 km, 2 km, and 3 km catchments.",
    "- Test whether conclusions change under population weights, observed-order weights, and scenario-based future-demand weights.",
    "",
    "### Phase 4: Build Decision Support",
    "",
    "- Produce maps showing current versus optimized layouts.",
    "- Report added coverage, lost coverage, overlap, demand served, and operational feasibility.",
    "- Flag tradeoffs explicitly: broad geographic reach, central convenience, operational simplicity, route efficiency, and equity of access.",
    "- Treat outputs as scenario evidence, not final site recommendations.",
    "",
    "## Critical Caveats",
    "",
    "- Optimizing only area covered can be misleading because it treats parks, water, low-demand areas, and dense residential areas equally.",
    "- Optimizing only population can be misleading because IKEA demand is not the same as total population.",
    "- Optimizing only current order volume can reinforce the current pilot design and miss latent demand in unserved areas.",
    "- Optimization results are only as credible as the candidate locations, demand weights, and distance assumptions.",
    "- Operational feasibility must be included before using any optimized layout as a real implementation recommendation.",
    "",
    "## Useful Methodology Links",
    "",
    "- [Google OR-Tools](https://developers.google.com/optimization): general-purpose optimization toolkit that can support integer programming and constraint optimization workflows.",
    "- [OSMnx street-network analysis](https://arxiv.org/abs/1611.01890): Python toolkit and paper for acquiring, constructing, analyzing, and visualizing OpenStreetMap street networks.",
    "- [Walkable/drivable network circuity](https://arxiv.org/abs/1708.00836): paper showing why network distance can differ from straight-line distance and why walking/driving networks should be distinguished.",
    "- [Maximal covering location problem example literature](https://arxiv.org/abs/2509.23334): example of MCLP framed as maximizing covered demand under location constraints.",
    "",
    "## Recommended Next Step",
    "",
    "For CodeZero, the most defensible next optimization step is not a full operational optimizer. It is a transparent MCLP prototype using candidate pickup sites and weighted demand cells, first with straight-line distance and then with walking-network distance when the necessary GIS/network data are available."
  )
}

build_pickup_area_coverage_figure <- function(coverage_table, figures_dir) {
  path <- file.path(figures_dir, "ccny_pickup_area_coverage_by_radius.png")
  plot_data <- coverage_table |>
    dplyr::select(catchment_radius_m, gross_circular_area_km2, deoverlapped_union_area_km2) |>
    dplyr::bind_cols(coverage_table[, c("pickup_point_group"), drop = FALSE]) |>
    tidyr::pivot_longer(
      cols = c("gross_circular_area_km2", "deoverlapped_union_area_km2"),
      names_to = "area_type",
      values_to = "area_km2"
    ) |>
    dplyr::mutate(
      area_type = dplyr::recode(
        area_type,
        gross_circular_area_km2 = "Gross circular area",
        deoverlapped_union_area_km2 = "De-overlapped union area"
      ),
      pickup_point_group = dplyr::recode(
        pickup_point_group,
        all_10_pickup_points = "All 10 pickup points",
        central_7_pickup_points = "Central 7 pickup points"
      )
    )

  figure <- ggplot2::ggplot(plot_data, ggplot2::aes(x = catchment_radius_m, y = area_km2, color = area_type)) +
    ggplot2::geom_line(linewidth = 0.9) +
    ggplot2::geom_point(size = 2) +
    ggplot2::scale_color_manual(values = c("Gross circular area" = "#6C757D", "De-overlapped union area" = "#0072B2")) +
    ggplot2::scale_x_continuous(breaks = coverage_table$catchment_radius_m) +
    ggplot2::labs(
      title = "CCNY Pickup-Point Area Coverage",
      subtitle = "Straight-line circular catchments; not clipped to an official Oslo boundary.",
      x = "Catchment radius (m)",
      y = "Area (km2)",
      color = NULL
    ) +
    ggplot2::facet_wrap(~pickup_point_group) +
    ggplot2::theme_minimal(base_size = 12) +
    ggplot2::theme(
      legend.position = "bottom",
      panel.grid.minor = ggplot2::element_blank()
    )
  ggplot2::ggsave(path, figure, width = 7.5, height = 4.8, dpi = 160)
  path
}

build_pickup_area_spatial_benchmark_figure <- function(benchmark_table, figures_dir) {
  path <- file.path(figures_dir, "ccny_home_delivery_area_normalized_benchmark.png")
  plot_data <- benchmark_table |>
    dplyr::filter(
      operational_scope == "full_oslo_pilot_scope",
      catchment_radius_m %in% c(1000, 3000),
      route_inclusion_rule %in% c(
        "observed_ccny_routes_all_10_pickup_points",
        "all_ccny_pickup_stops_in_central_7",
        "all_stops_inside_selected_catchment"
      ),
      geography_track %in% c(
        "ccny_pickup_catchment_reference",
        "publishable_postcode_centroid_first_pass"
      )
    ) |>
    dplyr::mutate(
      delivery_mode_label = dplyr::recode(
        delivery_mode,
        ccny = "CCNY",
        home_delivery = "Home delivery"
      ),
      catchment_label = paste0(
        dplyr::recode(
          pickup_point_group,
          all_10_pickup_points = "All 10",
          central_7_pickup_points = "Central 7"
        ),
        ", ",
        catchment_radius_m / 1000,
        " km"
      )
    ) |>
    dplyr::select(
      delivery_mode_label,
      catchment_label,
      route_km_per_30000m2,
      deliveries_per_30000m2,
      km_per_delivery_per_30000m2
    ) |>
    tidyr::pivot_longer(
      cols = c(route_km_per_30000m2, deliveries_per_30000m2, km_per_delivery_per_30000m2),
      names_to = "benchmark_metric",
      values_to = "benchmark_value"
    ) |>
    dplyr::filter(!is.na(benchmark_value)) |>
    dplyr::mutate(
      benchmark_metric = dplyr::recode(
        benchmark_metric,
        route_km_per_30000m2 = "Route km per 30,000 m2",
        deliveries_per_30000m2 = "Deliveries per 30,000 m2",
        km_per_delivery_per_30000m2 = "Km per delivery per 30,000 m2"
      )
    )

  if (nrow(plot_data) == 0) {
    plot_data <- data.frame(
      delivery_mode_label = "No available geography",
      catchment_label = "Pending",
      benchmark_metric = "Km per delivery per 30,000 m2",
      benchmark_value = 0,
      stringsAsFactors = FALSE
    )
  }

  figure <- ggplot2::ggplot(
    plot_data,
    ggplot2::aes(x = catchment_label, y = benchmark_value, fill = delivery_mode_label)
  ) +
    ggplot2::geom_col(position = ggplot2::position_dodge(width = 0.75), width = 0.65) +
    ggplot2::facet_wrap(~benchmark_metric, scales = "free_y") +
    ggplot2::scale_fill_manual(values = c("CCNY" = "#0072B2", "Home delivery" = "#D55E00", "No available geography" = "#6C757D")) +
    ggplot2::labs(
      title = "Area-Normalized CCNY And Home-Delivery Benchmark",
      subtitle = "Only area-sensitive metrics are plotted; home-delivery rows require postcode or internal coordinate inputs.",
      x = NULL,
      y = NULL,
      fill = NULL
    ) +
    ggplot2::theme_minimal(base_size = 11) +
    ggplot2::theme(
      legend.position = "bottom",
      panel.grid.minor = ggplot2::element_blank(),
      axis.text.x = ggplot2::element_text(angle = 25, hjust = 1)
    )
  ggplot2::ggsave(path, figure, width = 9, height = 5.6, dpi = 160)
  path
}

build_pickup_area_ccny_customer_pickup_vehicle_km_area_sensitivity_figure <- function(sensitivity_table,
                                                                                     figures_dir) {
  path <- file.path(figures_dir, "ccny_customer_pickup_vehicle_km_area_sensitivity.png")
  plot_data <- sensitivity_table |>
    dplyr::filter(
      operational_scope == "full_oslo_pilot_scope",
      customer_car_scenario %in% c("route_only", "baseline", "high", "above3_tail_sensitivity")
    ) |>
    dplyr::mutate(
      pickup_point_group_label = dplyr::recode(
        pickup_point_group,
        all_10_pickup_points = "All 10",
        central_7_pickup_points = "Central 7",
        .default = pickup_point_group
      ),
      area_label = paste0(pickup_point_group_label, ", ", catchment_radius),
      customer_car_scenario_label = factor(
        customer_car_scenario_label,
        levels = c("Route only", "Baseline customer car-km", "High customer car-km", "Above-3km car tail")
      )
    ) |>
    dplyr::select(
      area_label,
      customer_car_scenario_label,
      total_vehicle_km_per_completed_delivery,
      total_vehicle_km_per_km2
    ) |>
    tidyr::pivot_longer(
      cols = c(total_vehicle_km_per_completed_delivery, total_vehicle_km_per_km2),
      names_to = "metric",
      values_to = "value"
    ) |>
    dplyr::mutate(
      metric = dplyr::recode(
        metric,
        total_vehicle_km_per_completed_delivery = "Vehicle km per completed delivery",
        total_vehicle_km_per_km2 = "Vehicle km per covered km2"
      )
    )

  if (nrow(plot_data) == 0) {
    plot_data <- data.frame(
      area_label = "Pending",
      customer_car_scenario_label = "Route only",
      metric = "Vehicle km per completed delivery",
      value = 0,
      stringsAsFactors = FALSE
    )
  }

  figure <- ggplot2::ggplot(
    plot_data,
    ggplot2::aes(x = area_label, y = value, fill = customer_car_scenario_label)
  ) +
    ggplot2::geom_col(position = ggplot2::position_dodge(width = 0.78), width = 0.68) +
    ggplot2::facet_wrap(~metric, scales = "free_y") +
    ggplot2::scale_fill_manual(
      values = c(
        "Route only" = "#0072B2",
        "Baseline customer car-km" = "#009E73",
        "High customer car-km" = "#D55E00",
        "Above-3km car tail" = "#CC79A7"
      ),
      drop = FALSE
    ) +
    ggplot2::labs(
      title = "CCNY Area Benchmark With Customer Pickup Car-Km Sensitivity",
      subtitle = "Exploratory vehicle-km only; route-only benchmark remains the headline area-normalized table.",
      x = NULL,
      y = NULL,
      fill = NULL
    ) +
    ggplot2::theme_minimal(base_size = 11) +
    ggplot2::theme(
      legend.position = "bottom",
      panel.grid.minor = ggplot2::element_blank(),
      axis.text.x = ggplot2::element_text(angle = 25, hjust = 1)
    )
  ggplot2::ggsave(path, figure, width = 9.5, height = 5.8, dpi = 160)
  path
}

build_pickup_area_home_delivery_route_filtering_figure <- function(route_filtering_summary, figures_dir) {
  path <- file.path(figures_dir, "home_delivery_route_filtering_summary.png")
  plot_data <- route_filtering_summary |>
    dplyr::filter(
      operational_scope == "full_oslo_pilot_scope",
      geography_track == "publishable_postcode_centroid_first_pass",
      route_inclusion_rule == "all_stops_inside_selected_catchment",
      primary_comparison_inclusion
    ) |>
    dplyr::mutate(
      pickup_point_group_label = dplyr::recode(
        pickup_point_group,
        all_10_pickup_points = "All 10 pickup points",
        central_7_pickup_points = "Central 7 pickup points",
        .default = pickup_point_group
      ),
      catchment_label = paste0(catchment_radius_m / 1000, " km"),
      area_label = paste(pickup_point_group_label, catchment_label, sep = "\n")
    ) |>
    tidyr::pivot_longer(
      cols = c(route_count, delivery_count),
      names_to = "count_metric",
      values_to = "count_value"
    ) |>
    dplyr::mutate(
      count_metric = dplyr::recode(
        count_metric,
        route_count = "Routes inside",
        delivery_count = "Deliveries inside"
      ),
      area_label = factor(
        area_label,
        levels = c(
          "All 10 pickup points\n1 km",
          "All 10 pickup points\n3 km",
          "Central 7 pickup points\n1 km",
          "Central 7 pickup points\n3 km"
        )
      )
    )

  if (nrow(plot_data) == 0) {
    grDevices::png(path, width = 1200, height = 700, res = 150)
    graphics::plot.new()
    graphics::text(0.5, 0.5, "No publishable home-delivery route filtering rows available")
    grDevices::dev.off()
    return(path)
  }

  figure <- ggplot2::ggplot(
    plot_data,
    ggplot2::aes(x = area_label, y = count_value, fill = catchment_label)
  ) +
    ggplot2::geom_col(width = 0.68, show.legend = FALSE) +
    ggplot2::geom_text(
      ggplot2::aes(label = scales::comma(count_value)),
      vjust = -0.25,
      size = 3.2
    ) +
    ggplot2::facet_wrap(~count_metric, scales = "free_y") +
    ggplot2::scale_fill_manual(values = c("1 km" = "#2F6F73", "3 km" = "#9B6B2F")) +
    ggplot2::labs(
      title = "Home-Delivery Routes Inside CCNY Pickup Catchment Areas",
      subtitle = "Primary rule: all postcode-centroid stops on the route fall inside the selected straight-line catchment.",
      x = NULL,
      y = NULL,
      caption = "Postcode polygon centroids from Kartverket/Geonorge; not exact home coordinates; not clipped to Oslo boundary."
    ) +
    ggplot2::theme_minimal(base_size = 11) +
    ggplot2::theme(
      plot.title = ggplot2::element_text(face = "bold"),
      axis.text.x = ggplot2::element_text(size = 9),
      panel.grid.major.x = ggplot2::element_blank()
    ) +
    ggplot2::expand_limits(y = max(plot_data$count_value, na.rm = TRUE) * 1.12)

  ggplot2::ggsave(path, figure, width = 10, height = 5.8, dpi = 180)
  path
}

pickup_area_central_excluded_names <- function() {
  c("Ullern Idrettspark", "Rosenholm", "Hauketo stasjon parkering")
}

pickup_area_group_definitions <- function(projected_sites) {
  list(
    all_10_pickup_points = projected_sites,
    central_7_pickup_points = projected_sites[projected_sites$included_in_central_7, , drop = FALSE]
  )
}

pickup_area_group_definition_label <- function(group_name) {
  switch(
    group_name,
    all_10_pickup_points = "All ten CCNY pickup points.",
    central_7_pickup_points = "Central seven pickup points, excluding Ullern Idrettspark, Rosenholm, and Hauketo stasjon parkering.",
    group_name
  )
}

build_pickup_area_coverage_maps <- function(projected_sites,
                                            radii_m = c(1000, 3000),
                                            grid_cell_size_m,
                                            figures_dir) {
  paths <- lapply(radii_m, function(radius_m) {
    build_pickup_area_coverage_map(projected_sites, radius_m, grid_cell_size_m, figures_dir)
  })
  names(paths) <- paste0("radius_", radii_m, "m")
  unlist(paths)
}

build_pickup_area_osm_coverage_maps <- function(config, figures_dir, cache_dir) {
  python <- find_pickup_area_python()
  if (is.na(python) || python == "") {
    stop(
      paste(
        "Could not find a Python runtime with requests and PIL.",
        "Set CODEZERO_PYTHON to a Python executable that can import both packages."
      ),
      call. = FALSE
    )
  }
  script_path <- file.path(config$root, "analysis", "python", "render_pickup_area_osm_maps.py")
  if (!file.exists(script_path)) {
    stop("Missing OSM map renderer: ", script_path, call. = FALSE)
  }
  sites_path <- file.path(
    codezero_analysis_ready_topic_dir(config, "data", "pickup_area_coverage"),
    "ccny_pickup_points_with_coordinates.csv"
  )
  if (!file.exists(sites_path)) {
    stop("Missing pickup-point coordinate table for OSM map rendering: ", sites_path, call. = FALSE)
  }

  args <- c(
    script_path,
    "--sites", sites_path,
    "--output-dir", figures_dir,
    "--cache-dir", cache_dir,
    "--zoom", "12"
  )
  status <- system2(python, args = args, stdout = TRUE, stderr = TRUE)
  exit_status <- attr(status, "status")
  if (!is.null(exit_status) && exit_status != 0) {
    stop(
      paste(
        c("OSM basemap rendering failed.", status),
        collapse = "\n"
      ),
      call. = FALSE
    )
  }

  paths <- file.path(figures_dir, c(
    "ccny_pickup_area_osm_map_all_10_1km.png",
    "ccny_pickup_area_osm_map_all_10_3km.png",
    "ccny_pickup_area_osm_map_central_7_1km.png",
    "ccny_pickup_area_osm_map_central_7_3km.png"
  ))
  names(paths) <- c(
    "all_10_1km",
    "all_10_3km",
    "central_7_1km",
    "central_7_3km"
  )
  paths
}

find_pickup_area_python <- function() {
  candidates <- unique(c(
    Sys.getenv("CODEZERO_PYTHON", unset = NA_character_),
    file.path(
      Sys.getenv("HOME", unset = ""),
      ".cache",
      "codex-runtimes",
      "codex-primary-runtime",
      "dependencies",
      "python",
      "bin",
      "python3"
    ),
    Sys.which("python3")
  ))
  candidates <- candidates[!is.na(candidates) & candidates != "" & file.exists(candidates)]
  for (candidate in candidates) {
    status <- suppressWarnings(system2(
      candidate,
      args = c("-c", shQuote("import requests; from PIL import Image")),
      stdout = FALSE,
      stderr = FALSE
    ))
    if (identical(status, 0L)) {
      return(candidate)
    }
  }
  NA_character_
}

build_pickup_area_coverage_map <- function(projected_sites, radius_m, grid_cell_size_m, figures_dir) {
  radius_label <- if (radius_m %% 1000 == 0) {
    paste0(radius_m / 1000, "km")
  } else {
    paste0(radius_m, "m")
  }
  path <- file.path(figures_dir, paste0("ccny_pickup_area_map_", radius_label, ".png"))
  coverage_grid <- build_pickup_area_coverage_grid(projected_sites, radius_m, grid_cell_size_m)
  circle_polygons <- build_pickup_area_circle_polygons(projected_sites, radius_m)
  point_data <- projected_sites |>
    dplyr::mutate(
      x_km = x_m / 1000,
      y_km = y_m / 1000,
      central_7_role_label = dplyr::recode(
        central_7_role,
        central_7_pickup_point = "Central 7 pickup point",
        excluded_from_central_7 = "Excluded from central 7"
      )
    )

  figure <- ggplot2::ggplot() +
    ggplot2::geom_tile(
      data = coverage_grid[coverage_grid$covered, , drop = FALSE],
      ggplot2::aes(x = x_km, y = y_km),
      width = grid_cell_size_m / 1000,
      height = grid_cell_size_m / 1000,
      fill = "#4C78A8",
      alpha = 0.32
    ) +
    ggplot2::geom_polygon(
      data = circle_polygons,
      ggplot2::aes(x = x_km, y = y_km, group = site_id, fill = central_7_role_label),
      color = "#2F3A45",
      linewidth = 0.35,
      alpha = 0.12
    ) +
    ggplot2::geom_point(
      data = point_data,
      ggplot2::aes(x = x_km, y = y_km, shape = central_7_role_label, color = central_7_role_label),
      size = 2.8,
      stroke = 0.9
    ) +
    ggplot2::geom_text(
      data = point_data,
      ggplot2::aes(x = x_km, y = y_km, label = pickup_point_name),
      size = 3,
      hjust = 0.5,
      vjust = -0.8,
      check_overlap = TRUE
    ) +
    ggplot2::scale_fill_manual(values = c("Central 7 pickup point" = "#0072B2", "Excluded from central 7" = "#D55E00")) +
    ggplot2::scale_color_manual(values = c("Central 7 pickup point" = "#005B8E", "Excluded from central 7" = "#B54800")) +
    ggplot2::scale_shape_manual(values = c("Central 7 pickup point" = 16, "Excluded from central 7" = 17)) +
    ggplot2::coord_equal(clip = "off") +
    ggplot2::labs(
      title = paste0("CCNY Pickup-Point Coverage Map: ", radius_label, " radius"),
      subtitle = "Blue cells show the de-overlapped footprint; not clipped to Oslo boundary.",
      x = "Local east/west distance from pickup-point centre (km)",
      y = "Local north/south distance from pickup-point centre (km)",
      fill = NULL,
      color = NULL,
      shape = NULL
    ) +
    ggplot2::theme_minimal(base_size = 12) +
    ggplot2::theme(
      legend.position = "bottom",
      panel.grid.minor = ggplot2::element_blank(),
      plot.margin = ggplot2::margin(10, 18, 10, 18)
    )
  ggplot2::ggsave(path, figure, width = 9.5, height = 7.2, dpi = 160)
  path
}

build_pickup_area_coverage_grid <- function(projected_sites, radius_m, grid_cell_size_m) {
  x_seq <- seq(
    floor((min(projected_sites$x_m) - radius_m) / grid_cell_size_m) * grid_cell_size_m + grid_cell_size_m / 2,
    ceiling((max(projected_sites$x_m) + radius_m) / grid_cell_size_m) * grid_cell_size_m - grid_cell_size_m / 2,
    by = grid_cell_size_m
  )
  y_seq <- seq(
    floor((min(projected_sites$y_m) - radius_m) / grid_cell_size_m) * grid_cell_size_m + grid_cell_size_m / 2,
    ceiling((max(projected_sites$y_m) + radius_m) / grid_cell_size_m) * grid_cell_size_m - grid_cell_size_m / 2,
    by = grid_cell_size_m
  )
  grid <- expand.grid(x_m = x_seq, y_m = y_seq)
  min_distance_m <- rep(Inf, nrow(grid))
  for (i in seq_len(nrow(projected_sites))) {
    distance_m <- sqrt((grid$x_m - projected_sites$x_m[[i]])^2 + (grid$y_m - projected_sites$y_m[[i]])^2)
    min_distance_m <- pmin(min_distance_m, distance_m)
  }
  grid$covered <- min_distance_m <= radius_m
  grid$x_km <- grid$x_m / 1000
  grid$y_km <- grid$y_m / 1000
  grid
}

build_pickup_area_circle_polygons <- function(projected_sites, radius_m, n_points = 181) {
  angles <- seq(0, 2 * pi, length.out = n_points)
  rows <- lapply(seq_len(nrow(projected_sites)), function(i) {
    data.frame(
      site_id = projected_sites$site_id[[i]],
      pickup_point_name = projected_sites$pickup_point_name[[i]],
      central_7_role_label = ifelse(
        projected_sites$central_7_role[[i]] == "central_7_pickup_point",
        "Central 7 pickup point",
        "Excluded from central 7"
      ),
      x_km = (projected_sites$x_m[[i]] + radius_m * cos(angles)) / 1000,
      y_km = (projected_sites$y_m[[i]] + radius_m * sin(angles)) / 1000,
      stringsAsFactors = FALSE
    )
  })
  dplyr::bind_rows(rows)
}
