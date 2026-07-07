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
  ccny_time_outputs <- build_ccny_delivery_company_time_outputs(
    shipments = shipments,
    home_area_summary = area_time_outputs$summary,
    config = config,
    tables_dir = tables_dir,
    figures_dir = figures_dir,
    docs_dir = docs_dir
  )
  driver_units_distribution_summary <- build_driver_units_weekly_distribution_summary(
    home_weekly = area_time_outputs$driver_units_by_week,
    ccny_weekly = ccny_time_outputs$assumed_driver_units_by_week
  )
  driver_units_comparison <- build_driver_units_involvement_comparison(
    home_driver_summary = area_time_outputs$driver_units_summary,
    ccny_driver_summary = ccny_time_outputs$assumed_driver_units_summary,
    home_weekly = area_time_outputs$driver_units_by_week,
    ccny_weekly = ccny_time_outputs$assumed_driver_units_by_week
  )
  write.csv(
    driver_units_distribution_summary,
    file.path(tables_dir, "driver_units_weekly_distribution_central7.csv"),
    row.names = FALSE
  )
  write.csv(
    driver_units_comparison,
    file.path(tables_dir, "driver_units_involvement_comparison_central7.csv"),
    row.names = FALSE
  )
  driver_units_notes <- build_driver_units_comparison_notes(
    home_driver_summary = area_time_outputs$driver_units_summary,
    ccny_driver_summary = ccny_time_outputs$assumed_driver_units_summary,
    driver_units_comparison = driver_units_comparison,
    distribution_summary = driver_units_distribution_summary
  )
  writeLines(
    driver_units_notes,
    file.path(docs_dir, "driver_units_central7_comparison_notes.md")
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
    ccny_route_time_diagnostic = ccny_time_outputs$route_diagnostic,
    delivery_company_time_comparison_central7 = ccny_time_outputs$comparison_summary,
    driver_units_weekly_distribution_central7 = driver_units_distribution_summary,
    driver_units_involvement_comparison_central7 = driver_units_comparison,
    driver_units_comparison_notes = driver_units_notes,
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
  driver_units <- build_home_delivery_driver_units_by_area(area_detail, area_summary)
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
  write.csv(
    driver_units$weekly,
    file.path(tables_dir, "home_delivery_driver_units_by_week_central7_3km.csv"),
    row.names = FALSE
  )
  write.csv(
    driver_units$summary,
    file.path(tables_dir, "home_delivery_driver_units_summary_central7_3km.csv"),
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
    driver_units_by_week = driver_units$weekly,
    driver_units_summary = driver_units$summary,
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

load_delivery_time_ccny_pickup_point_route_audit <- function(config) {
  path <- file.path(
    codezero_output_stage_dir(config, "exploratory_analysis"),
    "pickup_area_coverage",
    "tables",
    "ccny_pickup_point_route_audit.csv"
  )
  if (!file.exists(path)) {
    return(data.frame())
  }
  read.csv(path, check.names = FALSE, stringsAsFactors = FALSE)
}

build_ccny_delivery_company_time_outputs <- function(shipments,
                                                     home_area_summary,
                                                     config,
                                                     tables_dir,
                                                     figures_dir,
                                                     docs_dir) {
  operational_routes <- load_delivery_time_operational_routes(config)
  ccny_route_audit <- load_delivery_time_ccny_pickup_point_route_audit(config)
  ccny_rows <- prepare_ccny_delivery_time_rows(shipments)
  ccny_route_diagnostic <- build_ccny_route_time_diagnostic(ccny_rows)
  ccny_route_detail <- build_ccny_delivery_company_central7_route_detail(
    ccny_route_diagnostic = ccny_route_diagnostic,
    operational_routes = operational_routes
  )
  comparison_summary <- build_delivery_company_time_comparison_central7(
    home_area_summary = home_area_summary,
    ccny_route_detail = ccny_route_detail,
    ccny_route_audit = ccny_route_audit
  )
  ccny_driver_units <- build_ccny_assumed_driver_units_central7(
    ccny_route_detail = ccny_route_detail,
    comparison_summary = comparison_summary,
    assumed_driver_units_per_week = 2
  )
  comparison_notes <- build_delivery_company_time_comparison_central7_notes(comparison_summary)

  write.csv(
    ccny_route_diagnostic,
    file.path(tables_dir, "ccny_route_time_diagnostic.csv"),
    row.names = FALSE
  )
  write.csv(
    comparison_summary,
    file.path(tables_dir, "delivery_company_time_comparison_central7.csv"),
    row.names = FALSE
  )
  write.csv(
    ccny_driver_units$weekly,
    file.path(tables_dir, "ccny_assumed_driver_units_by_week_central7.csv"),
    row.names = FALSE
  )
  write.csv(
    ccny_driver_units$summary,
    file.path(tables_dir, "ccny_assumed_driver_units_summary_central7.csv"),
    row.names = FALSE
  )
  writeLines(
    comparison_notes,
    file.path(docs_dir, "delivery_company_time_comparison_central7_notes.md")
  )
  build_delivery_company_minutes_per_delivery_central7_figure(
    comparison_summary,
    file.path(figures_dir, "delivery_company_minutes_per_delivery_central7.png")
  )

  list(
    route_diagnostic = ccny_route_diagnostic,
    central7_route_detail = ccny_route_detail,
    comparison_summary = comparison_summary,
    assumed_driver_units_by_week = ccny_driver_units$weekly,
    assumed_driver_units_summary = ccny_driver_units$summary,
    notes = comparison_notes
  )
}

prepare_ccny_delivery_time_rows <- function(shipments) {
  required_columns <- c(
    "delivery_mode",
    "route_slug",
    "status",
    "ccny_StopType",
    "ccny_ShipmentId",
    "ccny_RouteStart",
    "ccny_RouteEnd",
    "ccny_Address",
    "ccny_source_week_label",
    "ccny_source_week_num",
    "ccny_ccny_block_id"
  )
  missing_columns <- setdiff(required_columns, names(shipments))
  if (length(missing_columns) > 0) {
    stop("Shipment table is missing required CCNY columns: ", paste(missing_columns, collapse = ", "), call. = FALSE)
  }

  ccny <- shipments[
    shipments$delivery_mode == "ccny" &
      !is.na(shipments$route_slug) &
      shipments$route_slug != "",
    ,
    drop = FALSE
  ]
  data.frame(
    route_key = paste(ccny$ccny_source_week_label, ccny$ccny_ccny_block_id, ccny$route_slug, sep = ":"),
    route_slug = as.character(ccny$route_slug),
    source_week_label = as.character(ccny$ccny_source_week_label),
    source_week_num = suppressWarnings(as.integer(ccny$ccny_source_week_num)),
    ccny_block_id = suppressWarnings(as.integer(ccny$ccny_ccny_block_id)),
    stop_type = as.character(ccny$ccny_StopType),
    status = as.character(ccny$status),
    shipment_id = as.character(ccny$ccny_ShipmentId),
    route_start = as.POSIXct(ccny$ccny_RouteStart, tz = "Europe/Oslo"),
    route_end = as.POSIXct(ccny$ccny_RouteEnd, tz = "Europe/Oslo"),
    pickup_address_proxy = as.character(ccny$ccny_Address),
    stringsAsFactors = FALSE
  )
}

build_ccny_route_time_diagnostic <- function(ccny_rows) {
  if (nrow(ccny_rows) == 0) {
    return(data.frame())
  }
  route_keys <- unique(ccny_rows$route_key)
  route_rows <- lapply(route_keys, function(route_key_value) {
    route_rows <- ccny_rows[ccny_rows$route_key == route_key_value, , drop = FALSE]
    route_starts <- unique(route_rows$route_start[!is.na(route_rows$route_start)])
    route_ends <- unique(route_rows$route_end[!is.na(route_rows$route_end)])
    first_start <- if (length(route_starts) == 0) as.POSIXct(NA) else min(route_starts, na.rm = TRUE)
    last_end <- if (length(route_ends) == 0) as.POSIXct(NA) else max(route_ends, na.rm = TRUE)
    elapsed_min <- as.numeric(difftime(last_end, first_start, units = "mins"))
    pickup_classification <- classify_ccny_route_pickup_point_group(route_rows$pickup_address_proxy)

    data.frame(
      route_key = route_key_value,
      route_slug = route_rows$route_slug[[1]],
      route_date = as.character(as.Date(first_start)),
      source_week_label = route_rows$source_week_label[[1]],
      source_week_num = route_rows$source_week_num[[1]],
      ccny_block_id = route_rows$ccny_block_id[[1]],
      ccny_row_count = nrow(route_rows),
      completed_delivery_count = sum(
        route_rows$status == "Completed" &
          route_rows$stop_type == "Delivery" &
          !is.na(route_rows$shipment_id) &
          route_rows$shipment_id != "",
        na.rm = TRUE
      ),
      route_start_timestamp_count = length(route_starts),
      route_end_timestamp_count = length(route_ends),
      first_route_start = as.character(first_start),
      last_route_end = as.character(last_end),
      ccny_route_elapsed_min = elapsed_min,
      missing_route_start = length(route_starts) == 0,
      missing_route_end = length(route_ends) == 0,
      multiple_route_starts = length(route_starts) > 1,
      multiple_route_ends = length(route_ends) > 1,
      nonpositive_route_elapsed = !is.na(elapsed_min) & elapsed_min <= 0,
      unusually_long_route_elapsed = !is.na(elapsed_min) & elapsed_min > 720,
      valid_route_start_end_pair = length(route_starts) > 0 &
        length(route_ends) > 0 &
        !is.na(elapsed_min) &
        elapsed_min > 0,
      ccny_pickup_point_group_classification = pickup_classification$ccny_pickup_point_group_classification,
      ccny_pickup_point_count = pickup_classification$ccny_pickup_point_count,
      ccny_central_pickup_point_count = pickup_classification$ccny_central_pickup_point_count,
      ccny_excluded_pickup_point_count = pickup_classification$ccny_excluded_pickup_point_count,
      ccny_unknown_pickup_point_count = pickup_classification$ccny_unknown_pickup_point_count,
      ccny_pickup_point_names = pickup_classification$ccny_pickup_point_names,
      ccny_pickup_point_match_status = pickup_classification$ccny_pickup_point_match_status,
      stringsAsFactors = FALSE
    )
  })

  dplyr::bind_rows(route_rows)
}

classify_ccny_route_pickup_point_group <- function(addresses) {
  address_values <- unique(addresses[!is.na(addresses) & addresses != ""])
  if (length(address_values) == 0) {
    address_values <- NA_character_
  }
  classified <- dplyr::bind_rows(lapply(address_values, classify_ccny_pickup_point_address_for_delivery_time))
  central_count <- sum(classified$included_in_central_7 %in% TRUE, na.rm = TRUE)
  excluded_count <- sum(classified$included_in_central_7 %in% FALSE, na.rm = TRUE)
  unknown_count <- sum(is.na(classified$included_in_central_7))
  route_classification <- dplyr::case_when(
    unknown_count > 0 ~ "missing_or_unknown_pickup_point",
    excluded_count == 0 ~ "all_pickup_stops_in_central_7",
    central_count == 0 ~ "no_pickup_stops_in_central_7",
    TRUE ~ "mixed_central_7_and_excluded"
  )
  data.frame(
    ccny_pickup_point_count = length(address_values),
    ccny_central_pickup_point_count = central_count,
    ccny_excluded_pickup_point_count = excluded_count,
    ccny_unknown_pickup_point_count = unknown_count,
    ccny_pickup_point_names = paste(sort(unique(classified$pickup_point_name[!is.na(classified$pickup_point_name)])), collapse = " | "),
    ccny_pickup_point_match_status = paste(sort(unique(classified$match_status)), collapse = " | "),
    ccny_pickup_point_group_classification = route_classification,
    stringsAsFactors = FALSE
  )
}

classify_ccny_pickup_point_address_for_delivery_time <- function(address) {
  normalized <- normalize_ccny_pickup_point_address_for_delivery_time(address)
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

normalize_ccny_pickup_point_address_for_delivery_time <- function(address) {
  value <- trimws(as.character(address))
  if (length(value) == 0 || is.na(value) || value == "") {
    return(NA_character_)
  }
  value <- iconv(value, to = "ASCII//TRANSLIT")
  tolower(value)
}

build_ccny_delivery_company_central7_route_detail <- function(ccny_route_diagnostic,
                                                              operational_routes) {
  ccny_operational_columns <- intersect(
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
  ccny_operational_routes <- operational_routes[
    operational_routes$delivery_mode == "ccny",
    ccny_operational_columns,
    drop = FALSE
  ]
  names(ccny_operational_routes)[names(ccny_operational_routes) == "completed_delivery_rows"] <- "operational_completed_delivery_rows"
  detail <- dplyr::left_join(
    ccny_operational_routes,
    ccny_route_diagnostic,
    by = "route_key",
    suffix = c("_operational", "_diagnostic")
  )
  detail <- detail[
    detail$ccny_pickup_point_group_classification == "all_pickup_stops_in_central_7",
    ,
    drop = FALSE
  ]
  detail$primary_time_route <- isTRUE_vector(detail$valid_route_start_end_pair) &
    !isTRUE_vector(detail$nonpositive_route_elapsed) &
    !isTRUE_vector(detail$unusually_long_route_elapsed)
  detail$ccny_route_min_per_completed_delivery <- safe_divide(
    detail$ccny_route_elapsed_min,
    detail$operational_completed_delivery_rows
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
    "source_week_label",
    "source_week_num",
    "ccny_block_id",
    "ccny_row_count",
    "completed_delivery_count",
    "first_route_start",
    "last_route_end",
    "route_start_timestamp_count",
    "route_end_timestamp_count",
    "ccny_route_elapsed_min",
    "ccny_route_min_per_completed_delivery",
    "valid_route_start_end_pair",
    "missing_route_start",
    "missing_route_end",
    "multiple_route_starts",
    "multiple_route_ends",
    "nonpositive_route_elapsed",
    "unusually_long_route_elapsed",
    "primary_time_route",
    "ccny_pickup_point_group_classification",
    "ccny_pickup_point_count",
    "ccny_central_pickup_point_count",
    "ccny_excluded_pickup_point_count",
    "ccny_unknown_pickup_point_count",
    "ccny_pickup_point_names",
    "ccny_pickup_point_match_status"
  )
  keep_columns <- intersect(keep_columns, names(detail))
  detail <- detail[, keep_columns, drop = FALSE]
  names(detail)[names(detail) == "route_slug_operational"] <- "route_slug"
  names(detail)[names(detail) == "route_date_operational"] <- "route_date"
  detail <- detail[, !duplicated(names(detail)), drop = FALSE]
  detail
}

build_ccny_assumed_driver_units_central7 <- function(ccny_route_detail,
                                                     comparison_summary,
                                                     assumed_driver_units_per_week = 2) {
  weekly <- build_ccny_assumed_driver_units_weekly(
    ccny_route_detail = ccny_route_detail,
    assumed_driver_units_per_week = assumed_driver_units_per_week
  )
  summary <- build_ccny_assumed_driver_units_summary(
    weekly = weekly,
    ccny_route_detail = ccny_route_detail,
    comparison_summary = comparison_summary,
    assumed_driver_units_per_week = assumed_driver_units_per_week
  )

  list(
    weekly = weekly,
    summary = summary
  )
}

build_ccny_assumed_driver_units_weekly <- function(ccny_route_detail,
                                                   assumed_driver_units_per_week = 2) {
  route_weeks <- ccny_route_detail |>
    dplyr::mutate(
      route_date_parsed = as.Date(route_date),
      week = ifelse(
        is.na(route_date_parsed),
        NA_character_,
        paste0(format(route_date_parsed, "%G"), "-W", format(route_date_parsed, "%V"))
      )
    ) |>
    dplyr::filter(!is.na(week)) |>
    dplyr::group_by(week) |>
    dplyr::summarise(
      route_count = dplyr::n_distinct(route_key),
      completed_deliveries = sum(operational_completed_delivery_rows, na.rm = TRUE),
      .groups = "drop"
    )

  route_weeks |>
    dplyr::mutate(
      driver_units = assumed_driver_units_per_week,
      drivers_per_delivery = round(safe_divide(driver_units, completed_deliveries), 6),
      driver_units_per_100_deliveries = round(100 * safe_divide(driver_units, completed_deliveries), 6),
      deliveries_per_driver_week = round(safe_divide(completed_deliveries, driver_units), 6),
      driver_unit_definition = "assumed_distinct_ccny_drivers_in_week",
      assumption_source = "project_information_two_drivers_used_for_central7_ccny_pilot_group",
      interpretation_status = "exploratory_ccny_driver_unit_assumption_not_source_observed"
    ) |>
    dplyr::arrange(week)
}

build_ccny_assumed_driver_units_summary <- function(weekly,
                                                    ccny_route_detail,
                                                    comparison_summary,
                                                    assumed_driver_units_per_week = 2) {
  ccny_comparison <- comparison_summary[
    comparison_summary$delivery_mode == "ccny",
    ,
    drop = FALSE
  ][1, , drop = FALSE]
  observed_weeks <- nrow(weekly)
  total_assumed_driver_week_units <- sum(weekly$driver_units, na.rm = TRUE)
  total_completed_deliveries <- sum(weekly$completed_deliveries, na.rm = TRUE)
  assumed_driver_units_per_delivery <- safe_divide(
    total_assumed_driver_week_units,
    total_completed_deliveries
  )
  default_x_area_km2 <- if ("area_context_km2" %in% names(ccny_comparison)) {
    ccny_comparison$area_context_km2[[1]]
  } else {
    NA_real_
  }

  data.frame(
    operational_scope = "full_oslo_pilot_scope",
    geography_track = "ccny_pickup_point_group_classification",
    pickup_point_group = "central_7_pickup_points",
    route_inclusion_rule = "all_ccny_pickup_stops_in_central_7",
    driver_source_column = NA_character_,
    driver_unit_definition = "assumed_distinct_ccny_drivers_in_week",
    assumed_driver_units_per_week = assumed_driver_units_per_week,
    assumption_source = "project_information_two_drivers_used_for_central7_ccny_pilot_group",
    observed_weeks = observed_weeks,
    route_count = nrow(ccny_route_detail),
    total_completed_deliveries = total_completed_deliveries,
    total_assumed_driver_week_units = total_assumed_driver_week_units,
    mean_weekly_driver_units = round(mean(weekly$driver_units, na.rm = TRUE), 6),
    median_weekly_driver_units = round(stats::median(weekly$driver_units, na.rm = TRUE), 6),
    assumed_driver_units_per_delivery = round(assumed_driver_units_per_delivery, 6),
    assumed_driver_units_per_100_deliveries = round(100 * assumed_driver_units_per_delivery, 6),
    average_deliveries_per_driver_week = round(safe_divide(total_completed_deliveries, total_assumed_driver_week_units), 6),
    default_N_completed_deliveries = total_completed_deliveries,
    default_X_area_km2 = default_x_area_km2,
    default_delivery_density_per_km2 = round(safe_divide(total_completed_deliveries, default_x_area_km2), 6),
    estimated_driver_units_for_default_N = round(total_completed_deliveries * assumed_driver_units_per_delivery, 6),
    route_driver_count_rule = "ccny_driver_ids_not_available_use_fixed_two_driver_assumption_per_observed_week",
    calculation_rule = "assumed_driver_units_per_week_multiplied_by_observed_ccny_weeks",
    interpretation_status = "exploratory_ccny_driver_unit_assumption_not_source_observed",
    stringsAsFactors = FALSE
  )
}

build_delivery_company_time_comparison_central7 <- function(home_area_summary,
                                                            ccny_route_detail,
                                                            ccny_route_audit) {
  home_row <- home_area_summary[1, , drop = FALSE]
  ccny_primary <- ccny_route_detail[isTRUE_vector(ccny_route_detail$primary_time_route), , drop = FALSE]
  ccny_benchmark_row <- find_delivery_time_ccny_central7_audit_row(ccny_route_audit)
  ccny_route_count <- nrow(ccny_route_detail)
  ccny_delivery_count <- sum(ccny_route_detail$operational_completed_delivery_rows, na.rm = TRUE)
  ccny_timed_route_count <- nrow(ccny_primary)
  ccny_timed_delivery_count <- sum(ccny_primary$operational_completed_delivery_rows, na.rm = TRUE)
  ccny_total_minutes <- sum(ccny_primary$ccny_route_elapsed_min, na.rm = TRUE)

  comparison <- data.frame(
    delivery_mode = c("home_delivery", "ccny"),
    comparison_scope = c(
      "central_7_pickup_points_3km_all_home_stops_inside",
      "central_7_pickup_points_all_ccny_pickup_stops"
    ),
    time_metric = c(
      "strict_pickup_to_return_elapsed",
      "route_start_to_route_end_elapsed"
    ),
    time_metric_source = c(
      "home_delivery_first_pickup_actual_arrival_to_last_return_actual_arrival",
      "ccny_RouteStart_to_ccny_RouteEnd"
    ),
    time_filter_rule = c(
      "strict_primary_candidate",
      "valid_positive_route_start_end_pair"
    ),
    metric_unit = c(
      "vehicle_minutes_per_completed_delivery",
      "vehicle_minutes_per_completed_delivery"
    ),
    area_normalization_status = c(
      "not_area_normalized",
      "not_area_normalized"
    ),
    area_context_km2 = c(
      home_row$covered_area_km2,
      home_row$covered_area_km2
    ),
    customer_time_included = c(FALSE, FALSE),
    route_count_before_time_filter = c(
      home_row$area_route_count_before_time_filter,
      ccny_route_count
    ),
    completed_deliveries_before_time_filter = c(
      home_row$area_delivery_count_before_time_filter,
      ccny_delivery_count
    ),
    routes_with_delivery_company_time = c(
      home_row$routes_with_strict_pickup_return_time,
      ccny_timed_route_count
    ),
    completed_deliveries_with_delivery_company_time = c(
      home_row$completed_deliveries_on_strict_time_routes,
      ccny_timed_delivery_count
    ),
    time_route_coverage_share = c(
      home_row$strict_time_route_coverage_share,
      round(safe_divide(ccny_timed_route_count, ccny_route_count), 6)
    ),
    total_delivery_company_vehicle_minutes = c(
      home_row$total_pickup_to_return_minutes,
      round(ccny_total_minutes, 6)
    ),
    aggregate_minutes_per_completed_delivery = c(
      home_row$aggregate_minutes_per_completed_delivery,
      round(safe_divide(ccny_total_minutes, ccny_timed_delivery_count), 6)
    ),
    median_route_minutes_per_completed_delivery = c(
      home_row$median_route_minutes_per_completed_delivery,
      round(stats::median(ccny_primary$ccny_route_min_per_completed_delivery, na.rm = TRUE), 6)
    ),
    median_route_elapsed_minutes = c(
      home_row$median_route_elapsed_minutes,
      round(stats::median(ccny_primary$ccny_route_elapsed_min, na.rm = TRUE), 6)
    ),
    unique_vehicle_name_count_scope = c(
      home_row$unique_vehicle_name_count_area,
      count_unique_nonmissing(ccny_route_detail$vehicle_name)
    ),
    unique_vehicle_name_count_timed = c(
      home_row$unique_vehicle_name_count_strict_time,
      count_unique_nonmissing(ccny_primary$vehicle_name)
    ),
    benchmark_route_count = c(
      home_row$benchmark_route_count,
      ifelse(nrow(ccny_benchmark_row) == 0, NA_integer_, ccny_benchmark_row$route_count[[1]])
    ),
    benchmark_delivery_count = c(
      home_row$benchmark_delivery_count,
      ifelse(nrow(ccny_benchmark_row) == 0, NA_integer_, ccny_benchmark_row$delivery_count[[1]])
    ),
    route_count_reconciles_to_benchmark = c(
      home_row$route_count_reconciles_to_pickup_area_benchmark,
      ifelse(nrow(ccny_benchmark_row) == 0, NA, ccny_route_count == ccny_benchmark_row$route_count[[1]])
    ),
    delivery_count_reconciles_to_benchmark = c(
      home_row$delivery_count_reconciles_to_pickup_area_benchmark,
      ifelse(nrow(ccny_benchmark_row) == 0, NA, ccny_delivery_count == ccny_benchmark_row$delivery_count[[1]])
    ),
    interpretation_status = c(
      "exploratory_home_delivery_strict_time_subset",
      "exploratory_ccny_delivery_company_route_elapsed_time"
    ),
    stringsAsFactors = FALSE
  )
  comparison
}

find_delivery_time_ccny_central7_audit_row <- function(ccny_route_audit) {
  if (nrow(ccny_route_audit) == 0) {
    return(ccny_route_audit)
  }
  ccny_route_audit[
    ccny_route_audit$operational_scope == "full_oslo_pilot_scope" &
      ccny_route_audit$pickup_point_group == "central_7_pickup_points" &
      ccny_route_audit$route_inclusion_rule == "all_ccny_pickup_stops_in_central_7" &
      ccny_route_audit$route_classification == "all_pickup_stops_in_central_7" &
      ccny_route_audit$primary_comparison_inclusion,
    ,
    drop = FALSE
  ][1, , drop = FALSE]
}

count_unique_nonmissing <- function(x) {
  if (is.null(x)) {
    return(NA_integer_)
  }
  values <- x[!is.na(x) & x != ""]
  length(unique(values))
}

build_driver_units_weekly_distribution_summary <- function(home_weekly, ccny_weekly) {
  home_weekly$delivery_mode <- "home_delivery"
  home_weekly$driver_data_type <- "observed_home_Driver"
  ccny_weekly$delivery_mode <- "ccny"
  ccny_weekly$driver_data_type <- "assumed_two_drivers"
  weekly <- dplyr::bind_rows(home_weekly, ccny_weekly)

  dplyr::bind_rows(lapply(split(weekly, weekly$delivery_mode), function(mode_rows) {
    dplyr::bind_rows(
      build_driver_units_metric_distribution(mode_rows, "completed_deliveries", mode_rows$completed_deliveries),
      build_driver_units_metric_distribution(mode_rows, "driver_units", mode_rows$driver_units),
      build_driver_units_metric_distribution(mode_rows, "deliveries_per_driver_week", mode_rows$deliveries_per_driver_week),
      build_driver_units_metric_distribution(mode_rows, "driver_units_per_100_deliveries", mode_rows$driver_units_per_100_deliveries)
    )
  })) |>
    dplyr::arrange(delivery_mode, metric)
}

build_driver_units_metric_distribution <- function(mode_rows, metric, values) {
  values <- values[!is.na(values)]
  if (length(values) == 0) {
    return(data.frame(
      delivery_mode = mode_rows$delivery_mode[[1]],
      driver_data_type = mode_rows$driver_data_type[[1]],
      metric = metric,
      observed_weeks = 0L,
      min = NA_real_,
      p25 = NA_real_,
      median = NA_real_,
      mean = NA_real_,
      p75 = NA_real_,
      max = NA_real_,
      stringsAsFactors = FALSE
    ))
  }

  data.frame(
    delivery_mode = mode_rows$delivery_mode[[1]],
    driver_data_type = mode_rows$driver_data_type[[1]],
    metric = metric,
    observed_weeks = length(values),
    min = round(min(values), 6),
    p25 = round(as.numeric(stats::quantile(values, 0.25, names = FALSE, na.rm = TRUE)), 6),
    median = round(stats::median(values), 6),
    mean = round(mean(values), 6),
    p75 = round(as.numeric(stats::quantile(values, 0.75, names = FALSE, na.rm = TRUE)), 6),
    max = round(max(values), 6),
    stringsAsFactors = FALSE
  )
}

build_driver_units_involvement_comparison <- function(home_driver_summary,
                                                      ccny_driver_summary,
                                                      home_weekly,
                                                      ccny_weekly) {
  home <- home_driver_summary[1, , drop = FALSE]
  ccny <- ccny_driver_summary[1, , drop = FALSE]

  build_row <- function(delivery_mode,
                        driver_data_type,
                        observed_weeks,
                        total_completed_deliveries,
                        total_driver_week_units,
                        full_period_distinct_driver_units,
                        weekly,
                        source_basis) {
    pooled_driver_units_per_100 <- 100 * safe_divide(total_driver_week_units, total_completed_deliveries)
    full_period_distinct_driver_units_per_100 <- 100 * safe_divide(
      full_period_distinct_driver_units,
      total_completed_deliveries
    )
    data.frame(
      delivery_mode = delivery_mode,
      driver_data_type = driver_data_type,
      source_basis = source_basis,
      observed_weeks = observed_weeks,
      total_completed_deliveries = total_completed_deliveries,
      total_driver_week_units = total_driver_week_units,
      full_period_distinct_driver_units = full_period_distinct_driver_units,
      full_period_distinct_driver_units_per_delivery = round(
        safe_divide(full_period_distinct_driver_units, total_completed_deliveries),
        6
      ),
      full_period_distinct_driver_units_per_100_deliveries = round(
        full_period_distinct_driver_units_per_100,
        6
      ),
      mean_weekly_deliveries = round(mean(weekly$completed_deliveries, na.rm = TRUE), 6),
      median_weekly_deliveries = round(stats::median(weekly$completed_deliveries, na.rm = TRUE), 6),
      mean_weekly_driver_units = round(mean(weekly$driver_units, na.rm = TRUE), 6),
      median_weekly_driver_units = round(stats::median(weekly$driver_units, na.rm = TRUE), 6),
      pooled_driver_units_per_100_deliveries = round(pooled_driver_units_per_100, 6),
      mean_weekly_driver_units_per_100_deliveries = round(mean(weekly$driver_units_per_100_deliveries, na.rm = TRUE), 6),
      median_weekly_driver_units_per_100_deliveries = round(stats::median(weekly$driver_units_per_100_deliveries, na.rm = TRUE), 6),
      average_deliveries_per_driver_week = round(safe_divide(total_completed_deliveries, total_driver_week_units), 6),
      interpretation_status = "exploratory_driver_involvement_intensity_not_staffing_requirement",
      stringsAsFactors = FALSE
    )
  }

  dplyr::bind_rows(
    build_row(
      delivery_mode = "home_delivery",
      driver_data_type = "observed_home_Driver",
      observed_weeks = home$observed_weeks,
      total_completed_deliveries = home$total_completed_deliveries,
      total_driver_week_units = home$total_driver_week_units,
      full_period_distinct_driver_units = home$distinct_driver_ids_total,
      weekly = home_weekly,
      source_basis = "raw_home_Driver_distinct_ids_by_week"
    ),
    build_row(
      delivery_mode = "ccny",
      driver_data_type = "assumed_two_drivers",
      observed_weeks = ccny$observed_weeks,
      total_completed_deliveries = ccny$total_completed_deliveries,
      total_driver_week_units = ccny$total_assumed_driver_week_units,
      full_period_distinct_driver_units = ccny$assumed_driver_units_per_week,
      weekly = ccny_weekly,
      source_basis = "project_information_two_drivers_per_observed_week"
    )
  )
}

build_driver_units_comparison_notes <- function(home_driver_summary,
                                                ccny_driver_summary,
                                                driver_units_comparison,
                                                distribution_summary) {
  home <- home_driver_summary[1, , drop = FALSE]
  ccny <- ccny_driver_summary[1, , drop = FALSE]
  home_comparison <- driver_units_comparison[driver_units_comparison$delivery_mode == "home_delivery", , drop = FALSE][1, , drop = FALSE]
  ccny_comparison <- driver_units_comparison[driver_units_comparison$delivery_mode == "ccny", , drop = FALSE][1, , drop = FALSE]
  home_driver_units_dist <- distribution_summary[
    distribution_summary$delivery_mode == "home_delivery" &
      distribution_summary$metric == "driver_units",
    ,
    drop = FALSE
  ][1, , drop = FALSE]
  ccny_driver_units_dist <- distribution_summary[
    distribution_summary$delivery_mode == "ccny" &
      distribution_summary$metric == "driver_units",
    ,
    drop = FALSE
  ][1, , drop = FALSE]
  home_per_100_dist <- distribution_summary[
    distribution_summary$delivery_mode == "home_delivery" &
      distribution_summary$metric == "driver_units_per_100_deliveries",
    ,
    drop = FALSE
  ][1, , drop = FALSE]
  ccny_per_100_dist <- distribution_summary[
    distribution_summary$delivery_mode == "ccny" &
      distribution_summary$metric == "driver_units_per_100_deliveries",
    ,
    drop = FALSE
  ][1, , drop = FALSE]
  home_per_delivery <- home$observed_driver_units_per_delivery
  ccny_per_delivery <- ccny$assumed_driver_units_per_delivery
  home_per_100 <- round(home_per_delivery * 100, 3)
  ccny_per_100 <- round(ccny_per_delivery * 100, 3)
  home_full_period_per_100 <- round(home_comparison$full_period_distinct_driver_units_per_100_deliveries, 3)
  ccny_full_period_per_100 <- round(ccny_comparison$full_period_distinct_driver_units_per_100_deliveries, 3)
  driver_ratio <- round(safe_divide(home_per_delivery, ccny_per_delivery), 3)

  c(
    "# Driver Involvement In Central-7 Service Area",
    "",
    "## Purpose",
    "",
    "This note explains the exploratory driver-involvement comparison for home delivery and CCNY in the central-7 pickup-point service area. The area context is the same central-7 / 3 km catchment used in the delivery-time and pickup-area work.",
    "",
    "The metric is `distinct driver-week units per completed delivery`. A driver-week unit means one distinct driver counted once in one observed week. The metric is about weekly driver involvement and fragmentation, not route duration, labor hours, payroll FTE, required staffing, concurrent vehicles, or final staffing requirements.",
    "",
    "## Scope",
    "",
    paste0("- Area context: ", round(home$default_X_area_km2, 3), " km2."),
    "- Home delivery scope: full Oslo/pilot-scope home-delivery routes where all classified stop proxies are inside the central-7 / 3 km catchment.",
    "- CCNY scope: routes where all classified CCNY pickup stops are in the central 7 pickup points.",
    "",
    "## Data Sources",
    "",
    "- Home delivery uses the raw `Driver` variable, preserved in the harmonized table as `home_Driver` and carried to route level as `driver_id`.",
    "- CCNY source rows do not contain equivalent driver IDs. CCNY therefore uses the explicit project-information assumption that 2 drivers were used for the central-7 CCNY pilot group.",
    "",
    "## Calculation",
    "",
    "Define the weekly quantities first:",
    "",
    "- `D_w` = distinct driver-week units in week `w`. For home delivery this is the count of distinct `driver_id` values observed in that week. For CCNY this is fixed at 2 by assumption.",
    "- `N_w` = completed deliveries in week `w`.",
    "",
    "The headline rate is a pooled rate across the whole observed period:",
    "",
    "`pooled driver involvement per delivery = sum(D_w) / sum(N_w)`",
    "",
    "For stakeholder reporting, this is multiplied by 100:",
    "",
    "`pooled driver-week units per 100 deliveries = 100 * sum(D_w) / sum(N_w)`",
    "",
    "For home delivery, `sum(D_w)` is the sum of each week's distinct driver count. For CCNY, `sum(D_w)` is `2 * observed CCNY weeks` because the CCNY driver IDs are unavailable and the central-7 group is assumed to have used 2 drivers.",
    "",
    "The weekly-rate checks use each week's ratio separately:",
    "",
    "`weekly driver involvement rate = D_w / N_w`",
    "",
    "Those weekly rates are reported as mean, median, and distribution diagnostics. They should not be summed directly: `sum(D_w / N_w)` is not an interpretable headline metric because it adds ratios with no delivery-volume weighting.",
    "",
    "A separate whole-pilot context metric is also reported:",
    "",
    "`full-period distinct driver units per delivery = distinct drivers observed at least once in the whole period / total completed deliveries`",
    "",
    "This answers a narrower question: how many unique drivers appeared at least once during the whole pilot period, normalized by delivery volume. It ignores whether the same driver appeared in many weeks, so it is not the headline driver-involvement metric.",
    "",
    "## Results",
    "",
    paste0("- Home delivery: ", home$total_driver_week_units, " distinct driver-week units across ", home$observed_weeks, " observed weeks and ", home$total_completed_deliveries, " completed deliveries."),
    paste0("- CCNY: ", ccny$total_assumed_driver_week_units, " assumed driver-week units across ", ccny$observed_weeks, " observed weeks and ", ccny$total_completed_deliveries, " completed deliveries."),
    paste0("- Home delivery averaged ", round(home_comparison$mean_weekly_deliveries, 1), " deliveries/week and ", round(home_comparison$mean_weekly_driver_units, 1), " distinct drivers/week."),
    paste0("- CCNY averaged ", round(ccny_comparison$mean_weekly_deliveries, 1), " deliveries/week and ", round(ccny_comparison$mean_weekly_driver_units, 1), " assumed drivers/week."),
    paste0("- Home delivery averaged ", round(home_comparison$average_deliveries_per_driver_week, 2), " deliveries per involved driver-week."),
    paste0("- CCNY averaged ", round(ccny_comparison$average_deliveries_per_driver_week, 2), " deliveries per assumed driver-week."),
    paste0("- Home delivery full-period distinct drivers: ", home_comparison$full_period_distinct_driver_units, " drivers, or ", home_full_period_per_100, " distinct drivers per 100 completed deliveries."),
    paste0("- CCNY full-period assumed distinct drivers: ", ccny_comparison$full_period_distinct_driver_units, " drivers, or ", ccny_full_period_per_100, " assumed distinct drivers per 100 completed deliveries."),
    paste0("- Home delivery involvement per completed delivery: ", home_per_delivery, " distinct driver-week units."),
    paste0("- CCNY involvement per completed delivery: ", ccny_per_delivery, " assumed driver-week units."),
    paste0("- Home delivery is ", driver_ratio, " times higher than CCNY on this normalized driver-involvement metric."),
    "",
    "## Recommended Reporting Unit",
    "",
    "The per-delivery values are mathematically correct but hard to read because they are small decimals. For stakeholder reporting, use distinct driver-week units per 100 completed deliveries.",
    "",
    paste0("- Home delivery: ", home_per_100, " distinct driver-week units per 100 completed deliveries."),
    paste0("- CCNY: ", ccny_per_100, " assumed driver-week units per 100 completed deliveries."),
    "",
    "This is easier to explain than saying `0.1545` or `0.028642` driver units per one delivery. It also keeps the denominator explicit and comparable across the two delivery modes.",
    "",
    "Suggested wording: In the observed central-7 area, home delivery involved about 15.45 distinct driver-week units per 100 deliveries, compared with 2.86 assumed CCNY driver-week units per 100 deliveries. This indicates much higher driver fragmentation for home delivery in this area, not necessarily higher full-time staffing need.",
    "",
    "## Why The 100-Delivery Example Looks High",
    "",
    "For home delivery, 15.45 driver-week units per 100 deliveries is high because the observed data has many distinct drivers touching the area, not because each driver worked full time in the area.",
    "",
    paste0("- Home delivery observed distribution of distinct drivers/week: min ", home_driver_units_dist$min, ", p25 ", home_driver_units_dist$p25, ", median ", home_driver_units_dist$median, ", p75 ", home_driver_units_dist$p75, ", max ", home_driver_units_dist$max, "."),
    paste0("- Home delivery median weekly driver units per 100 deliveries: ", round(home_per_100_dist$median, 3), "."),
    paste0("- CCNY weekly driver units are fixed at 2 by assumption; median weekly driver units per 100 deliveries is ", round(ccny_per_100_dist$median, 3), "."),
    "- The CCNY per-100 value is above 2 because the observed CCNY central-7 volume averaged below 100 deliveries/week.",
    "",
    "## Example: 100 Weekly Deliveries",
    "",
    "If the central-7 area has 100 completed deliveries in a week and the observed pilot ratios are used as a simple normalization:",
    "",
    paste0("- Home delivery: `100 * ", home_per_delivery, " = ", home_per_100, "` distinct driver-week units."),
    paste0("- CCNY: `100 * ", ccny_per_delivery, " = ", ccny_per_100, "` assumed driver-week units."),
    "",
    "This should be read as driver involvement intensity, not a claim that fractional drivers can literally be scheduled or that the same value is valid outside the observed pilot operating pattern.",
    "",
    "## Guardrails",
    "",
    "- This is exploratory and not a final staffing model.",
    "- Home delivery is source-observed through `home_Driver`; CCNY is assumption-based.",
    "- The metric does not estimate driver hours, payroll FTE, concurrent vehicles, or wall-clock completion time.",
    "- Do not describe this as drivers required or FTE needed.",
    "- The result should not be used as a final net-impact claim.",
    "",
    "## Source Outputs",
    "",
    "- `outputs/08_exploratory_analysis/delivery_time/tables/home_delivery_driver_units_by_week_central7_3km.csv`",
    "- `outputs/08_exploratory_analysis/delivery_time/tables/home_delivery_driver_units_summary_central7_3km.csv`",
    "- `outputs/08_exploratory_analysis/delivery_time/tables/ccny_assumed_driver_units_by_week_central7.csv`",
    "- `outputs/08_exploratory_analysis/delivery_time/tables/ccny_assumed_driver_units_summary_central7.csv`",
    "- `outputs/08_exploratory_analysis/delivery_time/tables/driver_units_involvement_comparison_central7.csv`",
    "- `outputs/08_exploratory_analysis/delivery_time/tables/driver_units_weekly_distribution_central7.csv`"
  )
}

build_delivery_company_time_comparison_central7_notes <- function(comparison_summary) {
  home_row <- comparison_summary[comparison_summary$delivery_mode == "home_delivery", , drop = FALSE][1, , drop = FALSE]
  ccny_row <- comparison_summary[comparison_summary$delivery_mode == "ccny", , drop = FALSE][1, , drop = FALSE]
  c(
    "# Delivery-Company Time Comparison: Central-7 Scope",
    "",
    "## Purpose",
    "",
    "This exploratory comparison adds CCNY delivery-company route time to the existing home-delivery central-7 time estimate. Customer pickup travel time, customer waiting time, and customer time burden are not included.",
    "",
    "## Why RouteStart And RouteEnd Are Used For CCNY",
    "",
    "`ccny_RouteStart` and `ccny_RouteEnd` are route-level CCNY timestamps repeated on the CCNY stop rows. The diagnostic groups rows to the operational route key, uses the earliest RouteStart and latest RouteEnd, and calculates elapsed minutes as `ccny_RouteEnd - ccny_RouteStart`.",
    "",
    "The first-pass checks flag missing starts/ends, multiple starts/ends, nonpositive elapsed time, and elapsed time over 12 hours. In the primary central-7 comparison, only valid positive RouteStart-to-RouteEnd pairs are used.",
    "",
    "## Comparison Scope",
    "",
    "The primary CCNY scope is central-7 only: routes where all CCNY pickup stops are in the central 7 pickup-point group. This matches the area logic used for the home-delivery central-7 / 3 km benchmark more closely than using all CCNY routes.",
    "",
    "The operational-efficiency route table remains the authoritative route denominator. The CCNY RouteStart/RouteEnd diagnostic is joined onto that route table before summarising.",
    "",
    "## How The Metrics Differ",
    "",
    "Home delivery uses strict Pickup-to-Return elapsed time from the home-delivery timestamp diagnostic, and only a subset of area routes passes that strict time screen.",
    "",
    "CCNY uses RouteStart-to-RouteEnd elapsed time for central-7 operational routes. This is also delivery-company elapsed route-window time, but it comes from CCNY route-level fields rather than home-delivery stop-type evidence.",
    "",
    "Both rows should be read as delivery-company time. Neither row includes customer pickup travel time or customer waiting time.",
    "",
    "## Measurement Unit",
    "",
    "The headline unit is `vehicle minutes / completed delivery`. The formula is `total_delivery_company_vehicle_minutes / completed_deliveries_with_delivery_company_time`.",
    "",
    paste0("The denominator is completed deliveries, not square kilometres. The central-7 / 3 km area is the comparison context. For home delivery, the estimate is inside the full ", round(home_row$area_context_km2, 3), " km2 central-7 / 3 km area. For CCNY, the estimate uses central-7 route scope aligned to that same comparison context."),
    "",
    "This metric is not minutes per km2. A per-km2 time metric would need a separate column, for example `delivery_company_vehicle_minutes_per_km2`.",
    "",
    "## Results",
    "",
    paste0("- Home delivery: ", home_row$routes_with_delivery_company_time, " timed routes, ", home_row$completed_deliveries_with_delivery_company_time, " timed deliveries, ", round(home_row$aggregate_minutes_per_completed_delivery, 2), " delivery-company minutes per completed delivery."),
    paste0("- CCNY central-7: ", ccny_row$routes_with_delivery_company_time, " timed routes, ", ccny_row$completed_deliveries_with_delivery_company_time, " timed deliveries, ", round(ccny_row$aggregate_minutes_per_completed_delivery, 2), " delivery-company minutes per completed delivery."),
    paste0("- Home-delivery time coverage: ", round(100 * home_row$time_route_coverage_share, 1), "% of selected area route records."),
    paste0("- CCNY time coverage: ", round(100 * ccny_row$time_route_coverage_share, 1), "% of selected central-7 route records."),
    "",
    "## Guardrails",
    "",
    "- This is exploratory.",
    "- This is delivery-company time only.",
    "- Customer time is excluded.",
    "- No emissions or final net-impact claims are made.",
    "- Public outputs avoid customer addresses, phone numbers, exact coordinates, latitude, and longitude."
  )
}

build_delivery_company_minutes_per_delivery_central7_figure <- function(comparison_summary, path) {
  plot_data <- comparison_summary
  plot_data$delivery_mode_label <- ifelse(plot_data$delivery_mode == "ccny", "CCNY central-7", "Home delivery\ncentral-7 / 3 km")
  p <- ggplot2::ggplot(
    plot_data,
    ggplot2::aes(x = delivery_mode_label, y = aggregate_minutes_per_completed_delivery, fill = delivery_mode_label)
  ) +
    ggplot2::geom_col(width = 0.58) +
    ggplot2::geom_text(
      ggplot2::aes(label = round(aggregate_minutes_per_completed_delivery, 1)),
      vjust = -0.35,
      size = 3.7
    ) +
    ggplot2::scale_fill_manual(values = c(`CCNY central-7` = "#4f8f6b", `Home delivery\ncentral-7 / 3 km` = "#3b6f8f")) +
    ggplot2::labs(
      title = "Delivery-Company Minutes Per Completed Delivery",
      subtitle = "Central-7 scope; customer time excluded.",
      x = NULL,
      y = "Vehicle minutes per completed delivery, not per km2"
    ) +
    ggplot2::theme_minimal(base_size = 11) +
    ggplot2::theme(legend.position = "none", panel.grid.major.x = ggplot2::element_blank())

  ggplot2::ggsave(path, p, width = 7, height = 5, dpi = 160)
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
      "driver_id",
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
    "driver_id",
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

build_home_delivery_driver_units_by_area <- function(area_detail, area_summary) {
  if (!"driver_id" %in% names(area_detail)) {
    stop("Central-7 area route detail is missing driver_id.", call. = FALSE)
  }

  driver_detail <- expand_route_driver_ids(area_detail)
  weekly <- build_home_delivery_driver_units_weekly(driver_detail, area_detail)
  summary <- build_home_delivery_driver_units_summary(weekly, driver_detail, area_detail, area_summary)

  list(
    weekly = weekly,
    summary = summary
  )
}

expand_route_driver_ids <- function(area_detail) {
  rows <- lapply(seq_len(nrow(area_detail)), function(i) {
    driver_ids <- split_driver_ids(area_detail$driver_id[[i]])
    if (length(driver_ids) == 0) {
      driver_ids <- NA_character_
    }

    data.frame(
      route_key = area_detail$route_key[[i]],
      route_date = area_detail$route_date[[i]],
      completed_deliveries = area_detail$operational_completed_delivery_rows[[i]],
      driver_id = driver_ids,
      stringsAsFactors = FALSE
    )
  })

  dplyr::bind_rows(rows)
}

split_driver_ids <- function(driver_id) {
  if (is.null(driver_id) || length(driver_id) == 0 || is.na(driver_id) || driver_id == "") {
    return(character())
  }
  values <- strsplit(as.character(driver_id), " | ", fixed = TRUE)[[1]]
  values <- trimws(values)
  unique(values[!is.na(values) & values != ""])
}

build_home_delivery_driver_units_weekly <- function(driver_detail, area_detail) {
  route_weeks <- area_detail |>
    dplyr::mutate(
      route_date_parsed = as.Date(route_date),
      week = ifelse(
        is.na(route_date_parsed),
        NA_character_,
        paste0(format(route_date_parsed, "%G"), "-W", format(route_date_parsed, "%V"))
      )
    ) |>
    dplyr::transmute(
      week,
      route_key,
      completed_deliveries = operational_completed_delivery_rows
    )

  driver_weeks <- driver_detail |>
    dplyr::mutate(
      route_date_parsed = as.Date(route_date),
      week = ifelse(
        is.na(route_date_parsed),
        NA_character_,
        paste0(format(route_date_parsed, "%G"), "-W", format(route_date_parsed, "%V"))
      )
    ) |>
    dplyr::filter(!is.na(week), !is.na(driver_id), driver_id != "")

  route_summary <- route_weeks |>
    dplyr::filter(!is.na(week)) |>
    dplyr::group_by(week) |>
    dplyr::summarise(
      route_count = dplyr::n_distinct(route_key),
      completed_deliveries = sum(completed_deliveries, na.rm = TRUE),
      .groups = "drop"
    )

  driver_summary <- driver_weeks |>
    dplyr::group_by(week) |>
    dplyr::summarise(
      driver_units = dplyr::n_distinct(driver_id),
      .groups = "drop"
    )

  dplyr::left_join(route_summary, driver_summary, by = "week") |>
    dplyr::mutate(
      driver_units = ifelse(is.na(driver_units), 0L, driver_units),
      drivers_per_delivery = round(safe_divide(driver_units, completed_deliveries), 6),
      driver_units_per_100_deliveries = round(100 * safe_divide(driver_units, completed_deliveries), 6),
      deliveries_per_driver_week = round(safe_divide(completed_deliveries, driver_units), 6),
      driver_unit_definition = "distinct_home_Driver_ids_observed_in_week",
      interpretation_status = "exploratory_home_delivery_driver_unit_proxy"
    ) |>
    dplyr::arrange(week)
}

build_home_delivery_driver_units_summary <- function(weekly, driver_detail, area_detail, area_summary) {
  driver_detail_nonmissing <- driver_detail[
    !is.na(driver_detail$driver_id) & driver_detail$driver_id != "",
    ,
    drop = FALSE
  ]
  route_driver_counts <- driver_detail_nonmissing |>
    dplyr::group_by(route_key) |>
    dplyr::summarise(route_driver_ids = dplyr::n_distinct(driver_id), .groups = "drop")

  routes_missing_driver_id <- sum(is.na(area_detail$driver_id) | area_detail$driver_id == "")
  routes_with_multiple_driver_ids <- sum(route_driver_counts$route_driver_ids > 1, na.rm = TRUE)
  observed_weeks <- nrow(weekly)
  total_driver_week_units <- sum(weekly$driver_units, na.rm = TRUE)
  total_completed_deliveries <- sum(weekly$completed_deliveries, na.rm = TRUE)
  observed_driver_units_per_delivery <- safe_divide(total_driver_week_units, total_completed_deliveries)
  default_x_area_km2 <- if ("default_X_area_km2" %in% names(area_summary)) {
    area_summary$default_X_area_km2[[1]]
  } else {
    NA_real_
  }
  default_n_deliveries <- if ("default_D_completed_deliveries" %in% names(area_summary)) {
    area_summary$default_D_completed_deliveries[[1]]
  } else {
    total_completed_deliveries
  }

  data.frame(
    operational_scope = "full_oslo_pilot_scope",
    geography_track = "publishable_postcode_centroid_first_pass",
    pickup_point_group = "central_7_pickup_points",
    catchment_radius_m = 3000,
    route_inclusion_rule = "all_stops_inside_selected_catchment",
    driver_source_column = "home_Driver",
    driver_unit_definition = "distinct_home_Driver_ids_observed_in_week",
    observed_weeks = observed_weeks,
    route_count = nrow(area_detail),
    total_completed_deliveries = total_completed_deliveries,
    distinct_driver_ids_total = count_unique_nonmissing(driver_detail_nonmissing$driver_id),
    total_driver_week_units = total_driver_week_units,
    mean_weekly_driver_units = round(mean(weekly$driver_units, na.rm = TRUE), 6),
    median_weekly_driver_units = round(stats::median(weekly$driver_units, na.rm = TRUE), 6),
    observed_driver_units_per_delivery = round(observed_driver_units_per_delivery, 6),
    observed_driver_units_per_100_deliveries = round(100 * observed_driver_units_per_delivery, 6),
    average_deliveries_per_driver_week = round(safe_divide(total_completed_deliveries, total_driver_week_units), 6),
    default_N_completed_deliveries = default_n_deliveries,
    default_X_area_km2 = default_x_area_km2,
    default_delivery_density_per_km2 = round(safe_divide(default_n_deliveries, default_x_area_km2), 6),
    estimated_driver_units_for_default_N = round(default_n_deliveries * observed_driver_units_per_delivery, 6),
    routes_missing_driver_id = routes_missing_driver_id,
    routes_with_multiple_driver_ids = routes_with_multiple_driver_ids,
    route_driver_count_rule = "count_each_distinct_driver_id_on_a_route_if_multiple_ids_are_present",
    calculation_rule = "sum_weekly_distinct_driver_counts_divided_by_observed_weeks_not_full_period_distinct_drivers_divided_by_weeks",
    interpretation_status = "exploratory_home_delivery_driver_unit_proxy_not_confirmed_hr_headcount",
    stringsAsFactors = FALSE
  )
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
