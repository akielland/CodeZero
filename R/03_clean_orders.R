clean_orders <- function(raw_data, config = codezero_config()) {
  ccny_clean <- clean_ccny_orders(raw_data$ccny_orders, raw_data$route_orders, config)
  ikea_delivery <- build_ikea_delivery_shipments(raw_data, ccny_clean$ccny_orders_clean, config)

  list(
    ccny_orders_clean = ccny_clean$ccny_orders_clean,
    ccny_route_blocks = ccny_clean$ccny_route_blocks,
    ccny_cleaning_reconciliation = ccny_clean$ccny_cleaning_reconciliation,
    ccny_removed_rows = ccny_clean$ccny_removed_rows,
    ccny_date_week_check = ccny_clean$ccny_date_week_check,
    ccny_cleaning_notes = ccny_clean$ccny_cleaning_notes,
    ikea_delivery_shipments = ikea_delivery$ikea_delivery_shipments,
    ikea_delivery_shipments_reconciliation = ikea_delivery$reconciliation,
    ikea_delivery_shipments_excluded_rows = ikea_delivery$excluded_rows,
    ikea_delivery_shipments_duplicate_shipmentid_check = ikea_delivery$duplicate_shipmentid_check,
    ikea_delivery_shipments_source_mode_check = ikea_delivery$source_mode_check
  )
}

clean_ccny_orders <- function(ccny_orders, route_orders = NULL, config = codezero_config()) {
  out_dir <- file.path(config$output_dir, "04_canonical_tables")
  check_dir <- file.path(config$output_dir, "03_cleaning_checks")
  dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
  dir.create(check_dir, recursive = TRUE, showWarnings = FALSE)

  ccny <- ccny_orders
  if (!".source_row" %in% names(ccny)) {
    ccny$.source_row <- ave(seq_len(nrow(ccny)), ccny$source_sheet, FUN = seq_along) + 1L
  }

  ccny$source_week_label <- ccny$source_sheet
  ccny$source_week_num <- extract_week_num(ccny$source_sheet)
  ccny$source_year <- infer_year_from_week(ccny$source_week_num)
  ccny$is_summary_row <- is_summary_row(ccny)
  ccny$is_blank_separator <- is_blank_separator_row(ccny)
  ccny$ccny_block_id <- assign_ccny_block_id(ccny)

  ccny$cleaning_status <- dplyr::case_when(
    ccny$is_blank_separator ~ "removed_blank_separator",
    ccny$is_summary_row ~ "separated_summary_row",
    is.na(ccny$OrderId) ~ "removed_missing_order_id",
    TRUE ~ "kept_order_row"
  )

  ccny_orders_clean <- ccny |>
    dplyr::filter(cleaning_status == "kept_order_row") |>
    dplyr::mutate(
      route_distance_source = NA_character_,
      route_actual_distance_km = NA_real_,
      route_distance_quality = "not_estimated"
    )

  ccny_route_blocks <- build_ccny_route_blocks(ccny, route_orders)
  ccny_cleaning_reconciliation <- build_ccny_cleaning_reconciliation(ccny, ccny_orders_clean, ccny_route_blocks)
  ccny_removed_rows <- build_ccny_removed_rows(ccny)
  ccny_date_week_check <- build_ccny_date_week_check(ccny)
  ccny_cleaning_notes <- build_ccny_cleaning_notes(
    ccny_cleaning_reconciliation,
    ccny_removed_rows,
    ccny_date_week_check
  )

  write.csv(ccny_orders_clean, file.path(out_dir, "ccny_orders_clean.csv"), row.names = FALSE)
  write.csv(ccny_route_blocks, file.path(out_dir, "ccny_route_blocks.csv"), row.names = FALSE)
  write.csv(ccny_cleaning_reconciliation, file.path(check_dir, "ccny_cleaning_reconciliation.csv"), row.names = FALSE)
  write.csv(ccny_removed_rows, file.path(check_dir, "ccny_removed_rows.csv"), row.names = FALSE)
  write.csv(ccny_date_week_check, file.path(check_dir, "ccny_date_week_check.csv"), row.names = FALSE)
  writeLines(ccny_cleaning_notes, file.path(check_dir, "ccny_cleaning_notes.md"))

  list(
    ccny_orders_clean = ccny_orders_clean,
    ccny_route_blocks = ccny_route_blocks,
    ccny_cleaning_reconciliation = ccny_cleaning_reconciliation,
    ccny_removed_rows = ccny_removed_rows,
    ccny_date_week_check = ccny_date_week_check,
    ccny_cleaning_notes = ccny_cleaning_notes
  )
}

assign_ccny_block_id <- function(ccny) {
  split_ids <- split(seq_len(nrow(ccny)), ccny$source_sheet)
  block_ids <- integer(nrow(ccny))

  for (rows in split_ids) {
    sheet_data <- ccny[rows, ]
    block_id <- 1L
    current_block <- rep(NA_integer_, nrow(sheet_data))

    for (i in seq_len(nrow(sheet_data))) {
      if (sheet_data$is_blank_separator[i]) {
        current_block[i] <- NA_integer_
        next
      }

      current_block[i] <- block_id
      if (sheet_data$is_summary_row[i]) {
        block_id <- block_id + 1L
      }
    }

    block_ids[rows] <- current_block
  }

  block_ids
}

build_ccny_route_blocks <- function(ccny, route_orders = NULL) {
  summary_rows <- ccny |>
    dplyr::filter(is_summary_row) |>
    dplyr::transmute(
      source_sheet,
      source_week_label,
      source_week_num,
      source_year,
      ccny_block_id,
      route_slug = RouteSlug,
      summary_order_count = suppressWarnings(as.numeric(OrderId)),
      summary_act_kg = suppressWarnings(as.numeric(Act_kg)),
      summary_act_m3 = suppressWarnings(as.numeric(Act_m3)),
      summary_source_row = .source_row
    )

  order_blocks <- ccny |>
    dplyr::filter(cleaning_status == "kept_order_row") |>
    dplyr::group_by(source_sheet, source_week_label, source_week_num, source_year, ccny_block_id, RouteSlug) |>
    dplyr::summarise(
      order_rows = dplyr::n(),
      unique_orders = dplyr::n_distinct(OrderId, na.rm = TRUE),
      unique_shipments = dplyr::n_distinct(ShipmentId, na.rm = TRUE),
      first_pickup = first_non_missing_datetime(Pickup),
      last_pickup = last_non_missing_datetime(Pickup),
      block_act_kg = sum(suppressWarnings(as.numeric(Act_kg)), na.rm = TRUE),
      block_act_m3 = sum(suppressWarnings(as.numeric(Act_m3)), na.rm = TRUE),
      .groups = "drop"
    ) |>
    dplyr::rename(route_slug = RouteSlug)

  route_blocks <- dplyr::full_join(
    order_blocks,
    summary_rows,
    by = c("source_sheet", "source_week_label", "source_week_num", "source_year", "ccny_block_id", "route_slug")
  )

  route_blocks$route_distance_source <- NA_character_
  route_blocks$route_actual_distance_km <- NA_real_
  route_blocks$route_distance_quality <- "not_estimated"

  if (!is.null(route_orders) && "RouteSlug" %in% names(route_orders)) {
    route_blocks$route_slug_in_route_orders <- route_blocks$route_slug %in% unique(route_orders$RouteSlug[!is.na(route_orders$RouteSlug)])
  } else {
    route_blocks$route_slug_in_route_orders <- NA
  }

  route_blocks
}

first_non_missing_datetime <- function(x) {
  x <- x[!is.na(x)]
  if (length(x) == 0) {
    return(NA_character_)
  }
  as.character(min(x))
}

last_non_missing_datetime <- function(x) {
  x <- x[!is.na(x)]
  if (length(x) == 0) {
    return(NA_character_)
  }
  as.character(max(x))
}

build_ccny_cleaning_reconciliation <- function(ccny, ccny_orders_clean, ccny_route_blocks) {
  status_counts <- as.data.frame(table(ccny$cleaning_status), stringsAsFactors = FALSE)
  names(status_counts) <- c("cleaning_status", "rows")

  summary_rows <- data.frame(
    cleaning_status = c("raw_rows", "clean_order_rows", "route_blocks"),
    rows = c(nrow(ccny), nrow(ccny_orders_clean), nrow(ccny_route_blocks)),
    stringsAsFactors = FALSE
  )

  rbind(summary_rows, status_counts)
}

build_ccny_removed_rows <- function(ccny) {
  ccny |>
    dplyr::filter(cleaning_status != "kept_order_row") |>
    dplyr::mutate(
      removed_reason = cleaning_status,
      has_any_route_information = !is.na(RouteSlug) | !is.na(RouteName) | !is.na(Pickup) | !is.na(Status),
      has_any_payload_information = !is.na(Act_kg) | !is.na(Act_m3) | !is.na(OrderTags)
    ) |>
    dplyr::select(
      removed_reason,
      source_sheet,
      source_week_label,
      source_week_num,
      source_year,
      .source_row,
      ccny_block_id,
      is_summary_row,
      is_blank_separator,
      has_any_route_information,
      has_any_payload_information,
      dplyr::everything()
    )
}

build_ccny_date_week_check <- function(ccny) {
  date_columns <- intersect(
    c("RouteStart", "RouteEnd", "Pickup", "EstStart", "EstEnd"),
    names(ccny)
  )

  rows <- lapply(date_columns, function(column) {
    values <- ccny[[column]]
    date_values <- as.Date(values)
    iso_week <- as.integer(format(date_values, "%V"))
    iso_year <- as.integer(format(date_values, "%G"))
    has_value <- !is.na(date_values)

    data.frame(
      source_sheet = ccny$source_sheet,
      source_week_label = ccny$source_week_label,
      source_week_num = ccny$source_week_num,
      source_year = ccny$source_year,
      source_row = ccny$.source_row,
      ccny_block_id = ccny$ccny_block_id,
      route_slug = ccny$RouteSlug,
      order_id = ccny$OrderId,
      cleaning_status = ccny$cleaning_status,
      date_column = column,
      date_value = as.character(values),
      date_only = as.character(date_values),
      iso_week = iso_week,
      iso_year = iso_year,
      has_date_value = has_value,
      week_year_matches_source = ifelse(
        has_value,
        iso_week == ccny$source_week_num & iso_year == ccny$source_year,
        NA
      ),
      stringsAsFactors = FALSE
    )
  })

  dplyr::bind_rows(rows)
}

build_ccny_cleaning_notes <- function(reconciliation, removed_rows, date_week_check) {
  raw_rows <- reconciliation$rows[reconciliation$cleaning_status == "raw_rows"]
  clean_order_rows <- reconciliation$rows[reconciliation$cleaning_status == "clean_order_rows"]
  blank_rows <- reconciliation$rows[reconciliation$cleaning_status == "removed_blank_separator"]
  missing_order_rows <- reconciliation$rows[reconciliation$cleaning_status == "removed_missing_order_id"]
  summary_rows <- reconciliation$rows[reconciliation$cleaning_status == "separated_summary_row"]
  date_rows_with_values <- sum(date_week_check$has_date_value)
  date_mismatches <- sum(date_week_check$week_year_matches_source == FALSE, na.rm = TRUE)
  missing_order_route_info <- sum(
    removed_rows$removed_reason == "removed_missing_order_id" &
      removed_rows$has_any_route_information,
    na.rm = TRUE
  )

  c(
    "# CCNY Cleaning Notes",
    "",
    "## What This Step Does",
    "",
    "- Creates a canonical CCNY order table by keeping rows with `OrderId` and separating non-order rows.",
    "- Preserves removed rows in an audit table rather than discarding them silently.",
    "- Preserves `SUMMARY` rows as route-block evidence.",
    "- Checks that CCNY date-like fields align with the source worksheet week.",
    "",
    "## Row Accounting",
    "",
    paste0("- Raw CCNY rows: ", raw_rows),
    paste0("- Clean order rows kept: ", clean_order_rows),
    paste0("- Blank separator rows removed: ", blank_rows),
    paste0("- SUMMARY rows separated: ", summary_rows),
    paste0("- Rows removed because `OrderId` is missing: ", missing_order_rows),
    paste0("- Missing-OrderId rows with route/date/status information: ", missing_order_route_info),
    "",
    "## Date/Week Check",
    "",
    paste0("- Date values checked across RouteStart, RouteEnd, Pickup, EstStart, and EstEnd: ", date_rows_with_values),
    paste0("- Week/year mismatches found: ", date_mismatches),
    "",
    "## Outputs",
    "",
    "- `outputs/04_canonical_tables/ccny_orders_clean.csv`",
    "- `outputs/04_canonical_tables/ccny_route_blocks.csv`",
    "- `outputs/03_cleaning_checks/ccny_removed_rows.csv`",
    "- `outputs/03_cleaning_checks/ccny_date_week_check.csv`",
    "- `outputs/03_cleaning_checks/ccny_cleaning_reconciliation.csv`"
  )
}

build_ikea_delivery_shipments <- function(raw_data, ccny_orders_clean, config = codezero_config()) {
  out_dir <- file.path(config$output_dir, "04_canonical_tables")
  check_dir <- file.path(config$output_dir, "03_cleaning_checks")
  dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
  dir.create(check_dir, recursive = TRUE, showWarnings = FALSE)

  ccny_rows <- build_ikea_delivery_ccny_rows(ccny_orders_clean)
  home_rows <- build_ikea_delivery_home_rows(raw_data$home_delivery)
  ikea_delivery_shipments <- dplyr::bind_rows(ccny_rows, home_rows)

  reconciliation <- build_ikea_delivery_reconciliation(ikea_delivery_shipments)
  excluded_rows <- build_ikea_delivery_excluded_rows(ikea_delivery_shipments)
  duplicate_shipmentid_check <- build_ikea_delivery_duplicate_shipmentid_check(ikea_delivery_shipments)
  source_mode_check <- build_ikea_delivery_source_mode_check(ikea_delivery_shipments)

  write.csv(ikea_delivery_shipments, file.path(out_dir, "ikea_delivery_shipments.csv"), row.names = FALSE)
  write.csv(reconciliation, file.path(check_dir, "ikea_delivery_shipments_reconciliation.csv"), row.names = FALSE)
  write.csv(excluded_rows, file.path(check_dir, "ikea_delivery_shipments_excluded_rows.csv"), row.names = FALSE)
  write.csv(duplicate_shipmentid_check, file.path(check_dir, "ikea_delivery_shipments_duplicate_shipmentid_check.csv"), row.names = FALSE)
  write.csv(source_mode_check, file.path(check_dir, "ikea_delivery_shipments_source_mode_check.csv"), row.names = FALSE)

  list(
    ikea_delivery_shipments = ikea_delivery_shipments,
    reconciliation = reconciliation,
    excluded_rows = excluded_rows,
    duplicate_shipmentid_check = duplicate_shipmentid_check,
    source_mode_check = source_mode_check
  )
}

build_ikea_delivery_ccny_rows <- function(ccny_orders_clean) {
  ccny <- ccny_orders_clean
  source_row_number <- suppressWarnings(as.integer(ccny$.source_row))

  standard <- data.frame(
    analysis_record_id = paste("ccny_orders", ccny$source_sheet, source_row_number, sep = ":"),
    delivery_mode = "ccny",
    source_dataset = "ccny_orders",
    source_file_or_sheet = as.character(ccny$source_sheet),
    source_row_number = source_row_number,
    shipment_id = as.character(ccny$ShipmentId),
    order_id = as.character(ccny$OrderId),
    route_id = NA_real_,
    route_slug = as.character(ccny$RouteSlug),
    delivery_date = as.character(ccny$Pickup),
    status = as.character(ccny$Status),
    stop_type = as.character(ccny$StopType),
    postcode = as.character(ccny$PostCode),
    city = NA_character_,
    volume_m3 = suppressWarnings(as.numeric(ccny$Act_m3)),
    weight_kg = suppressWarnings(as.numeric(ccny$Act_kg)),
    route_distance_km_source_value = NA_real_,
    route_distance_is_route_level = TRUE,
    stringsAsFactors = FALSE
  )

  standard$included_in_primary_shipment_comparison <- is_primary_shipment_comparison_row(standard)
  standard$comparison_exclusion_reason <- comparison_exclusion_reason(standard)

  dplyr::bind_cols(standard, prefix_source_columns(ccny, "ccny_"))
}

build_ikea_delivery_home_rows <- function(home_delivery) {
  home <- home_delivery
  home$.source_row <- seq_len(nrow(home))
  is_ccny_like <- grepl(
    "ClickAndCollect|CollectionPoint|Handling:CCNY|ServiceType:CCNY",
    home$RouteTag
  )
  is_ccny_like[is.na(is_ccny_like)] <- FALSE

  standard <- data.frame(
    analysis_record_id = paste("home_delivery", home$source_file, home$.source_row, sep = ":"),
    delivery_mode = ifelse(is_ccny_like, "ccny_like_home_source", "home_delivery"),
    source_dataset = "home_delivery",
    source_file_or_sheet = as.character(home$source_file),
    source_row_number = home$.source_row,
    shipment_id = as.character(home$ShipmentId),
    order_id = as.character(home$OrderId),
    route_id = suppressWarnings(as.numeric(home$RouteID)),
    route_slug = as.character(home$RouteSlug),
    delivery_date = as.character(home$Date),
    status = as.character(home$Status),
    stop_type = as.character(home$StopType),
    postcode = as.character(home$PostCode),
    city = as.character(home$City),
    volume_m3 = suppressWarnings(as.numeric(home$Volume)),
    weight_kg = suppressWarnings(as.numeric(home$Weight)),
    route_distance_km_source_value = suppressWarnings(as.numeric(home[["RouteActualDistance (km)"]])),
    route_distance_is_route_level = TRUE,
    stringsAsFactors = FALSE
  )

  standard$included_in_primary_shipment_comparison <- is_primary_shipment_comparison_row(standard)
  standard$comparison_exclusion_reason <- comparison_exclusion_reason(standard)

  dplyr::bind_cols(standard, prefix_source_columns(home, "home_"))
}

prefix_source_columns <- function(data, prefix) {
  prefixed <- data
  names(prefixed) <- paste0(prefix, names(prefixed))
  prefixed
}

is_primary_shipment_comparison_row <- function(data) {
  !is.na(data$shipment_id) &
    data$shipment_id != "" &
    !is.na(data$stop_type) &
    data$stop_type == "Delivery" &
    !is.na(data$status) &
    data$status == "Completed" &
    data$delivery_mode %in% c("ccny", "home_delivery")
}

comparison_exclusion_reason <- function(data) {
  dplyr::case_when(
    data$included_in_primary_shipment_comparison ~ "included_primary_shipment_comparison",
    data$delivery_mode == "ccny_like_home_source" ~ "excluded_ccny_like_home_source_pending_provenance",
    is.na(data$shipment_id) | data$shipment_id == "" ~ "excluded_missing_shipment_id",
    is.na(data$stop_type) | data$stop_type != "Delivery" ~ "excluded_not_delivery_stop",
    is.na(data$status) | data$status != "Completed" ~ "excluded_not_completed",
    TRUE ~ "excluded_other"
  )
}

build_ikea_delivery_reconciliation <- function(ikea_delivery_shipments) {
  ikea_delivery_shipments |>
    dplyr::mutate(
      missing_shipment_id = is.na(shipment_id) | shipment_id == ""
    ) |>
    dplyr::group_by(
      source_dataset,
      delivery_mode,
      stop_type,
      status,
      missing_shipment_id,
      included_in_primary_shipment_comparison,
      comparison_exclusion_reason
    ) |>
    dplyr::summarise(rows = dplyr::n(), .groups = "drop") |>
    dplyr::arrange(source_dataset, delivery_mode, dplyr::desc(rows))
}

build_ikea_delivery_excluded_rows <- function(ikea_delivery_shipments) {
  keep_cols <- c(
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
    "comparison_exclusion_reason"
  )

  ikea_delivery_shipments |>
    dplyr::filter(!included_in_primary_shipment_comparison) |>
    dplyr::select(dplyr::all_of(keep_cols), dplyr::everything())
}

build_ikea_delivery_duplicate_shipmentid_check <- function(ikea_delivery_shipments) {
  shipment_counts <- ikea_delivery_shipments |>
    dplyr::filter(!is.na(shipment_id), shipment_id != "") |>
    dplyr::group_by(delivery_mode, shipment_id) |>
    dplyr::summarise(
      rows = dplyr::n(),
      source_datasets = paste(sort(unique(source_dataset)), collapse = " | "),
      statuses = paste(sort(unique(status[!is.na(status)])), collapse = " | "),
      stop_types = paste(sort(unique(stop_type[!is.na(stop_type)])), collapse = " | "),
      primary_comparison_rows = sum(included_in_primary_shipment_comparison),
      .groups = "drop"
    )

  duplicates <- shipment_counts |>
    dplyr::filter(rows > 1) |>
    dplyr::arrange(delivery_mode, dplyr::desc(rows), shipment_id)

  summary <- shipment_counts |>
    dplyr::group_by(delivery_mode) |>
    dplyr::summarise(
      row_type = "summary",
      shipment_id = NA_character_,
      duplicate_shipmentid_values = sum(rows > 1),
      rows = sum(rows),
      source_datasets = paste(sort(unique(source_datasets)), collapse = " | "),
      statuses = NA_character_,
      stop_types = NA_character_,
      primary_comparison_rows = sum(primary_comparison_rows),
      .groups = "drop"
    )

  if (nrow(duplicates) == 0) {
    return(summary)
  }

  duplicates$row_type <- "duplicate_shipment_id"
  duplicates$duplicate_shipmentid_values <- NA_integer_
  dplyr::bind_rows(
    summary,
    duplicates[, c(
      "delivery_mode",
      "row_type",
      "shipment_id",
      "rows",
      "duplicate_shipmentid_values",
      "source_datasets",
      "statuses",
      "stop_types",
      "primary_comparison_rows"
    )]
  )
}

build_ikea_delivery_source_mode_check <- function(ikea_delivery_shipments) {
  ikea_delivery_shipments |>
    dplyr::group_by(source_dataset, delivery_mode, included_in_primary_shipment_comparison) |>
    dplyr::summarise(
      rows = dplyr::n(),
      unique_shipments = dplyr::n_distinct(shipment_id, na.rm = TRUE),
      unique_orders = dplyr::n_distinct(order_id, na.rm = TRUE),
      unique_routes = dplyr::n_distinct(route_slug, na.rm = TRUE),
      route_distance_values_present = sum(!is.na(route_distance_km_source_value)),
      route_distance_marked_route_level = all(route_distance_is_route_level),
      .groups = "drop"
    ) |>
    dplyr::arrange(source_dataset, delivery_mode, dplyr::desc(rows))
}
