build_analysis_tables <- function(clean_orders_data, clean_survey_data = NULL, config = codezero_config()) {
  out_dir <- file.path(config$output_dir, "04_canonical_tables")
  check_dir <- file.path(config$output_dir, "03_cleaning_checks")
  dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
  dir.create(check_dir, recursive = TRUE, showWarnings = FALSE)

  ikea_delivery_shipments <- clean_orders_data$ikea_delivery_shipments
  if (is.null(ikea_delivery_shipments)) {
    stop("`clean_orders_data$ikea_delivery_shipments` is required.", call. = FALSE)
  }

  analysis_candidate <- build_ikea_delivery_analysis_candidate(ikea_delivery_shipments)
  variable_review <- build_ikea_delivery_variable_review(ikea_delivery_shipments, analysis_candidate)
  missingness_by_mode <- build_ikea_delivery_missingness_by_mode(ikea_delivery_shipments)
  variable_review_notes <- build_ikea_delivery_variable_review_notes(
    ikea_delivery_shipments,
    analysis_candidate,
    variable_review
  )

  write.csv(
    variable_review,
    file.path(out_dir, "ikea_delivery_shipments_variable_review.csv"),
    row.names = FALSE
  )
  write.csv(
    analysis_candidate,
    file.path(out_dir, "ikea_delivery_shipments_analysis_candidate.csv"),
    row.names = FALSE
  )
  write.csv(
    missingness_by_mode,
    file.path(check_dir, "ikea_delivery_shipments_missingness_by_mode.csv"),
    row.names = FALSE
  )
  writeLines(
    variable_review_notes,
    file.path(check_dir, "ikea_delivery_shipments_variable_review_notes.md")
  )

  list(
    ikea_delivery_shipments = ikea_delivery_shipments,
    ccny_orders_clean = clean_orders_data$ccny_orders_clean,
    ccny_route_blocks = clean_orders_data$ccny_route_blocks,
    ikea_delivery_shipments_analysis_candidate = analysis_candidate,
    ikea_delivery_shipments_variable_review = variable_review,
    ikea_delivery_shipments_missingness_by_mode = missingness_by_mode,
    ikea_delivery_shipments_variable_review_notes = variable_review_notes,
    clean_survey = clean_survey_data,
    purpose = "Build readable analysis tables before operational, behavioural, emissions, and improvement claims."
  )
}

build_ikea_delivery_analysis_candidate <- function(ikea_delivery_shipments) {
  candidate <- ikea_delivery_shipments
  parsed_date <- parse_delivery_date(candidate$delivery_date)

  candidate$delivery_year <- as.integer(format(parsed_date, "%Y"))
  candidate$delivery_iso_week <- as.integer(format(parsed_date, "%V"))
  candidate$delivery_month <- format(parsed_date, "%Y-%m")
  candidate$delivery_year_week <- ifelse(
    is.na(parsed_date),
    NA_character_,
    paste0(format(parsed_date, "%G"), "-W", format(parsed_date, "%V"))
  )

  candidate_columns <- c(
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
    "delivery_year",
    "delivery_iso_week",
    "delivery_month",
    "delivery_year_week",
    "status",
    "stop_type",
    "postcode",
    "city",
    "volume_m3",
    "weight_kg",
    "route_distance_km_source_value",
    "route_distance_is_route_level",
    "included_in_primary_shipment_comparison",
    "comparison_exclusion_reason"
  )

  candidate[, candidate_columns, drop = FALSE]
}

parse_delivery_date <- function(x) {
  if (inherits(x, "POSIXt")) {
    return(as.Date(x))
  }
  if (inherits(x, "Date")) {
    return(x)
  }

  x <- as.character(x)
  parsed <- suppressWarnings(as.Date(substr(x, 1, 10), format = "%Y-%m-%d"))

  missing <- is.na(parsed) & !is.na(x) & x != ""
  for (format in c("%d.%m.%Y", "%m/%d/%Y", "%d/%m/%Y")) {
    if (!any(missing)) break
    parsed[missing] <- suppressWarnings(as.Date(substr(x[missing], 1, 10), format = format))
    missing <- is.na(parsed) & !is.na(x) & x != ""
  }

  parsed
}

build_ikea_delivery_variable_review <- function(ikea_delivery_shipments, analysis_candidate) {
  review_data <- dplyr::bind_cols(
    ikea_delivery_shipments,
    analysis_candidate[, setdiff(names(analysis_candidate), names(ikea_delivery_shipments)), drop = FALSE]
  )
  columns <- names(review_data)

  data.frame(
    column = columns,
    role = vapply(columns, classify_ikea_delivery_variable, character(1)),
    in_analysis_candidate = columns %in% names(analysis_candidate),
    class = vapply(review_data, function(x) paste(class(x), collapse = "/"), character(1)),
    missing = vapply(review_data, function(x) sum(is_missing_value(x)), integer(1)),
    missing_pct = round(vapply(review_data, function(x) mean(is_missing_value(x)), numeric(1)) * 100, 1),
    distinct_values = vapply(
      review_data,
      function(x) dplyr::n_distinct(x[!is_missing_value(x)]),
      integer(1)
    ),
    notes = vapply(columns, ikea_delivery_variable_note, character(1)),
    stringsAsFactors = FALSE
  )
}

is_missing_value <- function(x) {
  if (is.character(x)) {
    return(is.na(x) | x == "")
  }
  is.na(x)
}

classify_ikea_delivery_variable <- function(column) {
  core_analysis <- c(
    "delivery_mode",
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
  audit_provenance <- c(
    "analysis_record_id",
    "source_dataset",
    "source_file_or_sheet",
    "source_row_number"
  )
  derived_analysis <- c(
    "delivery_year",
    "delivery_iso_week",
    "delivery_month",
    "delivery_year_week"
  )
  redundant_harmonized_source <- c(
    "ccny_ShipmentId",
    "home_ShipmentId",
    "ccny_OrderId",
    "home_OrderId",
    "ccny_RouteSlug",
    "home_RouteSlug",
    "home_RouteID",
    "ccny_PostCode",
    "home_PostCode",
    "home_City",
    "ccny_Status",
    "home_Status",
    "ccny_StopType",
    "home_StopType",
    "ccny_Act_m3",
    "home_Volume",
    "ccny_Act_kg",
    "home_Weight"
  )
  source_specific_patterns <- c(
    "^ccny_source_",
    "^ccny_ccny_block_id$",
    "^ccny_RouteStart$",
    "^ccny_RouteEnd$",
    "^ccny_Est",
    "^ccny_route",
    "^home_Estimated",
    "^home_Actual",
    "^home_Time",
    "^home_Deviation",
    "^home_Driver$",
    "^home_Vehicle",
    "^home_Problem",
    "^home_RouteTag$",
    "^home_ServiceCode$",
    "^home_Fulfiller$"
  )

  if (column %in% core_analysis) {
    return("core_analysis")
  }
  if (column %in% audit_provenance) {
    return("audit_provenance")
  }
  if (column %in% derived_analysis) {
    return("derived_analysis")
  }
  if (column %in% redundant_harmonized_source) {
    return("redundant_harmonized_source")
  }
  if (grepl("^ccny_|^home_", column)) {
    if (any(grepl(paste(source_specific_patterns, collapse = "|"), column))) {
      return("source_specific")
    }
    return("source_preservation")
  }

  "source_preservation"
}

ikea_delivery_variable_note <- function(column) {
  role <- classify_ikea_delivery_variable(column)
  switch(
    role,
    core_analysis = "Comparable harmonized variable intended for first analysis.",
    derived_analysis = "Derived analysis convenience variable.",
    audit_provenance = "Identifies source and row provenance; useful for traceability.",
    source_preservation = "Original source variable preserved with prefix; inspect when needed.",
    source_specific = "Source-specific variable that is not directly comparable across delivery modes.",
    redundant_harmonized_source = "Original source variable retained; harmonized copy exists in standard columns.",
    "Unclassified variable."
  )
}

build_ikea_delivery_missingness_by_mode <- function(ikea_delivery_shipments) {
  rows <- lapply(names(ikea_delivery_shipments), function(column) {
    values <- ikea_delivery_shipments[[column]]
    ikea_delivery_shipments |>
      dplyr::mutate(.is_missing = is_missing_value(values)) |>
      dplyr::group_by(delivery_mode) |>
      dplyr::summarise(
        column = column,
        rows = dplyr::n(),
        missing = sum(.is_missing),
        missing_pct = round(mean(.is_missing) * 100, 1),
        present = rows - missing,
        .groups = "drop"
      )
  })

  dplyr::bind_rows(rows) |>
    dplyr::select(delivery_mode, column, rows, missing, missing_pct, present) |>
    dplyr::arrange(delivery_mode, dplyr::desc(missing_pct), column)
}

build_ikea_delivery_variable_review_notes <- function(ikea_delivery_shipments,
                                                      analysis_candidate,
                                                      variable_review) {
  role_counts <- as.data.frame(table(variable_review$role), stringsAsFactors = FALSE)
  names(role_counts) <- c("role", "columns")
  role_line <- paste(paste0(role_counts$role, ": ", role_counts$columns), collapse = "; ")
  primary_rows <- sum(ikea_delivery_shipments$included_in_primary_shipment_comparison, na.rm = TRUE)
  missing_shipment_rows <- sum(is.na(ikea_delivery_shipments$shipment_id) | ikea_delivery_shipments$shipment_id == "")

  c(
    "# IKEA Delivery Shipments Variable Review",
    "",
    "## What This Step Does",
    "",
    "- Reviews the broad source-preserving `ikea_delivery_shipments.csv` table.",
    "- Creates a smaller `ikea_delivery_shipments_analysis_candidate.csv` table for easier RStudio inspection.",
    "- Keeps the broad table unchanged so source information is not lost.",
    "",
    "## Core Analysis Variables",
    "",
    "- Core variables are the harmonized columns used across CCNY and home delivery: identifiers, delivery mode, route keys, date, status, stop type, geography, size, route-distance source value, and inclusion flags.",
    "- The first comparison should filter `included_in_primary_shipment_comparison == TRUE`.",
    paste0("- Primary comparison rows currently available: ", primary_rows),
    "",
    "## Source Preservation Variables",
    "",
    "- Columns with `ccny_` and `home_` prefixes preserve original source fields.",
    "- These are useful for audit and later source-specific analyses, but they are too wide for first descriptive analysis.",
    "",
    "## Redundant Variables",
    "",
    "- Some source variables duplicate harmonized columns, for example `ccny_ShipmentId` / `home_ShipmentId` versus `shipment_id`.",
    "- They remain in the broad table to prove where harmonized values came from.",
    "",
    "## Source-Specific Variables",
    "",
    "- Some variables exist only for one source, such as home-delivery driving-time fields or CCNY worksheet/block fields.",
    "- These are not bad variables, but they should not be treated as directly comparable without a specific analysis plan.",
    "",
    "## Missing ShipmentId",
    "",
    paste0("- Rows missing `shipment_id` in the broad table: ", missing_shipment_rows),
    "- Missing `shipment_id` is acceptable in the broad table because it contains audit and route-context rows.",
    "- Missing `shipment_id` is not acceptable in the primary shipment comparison, so those rows are excluded by the inclusion flag.",
    "",
    "## Derived Dates",
    "",
    "- `delivery_year`, `delivery_iso_week`, `delivery_month`, and `delivery_year_week` are derived from `delivery_date` in the analysis candidate table.",
    "- Week variables are convenience variables; `delivery_date` remains the primary date variable.",
    "",
    "## Current Table Sizes",
    "",
    paste0("- Broad table columns: ", ncol(ikea_delivery_shipments)),
    paste0("- Analysis candidate columns: ", ncol(analysis_candidate)),
    paste0("- Rows in both tables: ", nrow(analysis_candidate)),
    "",
    "## Variable Role Counts",
    "",
    paste0("- ", role_line)
  )
}
