run_store_zone_access_sensitivity <- function(
    analysis_tables = NULL,
    modeling_results = NULL,
    config = codezero_config()) {
  output_dir <- file.path(
    codezero_output_stage_dir(config, "sensitivity_validation"),
    "store_zone_access"
  )
  data_dir <- file.path(output_dir, "data")
  audit_dir <- file.path(output_dir, "audit")
  tables_dir <- file.path(output_dir, "tables")
  figures_dir <- file.path(output_dir, "figures")
  docs_dir <- file.path(output_dir, "docs")
  for (directory in c(data_dir, audit_dir, tables_dir, figures_dir, docs_dir)) {
    dir.create(directory, recursive = TRUE, showWarnings = FALSE)
  }
  ensure_codezero_output_stage(
    config,
    "decision_outputs",
    subdirs = c("tables", "figures", "briefs")
  )

  reference <- load_store_zone_access_reference(config)
  overrides <- load_store_zone_route_manual_overrides(config)
  level3_routes <- load_store_zone_level3_routes(modeling_results, config)
  shipments <- load_store_zone_shipments(analysis_tables, config)
  ccny_route_summary <- load_store_zone_ccny_route_summary(config)

  selected <- select_store_zone_level3_scope(level3_routes)
  home_events <- build_store_zone_home_stop_event_audit(
    shipments,
    selected$home$route_key
  )
  home_counts <- build_store_zone_home_route_counts(
    home_routes = selected$home,
    home_events = home_events,
    shipments = shipments,
    overrides = overrides
  )
  ccny_counts <- build_store_zone_ccny_route_counts(
    ccny_routes = selected$ccny,
    ccny_route_summary = ccny_route_summary,
    shipments = shipments
  )
  route_counts <- dplyr::bind_rows(home_counts, ccny_counts)
  route_detail <- build_store_zone_route_detail(
    selected_routes = dplyr::bind_rows(selected$home, selected$ccny),
    route_counts = route_counts,
    reference = reference
  )
  scope_reconciliation <- build_store_zone_scope_reconciliation(route_detail)
  summary <- build_store_zone_access_summary(route_detail)
  comparison <- build_store_zone_access_comparison(summary)
  classification_audit <- build_store_zone_classification_audit(route_detail)
  override_audit <- build_store_zone_override_audit(
    route_counts,
    overrides,
    selected$home$route_key
  )
  figure <- build_store_zone_access_figure(summary, figures_dir)
  notes <- build_store_zone_access_notes(
    reference,
    route_detail,
    scope_reconciliation,
    summary,
    comparison,
    override_audit
  )
  brief <- build_store_zone_access_brief(
    reference,
    summary,
    comparison,
    scope_reconciliation
  )

  write.csv(
    route_detail,
    file.path(data_dir, "store_zone_access_route_detail.csv"),
    row.names = FALSE
  )
  write.csv(
    home_events,
    file.path(audit_dir, "store_zone_home_stop_event_audit.csv"),
    row.names = FALSE
  )
  write.csv(
    classification_audit,
    file.path(audit_dir, "store_zone_route_classification_audit.csv"),
    row.names = FALSE
  )
  write.csv(
    override_audit,
    file.path(audit_dir, "store_zone_manual_override_application.csv"),
    row.names = FALSE
  )
  write.csv(
    scope_reconciliation,
    file.path(audit_dir, "store_zone_scope_reconciliation.csv"),
    row.names = FALSE
  )
  write.csv(
    reference,
    file.path(tables_dir, "store_zone_access_reference.csv"),
    row.names = FALSE
  )
  write.csv(
    summary,
    file.path(tables_dir, "store_zone_access_summary.csv"),
    row.names = FALSE
  )
  write.csv(
    comparison,
    file.path(tables_dir, "store_zone_access_comparison.csv"),
    row.names = FALSE
  )
  writeLines(
    notes,
    file.path(docs_dir, "store_zone_access_methods_and_results.md")
  )
  writeLines(
    brief,
    file.path(
      codezero_output_stage_dir(config, "decision_outputs", "briefs"),
      "store_zone_access_sensitivity.md"
    )
  )

  list(
    claim_family = "store_zone_access_sensitivity",
    purpose = paste(
      "Fixed-gate decomposition of store-access and estimated in-zone kilometres",
      "for the selected central Level 3 home and CCNY route populations."
    ),
    reference = reference,
    route_detail = route_detail,
    home_stop_event_audit = home_events,
    route_classification_audit = classification_audit,
    manual_override_application = override_audit,
    scope_reconciliation = scope_reconciliation,
    summary = summary,
    comparison = comparison,
    figure = figure,
    notes = notes,
    brief = brief,
    output_dir = output_dir
  )
}

load_store_zone_access_reference <- function(config = codezero_config()) {
  path <- file.path(config$root, "data", "metadata", "store_zone_access_reference.csv")
  if (!file.exists(path)) {
    stop("Missing store-zone access reference: ", path, call. = FALSE)
  }
  reference <- read.csv(path, check.names = FALSE, stringsAsFactors = FALSE)
  required <- c(
    "leg_id", "store_id", "direction", "crossing_id",
    "routed_distance_km", "routed_duration_min", "routing_provider",
    "routing_profile", "route_retrieval_date", "source_status"
  )
  missing <- setdiff(required, names(reference))
  if (length(missing) > 0) {
    stop(
      "Store-zone access reference is missing columns: ",
      paste(missing, collapse = ", "),
      call. = FALSE
    )
  }
  expected <- expand.grid(
    store_id = c("billingstad", "furuset"),
    direction = c("store_to_zone", "zone_to_store"),
    stringsAsFactors = FALSE
  )
  observed <- reference[, c("store_id", "direction")]
  if (nrow(reference) != 4 || nrow(merge(expected, observed)) != 4 ||
      anyDuplicated(reference$leg_id) ||
      any(!is.finite(reference$routed_distance_km)) ||
      any(reference$routed_distance_km <= 0)) {
    stop(
      "Store-zone access reference must contain one positive-distance row for each store and direction.",
      call. = FALSE
    )
  }
  reference
}

load_store_zone_route_manual_overrides <- function(config = codezero_config()) {
  path <- file.path(
    config$root,
    "data",
    "metadata",
    "store_zone_route_manual_overrides.csv"
  )
  if (!file.exists(path)) {
    stop("Missing store-zone manual override file: ", path, call. = FALSE)
  }
  overrides <- read.csv(path, check.names = FALSE, stringsAsFactors = FALSE)
  required <- c(
    "route_key", "billingstad_outbound_add", "billingstad_inbound_add",
    "furuset_outbound_add", "furuset_inbound_add", "manual_decision",
    "decision_basis", "reviewer", "decision_date"
  )
  missing <- setdiff(required, names(overrides))
  if (length(missing) > 0) {
    stop(
      "Store-zone manual override file is missing columns: ",
      paste(missing, collapse = ", "),
      call. = FALSE
    )
  }
  if (anyDuplicated(overrides$route_key)) {
    stop("Manual store-zone overrides must have one row per route_key.", call. = FALSE)
  }
  count_columns <- c(
    "billingstad_outbound_add", "billingstad_inbound_add",
    "furuset_outbound_add", "furuset_inbound_add"
  )
  for (column in count_columns) {
    overrides[[column]] <- suppressWarnings(as.integer(overrides[[column]]))
    if (any(is.na(overrides[[column]])) || any(overrides[[column]] < 0)) {
      stop("Manual crossing additions must be non-negative integers.", call. = FALSE)
    }
  }
  overrides
}

load_store_zone_level3_routes <- function(modeling_results = NULL,
                                          config = codezero_config()) {
  if (!is.null(modeling_results) &&
      !is.null(modeling_results$home_delivery_stop_number_sensitivity) &&
      !is.null(modeling_results$home_delivery_stop_number_sensitivity$level3_route_dataset)) {
    return(modeling_results$home_delivery_stop_number_sensitivity$level3_route_dataset)
  }
  path <- file.path(
    codezero_output_stage_dir(config, "statistical_analysis"),
    "home_delivery_stop_number_sensitivity",
    "data",
    "level3_operational_route_dataset.csv"
  )
  if (!file.exists(path)) {
    stop("Missing Level 3 route dataset: ", path, call. = FALSE)
  }
  read.csv(path, check.names = FALSE, stringsAsFactors = FALSE)
}

load_store_zone_shipments <- function(analysis_tables = NULL,
                                      config = codezero_config()) {
  if (!is.null(analysis_tables) && !is.null(analysis_tables$ikea_delivery_shipments)) {
    return(analysis_tables$ikea_delivery_shipments)
  }
  path <- file.path(
    codezero_output_stage_dir(config, "harmonized_data", "data"),
    "ikea_delivery_shipments.csv"
  )
  if (!file.exists(path)) {
    stop("Missing harmonized shipment/stop data: ", path, call. = FALSE)
  }
  read.csv(path, check.names = FALSE, stringsAsFactors = FALSE)
}

load_store_zone_ccny_route_summary <- function(config = codezero_config()) {
  path <- file.path(
    codezero_output_stage_dir(config, "feature_engineering", "data"),
    "ccny_route_summary.csv"
  )
  if (!file.exists(path)) {
    stop("Missing CCNY route summary: ", path, call. = FALSE)
  }
  read.csv(path, check.names = FALSE, stringsAsFactors = FALSE)
}

select_store_zone_level3_scope <- function(level3_routes) {
  required <- c(
    "analysis_group_id", "delivery_mode", "route_record_id", "route_key",
    "route_distance_km", "analysis_delivery_count"
  )
  missing <- setdiff(required, names(level3_routes))
  if (length(missing) > 0) {
    stop(
      "Level 3 route dataset is missing store-zone columns: ",
      paste(missing, collapse = ", "),
      call. = FALSE
    )
  }
  home <- level3_routes[
    level3_routes$analysis_group_id == "home_central7_3km_l3" &
      level3_routes$delivery_mode == "home_delivery",
    ,
    drop = FALSE
  ]
  ccny <- level3_routes[
    level3_routes$analysis_group_id == "ccny_central7_reference" &
      level3_routes$delivery_mode == "ccny",
    ,
    drop = FALSE
  ]
  if (nrow(home) != 48 || sum(home$analysis_delivery_count) != 347) {
    stop(
      "Store-zone sensitivity requires the agreed 48 central Level 3 home routes / 347 deliveries.",
      call. = FALSE
    )
  }
  if (nrow(ccny) != 204 || sum(ccny$analysis_delivery_count) != 2025) {
    stop(
      "Store-zone sensitivity requires the agreed 204 central CCNY routes / 2025 deliveries.",
      call. = FALSE
    )
  }
  if (anyDuplicated(home$route_key) || anyDuplicated(ccny$route_key)) {
    stop("Selected store-zone route keys must be unique within mode.", call. = FALSE)
  }
  list(home = home, ccny = ccny)
}

store_zone_normalize_address <- function(address) {
  normalized <- tolower(trimws(as.character(address)))
  normalized[is.na(normalized)] <- ""
  transliterated <- suppressWarnings(iconv(normalized, from = "", to = "ASCII//TRANSLIT"))
  transliterated[is.na(transliterated)] <- normalized[is.na(transliterated)]
  transliterated <- gsub("[^a-z0-9]+", " ", transliterated)
  trimws(gsub("\\s+", " ", transliterated))
}

store_zone_address_class <- function(address) {
  normalized <- store_zone_normalize_address(address)
  billingstad <- grepl("nesbruveien 40", normalized, fixed = TRUE)
  furuset <- grepl("stromsveien 303", normalized, fixed = TRUE) |
    grepl("str msveien 303", normalized, fixed = TRUE)
  ifelse(
    billingstad & furuset,
    "both_store_addresses",
    ifelse(billingstad, "billingstad", ifelse(furuset, "furuset", "non_store"))
  )
}

store_zone_collapse_values <- function(x) {
  values <- sort(unique(trimws(as.character(x))))
  values <- values[!is.na(values) & values != ""]
  if (length(values) == 0) "" else paste(values, collapse = " | ")
}

build_store_zone_home_stop_event_audit <- function(shipments, home_route_keys) {
  required <- c(
    "delivery_mode", "route_slug", "stop_type", "home_StopNumber",
    "home_Address", "home_RouteTag", "home_OrderTags"
  )
  missing <- setdiff(required, names(shipments))
  if (length(missing) > 0) {
    stop(
      "Harmonized stop data is missing store-zone columns: ",
      paste(missing, collapse = ", "),
      call. = FALSE
    )
  }
  rows <- shipments[
    shipments$delivery_mode == "home_delivery" &
      as.character(shipments$route_slug) %in% as.character(home_route_keys),
    ,
    drop = FALSE
  ]
  stop_number <- suppressWarnings(as.numeric(as.character(rows$home_StopNumber)))
  valid <- is.finite(stop_number) & stop_number >= 1 &
    abs(stop_number - round(stop_number)) < 1e-8
  rows <- rows[valid, , drop = FALSE]
  rows$store_zone_stop_number <- as.integer(round(stop_number[valid]))
  rows$store_zone_address_class <- store_zone_address_class(rows$home_Address)
  groups <- split(
    seq_len(nrow(rows)),
    paste(rows$route_slug, rows$store_zone_stop_number, sep = "::")
  )
  events <- dplyr::bind_rows(lapply(groups, function(index) {
    x <- rows[index, , drop = FALSE]
    address_classes <- unique(x$store_zone_address_class)
    at_billingstad <- "billingstad" %in% address_classes
    at_furuset <- "furuset" %in% address_classes
    location_class <- if (at_billingstad && at_furuset) {
      "both_store_addresses"
    } else if (at_billingstad) {
      "billingstad"
    } else if (at_furuset) {
      "furuset"
    } else {
      "non_store"
    }
    data.frame(
      route_key = as.character(x$route_slug[[1]]),
      stop_number = as.integer(x$store_zone_stop_number[[1]]),
      stop_types = store_zone_collapse_values(x$stop_type),
      source_row_count = nrow(x),
      distinct_address_count = length(unique(store_zone_normalize_address(x$home_Address))),
      location_class = location_class,
      contains_store_address = location_class %in% c("billingstad", "furuset"),
      contains_non_store_address = "non_store" %in% address_classes,
      route_tag_sender_091 = any(grepl("Sender:091", x$home_RouteTag, fixed = TRUE), na.rm = TRUE),
      route_tag_sender_095 = any(grepl("Sender:095", x$home_RouteTag, fixed = TRUE), na.rm = TRUE),
      order_tag_sender_091 = any(grepl("Sender:091", x$home_OrderTags, fixed = TRUE), na.rm = TRUE),
      order_tag_sender_095 = any(grepl("Sender:095", x$home_OrderTags, fixed = TRUE), na.rm = TRUE),
      address_privacy_rule = "raw_addresses_not_written_to_store_zone_audit",
      stringsAsFactors = FALSE
    )
  }))
  events <- events[order(events$route_key, events$stop_number), , drop = FALSE]
  if (!setequal(unique(events$route_key), as.character(home_route_keys))) {
    stop("Every selected home route must have stop-event evidence.", call. = FALSE)
  }
  events
}

build_store_zone_home_route_counts <- function(home_routes,
                                               home_events,
                                               shipments,
                                               overrides) {
  route_rows <- shipments[
    shipments$delivery_mode == "home_delivery" &
      as.character(shipments$route_slug) %in% as.character(home_routes$route_key),
    ,
    drop = FALSE
  ]
  split_events <- split(home_events, home_events$route_key)
  split_rows <- split(route_rows, route_rows$route_slug)

  counts <- dplyr::bind_rows(lapply(as.character(home_routes$route_key), function(route_key) {
    events <- split_events[[route_key]]
    rows <- split_rows[[route_key]]
    if (is.null(events) || nrow(events) == 0 || is.null(rows)) {
      stop("Missing selected home-route store evidence for ", route_key, call. = FALSE)
    }
    events <- events[order(events$stop_number), , drop = FALSE]
    expected_sequence <- seq_len(max(events$stop_number))
    sequence_complete <- identical(as.integer(events$stop_number), as.integer(expected_sequence))
    if (!sequence_complete) {
      stop(
        "A route outside the complete Level 3 sequence entered store-zone analysis: ",
        route_key,
        call. = FALSE
      )
    }
    location <- as.character(events$location_class)
    non_store <- location == "non_store"
    at_billingstad <- location == "billingstad"
    at_furuset <- location == "furuset"
    conflict <- location == "both_store_addresses"
    if (any(conflict)) {
      stop("Conflicting physical store addresses require resolution: ", route_key, call. = FALSE)
    }
    count_transition <- function(from, to) {
      if (length(from) <= 1) return(0L)
      as.integer(sum(from[-length(from)] & to[-1]))
    }
    explicit_b_out <- count_transition(at_billingstad, non_store)
    explicit_b_in <- count_transition(non_store, at_billingstad)
    explicit_f_out <- count_transition(at_furuset, non_store)
    explicit_f_in <- count_transition(non_store, at_furuset)

    override <- overrides[overrides$route_key == route_key, , drop = FALSE]
    if (nrow(override) > 1) {
      stop("More than one manual override found for ", route_key, call. = FALSE)
    }
    add_value <- function(column) {
      if (nrow(override) == 0) 0L else as.integer(override[[column]][[1]])
    }
    route_tags <- paste(
      c(as.character(rows$home_RouteTag), as.character(rows$home_OrderTags)),
      collapse = " | "
    )
    has_billingstad <- any(at_billingstad)
    has_furuset <- any(at_furuset)
    physical_store_class <- if (has_billingstad && has_furuset) {
      "both_physical_stores"
    } else if (has_billingstad) {
      "billingstad"
    } else if (has_furuset) {
      "furuset"
    } else {
      "no_physical_store_address"
    }
    manual_used <- nrow(override) == 1
    data.frame(
      route_key = route_key,
      delivery_mode = "home_delivery",
      stop_number_sequence_complete_1_to_n = sequence_complete,
      physical_store_class = physical_store_class,
      starts_at_physical_store = location[[1]] %in% c("billingstad", "furuset"),
      ends_at_physical_store = location[[length(location)]] %in% c("billingstad", "furuset"),
      first_stop_location_class = location[[1]],
      final_stop_location_class = location[[length(location)]],
      route_tag_or_order_tag_sender_091 = grepl("Sender:091", route_tags, fixed = TRUE),
      route_tag_or_order_tag_sender_095 = grepl("Sender:095", route_tags, fixed = TRUE),
      mixed_sender_codes = grepl("Sender:091", route_tags, fixed = TRUE) &
        grepl("Sender:095", route_tags, fixed = TRUE),
      explicit_billingstad_outbound_count = explicit_b_out,
      explicit_billingstad_inbound_count = explicit_b_in,
      explicit_furuset_outbound_count = explicit_f_out,
      explicit_furuset_inbound_count = explicit_f_in,
      billingstad_outbound_count = explicit_b_out + add_value("billingstad_outbound_add"),
      billingstad_inbound_count = explicit_b_in + add_value("billingstad_inbound_add"),
      furuset_outbound_count = explicit_f_out + add_value("furuset_outbound_add"),
      furuset_inbound_count = explicit_f_in + add_value("furuset_inbound_add"),
      manual_override_used = manual_used,
      manual_decision = if (manual_used) override$manual_decision[[1]] else "not_required",
      manual_decision_basis = if (manual_used) override$decision_basis[[1]] else "complete_sequence_and_explicit_store_transitions",
      classification_status = if (physical_store_class == "no_physical_store_address") {
        "unresolved_no_physical_store_address"
      } else if (physical_store_class == "both_physical_stores") {
        "requires_both_store_sequence_review"
      } else if (manual_used) {
        "manually_completed_route_boundary"
      } else {
        "explicit_complete_route_sequence"
      },
      stringsAsFactors = FALSE
    )
  }))

  unused_overrides <- setdiff(as.character(overrides$route_key), as.character(home_routes$route_key))
  if (length(unused_overrides) > 0) {
    stop(
      "Manual overrides refer to routes outside the selected 48-route scope: ",
      paste(unused_overrides, collapse = ", "),
      call. = FALSE
    )
  }
  if (any(counts$classification_status %in% c(
    "unresolved_no_physical_store_address",
    "requires_both_store_sequence_review"
  ))) {
    stop("Selected home routes still contain unresolved physical-store classifications.", call. = FALSE)
  }
  if (any(counts$billingstad_outbound_count != counts$billingstad_inbound_count) ||
      any(counts$furuset_outbound_count != counts$furuset_inbound_count)) {
    stop(
      "Manual review must yield balanced store-to-zone and zone-to-store counts for each selected home route.",
      call. = FALSE
    )
  }
  counts
}

build_store_zone_ccny_route_counts <- function(ccny_routes,
                                               ccny_route_summary,
                                               shipments) {
  summary_rows <- ccny_route_summary[
    as.character(ccny_route_summary$ccny_route_id) %in% as.character(ccny_routes$route_key),
    ,
    drop = FALSE
  ]
  summary_rows <- summary_rows[match(ccny_routes$route_key, summary_rows$ccny_route_id), , drop = FALSE]
  if (nrow(summary_rows) != nrow(ccny_routes) || any(is.na(summary_rows$ccny_route_id))) {
    stop("Every selected CCNY route must match the CCNY route summary.", call. = FALSE)
  }
  start_class <- store_zone_address_class(summary_rows$start_address_for_routing)
  if (!all(start_class == "billingstad")) {
    stop("Every selected central CCNY route must resolve to a Billingstad start.", call. = FALSE)
  }
  ccny_rows <- shipments[
    shipments$delivery_mode == "ccny" &
      !is.na(shipments$ccny_RouteSlug) &
      !is.na(shipments$ccny_source_sheet) &
      !is.na(shipments$ccny_ccny_block_id),
    ,
    drop = FALSE
  ]
  ccny_rows$store_zone_route_key <- paste(
    ccny_rows$ccny_source_sheet,
    ccny_rows$ccny_ccny_block_id,
    ccny_rows$ccny_RouteSlug,
    sep = ":"
  )
  split_rows <- split(ccny_rows, ccny_rows$store_zone_route_key)

  dplyr::bind_rows(lapply(seq_len(nrow(ccny_routes)), function(i) {
    route_key <- as.character(ccny_routes$route_key[[i]])
    rows <- split_rows[[route_key]]
    tags <- if (is.null(rows)) "" else paste(as.character(rows$ccny_OrderTags), collapse = " | ")
    data.frame(
      route_key = route_key,
      delivery_mode = "ccny",
      stop_number_sequence_complete_1_to_n = NA,
      physical_store_class = "billingstad",
      starts_at_physical_store = TRUE,
      ends_at_physical_store = TRUE,
      first_stop_location_class = "billingstad_route_origin",
      final_stop_location_class = "billingstad_return_to_origin_assumed",
      route_tag_or_order_tag_sender_091 = grepl("Sender:091", tags, fixed = TRUE),
      route_tag_or_order_tag_sender_095 = grepl("Sender:095", tags, fixed = TRUE),
      mixed_sender_codes = grepl("Sender:091", tags, fixed = TRUE) &
        grepl("Sender:095", tags, fixed = TRUE),
      explicit_billingstad_outbound_count = 1L,
      explicit_billingstad_inbound_count = 1L,
      explicit_furuset_outbound_count = 0L,
      explicit_furuset_inbound_count = 0L,
      billingstad_outbound_count = 1L,
      billingstad_inbound_count = 1L,
      furuset_outbound_count = 0L,
      furuset_inbound_count = 0L,
      manual_override_used = FALSE,
      manual_decision = "not_required",
      manual_decision_basis = paste0(
        "CCNY start address resolves to Billingstad; route-pattern distance ",
        "assumes return to origin; start source=",
        as.character(summary_rows$start_address_source[[i]])
      ),
      classification_status = ifelse(
        summary_rows$start_address_source[[i]] == "raw_start_address",
        "raw_billingstad_start_and_return_assumed",
        "billingstad_start_inferred_from_route_name_and_return_assumed"
      ),
      stringsAsFactors = FALSE
    )
  }))
}

store_zone_reference_value <- function(reference, store_id, direction, column) {
  value <- reference[
    reference$store_id == store_id & reference$direction == direction,
    column,
    drop = TRUE
  ]
  if (length(value) != 1) {
    stop("Reference lookup did not return exactly one value.", call. = FALSE)
  }
  as.numeric(value)
}

build_store_zone_route_detail <- function(selected_routes,
                                          route_counts,
                                          reference) {
  selected_columns <- c(
    "analysis_group_id", "analysis_group_label", "delivery_mode",
    "evidence_level", "route_record_id", "route_key", "route_date",
    "route_year_week", "route_origin_context", "route_distance_km",
    "route_distance_source", "route_distance_quality",
    "route_distance_is_modelled", "analysis_delivery_count",
    "route_selection_rule", "analysis_status"
  )
  missing_selected_columns <- setdiff(selected_columns, names(selected_routes))
  if (length(missing_selected_columns) > 0) {
    stop(
      "Selected Level 3 routes are missing route-detail columns: ",
      paste(missing_selected_columns, collapse = ", "),
      call. = FALSE
    )
  }
  selected_routes <- selected_routes[, selected_columns, drop = FALSE]
  count_columns <- c(
    "route_key", "delivery_mode", "physical_store_class",
    "starts_at_physical_store", "ends_at_physical_store",
    "first_stop_location_class", "final_stop_location_class",
    "route_tag_or_order_tag_sender_091", "route_tag_or_order_tag_sender_095",
    "mixed_sender_codes", "explicit_billingstad_outbound_count",
    "explicit_billingstad_inbound_count", "explicit_furuset_outbound_count",
    "explicit_furuset_inbound_count", "billingstad_outbound_count",
    "billingstad_inbound_count", "furuset_outbound_count",
    "furuset_inbound_count", "manual_override_used", "manual_decision",
    "manual_decision_basis", "classification_status"
  )
  route_counts <- route_counts[, count_columns, drop = FALSE]
  detail <- dplyr::left_join(
    selected_routes,
    route_counts,
    by = c("route_key", "delivery_mode")
  )
  if (nrow(detail) != nrow(selected_routes) || any(is.na(detail$physical_store_class))) {
    stop("Store-zone route join changed or failed to classify the selected scope.", call. = FALSE)
  }
  b_out_km <- store_zone_reference_value(reference, "billingstad", "store_to_zone", "routed_distance_km")
  b_in_km <- store_zone_reference_value(reference, "billingstad", "zone_to_store", "routed_distance_km")
  f_out_km <- store_zone_reference_value(reference, "furuset", "store_to_zone", "routed_distance_km")
  f_in_km <- store_zone_reference_value(reference, "furuset", "zone_to_store", "routed_distance_km")
  b_out_min <- store_zone_reference_value(reference, "billingstad", "store_to_zone", "routed_duration_min")
  b_in_min <- store_zone_reference_value(reference, "billingstad", "zone_to_store", "routed_duration_min")
  f_out_min <- store_zone_reference_value(reference, "furuset", "store_to_zone", "routed_duration_min")
  f_in_min <- store_zone_reference_value(reference, "furuset", "zone_to_store", "routed_duration_min")

  detail$estimated_external_access_km <-
    detail$billingstad_outbound_count * b_out_km +
    detail$billingstad_inbound_count * b_in_km +
    detail$furuset_outbound_count * f_out_km +
    detail$furuset_inbound_count * f_in_km
  detail$explicit_only_external_access_km <-
    detail$explicit_billingstad_outbound_count * b_out_km +
    detail$explicit_billingstad_inbound_count * b_in_km +
    detail$explicit_furuset_outbound_count * f_out_km +
    detail$explicit_furuset_inbound_count * f_in_km
  detail$manual_boundary_access_km <-
    detail$estimated_external_access_km - detail$explicit_only_external_access_km
  detail$reference_external_access_duration_min <-
    detail$billingstad_outbound_count * b_out_min +
    detail$billingstad_inbound_count * b_in_min +
    detail$furuset_outbound_count * f_out_min +
    detail$furuset_inbound_count * f_in_min
  detail$estimated_in_zone_km <- detail$route_distance_km - detail$estimated_external_access_km
  detail$explicit_only_estimated_in_zone_km <-
    detail$route_distance_km - detail$explicit_only_external_access_km
  detail$estimated_external_share_of_route_km <-
    detail$estimated_external_access_km / detail$route_distance_km
  detail$estimated_in_zone_km_per_delivery <-
    detail$estimated_in_zone_km / detail$analysis_delivery_count
  detail$store_zone_distance_eligible <-
    is.finite(detail$route_distance_km) & detail$route_distance_km > 0 &
    is.finite(detail$analysis_delivery_count) & detail$analysis_delivery_count > 0 &
    is.finite(detail$estimated_in_zone_km) & detail$estimated_in_zone_km >= 0
  detail$store_zone_time_status <- paste(
    "reference access duration only; not subtracted from route-window time because",
    "home and CCNY time windows are defined differently"
  )
  if (!all(detail$store_zone_distance_eligible)) {
    bad <- detail$route_key[!detail$store_zone_distance_eligible]
    stop(
      "Store-zone adjustment produced ineligible selected routes: ",
      paste(bad, collapse = ", "),
      call. = FALSE
    )
  }
  detail <- detail[order(detail$delivery_mode, detail$route_date, detail$route_key), , drop = FALSE]
  rownames(detail) <- NULL
  detail
}

build_store_zone_scope_reconciliation <- function(route_detail) {
  expected <- data.frame(
    delivery_mode = c("home_delivery", "ccny"),
    expected_route_records = c(48L, 204L),
    expected_completed_deliveries = c(347L, 2025L),
    stringsAsFactors = FALSE
  )
  observed <- dplyr::summarise(
    dplyr::group_by(route_detail, delivery_mode),
    observed_route_records = dplyr::n(),
    observed_completed_deliveries = sum(analysis_delivery_count),
    unique_route_record_ids = dplyr::n_distinct(route_record_id),
    unique_route_keys = dplyr::n_distinct(route_key),
    .groups = "drop"
  )
  audit <- dplyr::left_join(expected, observed, by = "delivery_mode")
  audit$scope_reconciliation_pass <- with(
    audit,
    expected_route_records == observed_route_records &
      expected_completed_deliveries == observed_completed_deliveries &
      observed_route_records == unique_route_record_ids &
      observed_route_records == unique_route_keys
  )
  audit$selection_rule <- ifelse(
    audit$delivery_mode == "home_delivery",
    "only central 7 / 3 km Level 3 complete 1-to-n Pickup-to-Return home routes",
    "only the matching 204 central-seven CCNY reference routes"
  )
  if (!all(audit$scope_reconciliation_pass)) {
    stop("Store-zone scope does not reconcile to the agreed Level 3 populations.", call. = FALSE)
  }
  audit
}

build_store_zone_access_summary <- function(route_detail) {
  summary <- dplyr::summarise(
    dplyr::group_by(route_detail, delivery_mode),
    route_records = dplyr::n(),
    completed_deliveries = sum(analysis_delivery_count),
    observed_route_km = sum(route_distance_km),
    explicit_only_external_access_km = sum(explicit_only_external_access_km),
    manual_boundary_access_km = sum(manual_boundary_access_km),
    estimated_external_access_km = sum(estimated_external_access_km),
    explicit_only_estimated_in_zone_km = sum(explicit_only_estimated_in_zone_km),
    estimated_in_zone_km = sum(estimated_in_zone_km),
    billingstad_outbound_count = sum(billingstad_outbound_count),
    billingstad_inbound_count = sum(billingstad_inbound_count),
    furuset_outbound_count = sum(furuset_outbound_count),
    furuset_inbound_count = sum(furuset_inbound_count),
    reference_external_access_duration_min = sum(reference_external_access_duration_min),
    manual_override_route_count = sum(manual_override_used),
    mixed_sender_route_count = sum(mixed_sender_codes),
    observed_km_per_delivery = observed_route_km / completed_deliveries,
    explicit_only_estimated_in_zone_km_per_delivery =
      explicit_only_estimated_in_zone_km / completed_deliveries,
    estimated_in_zone_km_per_delivery = estimated_in_zone_km / completed_deliveries,
    estimated_external_access_km_per_delivery = estimated_external_access_km / completed_deliveries,
    estimated_external_share_of_route_km = estimated_external_access_km / observed_route_km,
    .groups = "drop"
  )
  summary$analysis_scope <- "central7_3km_level3_fixed_gate_sensitivity"
  summary$claim_status <- "exploratory_route_decomposition_sensitivity_not_causal"
  summary[, c(
    "analysis_scope", "delivery_mode", "route_records", "completed_deliveries",
    "observed_route_km", "explicit_only_external_access_km",
    "manual_boundary_access_km", "estimated_external_access_km",
    "explicit_only_estimated_in_zone_km", "estimated_in_zone_km",
    "observed_km_per_delivery", "explicit_only_estimated_in_zone_km_per_delivery",
    "estimated_external_access_km_per_delivery",
    "estimated_in_zone_km_per_delivery", "estimated_external_share_of_route_km",
    "billingstad_outbound_count", "billingstad_inbound_count",
    "furuset_outbound_count", "furuset_inbound_count",
    "reference_external_access_duration_min", "manual_override_route_count",
    "mixed_sender_route_count", "claim_status"
  )]
}

build_store_zone_access_comparison <- function(summary) {
  home <- summary[summary$delivery_mode == "home_delivery", , drop = FALSE]
  ccny <- summary[summary$delivery_mode == "ccny", , drop = FALSE]
  if (nrow(home) != 1 || nrow(ccny) != 1) {
    stop("Store-zone comparison requires one summary row per delivery mode.", call. = FALSE)
  }
  difference <- home$estimated_in_zone_km_per_delivery -
    ccny$estimated_in_zone_km_per_delivery
  explicit_difference <- home$explicit_only_estimated_in_zone_km_per_delivery -
    ccny$explicit_only_estimated_in_zone_km_per_delivery
  data.frame(
    analysis_scope = "central7_3km_level3_fixed_gate_sensitivity",
    comparison = "ccny_vs_home_delivery",
    observed_ccny_km_per_delivery = ccny$observed_km_per_delivery,
    observed_home_km_per_delivery = home$observed_km_per_delivery,
    observed_ccny_home_ratio = ccny$observed_km_per_delivery /
      home$observed_km_per_delivery,
    estimated_in_zone_ccny_km_per_delivery = ccny$estimated_in_zone_km_per_delivery,
    estimated_in_zone_home_km_per_delivery = home$estimated_in_zone_km_per_delivery,
    estimated_in_zone_ccny_home_ratio = ccny$estimated_in_zone_km_per_delivery /
      home$estimated_in_zone_km_per_delivery,
    estimated_home_minus_ccny_in_zone_km_per_delivery = difference,
    estimated_home_minus_ccny_in_zone_km_per_100_deliveries = 100 * difference,
    standardization_delivery_count = ccny$completed_deliveries,
    estimated_home_minus_ccny_in_zone_km_at_standardization_count =
      ccny$completed_deliveries * difference,
    explicit_only_ccny_km_per_delivery =
      ccny$explicit_only_estimated_in_zone_km_per_delivery,
    explicit_only_home_km_per_delivery =
      home$explicit_only_estimated_in_zone_km_per_delivery,
    explicit_only_ccny_home_ratio =
      ccny$explicit_only_estimated_in_zone_km_per_delivery /
      home$explicit_only_estimated_in_zone_km_per_delivery,
    explicit_only_home_minus_ccny_km_per_delivery = explicit_difference,
    arithmetic_direction = "positive_home_minus_ccny_means_lower_estimated_ccny_in_zone_km",
    claim_status = "exploratory_fixed_gate_route_decomposition_not_causal_or_gps_observed",
    stringsAsFactors = FALSE
  )
}

build_store_zone_classification_audit <- function(route_detail) {
  route_detail[, c(
    "route_record_id", "route_key", "route_date", "delivery_mode",
    "physical_store_class", "first_stop_location_class", "final_stop_location_class",
    "route_tag_or_order_tag_sender_091", "route_tag_or_order_tag_sender_095",
    "mixed_sender_codes", "classification_status", "manual_override_used",
    "manual_decision", "billingstad_outbound_count", "billingstad_inbound_count",
    "furuset_outbound_count", "furuset_inbound_count", "store_zone_distance_eligible"
  ), drop = FALSE]
}

build_store_zone_override_audit <- function(route_counts,
                                            overrides,
                                            selected_home_route_keys) {
  audit <- dplyr::left_join(
    overrides,
    route_counts[, c(
      "route_key", "delivery_mode", "first_stop_location_class",
      "final_stop_location_class", "physical_store_class",
      "explicit_billingstad_outbound_count", "explicit_billingstad_inbound_count",
      "explicit_furuset_outbound_count", "explicit_furuset_inbound_count",
      "billingstad_outbound_count", "billingstad_inbound_count",
      "furuset_outbound_count", "furuset_inbound_count", "classification_status"
    ), drop = FALSE],
    by = "route_key"
  )
  audit$selected_home_route <- audit$route_key %in% selected_home_route_keys
  audit$override_applied <- !is.na(audit$delivery_mode) & audit$selected_home_route
  audit
}

build_store_zone_access_figure <- function(summary, figures_dir) {
  figure_path <- file.path(figures_dir, "store_zone_access_km_per_delivery.png")
  plot_data <- dplyr::bind_rows(
    data.frame(
      delivery_mode = summary$delivery_mode,
      distance_component = "Observed complete route",
      km_per_delivery = summary$observed_km_per_delivery,
      stringsAsFactors = FALSE
    ),
    data.frame(
      delivery_mode = summary$delivery_mode,
      distance_component = "Estimated inside fixed 3 km zone",
      km_per_delivery = summary$estimated_in_zone_km_per_delivery,
      stringsAsFactors = FALSE
    )
  )
  plot_data$delivery_mode_label <- ifelse(
    plot_data$delivery_mode == "ccny",
    "CCNY",
    "Home delivery"
  )
  plot_data$distance_component <- factor(
    plot_data$distance_component,
    levels = c("Observed complete route", "Estimated inside fixed 3 km zone")
  )
  plot <- ggplot2::ggplot(
    plot_data,
    ggplot2::aes(
      x = delivery_mode_label,
      y = km_per_delivery,
      fill = distance_component
    )
  ) +
    ggplot2::geom_col(position = ggplot2::position_dodge(width = 0.72), width = 0.64) +
    ggplot2::geom_text(
      ggplot2::aes(label = sprintf("%.2f", km_per_delivery)),
      position = ggplot2::position_dodge(width = 0.72),
      vjust = -0.35,
      size = 3.6
    ) +
    ggplot2::scale_fill_manual(values = c("#9AA4AE", "#176B87")) +
    ggplot2::scale_y_continuous(
      expand = ggplot2::expansion(mult = c(0, 0.13))
    ) +
    ggplot2::labs(
      title = "Route distance before and after fixed store-access removal",
      subtitle = "Central 7 / 3 km Level 3: 48 home routes and 204 CCNY routes",
      x = NULL,
      y = "Vehicle km per completed delivery",
      fill = NULL,
      # caption = paste(
      #   "Exploratory fixed-gate route decomposition;",
      #   "not GPS-observed in-zone distance or a causal estimate."
      # )
    ) +
    ggplot2::theme_minimal(base_size = 11) +
    ggplot2::theme(
      legend.position = "bottom",
      panel.grid.major.x = ggplot2::element_blank(),
      plot.title.position = "plot"
    )
  ggplot2::ggsave(
    figure_path,
    plot = plot,
    width = 8,
    height = 5.2,
    dpi = 220
  )
  figure_path
}

store_zone_fmt <- function(x, digits = 3) {
  format(round(as.numeric(x), digits), nsmall = digits, trim = TRUE)
}

build_store_zone_access_notes <- function(reference,
                                          route_detail,
                                          scope_reconciliation,
                                          summary,
                                          comparison,
                                          override_audit) {
  home <- summary[summary$delivery_mode == "home_delivery", , drop = FALSE]
  ccny <- summary[summary$delivery_mode == "ccny", , drop = FALSE]
  b_out <- reference[reference$store_id == "billingstad" & reference$direction == "store_to_zone", ]
  b_in <- reference[reference$store_id == "billingstad" & reference$direction == "zone_to_store", ]
  f_out <- reference[reference$store_id == "furuset" & reference$direction == "store_to_zone", ]
  f_in <- reference[reference$store_id == "furuset" & reference$direction == "zone_to_store", ]
  c(
    "# Store-to-Central-Zone Access-Distance Sensitivity",
    "",
    "## Purpose",
    "",
    paste(
      "This module removes a fixed routed access leg between each IKEA store and the first agreed crossing of the combined central-seven 3 km zone.",
      "It estimates delivery-vehicle distance inside that zone for the already selected Level 3 comparison."
    ),
    "",
    "It does not use any home-delivery route outside the 48 complete central Level 3 routes.",
    "",
    "## Fixed Store-to-Zone Reference",
    "",
    paste0("- Billingstad to the Sollerud crossing: ", store_zone_fmt(b_out$routed_distance_km), " km; reverse direction: ", store_zone_fmt(b_in$routed_distance_km), " km."),
    paste0("- Furuset to the Ulven crossing: ", store_zone_fmt(f_out$routed_distance_km), " km; reverse direction: ", store_zone_fmt(f_in$routed_distance_km), " km."),
    paste0("- Routing source: ", unique(reference$routing_provider), ", profile `", unique(reference$routing_profile), "`, retrieved ", unique(reference$route_retrieval_date), "."),
    "- The route anchor is Stortorvet. The crossing is where that routed corridor first enters the union of seven 3 km circles. Direction-specific carriageways give slightly different crossing coordinates and distances.",
    "",
    "## Selected Populations",
    "",
    paste0("- Home delivery: ", home$route_records, " complete central Level 3 routes / ", home$completed_deliveries, " verified deliveries."),
    paste0("- CCNY: ", ccny$route_records, " central reference routes / ", ccny$completed_deliveries, " deliveries."),
    "- The scope reconciliation audit must pass before results are written.",
    "",
    "## How Crossings Are Counted",
    "",
    "Home-delivery stop positions are ordered by the complete 1-to-n StopNumber sequence. Addresses are classified as Billingstad, Furuset, or non-store. A transition from a store position to a non-store position counts one outbound leg; the reverse transition counts one inbound leg. Consecutive rows or positions at the same store do not create extra crossings.",
    "",
    paste0("The manual override file contains ", nrow(override_audit), " reviewed route-boundary decisions. These cover routes whose first listed task is a customer Pickup or whose final listed task is a customer Return. The reviewed decision adds the otherwise implicit Furuset departure or final Furuset return. Raw customer addresses are not written to the output audits."),
    "",
    "CCNY routes use one Billingstad outbound and one Billingstad inbound leg per selected route. All 204 selected route origins resolve to Billingstad; 180 use a raw start address and 24 use the existing route-name sender inference. CCNY routed distance assumes return to origin.",
    "",
    paste0("No selected route is classified as physically visiting both IKEA stores. There are ", sum(route_detail$mixed_sender_codes), " route(s) with both 091 and 095 sender tokens, but the physical address sequence resolves to one store. The original source has no standalone Sender column: home sender tokens are embedded in RouteTag and CCNY sender tokens are embedded in OrderTags. They remain supporting metadata and do not create store visits."),
    "",
    "## Results",
    "",
    paste0("- Home delivery: ", home$furuset_outbound_count, " Furuset outbound and ", home$furuset_inbound_count, " inbound legs; ", store_zone_fmt(home$estimated_external_access_km), " external-access km removed."),
    paste0("- CCNY: ", ccny$billingstad_outbound_count, " Billingstad outbound and ", ccny$billingstad_inbound_count, " inbound legs; ", store_zone_fmt(ccny$estimated_external_access_km), " external-access km removed."),
    paste0("- Observed km per delivery: CCNY ", store_zone_fmt(ccny$observed_km_per_delivery), "; home ", store_zone_fmt(home$observed_km_per_delivery), "."),
    paste0("- Estimated in-zone km per delivery: CCNY ", store_zone_fmt(ccny$estimated_in_zone_km_per_delivery), "; home ", store_zone_fmt(home$estimated_in_zone_km_per_delivery), "."),
    paste0("- Estimated CCNY/home in-zone ratio: ", store_zone_fmt(comparison$estimated_in_zone_ccny_home_ratio), "."),
    paste0("- Arithmetic home-minus-CCNY difference: ", store_zone_fmt(comparison$estimated_home_minus_ccny_in_zone_km_per_delivery), " km per delivery, or ", store_zone_fmt(comparison$estimated_home_minus_ccny_in_zone_km_per_100_deliveries, 1), " km per 100 deliveries."),
    paste0("- Explicit-transition-only check, before the 15 manual route-boundary decisions: CCNY ", store_zone_fmt(comparison$explicit_only_ccny_km_per_delivery), ", home ", store_zone_fmt(comparison$explicit_only_home_km_per_delivery), " km per delivery; ratio ", store_zone_fmt(comparison$explicit_only_ccny_home_ratio), "."),
    "",
    "## Time Interpretation",
    "",
    "The reference table includes route-engine access durations so the external access burden can be described. These minutes are not subtracted from the existing route-window time KPI in this version. Home time is first Pickup to final Return, while CCNY time is RouteStart to RouteEnd; subtracting the same type of access duration from those different windows would imply unsupported comparability.",
    "",
    "## Guardrails",
    "",
    "- This is a fixed-gate route-decomposition sensitivity, not GPS-observed in-zone driving.",
    "- The seven-circle union is the analytical central zone; it is not the Oslo municipal boundary and not a traffic-regulation boundary.",
    "- Home RouteActualDistance is treated as containing the reviewed store-access legs, but its exact source-system scope remains unconfirmed.",
    "- CCNY route distance is modelled and includes an assumed return to origin; home distance is recorded actual distance.",
    "- The route populations, observed Level 3 KPI, P3, and P4 remain unchanged.",
    "- The arithmetic difference is descriptive and non-causal. It is not an avoided-emissions estimate, network-congestion model, or final net-impact result.",
    "",
    "## Audit Files",
    "",
    "- `data/store_zone_access_route_detail.csv`: one row per selected analytical route.",
    "- `audit/store_zone_home_stop_event_audit.csv`: privacy-safe ordered stop-position classifications for the 48 home routes.",
    "- `audit/store_zone_manual_override_application.csv`: application of documented manual boundary decisions.",
    "- `audit/store_zone_scope_reconciliation.csv`: proof that only 48 home and 204 CCNY routes entered.",
    "- `tables/store_zone_access_reference.csv`: fixed directional distances, coordinates, routing provenance, and reference durations.",
    "- `tables/store_zone_access_summary.csv` and `tables/store_zone_access_comparison.csv`: mode totals and comparison arithmetic.",
    "- `figures/store_zone_fixed_crossings_map.png` and `figures/store_zone_access_km_per_delivery.png`: fixed-entry map and result figure."
  )
}

build_store_zone_access_brief <- function(reference,
                                          summary,
                                          comparison,
                                          scope_reconciliation) {
  home <- summary[summary$delivery_mode == "home_delivery", , drop = FALSE]
  ccny <- summary[summary$delivery_mode == "ccny", , drop = FALSE]
  c(
    "# Central Store-Access Removal Sensitivity",
    "",
    "## Finding",
    "",
    paste0("- After removing the fixed store-to-zone access legs, estimated in-zone distance is ", store_zone_fmt(ccny$estimated_in_zone_km_per_delivery), " km per CCNY delivery and ", store_zone_fmt(home$estimated_in_zone_km_per_delivery), " km per home delivery."),
    paste0("- The estimated CCNY/home in-zone ratio is ", store_zone_fmt(comparison$estimated_in_zone_ccny_home_ratio), "; the arithmetic home-minus-CCNY difference is ", store_zone_fmt(comparison$estimated_home_minus_ccny_in_zone_km_per_delivery), " km per delivery."),
    "",
    "## Scope",
    "",
    paste0("- Home: ", home$route_records, " complete central Level 3 routes / ", home$completed_deliveries, " verified deliveries."),
    paste0("- CCNY: ", ccny$route_records, " central routes / ", ccny$completed_deliveries, " deliveries."),
    paste0("- Scope audit passed: ", all(scope_reconciliation$scope_reconciliation_pass), ". No incomplete home route enters the calculation."),
    "",
    "## Access Legs",
    "",
    paste0("- Billingstad: ", store_zone_fmt(reference$routed_distance_km[reference$store_id == "billingstad" & reference$direction == "store_to_zone"]), " km outward and ", store_zone_fmt(reference$routed_distance_km[reference$store_id == "billingstad" & reference$direction == "zone_to_store"]), " km inward."),
    paste0("- Furuset: ", store_zone_fmt(reference$routed_distance_km[reference$store_id == "furuset" & reference$direction == "store_to_zone"]), " km outward and ", store_zone_fmt(reference$routed_distance_km[reference$store_id == "furuset" & reference$direction == "zone_to_store"]), " km inward."),
    paste0("- Crossing counts: CCNY uses ", ccny$billingstad_outbound_count, " Billingstad departures and returns; home delivery uses ", home$furuset_outbound_count, " Furuset departures and returns after ", home$manual_override_route_count, " documented route-boundary decisions."),
    paste0("- Explicit-transition-only check before those decisions: CCNY ", store_zone_fmt(comparison$explicit_only_ccny_km_per_delivery), ", home ", store_zone_fmt(comparison$explicit_only_home_km_per_delivery), " km per delivery; ratio ", store_zone_fmt(comparison$explicit_only_ccny_home_ratio), "."),
    "",
    "## Interpretation",
    "",
    "This is an exploratory fixed-gate decomposition of delivery-vehicle route distance. It is not GPS-observed in-zone movement, a causal effect, an emissions result, or a network-congestion estimate. It does not change the observed Level 3 KPI or the P3/P4 models."
  )
}
