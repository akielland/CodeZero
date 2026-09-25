inspect_raw_data <- function(raw_data, config = codezero_config()) {
  ensure_codezero_output_stage(config, "data_sources")
  ensure_codezero_output_stage(config, "raw_data_quality")
  source_data_dir <- codezero_output_stage_dir(config, "data_sources", "data")
  audit_dir <- codezero_output_stage_dir(config, "raw_data_quality", "audit")
  docs_dir <- codezero_output_stage_dir(config, "raw_data_quality", "docs")
  metadata_dir <- file.path(config$root, "data", "metadata")
  dir.create(metadata_dir, recursive = TRUE, showWarnings = FALSE)

  paths <- unlist(raw_data$source_paths %||% raw_source_paths(config), use.names = TRUE)
  source_profile <- data.frame(
    source = names(paths),
    path = unname(paths),
    exists = file.exists(paths),
    stringsAsFactors = FALSE
  )

  data_objects <- raw_data[setdiff(names(raw_data), "source_paths")]
  object_profile <- data.frame(
    object = names(data_objects),
    class = vapply(data_objects, function(x) paste(class(x), collapse = "/"), character(1)),
    rows = vapply(data_objects, nrow, integer(1)),
    columns = vapply(data_objects, ncol, integer(1)),
    stringsAsFactors = FALSE
  )

  column_profile <- build_column_profile(data_objects)
  row_grain_profile <- build_row_grain_profile(raw_data)
  join_key_overlap <- build_join_key_overlap(raw_data)
  date_coverage <- build_date_coverage(raw_data)
  route_distance_profile <- build_route_distance_profile(raw_data)
  key_category_profile <- build_key_category_profile(raw_data)
  ccny_structure_profile <- build_ccny_structure_profile(raw_data)
  missing_shipmentid_inspection <- build_missing_shipmentid_inspection(raw_data)
  shipmentid_policy_note <- build_shipmentid_policy_note(missing_shipmentid_inspection$summary)
  home_delivery_inspection <- build_home_delivery_inspection(raw_data)
  driver_observation_inspection <- build_driver_observation_inspection(raw_data)
  master_dataset_readiness <- build_master_dataset_readiness(
    row_grain_profile,
    join_key_overlap,
    route_distance_profile
  )

  write.csv(source_profile, file.path(source_data_dir, "raw_source_availability.csv"), row.names = FALSE)
  write.csv(object_profile, file.path(audit_dir, "raw_object_profile.csv"), row.names = FALSE)
  write.csv(column_profile, file.path(audit_dir, "raw_column_profile.csv"), row.names = FALSE)
  write.csv(row_grain_profile, file.path(audit_dir, "row_grain_profile.csv"), row.names = FALSE)
  write.csv(join_key_overlap, file.path(audit_dir, "join_key_overlap.csv"), row.names = FALSE)
  write.csv(date_coverage, file.path(audit_dir, "date_coverage.csv"), row.names = FALSE)
  write.csv(route_distance_profile, file.path(audit_dir, "route_distance_profile.csv"), row.names = FALSE)
  write.csv(key_category_profile, file.path(audit_dir, "key_category_profile.csv"), row.names = FALSE)
  write.csv(ccny_structure_profile, file.path(audit_dir, "ccny_structure_profile.csv"), row.names = FALSE)
  write.csv(missing_shipmentid_inspection$summary, file.path(audit_dir, "missing_shipmentid_summary.csv"), row.names = FALSE)
  write.csv(missing_shipmentid_inspection$audit, file.path(audit_dir, "missing_shipmentid_audit.csv"), row.names = FALSE)
  writeLines(shipmentid_policy_note, file.path(docs_dir, "shipmentid_identifier_policy.md"))
  write.csv(home_delivery_inspection$structure_profile, file.path(audit_dir, "home_delivery_structure_profile.csv"), row.names = FALSE)
  write.csv(home_delivery_inspection$repeated_orderid_profile, file.path(audit_dir, "home_delivery_repeated_orderid_profile.csv"), row.names = FALSE)
  write.csv(home_delivery_inspection$duplicate_key_check, file.path(audit_dir, "home_delivery_duplicate_key_check.csv"), row.names = FALSE)
  write.csv(home_delivery_inspection$route_distance_grain_check, file.path(audit_dir, "home_delivery_route_distance_grain_check.csv"), row.names = FALSE)
  write.csv(home_delivery_inspection$repeated_orderid_examples, file.path(audit_dir, "home_delivery_repeated_orderid_examples.csv"), row.names = FALSE)
  write.csv(home_delivery_inspection$missing_orderid_audit, file.path(audit_dir, "home_delivery_missing_orderid_audit.csv"), row.names = FALSE)
  write.csv(home_delivery_inspection$missing_orderid_route_match, file.path(audit_dir, "home_delivery_missing_orderid_route_match.csv"), row.names = FALSE)
  writeLines(home_delivery_inspection$cleaning_readiness, file.path(docs_dir, "home_delivery_cleaning_readiness.md"))
  write.csv(driver_observation_inspection$sheet_profile, file.path(audit_dir, "driver_observation_sheet_profile.csv"), row.names = FALSE)
  write.csv(driver_observation_inspection$date_audit, file.path(audit_dir, "driver_observation_date_audit.csv"), row.names = FALSE)
  write.csv(driver_observation_inspection$count_reconciliation, file.path(audit_dir, "driver_observation_count_reconciliation.csv"), row.names = FALSE)
  writeLines(driver_observation_inspection$readiness_note, file.path(docs_dir, "driver_observation_cleaning_readiness.md"))
  writeLines(master_dataset_readiness, file.path(docs_dir, "master_dataset_readiness.md"))

  write_metadata_tables(
    metadata_dir = metadata_dir,
    config = config,
    source_profile = source_profile,
    object_profile = object_profile,
    column_profile = column_profile,
    row_grain_profile = row_grain_profile,
    key_category_profile = key_category_profile
  )

  list(
    source_profile = source_profile,
    object_profile = object_profile,
    column_profile = column_profile,
    row_grain_profile = row_grain_profile,
    join_key_overlap = join_key_overlap,
    date_coverage = date_coverage,
    route_distance_profile = route_distance_profile,
    key_category_profile = key_category_profile,
    ccny_structure_profile = ccny_structure_profile,
    missing_shipmentid_summary = missing_shipmentid_inspection$summary,
    missing_shipmentid_audit = missing_shipmentid_inspection$audit,
    shipmentid_identifier_policy = shipmentid_policy_note,
    home_delivery_structure_profile = home_delivery_inspection$structure_profile,
    home_delivery_repeated_orderid_profile = home_delivery_inspection$repeated_orderid_profile,
    home_delivery_duplicate_key_check = home_delivery_inspection$duplicate_key_check,
    home_delivery_route_distance_grain_check = home_delivery_inspection$route_distance_grain_check,
    home_delivery_repeated_orderid_examples = home_delivery_inspection$repeated_orderid_examples,
    home_delivery_missing_orderid_audit = home_delivery_inspection$missing_orderid_audit,
    home_delivery_missing_orderid_route_match = home_delivery_inspection$missing_orderid_route_match,
    home_delivery_cleaning_readiness = home_delivery_inspection$cleaning_readiness,
    driver_observation_sheet_profile = driver_observation_inspection$sheet_profile,
    driver_observation_date_audit = driver_observation_inspection$date_audit,
    driver_observation_count_reconciliation = driver_observation_inspection$count_reconciliation,
    driver_observation_cleaning_readiness = driver_observation_inspection$readiness_note,
    master_dataset_readiness = master_dataset_readiness
  )
}

`%||%` <- function(x, y) {
  if (is.null(x)) y else x
}

write_metadata_tables <- function(metadata_dir,
                                  config,
                                  source_profile,
                                  object_profile,
                                  column_profile,
                                  row_grain_profile,
                                  key_category_profile) {
  active_file_manifest <- data.frame(
    source_type = "active_file",
    relative_path = file.path("data", "raw", config$expected_raw_files),
    status = "active",
    notes = "Expected active raw file.",
    stringsAsFactors = FALSE
  )

  active_dir_manifest <- data.frame(
    source_type = "active_directory",
    relative_path = file.path("data", "raw", config$expected_raw_dir_patterns),
    status = "active",
    notes = "Expected active raw directory pattern.",
    stringsAsFactors = FALSE
  )

  active_directory_files <- build_directory_file_manifest(config)

  excluded_manifest <- if (length(config$stored_excluded_raw_files) > 0) {
    data.frame(
      source_type = "stored_excluded_file",
      relative_path = file.path("data", "raw", config$stored_excluded_raw_files),
      status = "stored_excluded",
      notes = "Stored in raw data folder but excluded until provenance/relevance is confirmed.",
      stringsAsFactors = FALSE
    )
  } else {
    data.frame(
      source_type = character(),
      relative_path = character(),
      status = character(),
      notes = character(),
      stringsAsFactors = FALSE
    )
  }

  source_file_manifest <- dplyr::bind_rows(
    active_file_manifest,
    active_dir_manifest,
    active_directory_files,
    excluded_manifest
  )

  data_inventory <- object_profile
  data_inventory$notes <- "Loaded by load_raw_data()."

  variable_dictionary <- column_profile
  variable_dictionary$description <- ""
  variable_dictionary$cleaning_notes <- ""

  row_grain_dictionary <- row_grain_profile
  row_grain_dictionary$interpretation <- ""

  write.csv(source_file_manifest, file.path(metadata_dir, "source_file_manifest.csv"), row.names = FALSE)
  write.csv(data_inventory, file.path(metadata_dir, "data_inventory.csv"), row.names = FALSE)
  write.csv(variable_dictionary, file.path(metadata_dir, "variable_dictionary.csv"), row.names = FALSE)
  write.csv(row_grain_dictionary, file.path(metadata_dir, "row_grain_dictionary.csv"), row.names = FALSE)
  write.csv(key_category_profile, file.path(metadata_dir, "key_category_values.csv"), row.names = FALSE)
}

build_directory_file_manifest <- function(config) {
  rows <- lapply(config$expected_raw_dirs, function(dir_name) {
    dir_path <- file.path(config$raw_dir, dir_name)
    files <- list.files(dir_path, pattern = "\\.xlsx$", full.names = FALSE)
    files <- files[!grepl("^~\\$", files)]

    data.frame(
      source_type = "active_file_in_directory",
      relative_path = file.path("data", "raw", dir_name, files),
      status = "active",
      notes = paste0("File discovered inside active raw directory `", dir_name, "`."),
      stringsAsFactors = FALSE
    )
  })

  dplyr::bind_rows(rows)
}

build_column_profile <- function(data_objects) {
  rows <- lapply(names(data_objects), function(object_name) {
    x <- data_objects[[object_name]]
    data.frame(
      object = object_name,
      column = names(x),
      class = vapply(x, function(col) paste(class(col), collapse = "/"), character(1)),
      missing = vapply(x, function(col) sum(is.na(col)), integer(1)),
      missing_pct = round(vapply(x, function(col) mean(is.na(col)), numeric(1)) * 100, 1),
      distinct_values = vapply(x, function(col) dplyr::n_distinct(col, na.rm = TRUE), integer(1)),
      stringsAsFactors = FALSE
    )
  })

  dplyr::bind_rows(rows)
}

build_row_grain_profile <- function(raw_data) {
  dplyr::bind_rows(
    row_grain_one("ccny_orders", raw_data$ccny_orders, c("OrderId", "ShipmentId", "RouteSlug", "StopNumber")),
    row_grain_one("home_delivery", raw_data$home_delivery, c("OrderId", "ShipmentId", "RouteID", "RouteSlug", "StopNumber")),
    row_grain_one("route_orders", raw_data$route_orders, c("OrderId", "ShipmentId", "RouteID", "RouteSlug", "StopNumber")),
    row_grain_one("survey", raw_data$survey, c("Vrid")),
    row_grain_one("survey_order_linkage", raw_data$survey_order_linkage, c("Response ID", "OrderId", "Leveringspunkt")),
    row_grain_one("pickup_context", raw_data$pickup_context, c("site_id", "name")),
    row_grain_one("driver_observations", raw_data$driver_observations, c("source_sheet", "Loaksjon", "Dato"))
  )
}

row_grain_one <- function(object, data, keys) {
  existing_keys <- keys[keys %in% names(data)]
  rows <- data.frame(
    object = object,
    metric = c("rows", paste0("unique_", existing_keys)),
    value = c(nrow(data), vapply(existing_keys, function(key) dplyr::n_distinct(data[[key]], na.rm = TRUE), integer(1))),
    stringsAsFactors = FALSE
  )

  if (length(existing_keys) >= 2) {
    rows <- rbind(
      rows,
      data.frame(
        object = object,
        metric = paste0("unique_", paste(existing_keys[1:2], collapse = "_")),
        value = dplyr::n_distinct(data[existing_keys[1:2]], na.rm = TRUE),
        stringsAsFactors = FALSE
      )
    )
  }

  rows
}

build_join_key_overlap <- function(raw_data) {
  ccny <- raw_data$ccny_orders
  home <- raw_data$home_delivery
  route <- raw_data$route_orders

  base <- data.frame(
    comparison = c(
      "ccny OrderId in route_orders OrderId",
      "ccny RouteSlug in route_orders RouteSlug",
      "home_delivery OrderId in route_orders OrderId",
      "home_delivery RouteID in route_orders RouteID"
    ),
    source_unique_keys = c(
      dplyr::n_distinct(ccny$OrderId, na.rm = TRUE),
      dplyr::n_distinct(ccny$RouteSlug, na.rm = TRUE),
      dplyr::n_distinct(home$OrderId, na.rm = TRUE),
      dplyr::n_distinct(home$RouteID, na.rm = TRUE)
    ),
    matched_unique_keys = c(
      count_overlap(ccny$OrderId, route$OrderId),
      count_overlap(ccny$RouteSlug, route$RouteSlug),
      count_overlap(home$OrderId, route$OrderId),
      count_overlap(home$RouteID, route$RouteID)
    ),
    stringsAsFactors = FALSE
  )

  if (is.null(raw_data$survey_order_linkage)) {
    return(base)
  }
  linkage <- raw_data$survey_order_linkage
  complete <- as.character(linkage$Status) == "Complete"
  survey_ids <- as.character(raw_data$survey$Vrid)
  linkage_response_ids <- as.character(linkage[["Response ID"]][complete])
  linkage_order_ids <- as.character(linkage$OrderId[complete])

  dplyr::bind_rows(
    base,
    data.frame(
      comparison = c(
        "survey Vrid in complete survey-linkage Response ID",
        "complete survey-linkage OrderId in ccny OrderId"
      ),
      source_unique_keys = c(
        dplyr::n_distinct(survey_ids, na.rm = TRUE),
        dplyr::n_distinct(linkage_order_ids, na.rm = TRUE)
      ),
      matched_unique_keys = c(
        count_overlap(survey_ids, linkage_response_ids),
        count_overlap(linkage_order_ids, as.character(ccny$OrderId))
      ),
      stringsAsFactors = FALSE
    )
  )
}

count_overlap <- function(x, y) {
  x <- unique(x[!is.na(x)])
  y <- unique(y[!is.na(y)])
  sum(x %in% y)
}

build_date_coverage <- function(raw_data) {
  dplyr::bind_rows(
    date_one("ccny_orders", raw_data$ccny_orders, "Pickup", "datetime"),
    date_one("home_delivery", raw_data$home_delivery, "Date", "date"),
    date_one("route_orders", raw_data$route_orders, "Date", "date")
  )
}

date_one <- function(object, data, column, type) {
  if (!column %in% names(data)) {
    return(data.frame(
      object = object,
      column = column,
      non_missing = 0,
      parsed = 0,
      parse_failures = 0,
      min = NA_character_,
      max = NA_character_,
      stringsAsFactors = FALSE
    ))
  }

  values <- parse_date_values(data[[column]], type)
  non_missing <- sum(!is.na(data[[column]]))
  parsed <- sum(!is.na(values))

  data.frame(
    object = object,
    column = column,
    non_missing = non_missing,
    parsed = parsed,
    parse_failures = non_missing - parsed,
    min = if (parsed > 0) as.character(min(values, na.rm = TRUE)) else NA_character_,
    max = if (parsed > 0) as.character(max(values, na.rm = TRUE)) else NA_character_,
    stringsAsFactors = FALSE
  )
}

parse_date_values <- function(x, type) {
  if (inherits(x, "POSIXt")) {
    return(if (type == "datetime") x else as.Date(x))
  }
  if (inherits(x, "Date")) {
    return(if (type == "datetime") as.POSIXct(x, tz = "Europe/Oslo") else x)
  }
  if (is.numeric(x)) {
    parsed <- as.Date(x, origin = "1899-12-30")
    return(if (type == "datetime") as.POSIXct(parsed, tz = "Europe/Oslo") else parsed)
  }

  x_chr <- as.character(x)
  parsed <- safe_as_date(x_chr)
  missing <- is.na(parsed) & !is.na(x_chr)

  for (format in c("%m/%d/%Y", "%d/%m/%Y", "%d.%m.%Y", "%Y-%m-%d")) {
    if (!any(missing)) break
    parsed_candidate <- safe_as_date(x_chr[missing], format = format)
    parsed[missing] <- parsed_candidate
    missing <- is.na(parsed) & !is.na(x_chr)
  }

  if (type == "datetime") as.POSIXct(parsed, tz = "Europe/Oslo") else parsed
}

safe_as_date <- function(x, format = NULL) {
  tryCatch(
    suppressWarnings(as.Date(x, format = format)),
    error = function(e) rep(as.Date(NA), length(x))
  )
}

build_route_distance_profile <- function(raw_data) {
  dplyr::bind_rows(
    route_distance_one("home_delivery_by_RouteID", raw_data$home_delivery, "RouteID"),
    route_distance_one("home_delivery_by_RouteSlug", raw_data$home_delivery, "RouteSlug"),
    route_distance_one("route_orders_by_RouteID", raw_data$route_orders, "RouteID"),
    route_distance_one("route_orders_by_RouteSlug", raw_data$route_orders, "RouteSlug")
  )
}

route_distance_one <- function(label, data, route_key) {
  distance_col <- "RouteActualDistance (km)"
  if (!all(c(route_key, distance_col) %in% names(data))) {
    return(data.frame(
      profile = label,
      route_key = route_key,
      routes = NA_integer_,
      rows = nrow(data),
      routes_with_distance = NA_integer_,
      routes_with_multiple_distance_values = NA_integer_,
      note = "Route key or distance column missing.",
      stringsAsFactors = FALSE
    ))
  }

  grouped <- data |>
    dplyr::filter(!is.na(.data[[route_key]])) |>
    dplyr::group_by(.data[[route_key]]) |>
    dplyr::summarise(
      rows = dplyr::n(),
      has_distance = any(!is.na(.data[[distance_col]])),
      distinct_distance_values = dplyr::n_distinct(.data[[distance_col]], na.rm = TRUE),
      .groups = "drop"
    )

  data.frame(
    profile = label,
    route_key = route_key,
    routes = nrow(grouped),
    rows = nrow(data),
    routes_with_distance = sum(grouped$has_distance),
    routes_with_multiple_distance_values = sum(grouped$distinct_distance_values > 1),
    note = "RouteActualDistance is route-level; use after collapsing to one row per route key.",
    stringsAsFactors = FALSE
  )
}

build_key_category_profile <- function(raw_data) {
  dplyr::bind_rows(
    category_one("ccny_orders", raw_data$ccny_orders, "Status"),
    category_one("ccny_orders", raw_data$ccny_orders, "StopType"),
    category_one("home_delivery", raw_data$home_delivery, "Status"),
    category_one("home_delivery", raw_data$home_delivery, "StopType"),
    category_one("route_orders", raw_data$route_orders, "Status"),
    category_one("route_orders", raw_data$route_orders, "StopType"),
    category_one("route_orders", raw_data$route_orders, "Route tag (simple")
  )
}

build_ccny_structure_profile <- function(raw_data) {
  ccny <- raw_data$ccny_orders
  ccny$.is_summary_row <- is_summary_row(ccny)
  ccny$.is_blank_separator <- is_blank_separator_row(ccny)
  ccny$.is_order_row <- !ccny$.is_summary_row & !ccny$.is_blank_separator & !is.na(ccny$OrderId)

  by_sheet <- ccny |>
    dplyr::group_by(source_sheet) |>
    dplyr::summarise(
      rows = dplyr::n(),
      order_rows = sum(.is_order_row),
      summary_rows = sum(.is_summary_row),
      blank_separator_rows = sum(.is_blank_separator),
      missing_order_id = sum(is.na(OrderId)),
      missing_route_slug = sum(is.na(RouteSlug)),
      missing_pickup = sum(is.na(Pickup)),
      missing_status = sum(is.na(Status)),
      unique_route_slugs = dplyr::n_distinct(RouteSlug, na.rm = TRUE),
      inferred_route_blocks = sum(.is_summary_row),
      route_slugs_overlapping_route_orders = count_overlap(RouteSlug, raw_data$route_orders$RouteSlug),
      .groups = "drop"
    )

  by_sheet$source_week_num <- extract_week_num(by_sheet$source_sheet)
  by_sheet$source_year <- infer_year_from_week(by_sheet$source_week_num)
  by_sheet
}

build_driver_observation_inspection <- function(raw_data) {
  data <- raw_data$driver_observations
  data$.raw_row_number <- seq_len(nrow(data))
  data$.source_week_num <- extract_week_num(data$source_sheet)
  data$.expected_year <- infer_year_from_week(data$.source_week_num)
  parsed_dates <- parse_driver_observation_raw_date(data$Dato)
  data$.parsed_date <- parsed_dates$date
  data$.date_parse_status <- parsed_dates$status
  data$.orders_numeric <- suppressWarnings(as.numeric(data[["Antall ordrer"]]))
  data$.row_has_observation <- !is.na(data$.orders_numeric) & data$.orders_numeric > 0
  data$.date_year <- as.integer(format(data$.parsed_date, "%Y"))
  data$.date_week <- as.integer(format(data$.parsed_date, "%V"))
  data$.date_year_outside_expected <- !is.na(data$.date_year) &
    !is.na(data$.expected_year) &
    data$.date_year != data$.expected_year &
    !(data$.source_week_num == 1 & data$.date_year == 2025L)

  sheet_profile <- data |>
    dplyr::group_by(source_sheet) |>
    dplyr::summarise(
      source_week_num = dplyr::first(.source_week_num),
      expected_year = dplyr::first(.expected_year),
      rows = dplyr::n(),
      rows_with_location = sum(!is.na(Loaksjon) & trimws(Loaksjon) != ""),
      rows_with_orders = sum(.row_has_observation, na.rm = TRUE),
      located_rows_with_orders = sum(.row_has_observation & !is.na(Loaksjon) & trimws(Loaksjon) != "", na.rm = TRUE),
      raw_order_count_all_rows = sum(.orders_numeric, na.rm = TRUE),
      located_order_count = sum(.orders_numeric[!is.na(Loaksjon) & trimws(Loaksjon) != ""], na.rm = TRUE),
      possible_total_rows = sum(.row_has_observation & (is.na(Loaksjon) | trimws(Loaksjon) == ""), na.rm = TRUE),
      rows_with_parsed_date = sum(!is.na(.parsed_date)),
      date_parse_failures = sum(is.na(.parsed_date) & !is.na(Dato)),
      date_year_outside_expected = sum(.date_year_outside_expected, na.rm = TRUE),
      min_date = ifelse(any(!is.na(.parsed_date)), as.character(min(.parsed_date, na.rm = TRUE)), NA_character_),
      max_date = ifelse(any(!is.na(.parsed_date)), as.character(max(.parsed_date, na.rm = TRUE)), NA_character_),
      .groups = "drop"
    ) |>
    dplyr::arrange(source_week_num, source_sheet)

  date_audit <- data |>
    dplyr::filter(
      is.na(.parsed_date) & !is.na(Dato) |
        .date_year_outside_expected |
        (!is.na(.orders_numeric) & .orders_numeric > 0 & is.na(.parsed_date))
    ) |>
    dplyr::transmute(
      source_sheet,
      source_row_number,
      location = Loaksjon,
      raw_date = as.character(Dato),
      parsed_date = as.character(.parsed_date),
      date_parse_status = .date_parse_status,
      source_week_num = .source_week_num,
      expected_year = .expected_year,
      date_year = .date_year,
      date_year_outside_expected = .date_year_outside_expected,
      orders = .orders_numeric
    ) |>
    dplyr::arrange(source_sheet, source_row_number)

  count_reconciliation <- data |>
    dplyr::group_by(source_sheet) |>
    dplyr::summarise(
      rows = dplyr::n(),
      rows_with_positive_orders = sum(.row_has_observation, na.rm = TRUE),
      rows_with_positive_orders_and_location = sum(
        .row_has_observation & !is.na(Loaksjon) & trimws(Loaksjon) != "",
        na.rm = TRUE
      ),
      raw_order_count_all_rows = sum(.orders_numeric, na.rm = TRUE),
      located_order_count = sum(.orders_numeric[!is.na(Loaksjon) & trimws(Loaksjon) != ""], na.rm = TRUE),
      possible_total_order_count = sum(.orders_numeric[is.na(Loaksjon) | trimws(Loaksjon) == ""], na.rm = TRUE),
      rows_without_orders = sum(is.na(.orders_numeric) | .orders_numeric == 0, na.rm = TRUE),
      .groups = "drop"
    ) |>
    dplyr::arrange(extract_week_num(source_sheet), source_sheet)

  readiness_note <- build_driver_observation_readiness_note(
    sheet_profile,
    date_audit,
    count_reconciliation
  )

  list(
    sheet_profile = sheet_profile,
    date_audit = date_audit,
    count_reconciliation = count_reconciliation,
    readiness_note = readiness_note
  )
}

parse_driver_observation_raw_date <- function(x) {
  status <- rep(NA_character_, length(x))
  out <- rep(as.Date(NA), length(x))

  if (inherits(x, "POSIXt") || inherits(x, "Date")) {
    out <- as.Date(x)
    status[!is.na(out)] <- "parsed_native_date"
    status[is.na(out) & !is.na(x)] <- "unparsed_native_date"
    return(list(date = out, status = status))
  }

  if (is.numeric(x)) {
    out <- as.Date(x, origin = "1899-12-30")
    status[!is.na(out)] <- "parsed_excel_serial"
    status[is.na(out) & !is.na(x)] <- "unparsed_numeric"
    return(list(date = out, status = status))
  }

  x_chr <- trimws(as.character(x))
  x_chr[x_chr == ""] <- NA_character_
  numeric_like <- !is.na(x_chr) & grepl("^[0-9]+(\\.[0-9]+)?$", x_chr)
  out[numeric_like] <- as.Date(suppressWarnings(as.numeric(x_chr[numeric_like])), origin = "1899-12-30")
  status[numeric_like & !is.na(out)] <- "parsed_excel_serial_text"

  remaining <- !is.na(x_chr) & is.na(out)
  for (format in c("%Y-%m-%d", "%d.%m.%Y", "%m/%d/%Y", "%d/%m/%Y")) {
    if (!any(remaining)) break
    idx <- which(remaining)
    candidate <- suppressWarnings(as.Date(x_chr[idx], format = format))
    parsed <- !is.na(candidate)
    out[idx[parsed]] <- candidate[parsed]
    status[idx[parsed]] <- paste0("parsed_text_", format)
    remaining <- !is.na(x_chr) & is.na(out)
  }

  status[is.na(status) & !is.na(x_chr)] <- "unparsed_text"
  list(date = out, status = status)
}

build_driver_observation_readiness_note <- function(sheet_profile, date_audit, count_reconciliation) {
  total_orders <- sum(count_reconciliation$located_order_count, na.rm = TRUE)
  active_sheets <- sum(count_reconciliation$located_order_count > 0, na.rm = TRUE)
  date_issues <- nrow(date_audit)

  c(
    "# Driver Observation Cleaning Readiness",
    "",
    "## Source Shape",
    "",
    paste0("- Weekly sheets with positive order counts: ", active_sheets, "."),
    paste0("- Located observed order count before cleaning: ", total_orders, "."),
    paste0("- Rows requiring date attention: ", date_issues, "."),
    "",
    "## Cleaning Rules To Apply",
    "",
    "- Preserve `source_sheet` and `source_row_number` as provenance.",
    "- Standardize spelling variants of the cancellation column into `cancelled`.",
    "- Parse native Excel dates and Excel serial-number dates.",
    "- Exclude closed/no-observation rows where the order count is missing or zero.",
    "- Exclude location-missing total rows from analysis summaries to avoid double-counting.",
    "- Keep rows with positive observed order counts even when some mode counts are missing; missing mode counts are treated as zero in summaries.",
    "",
    "## VDS Status",
    "",
    "This source is ready for source-specific cleaning, but date anomalies remain visible in `driver_observation_date_audit.csv`."
  )
}

is_summary_row <- function(data) {
  !is.na(data$ShipmentId) & as.character(data$ShipmentId) == "SUMMARY"
}

is_blank_separator_row <- function(data) {
  key_cols <- intersect(
    c("ShipmentId", "OrderId", "RouteName", "RouteSlug", "StopNumber", "Pickup", "Status"),
    names(data)
  )
  rowSums(!is.na(data[key_cols])) == 0
}

extract_week_num <- function(source_sheet) {
  as.integer(sub(".*?(\\d+).*", "\\1", source_sheet))
}

infer_year_from_week <- function(week_num) {
  ifelse(week_num >= 42, 2025L, 2026L)
}

category_one <- function(object, data, column) {
  if (!column %in% names(data)) {
    return(data.frame(object = object, column = column, value = NA_character_, n = NA_integer_))
  }

  tab <- sort(table(data[[column]], useNA = "ifany"), decreasing = TRUE)
  data.frame(
    object = object,
    column = column,
    value = names(tab),
    n = as.integer(tab),
    stringsAsFactors = FALSE
  )
}

build_missing_shipmentid_inspection <- function(raw_data) {
  audit <- dplyr::bind_rows(
    missing_shipmentid_audit_one("ccny_orders", raw_data$ccny_orders),
    missing_shipmentid_audit_one("home_delivery", raw_data$home_delivery),
    missing_shipmentid_audit_one("route_orders", raw_data$route_orders)
  )

  summary <- audit |>
    dplyr::group_by(dataset, missing_shipmentid_class, StopType, Status) |>
    dplyr::summarise(
      rows = dplyr::n(),
      rows_with_orderid = sum(!is.na(OrderId)),
      rows_with_routeid = sum(!is.na(RouteID)),
      rows_with_routeslug = sum(!is.na(RouteSlug)),
      rows_with_route_distance = sum(has_route_actual_distance),
      ccny_like_rows = sum(is_ccny_like_route_tag, na.rm = TRUE),
      route_distance_context_candidates = sum(route_distance_context_candidate, na.rm = TRUE),
      .groups = "drop"
    ) |>
    dplyr::arrange(dataset, dplyr::desc(rows))

  list(summary = summary, audit = audit)
}

missing_shipmentid_audit_one <- function(dataset, data) {
  if (!"ShipmentId" %in% names(data)) {
    return(data.frame())
  }

  data$.raw_row_number <- seq_len(nrow(data))
  missing <- data[is.na(data$ShipmentId), , drop = FALSE]
  if (nrow(missing) == 0) {
    return(data.frame())
  }

  route_tag <- first_existing_column(missing, c("RouteTag", "Route tag (simple"))
  route_actual_distance <- first_existing_column(missing, c("RouteActualDistance (km)"))
  source_sheet <- first_existing_column(missing, c("source_sheet"))
  source_file <- first_existing_column(missing, c("source_file"))
  source_row <- first_existing_column(missing, c(".source_row"))
  order_id <- first_existing_column(missing, c("OrderId"))
  route_id <- first_existing_column(missing, c("RouteID"))
  route_slug <- first_existing_column(missing, c("RouteSlug"))
  stop_type <- first_existing_column(missing, c("StopType"))
  status <- first_existing_column(missing, c("Status"))
  date_value <- first_existing_column(missing, c("Date", "Pickup"))

  is_ccny_like <- grepl(
    "ClickAndCollect|CollectionPoint|Handling:CCNY|ServiceType:CCNY|^CCNY$",
    route_tag
  )
  is_ccny_like[is.na(is_ccny_like)] <- FALSE

  has_route_actual_distance <- !is.na(suppressWarnings(as.numeric(route_actual_distance)))
  route_distance_context_candidate <- (!is.na(route_id) | !is.na(route_slug)) & has_route_actual_distance

  missing_shipmentid_class <- dplyr::case_when(
    dataset == "ccny_orders" &
      is.na(route_slug) &
      is.na(date_value) &
      is.na(status) ~ "malformed_or_non_shipment_ccny_row",
    is_ccny_like ~ "ccny_like_route_context",
    route_distance_context_candidate ~ "route_context_without_shipmentid",
    TRUE ~ "missing_shipmentid_unclassified"
  )

  data.frame(
    analysis_record_id = paste(dataset, missing$.raw_row_number, sep = ":"),
    dataset = dataset,
    raw_row_number = missing$.raw_row_number,
    source_sheet = as.character(source_sheet),
    source_file = as.character(source_file),
    source_row = suppressWarnings(as.integer(source_row)),
    missing_shipmentid_class = missing_shipmentid_class,
    route_distance_context_candidate = route_distance_context_candidate,
    is_ccny_like_route_tag = is_ccny_like,
    OrderId = as.character(order_id),
    ShipmentId = as.character(missing$ShipmentId),
    RouteID = suppressWarnings(as.numeric(route_id)),
    RouteSlug = as.character(route_slug),
    StopType = as.character(stop_type),
    Status = as.character(status),
    date_or_pickup = as.character(date_value),
    RouteTag = as.character(route_tag),
    route_actual_distance_km = suppressWarnings(as.numeric(route_actual_distance)),
    has_route_actual_distance = has_route_actual_distance,
    policy_note = "Trace-only audit row. Do not impute this as a source ShipmentId.",
    stringsAsFactors = FALSE
  )
}

first_existing_column <- function(data, candidates) {
  existing <- candidates[candidates %in% names(data)]
  if (length(existing) == 0) {
    return(rep(NA, nrow(data)))
  }
  data[[existing[1]]]
}

build_shipmentid_policy_note <- function(missing_shipmentid_summary) {
  dataset_rows <- function(dataset) {
    sum(missing_shipmentid_summary$rows[missing_shipmentid_summary$dataset == dataset], na.rm = TRUE)
  }
  dataset_context <- function(dataset) {
    sum(
      missing_shipmentid_summary$route_distance_context_candidates[
        missing_shipmentid_summary$dataset == dataset
      ],
      na.rm = TRUE
    )
  }

  c(
    "# ShipmentId Identifier Policy",
    "",
    "## Decision",
    "",
    "- Use `ShipmentId` as the primary identifier for shipment-level comparison tables.",
    "- Do not create fake or imputed values in the source `ShipmentId` column.",
    "- Exclude rows with missing `ShipmentId` from future shipment-level comparison tables.",
    "- Preserve rows with missing `ShipmentId` in audit and route-context outputs.",
    "- Use `analysis_record_id` only as a technical trace identifier for audit/context rows.",
    "",
    "## Current Missing-ShipmentId Evidence",
    "",
    paste0("- `ccny_orders` missing `ShipmentId` rows: ", dataset_rows("ccny_orders")),
    paste0("- `home_delivery` missing `ShipmentId` rows: ", dataset_rows("home_delivery")),
    paste0("- `route_orders` missing `ShipmentId` rows: ", dataset_rows("route_orders")),
    paste0("- `home_delivery` missing-`ShipmentId` route-context candidates: ", dataset_context("home_delivery")),
    paste0("- `route_orders` missing-`ShipmentId` route-context candidates: ", dataset_context("route_orders")),
    "",
    "## Implementation Meaning",
    "",
    "- Shipment-level canonical tables should require non-missing `ShipmentId`.",
    "- Route-context tables may keep missing-`ShipmentId` rows when `RouteID`, `RouteSlug`, or route distance are informative.",
    "- `OrderId` remains a customer-order identifier and should be retained for aggregation and sensitivity analyses.",
    "- `RouteActualDistance (km)` remains route-level information and must not be summed over shipment rows."
  )
}

build_home_delivery_inspection <- function(raw_data) {
  home <- raw_data$home_delivery
  delivery_rows <- home[!is.na(home$StopType) & home$StopType == "Delivery", , drop = FALSE]
  completed_delivery_rows <- delivery_rows[!is.na(delivery_rows$Status) & delivery_rows$Status == "Completed", , drop = FALSE]

  structure_profile <- dplyr::bind_rows(
    home_delivery_scope_profile(home, "all_source_rows"),
    home_delivery_scope_profile(delivery_rows, "delivery_rows_only"),
    home_delivery_scope_profile(completed_delivery_rows, "completed_delivery_rows_only"),
    home_delivery_stop_type_profile(home)
  )

  repeated_orderid_profile <- home_delivery_orderid_profile(home)
  duplicate_key_check <- home_delivery_duplicate_key_check(home)
  route_distance_grain_check <- home_delivery_route_distance_grain_check(home)
  repeated_orderid_examples <- home_delivery_repeated_orderid_examples(home, repeated_orderid_profile)
  missing_orderid_audit <- home_delivery_missing_orderid_audit(home)
  missing_orderid_route_match <- home_delivery_missing_orderid_route_match(
    missing_orderid_audit,
    raw_data$ccny_orders,
    raw_data$route_orders
  )
  cleaning_readiness <- home_delivery_cleaning_readiness_note(
    structure_profile,
    duplicate_key_check,
    route_distance_grain_check,
    repeated_orderid_profile,
    missing_orderid_audit,
    missing_orderid_route_match
  )

  list(
    structure_profile = structure_profile,
    repeated_orderid_profile = repeated_orderid_profile,
    duplicate_key_check = duplicate_key_check,
    route_distance_grain_check = route_distance_grain_check,
    repeated_orderid_examples = repeated_orderid_examples,
    missing_orderid_audit = missing_orderid_audit,
    missing_orderid_route_match = missing_orderid_route_match,
    cleaning_readiness = cleaning_readiness
  )
}

home_delivery_scope_profile <- function(data, scope) {
  data.frame(
    scope = scope,
    metric = c(
      "rows",
      "rows_with_missing_orderid",
      "unique_orderid",
      "repeated_orderid_values",
      "rows_belonging_to_repeated_orderids",
      "unique_shipmentid",
      "repeated_shipmentid_values",
      "rows_belonging_to_repeated_shipmentids",
      "unique_routeid",
      "repeated_routeid_values",
      "rows_belonging_to_repeated_routeids",
      "unique_status",
      "unique_source_file"
    ),
    value = c(
      nrow(data),
      sum(is.na(data$OrderId)),
      dplyr::n_distinct(data$OrderId, na.rm = TRUE),
      repeated_value_count(data$OrderId),
      rows_in_repeated_values(data$OrderId),
      dplyr::n_distinct(data$ShipmentId, na.rm = TRUE),
      repeated_value_count(data$ShipmentId),
      rows_in_repeated_values(data$ShipmentId),
      dplyr::n_distinct(data$RouteID, na.rm = TRUE),
      repeated_value_count(data$RouteID),
      rows_in_repeated_values(data$RouteID),
      dplyr::n_distinct(data$Status, na.rm = TRUE),
      dplyr::n_distinct(data$source_file, na.rm = TRUE)
    ),
    note = home_delivery_scope_note(scope),
    stringsAsFactors = FALSE
  )
}

home_delivery_scope_note <- function(scope) {
  notes <- c(
    all_source_rows = "All rows in the home-delivery source, including Delivery, Pickup, Return, Break, and Charging stops.",
    delivery_rows_only = "Rows where StopType == 'Delivery'. This is the broad delivery-row population.",
    completed_delivery_rows_only = "Rows where StopType == 'Delivery' and Status == 'Completed'. This is the likely first comparison population."
  )
  unname(notes[scope])
}

home_delivery_stop_type_profile <- function(data) {
  stop_types <- sort(table(data$StopType, useNA = "ifany"), decreasing = TRUE)
  data.frame(
    scope = "all_source_rows",
    metric = paste0("stop_type_rows__", names(stop_types)),
    value = as.integer(stop_types),
    note = "StopType distribution. Non-delivery rows are operational context, not customer delivery rows.",
    stringsAsFactors = FALSE
  )
}

repeated_value_count <- function(x) {
  tab <- table(x[!is.na(x)])
  sum(tab > 1)
}

rows_in_repeated_values <- function(x) {
  tab <- table(x[!is.na(x)])
  sum(tab[tab > 1])
}

home_delivery_orderid_profile <- function(home) {
  home |>
    dplyr::filter(!is.na(OrderId)) |>
    dplyr::group_by(OrderId) |>
    dplyr::summarise(
      rows = dplyr::n(),
      delivery_rows = sum(!is.na(StopType) & StopType == "Delivery"),
      completed_delivery_rows = sum(!is.na(StopType) & StopType == "Delivery" & !is.na(Status) & Status == "Completed"),
      distinct_shipmentid = dplyr::n_distinct(ShipmentId, na.rm = TRUE),
      distinct_routeid = dplyr::n_distinct(RouteID, na.rm = TRUE),
      distinct_date = dplyr::n_distinct(Date, na.rm = TRUE),
      distinct_status = dplyr::n_distinct(Status, na.rm = TRUE),
      distinct_source_file = dplyr::n_distinct(source_file, na.rm = TRUE),
      statuses = paste(sort(unique(Status[!is.na(Status)])), collapse = " | "),
      stop_types = paste(sort(unique(StopType[!is.na(StopType)])), collapse = " | "),
      first_date = if (all(is.na(Date))) NA_character_ else as.character(min(as.Date(Date), na.rm = TRUE)),
      last_date = if (all(is.na(Date))) NA_character_ else as.character(max(as.Date(Date), na.rm = TRUE)),
      .groups = "drop"
    ) |>
    dplyr::mutate(
      is_repeated_orderid = rows > 1,
      repeat_pattern = dplyr::case_when(
        rows == 1 ~ "single_row",
        distinct_shipmentid > 1 & distinct_routeid > 1 & distinct_date > 1 ~ "multiple_shipments_routes_dates",
        distinct_shipmentid > 1 & distinct_routeid > 1 ~ "multiple_shipments_routes",
        distinct_shipmentid > 1 ~ "multiple_shipments",
        distinct_routeid > 1 ~ "multiple_routes_or_attempts",
        distinct_status > 1 ~ "multiple_statuses",
        TRUE ~ "repeated_same_main_keys"
      )
    ) |>
    dplyr::arrange(dplyr::desc(rows), dplyr::desc(distinct_shipmentid), dplyr::desc(distinct_routeid), OrderId)
}

home_delivery_duplicate_key_check <- function(home) {
  key_cols <- c("OrderId", "ShipmentId", "RouteID", "StopNumber", "StopType", "Status", "Date")
  grouped <- home |>
    dplyr::group_by(dplyr::across(dplyr::all_of(key_cols))) |>
    dplyr::summarise(rows = dplyr::n(), .groups = "drop") |>
    dplyr::filter(rows > 1) |>
    dplyr::arrange(dplyr::desc(rows))

  duplicate_rows <- sum(grouped$rows)
  summary <- data.frame(
    row_type = "summary",
    exact_duplicate_key_groups = nrow(grouped),
    exact_duplicate_key_rows = duplicate_rows,
    note = "Conservative duplicate key: OrderId + ShipmentId + RouteID + StopNumber + StopType + Status + Date.",
    stringsAsFactors = FALSE
  )

  if (nrow(grouped) == 0) {
    return(summary)
  }

  grouped$row_type <- "duplicate_key"
  grouped$exact_duplicate_key_groups <- NA_integer_
  grouped$exact_duplicate_key_rows <- grouped$rows
  grouped$note <- "Rows sharing the conservative duplicate key."
  dplyr::bind_rows(summary, grouped[, c("row_type", "exact_duplicate_key_groups", "exact_duplicate_key_rows", "note", key_cols)])
}

home_delivery_route_distance_grain_check <- function(home) {
  distance_col <- "RouteActualDistance (km)"
  home |>
    dplyr::filter(!is.na(RouteID)) |>
    dplyr::group_by(RouteID) |>
    dplyr::summarise(
      rows = dplyr::n(),
      source_files = dplyr::n_distinct(source_file, na.rm = TRUE),
      distinct_route_actual_distance_km = dplyr::n_distinct(.data[[distance_col]], na.rm = TRUE),
      min_route_actual_distance_km = if (all(is.na(.data[[distance_col]]))) NA_real_ else min(.data[[distance_col]], na.rm = TRUE),
      max_route_actual_distance_km = if (all(is.na(.data[[distance_col]]))) NA_real_ else max(.data[[distance_col]], na.rm = TRUE),
      has_multiple_distance_values = distinct_route_actual_distance_km > 1,
      note = "RouteActualDistance (km) is route-level and must not be summed over order or stop rows.",
      .groups = "drop"
    ) |>
    dplyr::arrange(dplyr::desc(has_multiple_distance_values), dplyr::desc(rows), RouteID)
}

home_delivery_repeated_orderid_examples <- function(home, repeated_orderid_profile, n_orders = 10) {
  example_ids <- repeated_orderid_profile |>
    dplyr::filter(is_repeated_orderid) |>
    dplyr::arrange(dplyr::desc(rows), dplyr::desc(distinct_shipmentid), dplyr::desc(distinct_routeid)) |>
    utils::head(n_orders) |>
    dplyr::pull(OrderId)

  if (length(example_ids) == 0) {
    return(data.frame())
  }

  keep_cols <- intersect(
    c(
      "OrderId",
      "ShipmentId",
      "RouteID",
      "RouteSlug",
      "StopNumber",
      "StopType",
      "Status",
      "Date",
      "Volume",
      "Weight",
      "RouteActualDistance (km)",
      "ProblemReason",
      "source_file"
    ),
    names(home)
  )

  home |>
    dplyr::filter(OrderId %in% example_ids) |>
    dplyr::select(dplyr::all_of(keep_cols)) |>
    dplyr::arrange(OrderId, Date, ShipmentId, RouteID, StopNumber)
}

home_delivery_missing_orderid_audit <- function(home) {
  missing_orderid <- home |>
    dplyr::filter(is.na(OrderId)) |>
    dplyr::mutate(
      is_ccny_like_route_tag = grepl(
        "ClickAndCollect|CollectionPoint|Handling:CCNY|ServiceType:CCNY",
        RouteTag
      ),
      missing_orderid_class = dplyr::if_else(
        is_ccny_like_route_tag,
        "ccny_like_route_context",
        "non_ccny_operational_or_unclassified"
      ),
      route_distance_enrichment_candidate = is_ccny_like_route_tag & !is.na(RouteSlug)
    )

  keep_cols <- intersect(
    c(
      "missing_orderid_class",
      "route_distance_enrichment_candidate",
      "is_ccny_like_route_tag",
      "ShipmentId",
      "RouteID",
      "RouteSlug",
      "StopNumber",
      "StopType",
      "Status",
      "Date",
      "RouteTag",
      "RouteActualDistance (km)",
      "source_file"
    ),
    names(missing_orderid)
  )

  missing_orderid |>
    dplyr::select(dplyr::all_of(keep_cols)) |>
    dplyr::arrange(dplyr::desc(route_distance_enrichment_candidate), RouteSlug, StopNumber)
}

home_delivery_missing_orderid_route_match <- function(missing_orderid_audit, ccny_orders, route_orders) {
  route_tag_col <- "Route tag (simple"
  route_orders_ccny <- route_orders |>
    dplyr::filter(!is.na(.data[[route_tag_col]]) & .data[[route_tag_col]] == "CCNY")

  ccny_route_slugs <- unique(ccny_orders$RouteSlug[!is.na(ccny_orders$RouteSlug)])
  route_orders_ccny_slugs <- unique(route_orders_ccny$RouteSlug[!is.na(route_orders_ccny$RouteSlug)])
  route_orders_ccny_ids <- unique(route_orders_ccny$RouteID[!is.na(route_orders_ccny$RouteID)])

  missing_orderid_audit |>
    dplyr::group_by(missing_orderid_class, RouteID, RouteSlug) |>
    dplyr::summarise(
      rows = dplyr::n(),
      stop_types = paste(sort(unique(StopType[!is.na(StopType)])), collapse = " | "),
      statuses = paste(sort(unique(Status[!is.na(Status)])), collapse = " | "),
      source_files = dplyr::n_distinct(source_file, na.rm = TRUE),
      route_actual_distance_values = dplyr::n_distinct(`RouteActualDistance (km)`, na.rm = TRUE),
      route_actual_distance_km = if (all(is.na(`RouteActualDistance (km)`))) NA_real_ else max(`RouteActualDistance (km)`, na.rm = TRUE),
      candidate_for_ccny_distance_enrichment = any(route_distance_enrichment_candidate, na.rm = TRUE),
      matches_ccny_raw_routeslug = RouteSlug[1] %in% ccny_route_slugs,
      matches_route_orders_ccny_routeslug = RouteSlug[1] %in% route_orders_ccny_slugs,
      matches_route_orders_ccny_routeid = RouteID[1] %in% route_orders_ccny_ids,
      .groups = "drop"
    ) |>
    dplyr::mutate(
      match_quality = dplyr::case_when(
        matches_route_orders_ccny_routeid | matches_route_orders_ccny_routeslug ~ "matches_route_orders_ccny",
        matches_ccny_raw_routeslug ~ "matches_ccny_raw_routeslug_only",
        candidate_for_ccny_distance_enrichment ~ "ccny_like_no_known_route_match",
        TRUE ~ "not_ccny_like"
      )
    ) |>
    dplyr::arrange(dplyr::desc(candidate_for_ccny_distance_enrichment), match_quality, RouteSlug)
}

home_delivery_cleaning_readiness_note <- function(structure_profile,
                                                  duplicate_key_check,
                                                  route_distance_grain_check,
                                                  repeated_orderid_profile,
                                                  missing_orderid_audit,
                                                  missing_orderid_route_match) {
  metric_value <- function(scope, metric) {
    structure_profile$value[structure_profile$scope == scope & structure_profile$metric == metric][1]
  }

  all_rows <- metric_value("all_source_rows", "rows")
  delivery_rows <- metric_value("delivery_rows_only", "rows")
  completed_delivery_rows <- metric_value("completed_delivery_rows_only", "rows")
  missing_orderid <- metric_value("all_source_rows", "rows_with_missing_orderid")
  repeated_orderids <- metric_value("delivery_rows_only", "repeated_orderid_values")
  duplicate_key_rows <- duplicate_key_check$exact_duplicate_key_rows[duplicate_key_check$row_type == "summary"][1]
  routes_with_multiple_distances <- sum(route_distance_grain_check$has_multiple_distance_values, na.rm = TRUE)
  high_repeat_rows <- repeated_orderid_profile$rows[repeated_orderid_profile$is_repeated_orderid][1]
  missing_ccny_like_rows <- sum(missing_orderid_audit$missing_orderid_class == "ccny_like_route_context", na.rm = TRUE)
  missing_non_ccny_rows <- sum(missing_orderid_audit$missing_orderid_class == "non_ccny_operational_or_unclassified", na.rm = TRUE)
  ccny_like_candidate_routes <- sum(missing_orderid_route_match$candidate_for_ccny_distance_enrichment, na.rm = TRUE)
  ccny_like_routes_matched_route_orders <- sum(
    missing_orderid_route_match$candidate_for_ccny_distance_enrichment &
      (
        missing_orderid_route_match$matches_route_orders_ccny_routeid |
          missing_orderid_route_match$matches_route_orders_ccny_routeslug
      ),
    na.rm = TRUE
  )

  c(
    "# Home-Delivery Cleaning Readiness",
    "",
    "## Current Interpretation",
    "",
    "- `All deliveries` means rows where `StopType == \"Delivery\"`.",
    "- The full home-delivery source also includes operational rows: `Pickup`, `Return`, `Break`, and `Charging`.",
    "- Repeated `OrderId` rows are not automatically duplicates. They can represent multiple shipments, multiple delivery attempts, cancellations/failures before completion, or several shipments belonging to the same IKEA order.",
    "- Keep all source rows inspectable. The first CCNY-vs-home-delivery comparison should use shipment-level delivery rows with non-missing `ShipmentId`, with completed delivery rows as the strict starting definition.",
    "- A one-row-per-`OrderId` canonical table is possible later, but only after defining aggregation rules for multi-shipment, multi-route, and multi-attempt orders.",
    "- `RouteActualDistance (km)` is route-level and must not be summed over order or stop rows.",
    "",
    "## Key Counts",
    "",
    paste0("- All source rows: ", all_rows),
    paste0("- Delivery rows only: ", delivery_rows),
    paste0("- Completed delivery rows only: ", completed_delivery_rows),
    paste0("- Rows with missing `OrderId`: ", missing_orderid),
    paste0("- Repeated `OrderId` values among delivery rows: ", repeated_orderids),
    paste0("- Conservative exact duplicate-key rows: ", duplicate_key_rows),
    paste0("- Routes with multiple `RouteActualDistance (km)` values: ", routes_with_multiple_distances),
    paste0("- Highest observed rows for one non-missing `OrderId`: ", high_repeat_rows),
    paste0("- Missing-`OrderId` rows classified as CCNY-like route context: ", missing_ccny_like_rows),
    paste0("- Missing-`OrderId` rows classified as non-CCNY operational/unclassified: ", missing_non_ccny_rows),
    paste0("- CCNY-like missing-`OrderId` route candidates: ", ccny_like_candidate_routes),
    paste0("- CCNY-like route candidates matched to `route_orders` CCNY routes: ", ccny_like_routes_matched_route_orders),
    "",
    "## Files Written",
    "",
    "- `home_delivery_structure_profile.csv`",
    "- `home_delivery_repeated_orderid_profile.csv`",
    "- `home_delivery_duplicate_key_check.csv`",
    "- `home_delivery_route_distance_grain_check.csv`",
    "- `home_delivery_repeated_orderid_examples.csv`",
    "- `home_delivery_missing_orderid_audit.csv`",
    "- `home_delivery_missing_orderid_route_match.csv`",
    "",
    "## Next Decision",
    "",
    "Build the first home-delivery canonical table at shipment grain using non-missing `ShipmentId`; keep order-level aggregation as a later sensitivity table."
  )
}

build_master_dataset_readiness <- function(row_grain_profile, join_key_overlap, route_distance_profile) {
  ccny_route_overlap <- join_key_overlap$matched_unique_keys[
    join_key_overlap$comparison == "ccny RouteSlug in route_orders RouteSlug"
  ]
  ccny_order_overlap <- join_key_overlap$matched_unique_keys[
    join_key_overlap$comparison == "ccny OrderId in route_orders OrderId"
  ]
  home_route_overlap <- join_key_overlap$matched_unique_keys[
    join_key_overlap$comparison == "home_delivery RouteID in route_orders RouteID"
  ]

  c(
    "# Master Dataset Readiness",
    "",
    "## Main Inspection Result",
    "",
    "- Do not build one flat master table immediately. Start with `master_orders` and `master_routes` so route-level distance is not duplicated across order/stop rows.",
    paste0("- CCNY links weakly to `route_orders` by `OrderId` (", ccny_order_overlap, " matches) but much better by `RouteSlug` (", ccny_route_overlap, " matches)."),
    paste0("- Home delivery links strongly to `route_orders` by `RouteID` (", home_route_overlap, " matched route IDs)."),
    "- `RouteActualDistance (km)` should be treated as route-level information. Collapse to one row per route before joining into order-level data.",
    "",
    "## Recommended Cleaning Direction",
    "",
    "1. Create route-level tables from `home_delivery` and `route_orders` before using route distance.",
    "2. Create shipment-level CCNY and home-delivery comparison tables using non-missing `ShipmentId` as the primary identifier.",
    "3. Join CCNY route distance from `route_orders` by `RouteSlug`, not by `OrderId`.",
    "4. Preserve missing-`ShipmentId` rows in audit/context outputs with `analysis_record_id`; do not impute source `ShipmentId` values.",
    "5. Keep survey, operational-route, and driver-observation grains separate. `Rådatafil_270326_TME.xlsx` is now an active linkage/classification source: all 141 complete survey Response IDs and OrderIds match, and pickup point is used to restrict survey analysis to the central seven sites.",
    "",
    "## Files Written",
    "",
    "- `raw_source_availability.csv`",
    "- `raw_object_profile.csv`",
    "- `raw_column_profile.csv`",
    "- `row_grain_profile.csv`",
    "- `join_key_overlap.csv`",
    "- `date_coverage.csv`",
    "- `route_distance_profile.csv`",
    "- `key_category_profile.csv`",
    "- `ccny_structure_profile.csv`",
    "- `missing_shipmentid_summary.csv`",
    "- `missing_shipmentid_audit.csv`",
    "- `shipmentid_identifier_policy.md`"
  )
}
