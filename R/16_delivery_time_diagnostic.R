delivery_time_diagnostic <- function(analysis_tables = NULL, config = codezero_config()) {
  ensure_codezero_output_stage(config, "exploratory_analysis", subdirs = c("tables", "figures", "audit", "docs"))

  delivery_time_dir <- file.path(codezero_output_stage_dir(config, "exploratory_analysis"), "delivery_time")
  tables_dir <- file.path(delivery_time_dir, "tables")
  figures_dir <- file.path(delivery_time_dir, "figures")
  docs_dir <- file.path(delivery_time_dir, "docs")
  dir.create(tables_dir, recursive = TRUE, showWarnings = FALSE)
  dir.create(figures_dir, recursive = TRUE, showWarnings = FALSE)
  dir.create(docs_dir, recursive = TRUE, showWarnings = FALSE)

  shipments <- load_delivery_time_shipments(analysis_tables, config)
  home_rows <- prepare_home_delivery_time_rows(shipments)
  route_diagnostic <- build_home_delivery_route_time_diagnostic(home_rows)
  feasibility_summary <- build_home_delivery_pickup_return_feasibility_summary(route_diagnostic)
  area_time_outputs <- build_home_delivery_time_by_area_outputs(
    route_diagnostic = route_diagnostic,
    config = config,
    tables_dir = tables_dir,
    figures_dir = figures_dir,
    docs_dir = docs_dir
  )
  sequence_examples <- select_home_delivery_sequence_examples(route_diagnostic, home_rows)
  notes <- build_home_delivery_time_diagnostic_notes(route_diagnostic, feasibility_summary)

  write.csv(
    route_diagnostic,
    file.path(tables_dir, "home_delivery_route_time_diagnostic.csv"),
    row.names = FALSE
  )
  write.csv(
    feasibility_summary,
    file.path(tables_dir, "home_delivery_pickup_return_feasibility_summary.csv"),
    row.names = FALSE
  )
  writeLines(
    notes,
    file.path(docs_dir, "home_delivery_pickup_return_time_diagnostic_notes.md")
  )

  figures <- build_home_delivery_time_diagnostic_figures(
    route_diagnostic = route_diagnostic,
    home_rows = home_rows,
    sequence_examples = sequence_examples,
    figures_dir = figures_dir
  )

  list(
    claim_family = "delivery_time",
    purpose = "Home-delivery-only diagnostic for using Pickup-to-Return ActualArrival elapsed time as route duration.",
    home_delivery_route_time_diagnostic = route_diagnostic,
    home_delivery_pickup_return_feasibility_summary = feasibility_summary,
    home_delivery_time_by_area = area_time_outputs$summary,
    home_delivery_time_by_area_route_detail = area_time_outputs$route_detail,
    home_delivery_sequence_examples = sequence_examples,
    notes = notes,
    figures = figures,
    output_dir = delivery_time_dir
  )
}

load_delivery_time_shipments <- function(analysis_tables, config) {
  if (!is.null(analysis_tables) && !is.null(analysis_tables$ikea_delivery_shipments)) {
    return(analysis_tables$ikea_delivery_shipments)
  }

  path <- file.path(
    codezero_output_stage_dir(config, "harmonized_data", "data"),
    "ikea_delivery_shipments.csv"
  )
  if (!file.exists(path)) {
    stop("Missing harmonized shipment table: ", path, call. = FALSE)
  }
  read.csv(path, check.names = FALSE, stringsAsFactors = FALSE)
}

build_home_delivery_time_by_area_outputs <- function(route_diagnostic,
                                                     config,
                                                     tables_dir,
                                                     figures_dir,
                                                     docs_dir) {
  route_classifications <- load_delivery_time_area_route_classifications(config)
  operational_routes <- load_delivery_time_operational_routes(config)
  route_filtering_summary <- load_delivery_time_route_filtering_summary(config)

  area_detail <- build_home_delivery_time_by_area_route_detail(
    route_diagnostic = route_diagnostic,
    route_classifications = route_classifications,
    operational_routes = operational_routes
  )
  area_summary <- build_home_delivery_time_by_area_summary(area_detail, route_filtering_summary)
  area_notes <- build_home_delivery_time_by_area_notes(area_summary)

  write.csv(
    area_summary,
    file.path(tables_dir, "home_delivery_time_by_area.csv"),
    row.names = FALSE
  )
  write.csv(
    area_detail,
    file.path(tables_dir, "home_delivery_time_by_area_route_detail.csv"),
    row.names = FALSE
  )
  writeLines(
    area_notes,
    file.path(docs_dir, "home_delivery_time_by_area_notes.md")
  )
  build_home_delivery_time_by_area_filter_waterfall_figure(
    area_detail,
    file.path(figures_dir, "home_delivery_time_by_area_filter_waterfall.png")
  )
  build_home_delivery_time_per_delivery_area_figure(
    area_detail,
    file.path(figures_dir, "home_delivery_time_per_delivery_central7_3km.png")
  )

  list(
    summary = area_summary,
    route_detail = area_detail,
    notes = area_notes
  )
}

load_delivery_time_area_route_classifications <- function(config) {
  path <- file.path(
    codezero_output_stage_dir(config, "exploratory_analysis"),
    "pickup_area_coverage",
    "tables",
    "home_delivery_pickup_catchment_route_classifications.csv"
  )
  if (!file.exists(path)) {
    stop(
      "Missing route-level pickup-catchment classification table: ",
      path,
      ". Run pickup_area_coverage_estimates() before delivery_time_diagnostic().",
      call. = FALSE
    )
  }
  read.csv(path, check.names = FALSE, stringsAsFactors = FALSE)
}

load_delivery_time_operational_routes <- function(config) {
  path <- file.path(
    codezero_analysis_ready_topic_dir(config, "data", "operational_efficiency"),
    "operational_efficiency_routes.csv"
  )
  if (!file.exists(path)) {
    stop("Missing operational-efficiency route table: ", path, call. = FALSE)
  }
  read.csv(path, check.names = FALSE, stringsAsFactors = FALSE)
}

load_delivery_time_route_filtering_summary <- function(config) {
  path <- file.path(
    codezero_output_stage_dir(config, "exploratory_analysis"),
    "pickup_area_coverage",
    "tables",
    "home_delivery_route_filtering_summary.csv"
  )
  if (!file.exists(path)) {
    return(data.frame())
  }
  read.csv(path, check.names = FALSE, stringsAsFactors = FALSE)
}

build_home_delivery_time_by_area_route_detail <- function(route_diagnostic,
                                                          route_classifications,
                                                          operational_routes) {
  area_class <- route_classifications[
    route_classifications$geography_track == "publishable_postcode_centroid_first_pass" &
      route_classifications$pickup_point_group == "central_7_pickup_points" &
      route_classifications$catchment_radius_m == 3000,
    ,
    drop = FALSE
  ]
  area_class <- area_class[!duplicated(area_class$route_key), , drop = FALSE]

  pilot_home_route_columns <- intersect(
    c(
      "route_key",
      "route_slug",
      "route_date",
      "completed_delivery_rows",
      "vehicle_type",
      "vehicle_name",
      "vehicle_class",
      "fuel_type"
    ),
    names(operational_routes)
  )
  pilot_home_routes <- operational_routes[
    operational_routes$delivery_mode == "home_delivery",
    pilot_home_route_columns,
    drop = FALSE
  ]
  names(pilot_home_routes)[names(pilot_home_routes) == "completed_delivery_rows"] <- "operational_completed_delivery_rows"

  detail <- dplyr::inner_join(pilot_home_routes, area_class, by = "route_key")
  detail <- detail[
    detail$route_classification == "all_stops_inside_selected_catchment",
    ,
    drop = FALSE
  ]
  detail <- dplyr::left_join(
    detail,
    route_diagnostic,
    by = "route_key",
    suffix = c("_operational", "_time")
  )

  detail$valid_but_not_strict_pickup_return <- isTRUE_vector(detail$valid_pickup_return_pair) &
    !isTRUE_vector(detail$strict_primary_candidate)
  detail$primary_time_route <- isTRUE_vector(detail$strict_primary_candidate)
  detail$pickup_return_min_per_completed_delivery_primary <- ifelse(
    detail$primary_time_route,
    detail$pickup_return_min_per_completed_delivery,
    NA_real_
  )
  detail$pickup_to_return_elapsed_min_primary <- ifelse(
    detail$primary_time_route,
    detail$pickup_to_return_elapsed_min,
    NA_real_
  )

  keep_columns <- c(
    "route_key",
    "route_slug",
    "route_slug_operational",
    "route_date",
    "route_date_operational",
    "operational_completed_delivery_rows",
    "vehicle_type",
    "vehicle_name",
    "vehicle_class",
    "fuel_type",
    "geography_track",
    "spatial_geography_status",
    "pickup_point_group",
    "catchment_radius_m",
    "route_classification",
    "classified_stop_proxy_count",
    "inside_stop_proxy_count",
    "outside_stop_proxy_count",
    "missing_stop_proxy_count",
    "edge_sensitive_stop_proxy_count",
    "route_edge_sensitivity",
    "completed_delivery_count",
    "pickup_actual_arrival_count",
    "return_actual_arrival_count",
    "pickup_to_return_elapsed_min",
    "pickup_return_min_per_completed_delivery",
    "valid_pickup_return_pair",
    "strict_primary_candidate",
    "valid_but_not_strict_pickup_return",
    "missing_pickup_actual_arrival",
    "missing_return_actual_arrival",
    "multiple_pickup_actual_arrivals",
    "multiple_return_actual_arrivals",
    "return_not_final_by_stop_number",
    "return_not_final_by_actual_arrival",
    "return_before_last_delivery_actual_arrival",
    "unusually_long_pickup_to_return_elapsed",
    "primary_time_route",
    "pickup_to_return_elapsed_min_primary",
    "pickup_return_min_per_completed_delivery_primary"
  )
  keep_columns <- intersect(keep_columns, names(detail))
  detail <- detail[, keep_columns, drop = FALSE]
  names(detail)[names(detail) == "route_slug_operational"] <- "route_slug"
  names(detail)[names(detail) == "route_date_operational"] <- "route_date"
  detail <- detail[, !duplicated(names(detail)), drop = FALSE]
  detail
}

isTRUE_vector <- function(x) {
  x[is.na(x)] <- FALSE
  as.logical(x)
}

build_home_delivery_time_by_area_summary <- function(area_detail, route_filtering_summary) {
  primary <- area_detail[isTRUE_vector(area_detail$primary_time_route), , drop = FALSE]
  benchmark_row <- find_delivery_time_area_benchmark_row(route_filtering_summary)

  area_route_count <- nrow(area_detail)
  area_delivery_count <- sum(area_detail$operational_completed_delivery_rows, na.rm = TRUE)
  strict_route_count <- nrow(primary)
  strict_delivery_count <- sum(primary$completed_delivery_count, na.rm = TRUE)
  total_minutes <- sum(primary$pickup_to_return_elapsed_min, na.rm = TRUE)
  covered_area_km2 <- NA_real_
  if (nrow(benchmark_row) > 0 && "covered_area_km2" %in% names(benchmark_row)) {
    covered_area_km2 <- benchmark_row$covered_area_km2[[1]]
  }
  aggregate_minutes_per_delivery <- round(safe_divide(total_minutes, strict_delivery_count), 6)
  estimated_vehicle_minutes_for_default_D <- round(
    aggregate_minutes_per_delivery * area_delivery_count,
    6
  )
  unique_vehicle_name_count_area <- if ("vehicle_name" %in% names(area_detail)) {
    sum(!duplicated(area_detail$vehicle_name[!is.na(area_detail$vehicle_name) & area_detail$vehicle_name != ""]))
  } else {
    NA_integer_
  }
  unique_vehicle_name_count_strict <- if ("vehicle_name" %in% names(primary)) {
    sum(!duplicated(primary$vehicle_name[!is.na(primary$vehicle_name) & primary$vehicle_name != ""]))
  } else {
    NA_integer_
  }

  data.frame(
    operational_scope = "full_oslo_pilot_scope",
    geography_track = "publishable_postcode_centroid_first_pass",
    pickup_point_group = "central_7_pickup_points",
    catchment_radius_m = 3000,
    route_inclusion_rule = "all_stops_inside_selected_catchment",
    time_metric = "strict_pickup_to_return_elapsed",
    time_filter_rule = "strict_primary_candidate",
    covered_area_km2 = covered_area_km2,
    area_route_count_before_time_filter = area_route_count,
    area_delivery_count_before_time_filter = area_delivery_count,
    routes_with_strict_pickup_return_time = strict_route_count,
    strict_time_route_coverage_share = round(safe_divide(strict_route_count, area_route_count), 6),
    completed_deliveries_on_strict_time_routes = strict_delivery_count,
    total_pickup_to_return_minutes = round(total_minutes, 6),
    aggregate_minutes_per_completed_delivery = aggregate_minutes_per_delivery,
    default_D_completed_deliveries = area_delivery_count,
    default_X_area_km2 = covered_area_km2,
    default_D_per_km2 = round(safe_divide(area_delivery_count, covered_area_km2), 6),
    estimated_vehicle_minutes_for_default_D = estimated_vehicle_minutes_for_default_D,
    estimated_driver_hours_for_default_D = round(estimated_vehicle_minutes_for_default_D / 60, 6),
    strict_time_D_completed_deliveries = strict_delivery_count,
    strict_time_D_per_km2 = round(safe_divide(strict_delivery_count, covered_area_km2), 6),
    unique_vehicle_name_count_area = unique_vehicle_name_count_area,
    unique_vehicle_name_count_strict_time = unique_vehicle_name_count_strict,
    median_route_minutes_per_completed_delivery = round(
      stats::median(primary$pickup_return_min_per_completed_delivery, na.rm = TRUE),
      6
    ),
    median_route_elapsed_minutes = round(
      stats::median(primary$pickup_to_return_elapsed_min, na.rm = TRUE),
      6
    ),
    valid_but_not_strict_route_count = sum(area_detail$valid_but_not_strict_pickup_return, na.rm = TRUE),
    missing_pickup_or_return_route_count = sum(
      isTRUE_vector(area_detail$missing_pickup_actual_arrival) |
        isTRUE_vector(area_detail$missing_return_actual_arrival),
      na.rm = TRUE
    ),
    multiple_pickup_route_count = sum(area_detail$multiple_pickup_actual_arrivals, na.rm = TRUE),
    return_not_final_route_count = sum(
      isTRUE_vector(area_detail$return_not_final_by_stop_number) |
        isTRUE_vector(area_detail$return_not_final_by_actual_arrival),
      na.rm = TRUE
    ),
    over_12_hour_route_count = sum(area_detail$unusually_long_pickup_to_return_elapsed, na.rm = TRUE),
    benchmark_route_count = ifelse(nrow(benchmark_row) == 0, NA_integer_, benchmark_row$route_count[[1]]),
    benchmark_delivery_count = ifelse(nrow(benchmark_row) == 0, NA_integer_, benchmark_row$delivery_count[[1]]),
    route_count_reconciles_to_pickup_area_benchmark = ifelse(
      nrow(benchmark_row) == 0,
      NA,
      area_route_count == benchmark_row$route_count[[1]]
    ),
    delivery_count_reconciles_to_pickup_area_benchmark = ifelse(
      nrow(benchmark_row) == 0,
      NA,
      area_delivery_count == benchmark_row$delivery_count[[1]]
    ),
    interpretation_status = "exploratory_home_delivery_time_area_estimate",
    stringsAsFactors = FALSE
  )
}

find_delivery_time_area_benchmark_row <- function(route_filtering_summary) {
  if (nrow(route_filtering_summary) == 0) {
    return(route_filtering_summary)
  }
  route_filtering_summary[
    route_filtering_summary$operational_scope == "full_oslo_pilot_scope" &
      route_filtering_summary$geography_track == "publishable_postcode_centroid_first_pass" &
      route_filtering_summary$pickup_point_group == "central_7_pickup_points" &
      route_filtering_summary$catchment_radius_m == 3000 &
      route_filtering_summary$route_inclusion_rule == "all_stops_inside_selected_catchment",
    ,
    drop = FALSE
  ][1, , drop = FALSE]
}

build_home_delivery_time_by_area_filter_waterfall_figure <- function(area_detail, path) {
  plot_data <- data.frame(
    step = c(
      "Central-7 3 km\narea routes",
      "Valid Pickup-to-\nReturn pair",
      "Strict Pickup-to-\nReturn routes"
    ),
    routes = c(
      nrow(area_detail),
      sum(area_detail$valid_pickup_return_pair, na.rm = TRUE),
      sum(area_detail$primary_time_route, na.rm = TRUE)
    ),
    deliveries = c(
      sum(area_detail$operational_completed_delivery_rows, na.rm = TRUE),
      sum(area_detail$completed_delivery_count[isTRUE_vector(area_detail$valid_pickup_return_pair)], na.rm = TRUE),
      sum(area_detail$completed_delivery_count[isTRUE_vector(area_detail$primary_time_route)], na.rm = TRUE)
    ),
    stringsAsFactors = FALSE
  )
  plot_long <- rbind(
    data.frame(step = plot_data$step, metric = "Routes", value = plot_data$routes),
    data.frame(step = plot_data$step, metric = "Deliveries", value = plot_data$deliveries)
  )
  plot_long$step <- factor(plot_long$step, levels = plot_data$step)

  p <- ggplot2::ggplot(plot_long, ggplot2::aes(x = step, y = value, fill = metric)) +
    ggplot2::geom_col(position = "dodge", width = 0.65) +
    ggplot2::geom_text(
      ggplot2::aes(label = value),
      position = ggplot2::position_dodge(width = 0.65),
      vjust = -0.3,
      size = 3.4
    ) +
    ggplot2::scale_fill_manual(values = c(Routes = "#3b6f8f", Deliveries = "#4f8f6b")) +
    ggplot2::labs(
      title = "Home Delivery Time Area Filter",
      subtitle = "Central-7 pickup points, 3 km catchment, all postcode-centroid stops inside.",
      x = NULL,
      y = "Count",
      fill = NULL
    ) +
    ggplot2::theme_minimal(base_size = 11) +
    ggplot2::theme(panel.grid.major.x = ggplot2::element_blank())

  ggplot2::ggsave(path, p, width = 8, height = 5, dpi = 160)
}

build_home_delivery_time_per_delivery_area_figure <- function(area_detail, path) {
  plot_data <- area_detail[
    isTRUE_vector(area_detail$primary_time_route) &
      !is.na(area_detail$pickup_return_min_per_completed_delivery),
    ,
    drop = FALSE
  ]

  p <- ggplot2::ggplot(plot_data, ggplot2::aes(x = pickup_return_min_per_completed_delivery)) +
    ggplot2::geom_histogram(bins = 30, fill = "#3b6f8f", color = "white", linewidth = 0.2) +
    ggplot2::geom_vline(
      xintercept = stats::median(plot_data$pickup_return_min_per_completed_delivery, na.rm = TRUE),
      color = "#8f3b46",
      linetype = "dashed"
    ) +
    ggplot2::labs(
      title = "Home Delivery Minutes Per Delivery In Central-7 3 km Area",
      subtitle = "Strict Pickup-to-Return routes only; dashed line marks median route value.",
      x = "Pickup-to-Return minutes per completed delivery",
      y = "Routes"
    ) +
    ggplot2::theme_minimal(base_size = 11)

  ggplot2::ggsave(path, p, width = 8, height = 5, dpi = 160)
}

build_home_delivery_time_by_area_notes <- function(area_summary) {
  row <- area_summary[1, , drop = FALSE]
  c(
    "# Home Delivery Time Per Delivery In Central-7 3 km Area",
    "",
    "## Purpose",
    "",
    "This exploratory summary estimates home-delivery time per completed delivery inside the same central-7, 3 km postcode-centroid catchment used in the CCNY pickup-area benchmark.",
    "",
    "## Area Filter",
    "",
    "- Pickup point group: `central_7_pickup_points`.",
    "- Catchment radius: `3000` metres.",
    "- Geography track: `publishable_postcode_centroid_first_pass`.",
    "- Route inclusion rule: `all_stops_inside_selected_catchment`.",
    "- Operational scope: `full_oslo_pilot_scope`.",
    "",
    "The route inclusion rule means every classified postcode-centroid stop proxy on the home-delivery route must fall inside the selected central-7, 3 km pickup catchment. Mixed inside/outside routes remain excluded from the primary estimate because route time cannot be cleanly split across only the inside-area stops.",
    "",
    "The area route and delivery denominator uses the operational-efficiency route table so it reconciles to the existing pickup-area benchmark. The strict-time delivery count and aggregate minutes-per-delivery calculation use the route-time diagnostic `completed_delivery_count`, matching the Pickup-to-Return diagnostic grain.",
    "",
    "## Analysis Logic In Plain Language",
    "",
    "The analysis has two filters. The first filter defines the geography. It keeps only home-delivery routes where all classified stop proxies are inside the selected central-7, 3 km area. This gives the area denominator: the routes and deliveries that belong to the same area definition used in the CCNY pickup-area benchmark.",
    "",
    "The second filter defines which of those area routes have trustworthy time evidence. A route is used for the primary time estimate only if the Pickup-to-Return timestamps pass the strict checks. This means the time rate is estimated from a subset of the area routes, not from every route in the area.",
    "",
    paste0("In this run, the area filter keeps ", row$area_route_count_before_time_filter, " route records and ", row$area_delivery_count_before_time_filter, " completed deliveries. The strict time filter keeps ", row$routes_with_strict_pickup_return_time, " of those route records and ", row$completed_deliveries_on_strict_time_routes, " completed deliveries. That is ", round(100 * row$strict_time_route_coverage_share, 1), "% of the selected area route records."),
    "",
    paste0("The strict-time subset is used because it gives better control over route duration. The result is therefore an estimate from the observed routes with reliable timestamps, applied to the full observed area demand. It should be read as an exploratory estimate for home deliveries inside this area, not as a measurement of every area route."),
    "",
    paste0("The area filter is what makes the estimate more comparable to another pilot or experiment: both sides must use the same type of area definition, the same all-stops-inside rule, and the same meaning of time."),
    "",
    "## Time Needed For D Deliveries In X km2",
    "",
    "The stakeholder value estimates vehicle/driver time, not wall-clock completion time. The formula is `estimated_vehicle_minutes = aggregate_minutes_per_completed_delivery * D`.",
    "",
    paste0("For this observed area, `X = ", round(row$default_X_area_km2, 3), "` km2 and the displayed default uses `D = ", row$default_D_completed_deliveries, "` completed deliveries, the full area delivery denominator."),
    "",
    paste0("- Delivery density for the default D/X value: ", round(row$default_D_per_km2, 2), " completed deliveries per km2."),
    paste0("- Estimated vehicle/driver time for default D: ", round(row$estimated_vehicle_minutes_for_default_D, 1), " minutes, or ", round(row$estimated_driver_hours_for_default_D, 1), " driver-hours."),
    paste0("- Strict-time evidence base: ", row$routes_with_strict_pickup_return_time, " routes and ", row$strict_time_D_completed_deliveries, " completed deliveries."),
    paste0("- Observed route/vehicle context: ", row$area_route_count_before_time_filter, " area route records and ", row$unique_vehicle_name_count_area, " unique vehicle names before time filtering; ", row$unique_vehicle_name_count_strict_time, " unique vehicle names among strict-time routes."),
    "",
    "`X` describes the area and delivery density. It does not independently change the estimated time unless a routing model explicitly estimates how geography or density changes route duration. Calendar completion time would require a separate vehicle-parallelism assumption, for example `clock_hours = driver_hours / number_of_parallel_vehicles`.",
    "",
    "## Time Filter",
    "",
    "The primary time metric uses strict Pickup-to-Return routes only. A route must have a valid positive Pickup-to-Return pair and pass the first-pass checks that Return is final by stop number and timestamp, Return is not before the last delivery timestamp, and elapsed time is not over 12 hours.",
    "",
    "## Result",
    "",
    paste0("- Area routes before time filtering: ", row$area_route_count_before_time_filter, "."),
    paste0("- Area deliveries before time filtering: ", row$area_delivery_count_before_time_filter, "."),
    paste0("- Routes with strict Pickup-to-Return time: ", row$routes_with_strict_pickup_return_time, "."),
    paste0("- Strict-time route coverage share: ", round(100 * row$strict_time_route_coverage_share, 1), "%."),
    paste0("- Completed deliveries on strict-time routes: ", row$completed_deliveries_on_strict_time_routes, "."),
    paste0("- Total strict Pickup-to-Return minutes: ", round(row$total_pickup_to_return_minutes, 1), "."),
    paste0("- Aggregate minutes per completed delivery: ", round(row$aggregate_minutes_per_completed_delivery, 2), "."),
    paste0("- Median route minutes per completed delivery: ", round(row$median_route_minutes_per_completed_delivery, 2), "."),
    paste0("- Median route elapsed minutes: ", round(row$median_route_elapsed_minutes, 1), "."),
    "",
    "## Diagnostic Context",
    "",
    paste0("- Valid but not strict Pickup-to-Return routes: ", row$valid_but_not_strict_route_count, "."),
    paste0("- Routes missing Pickup or Return evidence: ", row$missing_pickup_or_return_route_count, "."),
    paste0("- Routes with multiple Pickup timestamps: ", row$multiple_pickup_route_count, "."),
    paste0("- Routes where Return is not final by stop number or timestamp: ", row$return_not_final_route_count, "."),
    paste0("- Routes over 12 hours: ", row$over_12_hour_route_count, "."),
    "",
    "## Reconciliation",
    "",
    paste0("- Route count reconciles to pickup-area benchmark: ", row$route_count_reconciles_to_pickup_area_benchmark, "."),
    paste0("- Delivery count reconciles to pickup-area benchmark: ", row$delivery_count_reconciles_to_pickup_area_benchmark, "."),
    "",
    "## Guardrails",
    "",
    "- This remains exploratory and home-delivery-only.",
    "- This does not estimate CCNY delivery time yet.",
    "- This does not support emissions or final net-impact claims.",
    "- Route-level audit outputs avoid raw addresses and exact coordinates."
  )
}

prepare_home_delivery_time_rows <- function(shipments) {
  required_columns <- c(
    "delivery_mode",
    "route_slug",
    "route_id",
    "delivery_date",
    "home_StopNumber",
    "home_StopType",
    "home_Status",
    "home_ActualArrival",
    "home_ActualTotalTime (min)",
    "home_ActualDrivingTime (min)",
    "home_ActualTaskTime (min)"
  )
  missing_columns <- setdiff(required_columns, names(shipments))
  if (length(missing_columns) > 0) {
    stop("Shipment table is missing required columns: ", paste(missing_columns, collapse = ", "), call. = FALSE)
  }

  home <- shipments[
    shipments$delivery_mode == "home_delivery" &
      !is.na(shipments$route_slug) &
      shipments$route_slug != "",
    ,
    drop = FALSE
  ]

  data.frame(
    route_key = as.character(home$route_slug),
    route_slug = as.character(home$route_slug),
    route_id = suppressWarnings(as.numeric(home$route_id)),
    route_date = as.Date(substr(as.character(home$delivery_date), 1, 10)),
    stop_number = suppressWarnings(as.numeric(home$home_StopNumber)),
    stop_type = as.character(home$home_StopType),
    status = as.character(home$home_Status),
    actual_arrival = parse_delivery_time_datetime(home$home_ActualArrival),
    actual_total_time_min = suppressWarnings(as.numeric(home[["home_ActualTotalTime (min)"]])),
    actual_driving_time_min = suppressWarnings(as.numeric(home[["home_ActualDrivingTime (min)"]])),
    actual_task_time_min = suppressWarnings(as.numeric(home[["home_ActualTaskTime (min)"]])),
    stringsAsFactors = FALSE
  )
}

parse_delivery_time_datetime <- function(x) {
  if (inherits(x, "POSIXt")) {
    return(as.POSIXct(x, tz = "Europe/Oslo"))
  }
  x <- as.character(x)
  x[x == ""] <- NA_character_
  parsed <- suppressWarnings(as.POSIXct(x, tz = "Europe/Oslo"))
  missing <- is.na(parsed) & !is.na(x)
  if (any(missing)) {
    parsed[missing] <- suppressWarnings(as.POSIXct(
      x[missing],
      format = "%Y-%m-%d %H:%M:%S",
      tz = "Europe/Oslo"
    ))
  }
  parsed
}

build_home_delivery_route_time_diagnostic <- function(home_rows) {
  rows <- lapply(split(home_rows, home_rows$route_key), function(route_rows) {
    route_rows <- route_rows[order(route_rows$stop_number, route_rows$actual_arrival, na.last = TRUE), , drop = FALSE]
    actual_rows <- route_rows[!is.na(route_rows$actual_arrival), , drop = FALSE]
    pickup_rows <- actual_rows[actual_rows$stop_type == "Pickup", , drop = FALSE]
    return_rows <- actual_rows[actual_rows$stop_type == "Return", , drop = FALSE]
    delivery_rows <- actual_rows[actual_rows$stop_type == "Delivery", , drop = FALSE]

    first_pickup <- if (nrow(pickup_rows) > 0) min(pickup_rows$actual_arrival, na.rm = TRUE) else as.POSIXct(NA)
    last_return <- if (nrow(return_rows) > 0) max(return_rows$actual_arrival, na.rm = TRUE) else as.POSIXct(NA)
    last_actual <- if (nrow(actual_rows) > 0) max(actual_rows$actual_arrival, na.rm = TRUE) else as.POSIXct(NA)
    last_delivery <- if (nrow(delivery_rows) > 0) max(delivery_rows$actual_arrival, na.rm = TRUE) else as.POSIXct(NA)

    max_stop_number <- suppressWarnings(max(route_rows$stop_number, na.rm = TRUE))
    final_stop_type_by_number <- if (is.finite(max_stop_number)) {
      final_rows <- route_rows[route_rows$stop_number == max_stop_number, , drop = FALSE]
      collapse_unique_values(final_rows$stop_type, max_values = 5L)
    } else {
      NA_character_
    }
    final_stop_type_by_time <- if (nrow(actual_rows) > 0) {
      final_rows <- actual_rows[actual_rows$actual_arrival == last_actual, , drop = FALSE]
      collapse_unique_values(final_rows$stop_type, max_values = 5L)
    } else {
      NA_character_
    }

    elapsed_min <- as.numeric(difftime(last_return, first_pickup, units = "mins"))
    completed_status <- route_rows$status == "Completed"
    completed_deliveries <- completed_status & route_rows$stop_type == "Delivery"

    data.frame(
      route_key = route_rows$route_key[[1]],
      route_slug = route_rows$route_slug[[1]],
      route_id = first_non_missing_numeric(route_rows$route_id),
      route_date = as.character(first_non_missing_date(route_rows$route_date)),
      row_count = nrow(route_rows),
      completed_delivery_count = sum(completed_deliveries, na.rm = TRUE),
      pickup_stop_count = sum(route_rows$stop_type == "Pickup", na.rm = TRUE),
      delivery_stop_count = sum(route_rows$stop_type == "Delivery", na.rm = TRUE),
      break_stop_count = sum(route_rows$stop_type == "Break", na.rm = TRUE),
      charging_stop_count = sum(route_rows$stop_type == "Charging", na.rm = TRUE),
      return_stop_count = sum(route_rows$stop_type == "Return", na.rm = TRUE),
      pickup_actual_arrival_count = nrow(pickup_rows),
      return_actual_arrival_count = nrow(return_rows),
      first_pickup_actual_arrival = format_delivery_time_datetime(first_pickup),
      last_return_actual_arrival = format_delivery_time_datetime(last_return),
      last_delivery_actual_arrival = format_delivery_time_datetime(last_delivery),
      last_actual_arrival = format_delivery_time_datetime(last_actual),
      pickup_to_return_elapsed_min = elapsed_min,
      stop_time_sum_completed_status_min = sum(route_rows$actual_total_time_min[completed_status], na.rm = TRUE),
      stop_time_sum_all_status_min = sum(route_rows$actual_total_time_min, na.rm = TRUE),
      delivery_stop_time_sum_completed_min = sum(route_rows$actual_total_time_min[completed_deliveries], na.rm = TRUE),
      driving_time_sum_completed_status_min = sum(route_rows$actual_driving_time_min[completed_status], na.rm = TRUE),
      task_time_sum_completed_status_min = sum(route_rows$actual_task_time_min[completed_status], na.rm = TRUE),
      final_stop_type_by_number = final_stop_type_by_number,
      final_stop_type_by_time = final_stop_type_by_time,
      missing_pickup_actual_arrival = nrow(pickup_rows) == 0,
      missing_return_actual_arrival = nrow(return_rows) == 0,
      multiple_pickup_actual_arrivals = nrow(pickup_rows) > 1,
      multiple_return_actual_arrivals = nrow(return_rows) > 1,
      return_not_final_by_stop_number = !identical(final_stop_type_by_number, "Return"),
      return_not_final_by_actual_arrival = !identical(final_stop_type_by_time, "Return"),
      return_before_last_delivery_actual_arrival = !is.na(last_return) && !is.na(last_delivery) && last_return < last_delivery,
      nonpositive_pickup_to_return_elapsed = !is.na(elapsed_min) && elapsed_min <= 0,
      unusually_long_pickup_to_return_elapsed = !is.na(elapsed_min) && elapsed_min > 720,
      stringsAsFactors = FALSE
    )
  })

  diagnostic <- dplyr::bind_rows(rows) |>
    dplyr::filter(completed_delivery_count > 0)
  diagnostic$valid_pickup_return_pair <- !diagnostic$missing_pickup_actual_arrival &
    !diagnostic$missing_return_actual_arrival &
    !diagnostic$nonpositive_pickup_to_return_elapsed
  diagnostic$strict_primary_candidate <- diagnostic$valid_pickup_return_pair &
    !diagnostic$return_not_final_by_stop_number &
    !diagnostic$return_not_final_by_actual_arrival &
    !diagnostic$return_before_last_delivery_actual_arrival &
    !diagnostic$unusually_long_pickup_to_return_elapsed
  diagnostic$pickup_return_to_completed_stop_time_ratio <- safe_divide(
    diagnostic$pickup_to_return_elapsed_min,
    diagnostic$stop_time_sum_completed_status_min
  )
  diagnostic$pickup_return_min_per_completed_delivery <- safe_divide(
    diagnostic$pickup_to_return_elapsed_min,
    diagnostic$completed_delivery_count
  )
  diagnostic$completed_stop_time_min_per_completed_delivery <- safe_divide(
    diagnostic$stop_time_sum_completed_status_min,
    diagnostic$completed_delivery_count
  )

  diagnostic |>
    dplyr::arrange(route_date, route_slug)
}

format_delivery_time_datetime <- function(x) {
  if (is.na(x)) {
    return(NA_character_)
  }
  format(x, "%Y-%m-%d %H:%M:%S")
}

first_non_missing_date <- function(x) {
  x <- x[!is.na(x)]
  if (length(x) == 0) {
    return(as.Date(NA))
  }
  x[[1]]
}

build_home_delivery_pickup_return_feasibility_summary <- function(route_diagnostic) {
  total_routes <- nrow(route_diagnostic)
  total_deliveries <- sum(route_diagnostic$completed_delivery_count, na.rm = TRUE)
  valid <- route_diagnostic$route_key[route_diagnostic$valid_pickup_return_pair]
  strict <- route_diagnostic$route_key[route_diagnostic$strict_primary_candidate]

  flag_specs <- list(
    valid_pickup_return_pair = "Has Pickup and Return ActualArrival with positive elapsed time",
    missing_pickup_actual_arrival = "Missing Pickup ActualArrival",
    missing_return_actual_arrival = "Missing Return ActualArrival",
    multiple_pickup_actual_arrivals = "Multiple Pickup ActualArrival values",
    return_not_final_by_stop_number = "Return is not final stop number",
    return_not_final_by_actual_arrival = "Return is not final ActualArrival timestamp",
    return_before_last_delivery_actual_arrival = "Return timestamp is before the last delivery timestamp",
    nonpositive_pickup_to_return_elapsed = "Pickup-to-Return elapsed time is nonpositive",
    unusually_long_pickup_to_return_elapsed = "Pickup-to-Return elapsed time is over 12 hours",
    strict_primary_candidate = "Passes all first-pass primary estimator checks"
  )

  rows <- lapply(names(flag_specs), function(flag) {
    keep <- route_diagnostic[[flag]]
    keep[is.na(keep)] <- FALSE
    data.frame(
      metric = flag,
      description = flag_specs[[flag]],
      route_count = sum(keep),
      route_share = round(safe_divide(sum(keep), total_routes), 6),
      completed_delivery_count = sum(route_diagnostic$completed_delivery_count[keep], na.rm = TRUE),
      completed_delivery_share = round(
        safe_divide(sum(route_diagnostic$completed_delivery_count[keep], na.rm = TRUE), total_deliveries),
        6
      ),
      stringsAsFactors = FALSE
    )
  })

  distribution_rows <- data.frame(
    metric = c(
      "all_routes",
      "valid_pickup_return_median_elapsed_min",
      "valid_pickup_return_p95_elapsed_min",
      "valid_pickup_return_median_ratio_to_completed_stop_time",
      "valid_pickup_return_median_minutes_per_completed_delivery"
    ),
    description = c(
      "All home-delivery routes with route slug",
      "Median Pickup-to-Return elapsed minutes among valid pairs",
      "95th percentile Pickup-to-Return elapsed minutes among valid pairs",
      "Median ratio of Pickup-to-Return elapsed time to summed completed stop time among valid pairs",
      "Median Pickup-to-Return minutes per completed delivery among valid pairs"
    ),
    route_count = c(
      total_routes,
      length(valid),
      length(valid),
      length(valid),
      length(valid)
    ),
    route_share = c(1, rep(round(safe_divide(length(valid), total_routes), 6), 4)),
    completed_delivery_count = c(total_deliveries, rep(NA_integer_, 4)),
    completed_delivery_share = c(1, rep(NA_real_, 4)),
    value = c(
      total_routes,
      stats::median(route_diagnostic$pickup_to_return_elapsed_min[route_diagnostic$valid_pickup_return_pair], na.rm = TRUE),
      as.numeric(stats::quantile(
        route_diagnostic$pickup_to_return_elapsed_min[route_diagnostic$valid_pickup_return_pair],
        0.95,
        na.rm = TRUE
      )),
      stats::median(route_diagnostic$pickup_return_to_completed_stop_time_ratio[route_diagnostic$valid_pickup_return_pair], na.rm = TRUE),
      stats::median(route_diagnostic$pickup_return_min_per_completed_delivery[route_diagnostic$valid_pickup_return_pair], na.rm = TRUE)
    ),
    stringsAsFactors = FALSE
  )

  flag_rows <- dplyr::bind_rows(rows)
  flag_rows$value <- NA_real_
  dplyr::bind_rows(flag_rows, distribution_rows)
}

select_home_delivery_sequence_examples <- function(route_diagnostic, home_rows) {
  route_diagnostic <- route_diagnostic |>
    dplyr::mutate(
      example_rank = dplyr::row_number()
    )

  candidate_specs <- list(
    clean_route = route_diagnostic |>
      dplyr::filter(
        strict_primary_candidate,
        pickup_actual_arrival_count == 1,
        return_actual_arrival_count == 1,
        completed_delivery_count >= 5
      ) |>
      dplyr::arrange(abs(completed_delivery_count - stats::median(completed_delivery_count, na.rm = TRUE))),
    multiple_pickups = route_diagnostic |>
      dplyr::filter(multiple_pickup_actual_arrivals, valid_pickup_return_pair) |>
      dplyr::arrange(dplyr::desc(pickup_actual_arrival_count), dplyr::desc(completed_delivery_count)),
    mid_route_pickup_or_reload = route_diagnostic |>
      dplyr::filter(multiple_pickup_actual_arrivals, valid_pickup_return_pair, !return_not_final_by_stop_number) |>
      dplyr::arrange(dplyr::desc(pickup_actual_arrival_count), dplyr::desc(pickup_to_return_elapsed_min)),
    break_or_charging = route_diagnostic |>
      dplyr::filter((break_stop_count > 0 | charging_stop_count > 0), valid_pickup_return_pair) |>
      dplyr::arrange(dplyr::desc(break_stop_count + charging_stop_count), dplyr::desc(completed_delivery_count)),
    missing_or_questionable_return = route_diagnostic |>
      dplyr::filter(missing_return_actual_arrival | return_not_final_by_actual_arrival | return_before_last_delivery_actual_arrival) |>
      dplyr::arrange(missing_return_actual_arrival, dplyr::desc(completed_delivery_count))
  )

  selected <- data.frame()
  used_routes <- character()
  for (label in names(candidate_specs)) {
    candidates <- candidate_specs[[label]]
    candidates <- candidates[!candidates$route_key %in% used_routes, , drop = FALSE]
    if (nrow(candidates) == 0) {
      next
    }
    row <- candidates[1, , drop = FALSE]
    row$example_type <- label
    selected <- dplyr::bind_rows(selected, row)
    used_routes <- c(used_routes, row$route_key)
  }

  if (nrow(selected) == 0) {
    return(data.frame())
  }

  example_rows <- home_rows[home_rows$route_key %in% selected$route_key, , drop = FALSE]
  example_rows <- dplyr::left_join(
    example_rows,
    selected[, c("route_key", "example_type"), drop = FALSE],
    by = "route_key"
  )
  example_rows$route_label <- paste(example_rows$example_type, example_rows$route_slug, sep = "\n")
  example_rows |>
    dplyr::arrange(example_type, route_key, stop_number, actual_arrival)
}

build_home_delivery_time_diagnostic_figures <- function(route_diagnostic, home_rows, sequence_examples, figures_dir) {
  coverage_path <- file.path(figures_dir, "home_delivery_pickup_return_coverage.png")
  duration_path <- file.path(figures_dir, "home_delivery_pickup_return_duration_distribution.png")
  stop_time_path <- file.path(figures_dir, "home_delivery_pickup_return_vs_stop_time_sum.png")
  delivery_count_path <- file.path(figures_dir, "home_delivery_pickup_return_vs_delivery_count.png")
  sequence_path <- file.path(figures_dir, "home_delivery_stop_type_sequence_examples.png")

  build_home_delivery_pickup_return_coverage_figure(route_diagnostic, coverage_path)
  build_home_delivery_pickup_return_duration_figure(route_diagnostic, duration_path)
  build_home_delivery_pickup_return_vs_stop_time_figure(route_diagnostic, stop_time_path)
  build_home_delivery_pickup_return_vs_delivery_count_figure(route_diagnostic, delivery_count_path)
  build_home_delivery_sequence_examples_figure(sequence_examples, sequence_path)

  c(
    home_delivery_pickup_return_coverage = coverage_path,
    home_delivery_pickup_return_duration_distribution = duration_path,
    home_delivery_pickup_return_vs_stop_time_sum = stop_time_path,
    home_delivery_pickup_return_vs_delivery_count = delivery_count_path,
    home_delivery_stop_type_sequence_examples = sequence_path
  )
}

build_home_delivery_pickup_return_coverage_figure <- function(route_diagnostic, path) {
  plot_data <- data.frame(
    check = c(
      "Valid Pickup-to-Return pair",
      "Missing Pickup",
      "Missing Return",
      "Multiple Pickups",
      "Return not final timestamp",
      "Return not final stop",
      "Strict primary candidate"
    ),
    route_share = c(
      mean(route_diagnostic$valid_pickup_return_pair, na.rm = TRUE),
      mean(route_diagnostic$missing_pickup_actual_arrival, na.rm = TRUE),
      mean(route_diagnostic$missing_return_actual_arrival, na.rm = TRUE),
      mean(route_diagnostic$multiple_pickup_actual_arrivals, na.rm = TRUE),
      mean(route_diagnostic$return_not_final_by_actual_arrival, na.rm = TRUE),
      mean(route_diagnostic$return_not_final_by_stop_number, na.rm = TRUE),
      mean(route_diagnostic$strict_primary_candidate, na.rm = TRUE)
    )
  )
  plot_data$check <- factor(plot_data$check, levels = rev(plot_data$check))

  p <- ggplot2::ggplot(plot_data, ggplot2::aes(x = route_share, y = check)) +
    ggplot2::geom_col(fill = "#3b6f8f", width = 0.7) +
    ggplot2::geom_text(
      ggplot2::aes(label = paste0(round(route_share * 100, 1), "%")),
      hjust = -0.05,
      size = 3.5
    ) +
    ggplot2::scale_x_continuous(
      labels = function(x) paste0(round(x * 100), "%"),
      limits = c(0, min(1, max(plot_data$route_share, na.rm = TRUE) * 1.18))
    ) +
    ggplot2::labs(
      title = "Home Delivery Pickup-to-Return Feasibility",
      x = "Share of routes",
      y = NULL
    ) +
    ggplot2::theme_minimal(base_size = 11) +
    ggplot2::theme(panel.grid.major.y = ggplot2::element_blank())

  ggplot2::ggsave(path, p, width = 8, height = 4.8, dpi = 160)
}

build_home_delivery_pickup_return_duration_figure <- function(route_diagnostic, path) {
  plot_data <- route_diagnostic[
    route_diagnostic$valid_pickup_return_pair &
      !is.na(route_diagnostic$pickup_to_return_elapsed_min),
    ,
    drop = FALSE
  ]
  plot_data$duration_status <- ifelse(
    plot_data$pickup_to_return_elapsed_min > 720,
    "Over 12 hours",
    "0-12 hours"
  )

  p <- ggplot2::ggplot(plot_data, ggplot2::aes(x = pickup_to_return_elapsed_min)) +
    ggplot2::geom_histogram(
      ggplot2::aes(fill = duration_status),
      bins = 50,
      color = "white",
      linewidth = 0.2
    ) +
    ggplot2::geom_vline(xintercept = 720, linetype = "dashed", color = "#8f3b46") +
    ggplot2::scale_fill_manual(values = c("0-12 hours" = "#4f8f6b", "Over 12 hours" = "#8f3b46")) +
    ggplot2::labs(
      title = "Pickup-to-Return Elapsed Time Distribution",
      subtitle = "Valid pairs only; dashed line marks 12 hours.",
      x = "Elapsed minutes from first Pickup ActualArrival to last Return ActualArrival",
      y = "Routes",
      fill = NULL
    ) +
    ggplot2::theme_minimal(base_size = 11)

  ggplot2::ggsave(path, p, width = 8, height = 4.8, dpi = 160)
}

build_home_delivery_pickup_return_vs_stop_time_figure <- function(route_diagnostic, path) {
  plot_data <- route_diagnostic[
    route_diagnostic$valid_pickup_return_pair &
      !is.na(route_diagnostic$pickup_to_return_elapsed_min) &
      !is.na(route_diagnostic$stop_time_sum_completed_status_min),
    ,
    drop = FALSE
  ]
  max_axis <- max(
    plot_data$pickup_to_return_elapsed_min,
    plot_data$stop_time_sum_completed_status_min,
    na.rm = TRUE
  )

  p <- ggplot2::ggplot(
    plot_data,
    ggplot2::aes(
      x = pickup_to_return_elapsed_min,
      y = stop_time_sum_completed_status_min,
      color = strict_primary_candidate
    )
  ) +
    ggplot2::geom_abline(slope = 1, intercept = 0, linetype = "dashed", color = "grey45") +
    ggplot2::geom_point(alpha = 0.45, size = 1.4) +
    ggplot2::coord_cartesian(xlim = c(0, max_axis), ylim = c(0, max_axis)) +
    ggplot2::scale_color_manual(values = c("TRUE" = "#3b6f8f", "FALSE" = "#8f3b46")) +
    ggplot2::labs(
      title = "Pickup-to-Return Elapsed Time vs Summed Stop Time",
      subtitle = "Dashed line indicates equality.",
      x = "Pickup-to-Return elapsed minutes",
      y = "Summed completed-stop ActualTotalTime minutes",
      color = "Strict candidate"
    ) +
    ggplot2::theme_minimal(base_size = 11)

  ggplot2::ggsave(path, p, width = 6.5, height = 5.5, dpi = 160)
}

build_home_delivery_pickup_return_vs_delivery_count_figure <- function(route_diagnostic, path) {
  plot_data <- route_diagnostic[
    route_diagnostic$valid_pickup_return_pair &
      !is.na(route_diagnostic$pickup_to_return_elapsed_min),
    ,
    drop = FALSE
  ]

  p <- ggplot2::ggplot(
    plot_data,
    ggplot2::aes(
      x = completed_delivery_count,
      y = pickup_to_return_elapsed_min,
      color = strict_primary_candidate
    )
  ) +
    ggplot2::geom_point(alpha = 0.45, size = 1.4) +
    ggplot2::geom_smooth(method = "loess", formula = y ~ x, se = FALSE, color = "grey25", linewidth = 0.8) +
    ggplot2::scale_color_manual(values = c("TRUE" = "#3b6f8f", "FALSE" = "#8f3b46")) +
    ggplot2::labs(
      title = "Pickup-to-Return Elapsed Time vs Completed Deliveries",
      x = "Completed deliveries on route",
      y = "Pickup-to-Return elapsed minutes",
      color = "Strict candidate"
    ) +
    ggplot2::theme_minimal(base_size = 11)

  ggplot2::ggsave(path, p, width = 7, height = 5, dpi = 160)
}

build_home_delivery_sequence_examples_figure <- function(sequence_examples, path) {
  if (nrow(sequence_examples) == 0) {
    png(path, width = 900, height = 500)
    plot.new()
    text(0.5, 0.5, "No sequence examples available")
    dev.off()
    return(invisible(path))
  }

  plot_data <- sequence_examples[!is.na(sequence_examples$actual_arrival), , drop = FALSE]
  plot_data$minutes_since_first_actual <- ave(
    as.numeric(plot_data$actual_arrival),
    plot_data$route_key,
    FUN = function(x) (x - min(x, na.rm = TRUE)) / 60
  )
  plot_data$stop_type <- factor(
    plot_data$stop_type,
    levels = c("Pickup", "Delivery", "Break", "Charging", "Return")
  )

  p <- ggplot2::ggplot(
    plot_data,
    ggplot2::aes(
      x = stop_number,
      y = minutes_since_first_actual,
      color = stop_type
    )
  ) +
    ggplot2::geom_line(ggplot2::aes(group = route_key), color = "grey65", linewidth = 0.4) +
    ggplot2::geom_point(size = 2.4, alpha = 0.9) +
    ggplot2::facet_wrap(~route_label, scales = "free_x", ncol = 2) +
    ggplot2::scale_color_manual(
      values = c(
        Pickup = "#3b6f8f",
        Delivery = "#4f8f6b",
        Break = "#a66f2b",
        Charging = "#8f3b46",
        Return = "#513b8f"
      ),
      na.value = "grey50"
    ) +
    ggplot2::labs(
      title = "Example Home Delivery Stop Sequences",
      x = "Stop number",
      y = "Minutes since first actual arrival",
      color = "Stop type"
    ) +
    ggplot2::theme_minimal(base_size = 10) +
    ggplot2::theme(
      panel.grid.minor = ggplot2::element_blank(),
      strip.text = ggplot2::element_text(face = "bold")
    )

  ggplot2::ggsave(path, p, width = 9, height = 7, dpi = 160)
}

build_home_delivery_time_diagnostic_notes <- function(route_diagnostic, feasibility_summary) {
  total_routes <- nrow(route_diagnostic)
  valid_routes <- sum(route_diagnostic$valid_pickup_return_pair, na.rm = TRUE)
  strict_routes <- sum(route_diagnostic$strict_primary_candidate, na.rm = TRUE)
  median_elapsed <- stats::median(
    route_diagnostic$pickup_to_return_elapsed_min[route_diagnostic$valid_pickup_return_pair],
    na.rm = TRUE
  )
  median_ratio <- stats::median(
    route_diagnostic$pickup_return_to_completed_stop_time_ratio[route_diagnostic$valid_pickup_return_pair],
    na.rm = TRUE
  )
  long_routes <- sum(route_diagnostic$unusually_long_pickup_to_return_elapsed, na.rm = TRUE)
  multiple_pickups <- sum(route_diagnostic$multiple_pickup_actual_arrivals, na.rm = TRUE)
  return_not_final_time <- sum(route_diagnostic$return_not_final_by_actual_arrival, na.rm = TRUE)
  correlation_stop_time <- suppressWarnings(stats::cor(
    route_diagnostic$pickup_to_return_elapsed_min,
    route_diagnostic$stop_time_sum_completed_status_min,
    use = "complete.obs"
  ))
  correlation_delivery_count <- suppressWarnings(stats::cor(
    route_diagnostic$pickup_to_return_elapsed_min,
    route_diagnostic$completed_delivery_count,
    use = "complete.obs"
  ))

  c(
    "# Home Delivery Pickup-to-Return Time Diagnostic",
    "",
    "## Purpose",
    "",
    "This exploratory diagnostic tests whether home-delivery route duration can be estimated as `last Return ActualArrival - first Pickup ActualArrival`.",
    "",
    "## Headline Diagnostics",
    "",
    paste0("- Home-delivery routes evaluated: ", total_routes, "."),
    paste0("- Routes with a valid positive Pickup-to-Return pair: ", valid_routes, " (", round(100 * safe_divide(valid_routes, total_routes), 1), "%)."),
    paste0("- Routes passing all first-pass primary-estimator checks: ", strict_routes, " (", round(100 * safe_divide(strict_routes, total_routes), 1), "%)."),
    paste0("- Median valid Pickup-to-Return elapsed time: ", round(median_elapsed, 1), " minutes."),
    paste0("- Median ratio of Pickup-to-Return elapsed time to summed completed-stop time: ", round(median_ratio, 2), "."),
    paste0("- Routes with multiple Pickup timestamps: ", multiple_pickups, "."),
    paste0("- Routes where Return is not the final actual timestamp: ", return_not_final_time, "."),
    paste0("- Routes with Pickup-to-Return elapsed time over 12 hours: ", long_routes, "."),
    paste0("- Correlation with summed completed-stop time: ", round(correlation_stop_time, 3), "."),
    paste0("- Correlation with completed delivery count: ", round(correlation_delivery_count, 3), "."),
    "",
    "## How Routes Enter The Two Pickup-to-Return Groups",
    "",
    "The diagnostic starts from home-delivery rows only. Rows are grouped by `route_slug`, and routes are kept only when `completed_delivery_count > 0`.",
    "",
    "`Pickup` evidence uses rows where `home_StopType == \"Pickup\"` and `home_ActualArrival` is present. `Return` evidence uses rows where `home_StopType == \"Return\"` and `home_ActualArrival` is present.",
    "",
    "`first_pickup_actual_arrival` is the earliest Pickup timestamp on the route. `last_return_actual_arrival` is the latest Return timestamp on the route. `pickup_to_return_elapsed_min` is calculated as `last_return_actual_arrival - first_pickup_actual_arrival` in minutes.",
    "",
    "A route enters the valid positive Pickup-to-Return group when:",
    "",
    "```r",
    "valid_pickup_return_pair =",
    "  !missing_pickup_actual_arrival &",
    "  !missing_return_actual_arrival &",
    "  !nonpositive_pickup_to_return_elapsed",
    "```",
    "",
    "A route enters the stricter first-pass primary-estimator group when:",
    "",
    "```r",
    "strict_primary_candidate =",
    "  valid_pickup_return_pair &",
    "  !return_not_final_by_stop_number &",
    "  !return_not_final_by_actual_arrival &",
    "  !return_before_last_delivery_actual_arrival &",
    "  !unusually_long_pickup_to_return_elapsed",
    "```",
    "",
    "The valid-pair rule does not require exactly one Pickup and one Return. It allows multiple Pickup or Return timestamps by using the first Pickup and the last Return. Multiple Pickup/Return routes are flagged separately because they may indicate reloads, route continuation, or operational complexity.",
    "",
    "The strict rule is a conservative first-pass screen for routes where Pickup-to-Return looks more defensible as a route envelope. Among the 1,673 valid routes, 68 fail the stricter checks.",
    "",
    "## Interpretation Rule",
    "",
    "Pickup-to-Return elapsed time should be treated as a primary route-duration estimator only if coverage is high, elapsed times are positive and plausible, Return usually occurs after all delivery stops, and the relationship with stop-level time and delivery count is interpretable.",
    "",
    "If many routes fail these checks, Pickup-to-Return is still useful as an elapsed-window diagnostic, but route-time estimation should use a separately documented metric such as summed stop-level time.",
    "",
    "## Outputs",
    "",
    "- `outputs/08_exploratory_analysis/delivery_time/tables/home_delivery_route_time_diagnostic.csv`",
    "- `outputs/08_exploratory_analysis/delivery_time/tables/home_delivery_pickup_return_feasibility_summary.csv`",
    "- `outputs/08_exploratory_analysis/delivery_time/figures/home_delivery_stop_type_sequence_examples.png`",
    "- `outputs/08_exploratory_analysis/delivery_time/figures/home_delivery_pickup_return_coverage.png`",
    "- `outputs/08_exploratory_analysis/delivery_time/figures/home_delivery_pickup_return_duration_distribution.png`",
    "- `outputs/08_exploratory_analysis/delivery_time/figures/home_delivery_pickup_return_vs_stop_time_sum.png`",
    "- `outputs/08_exploratory_analysis/delivery_time/figures/home_delivery_pickup_return_vs_delivery_count.png`",
    "",
    "## Guardrails",
    "",
    "- This is home-delivery-only.",
    "- This is exploratory and does not estimate CCNY route time.",
    "- No emissions or final net-impact claims are made.",
    "- Public outputs avoid raw home addresses and exact home coordinates."
  )
}
