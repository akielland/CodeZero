build_analysis_tables <- function(clean_orders_data, clean_survey_data = NULL, config = codezero_config()) {
  ensure_codezero_output_stage(config, "harmonized_data")
  data_dir <- codezero_output_stage_dir(config, "harmonized_data", "data")
  audit_dir <- codezero_output_stage_dir(config, "harmonized_data", "audit")
  docs_dir <- codezero_output_stage_dir(config, "harmonized_data", "docs")

  ikea_delivery_shipments <- clean_orders_data$ikea_delivery_shipments
  if (is.null(ikea_delivery_shipments)) {
    stop("`clean_orders_data$ikea_delivery_shipments` is required.", call. = FALSE)
  }

  analysis_candidate <- build_ikea_delivery_analysis_candidate(ikea_delivery_shipments)
  variable_review <- build_ikea_delivery_variable_review(ikea_delivery_shipments, analysis_candidate)
  missingness_by_mode <- build_ikea_delivery_missingness_by_mode(ikea_delivery_shipments)
  harmonized_control_summary <- build_harmonized_tables_control_summary(
    clean_orders_data$ccny_orders_clean,
    clean_orders_data$ccny_route_blocks,
    ikea_delivery_shipments,
    analysis_candidate,
    variable_review
  )
  variable_review_notes <- build_ikea_delivery_variable_review_notes(
    ikea_delivery_shipments,
    analysis_candidate,
    variable_review
  )
  harmonized_readme <- build_harmonized_tables_readme(harmonized_control_summary)

  write.csv(
    variable_review,
    file.path(audit_dir, "ikea_delivery_shipments_variable_review.csv"),
    row.names = FALSE
  )
  write.csv(
    analysis_candidate,
    file.path(data_dir, "ikea_delivery_shipments_analysis_candidate.csv"),
    row.names = FALSE
  )
  write.csv(
    missingness_by_mode,
    file.path(audit_dir, "ikea_delivery_shipments_missingness_by_mode.csv"),
    row.names = FALSE
  )
  write.csv(
    harmonized_control_summary,
    file.path(audit_dir, "harmonized_tables_control_summary.csv"),
    row.names = FALSE
  )
  writeLines(
    variable_review_notes,
    file.path(docs_dir, "ikea_delivery_shipments_variable_review_notes.md")
  )
  writeLines(
    harmonized_readme,
    file.path(docs_dir, "README.md")
  )

  list(
    ikea_delivery_shipments = ikea_delivery_shipments,
    ccny_orders_clean = clean_orders_data$ccny_orders_clean,
    ccny_route_blocks = clean_orders_data$ccny_route_blocks,
    ikea_delivery_shipments_analysis_candidate = analysis_candidate,
    ikea_delivery_shipments_variable_review = variable_review,
    ikea_delivery_shipments_missingness_by_mode = missingness_by_mode,
    harmonized_tables_control_summary = harmonized_control_summary,
    ikea_delivery_shipments_variable_review_notes = variable_review_notes,
    harmonized_tables_readme = harmonized_readme,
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

build_harmonized_tables_control_summary <- function(ccny_orders_clean,
                                                    ccny_route_blocks,
                                                    ikea_delivery_shipments,
                                                    analysis_candidate,
                                                    variable_review) {
  specs <- list(
    list(
      file_name = "ccny_orders_clean.csv",
      data = ccny_orders_clean,
      grain = "One kept source row from the pure CCNY workbook.",
      key_fields = "source_sheet + .source_row",
      duplicate_key_count = duplicate_key_count(ccny_orders_clean, c("source_sheet", ".source_row")),
      downstream_role = "CCNY row-level delivery/order source for route-block and audit work.",
      status_detail = "ShipmentId and OrderId can repeat; source row is the reproducible row key."
    ),
    list(
      file_name = "ccny_route_blocks.csv",
      data = ccny_route_blocks,
      grain = "One CCNY worksheet route block, including summary-row route evidence where available.",
      key_fields = "source_sheet + ccny_block_id + route_slug",
      duplicate_key_count = duplicate_key_count(
        ccny_route_blocks,
        c("source_sheet", "ccny_block_id", "route_slug"),
        require_present = "route_slug"
      ),
      downstream_role = "CCNY route/block-level input for operational route-effort construction.",
      status_detail = "Rows without route_slug are retained for reconciliation; non-missing route keys must be unique."
    ),
    list(
      file_name = "ikea_delivery_shipments.csv",
      data = ikea_delivery_shipments,
      grain = "One harmonized source shipment/stop row across CCNY, home_delivery, and ccny_like_home_source.",
      key_fields = "analysis_record_id",
      duplicate_key_count = duplicate_key_count(ikea_delivery_shipments, "analysis_record_id"),
      downstream_role = "Broad source-preserving row-level handoff for audits and later analysis builders.",
      status_detail = "Duplicate ShipmentId values are expected and audited separately."
    ),
    list(
      file_name = "ikea_delivery_shipments_analysis_candidate.csv",
      data = analysis_candidate,
      grain = "One reduced analysis-facing row per harmonized shipment/stop record.",
      key_fields = "analysis_record_id",
      duplicate_key_count = duplicate_key_count(analysis_candidate, "analysis_record_id"),
      downstream_role = "Readable row-level candidate table for inspection and first-pass analysis design.",
      status_detail = "Same row grain as ikea_delivery_shipments.csv with fewer columns."
    ),
    list(
      file_name = "ikea_delivery_shipments_variable_review.csv",
      data = variable_review,
      grain = "One variable review row per broad-table or derived column.",
      key_fields = "column",
      duplicate_key_count = duplicate_key_count(variable_review, "column"),
      downstream_role = "Column role, missingness, and source-preservation documentation.",
      status_detail = "Documents variables; not a shipment, order, or route table."
    )
  )

  rows <- lapply(specs, function(spec) {
    data.frame(
      file_name = spec$file_name,
      rows = nrow(spec$data),
      columns = ncol(spec$data),
      declared_grain = spec$grain,
      recommended_key_fields = spec$key_fields,
      duplicate_key_count = spec$duplicate_key_count,
      downstream_role = spec$downstream_role,
      control_status = ifelse(spec$duplicate_key_count == 0, "pass", "warn"),
      status_detail = spec$status_detail,
      stringsAsFactors = FALSE
    )
  })

  dplyr::bind_rows(rows)
}

duplicate_key_count <- function(data, key_fields, require_present = character(0)) {
  if (is.null(data) || nrow(data) == 0) {
    return(0L)
  }
  if (!all(key_fields %in% names(data))) {
    return(NA_integer_)
  }

  keyed <- data
  if (length(require_present) > 0) {
    for (field in require_present) {
      if (field %in% names(keyed)) {
        keyed <- keyed[has_non_empty_value(keyed[[field]]), , drop = FALSE]
      }
    }
  }
  if (nrow(keyed) == 0) {
    return(0L)
  }

  key_values <- do.call(
    paste,
    c(lapply(key_fields, function(field) as.character(keyed[[field]])), sep = "\r")
  )
  sum(table(key_values) > 1)
}

build_harmonized_tables_readme <- function(control_summary) {
  row_line <- function(file_name) {
    row <- control_summary[control_summary$file_name == file_name, , drop = FALSE]
    paste0("- Current rows: ", row$rows, "; columns: ", row$columns)
  }

  c(
    "# Harmonized Data Output Guide",
    "",
    "## Purpose",
    "",
    "- This folder is the controlled handoff from source-specific cleaned data to common analysis structures.",
    "- The tables preserve row-level source traceability while making the comparable IKEA delivery fields easier to inspect.",
    "- Do not treat `ShipmentId` or `OrderId` as unique row keys; duplicates are expected and audited in `outputs/04_harmonized_data/audit`.",
    "",
    "## Files",
    "",
    "- `ccny_orders_clean.csv`: one kept source row from the pure CCNY workbook.",
    paste0("  ", row_line("ccny_orders_clean.csv")),
    "- Intended for CCNY row-level delivery/order tracing, not final route-efficiency comparison.",
    "- Recommended row key: `source_sheet` + `.source_row`.",
    "",
    "- `ccny_route_blocks.csv`: one CCNY worksheet route block, including summary-row route evidence where available.",
    paste0("  ", row_line("ccny_route_blocks.csv")),
    "- Intended for CCNY route/block-level route-effort construction and route-distance audit.",
    "- Recommended route key: `source_sheet` + `ccny_block_id` + `route_slug` for rows with non-missing `route_slug`.",
    "",
    "- `ikea_delivery_shipments.csv`: one harmonized source shipment/stop row across `ccny`, `home_delivery`, and `ccny_like_home_source`.",
    paste0("  ", row_line("ikea_delivery_shipments.csv")),
    "- Intended as the broad source-preserving handoff for audits and later analysis builders.",
    "- Recommended row key: `analysis_record_id`.",
    "",
    "- `ikea_delivery_shipments_analysis_candidate.csv`: one reduced analysis-facing row per harmonized shipment/stop record.",
    paste0("  ", row_line("ikea_delivery_shipments_analysis_candidate.csv")),
    "- Intended for readable inspection and first-pass analysis design.",
    "- Recommended row key: `analysis_record_id`.",
    "",
    "- `ikea_delivery_shipments_variable_review.csv`: one variable review row per broad-table or derived column.",
    paste0("  ", row_line("ikea_delivery_shipments_variable_review.csv")),
    "- Intended for documenting variable roles, missingness, and source-preservation status.",
    "- Recommended row key: `column`.",
    "",
    "## Current Data Rules",
    "",
    "- `ccny_like_home_source` rows are excluded from the primary comparison and retained only for audit or route-distance evidence.",
    "- Home-delivery private addresses are not routed in this stage.",
    "- Table grains are intentionally unchanged: no shipment-level deduplication and no route-level collapse happens in this folder.",
    "- Route-level operational-efficiency analysis should start from `outputs/07_analysis_ready/data/operational_efficiency/operational_efficiency_routes.csv`.",
    "",
    "## Control Artifacts",
    "",
    "- `outputs/04_harmonized_data/audit/harmonized_tables_control_summary.csv` records row counts, column counts, declared grain, recommended keys, duplicate-key checks, downstream role, and pass/warn status for these files.",
    "- Existing cleaning checks also audit row accounting, excluded rows, duplicate shipment IDs, source/mode splits, missingness, and CCNY-like home-source overlap."
  )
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
