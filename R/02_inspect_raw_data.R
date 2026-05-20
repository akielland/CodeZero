inspect_raw_data <- function(raw_data, config = codezero_config()) {
  out_dir <- file.path(config$output_dir, "02_raw_profiles")
  dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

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
  master_dataset_readiness <- build_master_dataset_readiness(
    row_grain_profile,
    join_key_overlap,
    route_distance_profile
  )

  write.csv(source_profile, file.path(out_dir, "raw_source_availability.csv"), row.names = FALSE)
  write.csv(object_profile, file.path(out_dir, "raw_object_profile.csv"), row.names = FALSE)
  write.csv(column_profile, file.path(out_dir, "raw_column_profile.csv"), row.names = FALSE)
  write.csv(row_grain_profile, file.path(out_dir, "row_grain_profile.csv"), row.names = FALSE)
  write.csv(join_key_overlap, file.path(out_dir, "join_key_overlap.csv"), row.names = FALSE)
  write.csv(date_coverage, file.path(out_dir, "date_coverage.csv"), row.names = FALSE)
  write.csv(route_distance_profile, file.path(out_dir, "route_distance_profile.csv"), row.names = FALSE)
  write.csv(key_category_profile, file.path(out_dir, "key_category_profile.csv"), row.names = FALSE)
  writeLines(master_dataset_readiness, file.path(out_dir, "master_dataset_readiness.md"))

  list(
    source_profile = source_profile,
    object_profile = object_profile,
    column_profile = column_profile,
    row_grain_profile = row_grain_profile,
    join_key_overlap = join_key_overlap,
    date_coverage = date_coverage,
    route_distance_profile = route_distance_profile,
    key_category_profile = key_category_profile,
    master_dataset_readiness = master_dataset_readiness
  )
}

`%||%` <- function(x, y) {
  if (is.null(x)) y else x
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
    row_grain_one("survey_order_match", raw_data$survey_order_match, c("Response ID", "OrderId")),
    row_grain_one("pickup_context", raw_data$pickup_context, c("site_id", "name")),
    row_grain_one("driver_observations", raw_data$driver_observations, c("Loaksjon", "Dato"))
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
  survey_match <- raw_data$survey_order_match

  data.frame(
    comparison = c(
      "ccny OrderId in route_orders OrderId",
      "ccny RouteSlug in route_orders RouteSlug",
      "home_delivery OrderId in route_orders OrderId",
      "home_delivery RouteID in route_orders RouteID",
      "survey_order_match OrderId in ccny OrderId",
      "survey_order_match OrderId in home_delivery OrderId"
    ),
    source_unique_keys = c(
      dplyr::n_distinct(ccny$OrderId, na.rm = TRUE),
      dplyr::n_distinct(ccny$RouteSlug, na.rm = TRUE),
      dplyr::n_distinct(home$OrderId, na.rm = TRUE),
      dplyr::n_distinct(home$RouteID, na.rm = TRUE),
      dplyr::n_distinct(survey_match$OrderId, na.rm = TRUE),
      dplyr::n_distinct(survey_match$OrderId, na.rm = TRUE)
    ),
    matched_unique_keys = c(
      count_overlap(ccny$OrderId, route$OrderId),
      count_overlap(ccny$RouteSlug, route$RouteSlug),
      count_overlap(home$OrderId, route$OrderId),
      count_overlap(home$RouteID, route$RouteID),
      count_overlap(survey_match$OrderId, ccny$OrderId),
      count_overlap(survey_match$OrderId, home$OrderId)
    ),
    stringsAsFactors = FALSE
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
    date_one("route_orders", raw_data$route_orders, "Date", "date"),
    date_one("survey_order_match", raw_data$survey_order_match, "Dato bestilt", "date"),
    date_one("survey_order_match", raw_data$survey_order_match, "Dato levert", "date")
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
    "2. Create order-level CCNY and home-delivery tables separately, preserving source-specific fields.",
    "3. Join CCNY route distance from `route_orders` by `RouteSlug`, not by `OrderId`.",
    "4. Join survey/order-match data to CCNY orders by `OrderId` only after checking duplicate order rows.",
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
    "- `key_category_profile.csv`"
  )
}
