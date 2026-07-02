operational_efficiency_metrics <- function(analysis_tables, config = codezero_config()) {
  ensure_codezero_output_stage(config, "cleaned_data")
  ensure_codezero_output_stage(config, "external_enrichment")
  ensure_codezero_output_stage(config, "feature_engineering")
  ensure_codezero_output_stage(config, "analysis_ready")
  ensure_codezero_output_stage(config, "exploratory_analysis", subdirs = c("tables", "figures", "audit", "docs"))
  cleaned_audit_dir <- codezero_output_stage_dir(config, "cleaned_data", "audit")
  enrichment_data_dir <- codezero_output_stage_dir(config, "external_enrichment", "data")
  enrichment_audit_dir <- codezero_output_stage_dir(config, "external_enrichment", "audit")
  enrichment_docs_dir <- codezero_output_stage_dir(config, "external_enrichment", "docs")
  feature_data_dir <- codezero_output_stage_dir(config, "feature_engineering", "data")
  analysis_ready_data_dir <- codezero_analysis_ready_topic_dir(config, "data", "operational_efficiency")
  analysis_ready_audit_dir <- codezero_analysis_ready_topic_dir(config, "audit", "operational_efficiency")
  analysis_ready_docs_dir <- codezero_analysis_ready_topic_dir(config, "docs", "operational_efficiency")
  exploratory_tables_dir <- codezero_output_stage_dir(config, "exploratory_analysis", "tables")
  exploratory_docs_dir <- codezero_output_stage_dir(config, "exploratory_analysis", "docs")

  shipments <- analysis_tables$ikea_delivery_shipments
  ccny_orders_clean <- analysis_tables$ccny_orders_clean
  ccny_route_blocks <- analysis_tables$ccny_route_blocks
  if (is.null(shipments) || is.null(ccny_orders_clean) || is.null(ccny_route_blocks)) {
    stop("Operational efficiency needs shipments, clean CCNY orders, and CCNY route blocks.", call. = FALSE)
  }

  ccny_like_distance_evidence <- build_ccny_like_home_distance_evidence(shipments)
  ccny_simple <- build_simple_ccny_route_distance_outputs(
    ccny_orders_clean,
    ccny_route_blocks,
    ccny_like_distance_evidence
  )
  ccny_simple$ccny_unique_route_patterns <- preserve_existing_osm_route_pattern_columns(
    ccny_simple$ccny_unique_route_patterns,
    file.path(enrichment_data_dir, "ccny_unique_route_patterns.csv")
  )
  ccny_simple <- attach_ccny_analysis_distance_layer(ccny_simple)
  ccny_route_effort <- build_ccny_route_effort(ccny_route_blocks, ccny_like_distance_evidence)
  home_route_effort <- build_home_delivery_route_effort(shipments)
  route_effort_by_mode <- dplyr::bind_rows(ccny_route_effort, home_route_effort)
  route_effort_by_mode <- attach_ccny_analysis_distance_to_route_effort(
    route_effort_by_mode,
    ccny_simple$ccny_route_summary
  )
  route_effort_by_mode <- add_vehicle_load_factor_fields(route_effort_by_mode)
  route_effort_by_mode <- add_route_pilot_scope_flags(route_effort_by_mode)
  pilot_scope_audit <- build_operational_efficiency_pilot_scope_audit(route_effort_by_mode)
  scoped_route_effort <- route_effort_by_mode |>
    dplyr::filter(pilot_scope_status == "in_pilot_scope")
  operational_efficiency_analysis_master_all <- build_operational_efficiency_analysis_master(route_effort_by_mode)
  operational_efficiency_analysis_master <- build_operational_efficiency_analysis_master(scoped_route_effort)
  duplicate_shipment_audit <- build_primary_shipment_duplicate_audit(shipments)
  distance_efficiency_by_mode <- build_distance_efficiency_by_mode(scoped_route_effort)
  vehicle_fuel_mix_by_mode <- build_vehicle_fuel_mix_by_mode(scoped_route_effort)
  vehicle_load_factor_summary <- build_vehicle_load_factor_summary(
    scoped_route_effort,
    scenario = "full_scoped_routes"
  )
  vehicle_load_factor_summary_excluding_over_capacity <- build_vehicle_load_factor_summary(
    scoped_route_effort |>
      dplyr::filter(!load_factor_over_capacity),
    scenario = "full_scoped_routes_excluding_over_capacity"
  )
  notes <- build_operational_efficiency_notes(
    scoped_route_effort,
    distance_efficiency_by_mode,
    vehicle_fuel_mix_by_mode,
    vehicle_load_factor_summary,
    vehicle_load_factor_summary_excluding_over_capacity
  )

  write.csv(
    route_effort_by_mode,
    file.path(feature_data_dir, "route_effort_by_mode.csv"),
    row.names = FALSE
  )
  write.csv(
    operational_efficiency_analysis_master_all,
    file.path(analysis_ready_data_dir, "operational_efficiency_routes_all.csv"),
    row.names = FALSE
  )
  write.csv(
    operational_efficiency_analysis_master,
    file.path(analysis_ready_data_dir, "operational_efficiency_routes.csv"),
    row.names = FALSE
  )
  write.csv(
    pilot_scope_audit,
    file.path(analysis_ready_audit_dir, "operational_efficiency_pilot_scope_audit.csv"),
    row.names = FALSE
  )
  write.csv(
    duplicate_shipment_audit,
    file.path(analysis_ready_audit_dir, "duplicate_shipment_id_audit.csv"),
    row.names = FALSE
  )
  write.csv(
    distance_efficiency_by_mode,
    file.path(exploratory_tables_dir, "distance_efficiency_by_mode.csv"),
    row.names = FALSE
  )
  write.csv(
    vehicle_fuel_mix_by_mode,
    file.path(exploratory_tables_dir, "vehicle_fuel_mix_by_mode.csv"),
    row.names = FALSE
  )
  write.csv(
    vehicle_load_factor_summary,
    file.path(exploratory_tables_dir, "vehicle_load_factor_summary.csv"),
    row.names = FALSE
  )
  write.csv(
    vehicle_load_factor_summary_excluding_over_capacity,
    file.path(exploratory_tables_dir, "vehicle_load_factor_summary_excluding_over_capacity.csv"),
    row.names = FALSE
  )
  write.csv(
    ccny_like_distance_evidence,
    file.path(enrichment_audit_dir, "ccny_like_home_route_distance_evidence.csv"),
    row.names = FALSE
  )
  writeLines(notes, file.path(exploratory_docs_dir, "operational_efficiency_notes.md"))
  write.csv(
    ccny_simple$ccny_delivery_master,
    file.path(feature_data_dir, "ccny_delivery_master.csv"),
    row.names = FALSE
  )
  write.csv(
    ccny_simple$ccny_route_summary,
    file.path(feature_data_dir, "ccny_route_summary.csv"),
    row.names = FALSE
  )
  write.csv(
    ccny_simple$ccny_route_google_distance_inputs,
    file.path(enrichment_data_dir, "ccny_route_google_distance_inputs.csv"),
    row.names = FALSE
  )
  write.csv(
    ccny_simple$ccny_unique_route_patterns,
    file.path(enrichment_data_dir, "ccny_unique_route_patterns.csv"),
    row.names = FALSE
  )
  write.csv(
    ccny_simple$ccny_route_distance_evidence,
    file.path(enrichment_audit_dir, "ccny_route_distance_evidence.csv"),
    row.names = FALSE
  )
  write.csv(
    ccny_simple$ccny_collection_address_audit,
    file.path(enrichment_audit_dir, "ccny_collection_address_audit.csv"),
    row.names = FALSE
  )
  write.csv(
    ccny_simple$ccny_non_delivery_payload_rows,
    file.path(cleaned_audit_dir, "ccny_non_delivery_payload_rows.csv"),
    row.names = FALSE
  )
  writeLines(
    ccny_simple$ccny_route_distance_notes,
    file.path(enrichment_docs_dir, "ccny_route_distance_notes.md")
  )
  output_readme <- build_operational_efficiency_output_readme(
    ccny_simple,
    operational_efficiency_analysis_master,
    duplicate_shipment_audit,
    route_effort_by_mode,
    distance_efficiency_by_mode,
    vehicle_fuel_mix_by_mode,
    vehicle_load_factor_summary,
    vehicle_load_factor_summary_excluding_over_capacity,
    ccny_like_distance_evidence
  )
  writeLines(output_readme, file.path(analysis_ready_docs_dir, "README.md"))

  list(
    claim_family = "operational_efficiency",
    purpose = "Compare CCNY and home-delivery route effort without mixing delivery population and route-distance evidence.",
    ccny_delivery_master = ccny_simple$ccny_delivery_master,
    ccny_route_summary = ccny_simple$ccny_route_summary,
    ccny_route_google_distance_inputs = ccny_simple$ccny_route_google_distance_inputs,
    ccny_unique_route_patterns = ccny_simple$ccny_unique_route_patterns,
    ccny_route_distance_evidence = ccny_simple$ccny_route_distance_evidence,
    ccny_collection_address_audit = ccny_simple$ccny_collection_address_audit,
    ccny_non_delivery_payload_rows = ccny_simple$ccny_non_delivery_payload_rows,
    ccny_route_distance_notes = ccny_simple$ccny_route_distance_notes,
    output_readme = output_readme,
    route_effort_by_mode = route_effort_by_mode,
    scoped_route_effort_by_mode = scoped_route_effort,
    operational_efficiency_analysis_master_all = operational_efficiency_analysis_master_all,
    operational_efficiency_analysis_master = operational_efficiency_analysis_master,
    pilot_scope_audit = pilot_scope_audit,
    duplicate_shipment_id_audit = duplicate_shipment_audit,
    distance_efficiency_by_mode = distance_efficiency_by_mode,
    vehicle_fuel_mix_by_mode = vehicle_fuel_mix_by_mode,
    vehicle_load_factor_summary = vehicle_load_factor_summary,
    vehicle_load_factor_summary_excluding_over_capacity = vehicle_load_factor_summary_excluding_over_capacity,
    ccny_like_home_route_distance_evidence = ccny_like_distance_evidence,
    operational_efficiency_notes = notes,
    output_dir = analysis_ready_data_dir
  )
}

build_ccny_like_home_distance_evidence <- function(shipments) {
  shipments |>
    dplyr::filter(delivery_mode == "ccny_like_home_source", has_non_empty_value(route_slug)) |>
    dplyr::group_by(route_slug) |>
    dplyr::summarise(
      evidence_rows = dplyr::n(),
      route_actual_distance_km = first_non_missing_numeric(route_distance_km_source_value),
      unique_distance_values = dplyr::n_distinct(route_distance_km_source_value[!is.na(route_distance_km_source_value)]),
      route_vehicle_type = first_non_missing_value(home_VehicleType),
      route_vehicle_name = first_non_missing_value(home_VehicleName),
      route_fuel_type = extract_route_tag_value(first_non_missing_value(home_RouteTag), "Fuel"),
      route_vehicle_class = extract_route_tag_value(first_non_missing_value(home_RouteTag), "VehicleType"),
      route_tag = first_non_missing_value(home_RouteTag),
      completed_delivery_rows = sum(status == "Completed" & stop_type == "Delivery", na.rm = TRUE),
      .groups = "drop"
    ) |>
    dplyr::filter(!is.na(route_actual_distance_km))
}

build_simple_ccny_route_distance_outputs <- function(ccny_orders_clean, ccny_route_blocks, ccny_like_distance_evidence) {
  start_address_audit <- build_ccny_address_audit(ccny_orders_clean$StartAddress)
  collection_address_audit <- build_ccny_address_audit(ccny_orders_clean$Address)
  ccny_rows <- ccny_orders_clean |>
    dplyr::mutate(
      ccny_route_id = build_ccny_route_id(source_sheet, ccny_block_id, RouteSlug),
      route_slug = as.character(RouteSlug),
      route_start_address_raw = as.character(StartAddress),
      route_start_address_missing = is.na(StartAddress) | StartAddress == "",
      collection_address_raw = as.character(Address),
      collection_street_key = address_street_key(Address),
      collection_postcode_raw = extract_address_postcode(Address),
      start_street_key = address_street_key(StartAddress),
      start_postcode_raw = extract_address_postcode(StartAddress)
    ) |>
    dplyr::left_join(
      start_address_audit |>
        dplyr::select(
          raw_address,
          route_start_address_for_routing = routing_address
        ) |>
        dplyr::distinct(raw_address, .keep_all = TRUE),
      by = c("route_start_address_raw" = "raw_address")
    ) |>
    dplyr::left_join(
      collection_address_audit |>
        dplyr::select(
          raw_address,
          collection_address_for_routing = routing_address,
          collection_postcode_corrected = postcode_corrected,
          collection_corrected_postcode = corrected_postcode
        ) |>
        dplyr::distinct(raw_address, .keep_all = TRUE),
      by = c("collection_address_raw" = "raw_address")
    )
  ccny_non_delivery_payload_rows <- ccny_rows |>
    dplyr::filter(is_non_delivery_payload_row(ccny_rows))
  ccny_rows_for_routes <- ccny_rows |>
    dplyr::filter(!is_non_delivery_payload_row(ccny_rows))

  route_orders_evidence <- ccny_route_blocks |>
    dplyr::filter(!is.na(route_slug), route_slug != "") |>
    dplyr::select(
      route_slug,
      route_orders_actual_distance_km = route_actual_distance_km,
      route_orders_estimated_distance_km = route_estimated_distance_km,
      route_orders_actual_driving_time_min = route_actual_driving_time_min,
      route_orders_actual_total_time_min = route_actual_total_time_min,
      route_orders_vehicle_type = route_vehicle_type,
      route_orders_vehicle_name = route_vehicle_name,
      route_orders_fuel_type = route_fuel_type,
      route_orders_route_tag = route_tag,
      route_orders_distance_source = route_distance_source,
      route_orders_distance_quality = route_distance_quality
    ) |>
    dplyr::distinct(route_slug, .keep_all = TRUE)

  route_base <- ccny_rows_for_routes |>
    dplyr::group_by(ccny_route_id) |>
    dplyr::summarise(
      source_sheet = first_non_missing_value(source_sheet),
      source_week_num = first_non_missing_numeric(source_week_num),
      ccny_block_id = first_non_missing_numeric(ccny_block_id),
      route_slug = first_non_missing_value(route_slug),
      route_name = collapse_unique_values(RouteName),
      route_date = as.character(as.Date(first_non_missing_value(RouteStart))),
      route_start_address_raw = first_non_missing_value(route_start_address_raw),
      start_address_source_raw = first_non_missing_value(route_start_address_raw),
      start_address_source_raw_missing = all(route_start_address_missing),
      start_address_inferred = infer_start_address_for_routing(
        first_non_missing_value(route_start_address_raw),
        first_non_missing_value(route_name)
      ),
      start_address_source = dplyr::case_when(
        has_non_empty_value(first_non_missing_value(route_start_address_raw)) ~ "raw_start_address",
        has_non_empty_value(infer_start_address_for_routing(
          first_non_missing_value(route_start_address_raw),
          first_non_missing_value(route_name)
        )) ~ "inferred_from_route_name_sender",
        TRUE ~ "missing"
      ),
      route_collection_addresses_raw = collapse_unique_values(collection_address_raw),
      route_collection_addresses_for_routing = collapse_unique_values(collection_address_for_routing),
      route_collection_stop_count = dplyr::n_distinct(collection_address_for_routing[has_non_empty_value(collection_address_for_routing)]),
      same_route_order_count = dplyr::n_distinct(OrderId[has_non_empty_value(OrderId)]),
      same_route_shipment_count = dplyr::n_distinct(ShipmentId[has_non_empty_value(ShipmentId)]),
      same_route_shipment_ids = collapse_unique_values(ShipmentId, max_values = 500L),
      completed_delivery_rows = sum(Status == "Completed" & StopType == "Delivery" & has_non_empty_value(ShipmentId), na.rm = TRUE),
      completed_delivery_shipments = dplyr::n_distinct(
        ShipmentId[Status == "Completed" & StopType == "Delivery" & has_non_empty_value(ShipmentId)]
      ),
      total_weight_kg = sum(suppressWarnings(as.numeric(Act_kg)), na.rm = TRUE),
      total_volume_m3 = sum(suppressWarnings(as.numeric(Act_m3)), na.rm = TRUE),
      ordered_stop_addresses_for_routing = collapse_ordered_route_stops(collection_address_for_routing, StopNumber),
      .groups = "drop"
    ) |>
    dplyr::left_join(route_orders_evidence, by = "route_slug") |>
    dplyr::left_join(
      ccny_like_distance_evidence |>
        dplyr::select(
          route_slug,
          ccny_like_actual_distance_km = route_actual_distance_km,
          ccny_like_vehicle_type = route_vehicle_type,
          ccny_like_vehicle_name = route_vehicle_name,
          ccny_like_fuel_type = route_fuel_type,
          ccny_like_vehicle_class = route_vehicle_class,
          ccny_like_route_tag = route_tag,
          ccny_like_evidence_rows = evidence_rows
        ),
      by = "route_slug"
    )

  route_summary <- assign_simple_ccny_route_distances(route_base)
  route_summary_main <- route_summary |>
    dplyr::transmute(
      ccny_route_id,
      source_sheet,
      source_week_num,
      route_date,
      ccny_block_id,
      route_slug,
      route_name,
      start_address_raw = start_address_source_raw,
      start_address_for_routing,
      start_address_source,
      start_address_was_inferred = start_address_source == "inferred_from_route_name_sender",
      route_start_address_missing = start_address_source_raw_missing,
      collection_addresses_raw = route_collection_addresses_raw,
      collection_addresses_for_routing = route_collection_addresses_for_routing,
      collection_stop_count = route_collection_stop_count,
      same_route_order_count,
      same_route_shipment_count,
      same_route_shipment_ids,
      completed_delivery_rows,
      completed_delivery_shipments,
      total_weight_kg,
      total_volume_m3,
      route_distance_km,
      route_distance_source,
      route_distance_quality,
      route_distance_is_observed,
      vehicle_name,
      vehicle_class,
      fuel_type
    )

  route_distance_evidence <- route_summary |>
    dplyr::select(
      ccny_route_id,
      route_slug,
      dplyr::starts_with("route_orders_"),
      dplyr::starts_with("ccny_like_"),
      route_distance_km,
      route_distance_source,
      route_distance_quality,
      route_distance_is_observed
    )

  route_fields <- route_summary_main |>
    dplyr::select(
      ccny_route_id,
      start_address_raw,
      start_address_for_routing,
      start_address_source,
      collection_addresses_raw,
      collection_addresses_for_routing,
      collection_stop_count,
      same_route_order_count,
      same_route_shipment_count,
      same_route_shipment_ids,
      route_distance_km,
      route_distance_source,
      route_distance_quality,
      route_distance_is_observed,
      vehicle_name,
      vehicle_class,
      fuel_type
    )

  delivery_master <- ccny_rows |>
    dplyr::filter(!is_non_delivery_payload_row(ccny_rows)) |>
    dplyr::left_join(route_fields, by = "ccny_route_id") |>
    dplyr::mutate(
      ccny_delivery_row_type = dplyr::case_when(
        Status == "Completed" & StopType == "Delivery" & has_non_empty_value(ShipmentId) ~ "completed_delivery",
        StopType == "Delivery" & has_non_empty_value(ShipmentId) ~ "non_completed_delivery",
        TRUE ~ "other_ccny_delivery_row"
      ),
      included_in_ccny_delivery_analysis = ccny_delivery_row_type == "completed_delivery",
      order_tag_cc_code = extract_order_tag_flag(OrderTags, "^CC[0-9]+$"),
      order_tag_sender = extract_order_tag_value(OrderTags, "Sender"),
      order_tag_lsc = extract_order_tag_value(OrderTags, "LSC"),
      order_tag_store = extract_order_tag_value(OrderTags, "Store"),
      order_tag_shipment_type = extract_order_tag_value(OrderTags, "ShipmentType"),
      order_tag_work_order = extract_order_tag_value(OrderTags, "WO"),
      order_tag_has_ev = has_order_tag(OrderTags, "EV"),
      order_tag_has_parcel = has_order_tag(OrderTags, "Parcel"),
      order_tag_has_mobile = has_order_tag(OrderTags, "mobile"),
      order_tag_has_sms = has_order_tag(OrderTags, "sms")
    ) |>
    dplyr::select(
      ccny_route_id,
      ccny_delivery_row_type,
      included_in_ccny_delivery_analysis,
      ShipmentId,
      OrderId,
      Address,
      StartAddress,
      RouteSlug,
      RouteName,
      Status,
      StopType,
      Act_kg,
      Act_m3,
      source_sheet,
      .source_row,
      ccny_block_id,
      start_address_for_routing,
      start_address_source,
      route_collection_addresses_raw = collection_addresses_raw,
      route_collection_addresses_for_routing = collection_addresses_for_routing,
      collection_stop_count,
      same_route_shipment_count,
      same_route_order_count,
      same_route_shipment_ids,
      route_distance_km,
      route_distance_source = route_distance_source.y,
      route_distance_quality = route_distance_quality.y,
      route_distance_is_observed,
      vehicle_name,
      vehicle_class,
      fuel_type,
      Carrier,
      StopNumber,
      RouteStart,
      RouteEnd,
      OrderTags,
      order_tag_cc_code,
      order_tag_sender,
      order_tag_store,
      order_tag_shipment_type,
      order_tag_work_order,
      order_tag_has_ev,
      order_tag_has_parcel,
      order_tag_has_mobile,
      order_tag_has_sms,
      source_week_num
    )

  google_inputs <- route_summary_main |>
    dplyr::mutate(
      origin_address = start_address_for_routing,
      stop_addresses = route_summary$ordered_stop_addresses_for_routing,
      return_to_origin_assumed = TRUE,
      google_distance_ready = has_non_empty_value(origin_address) & has_non_empty_value(stop_addresses)
    ) |>
    dplyr::select(
      ccny_route_id,
      route_slug,
      route_date,
      origin_address,
      stop_addresses,
      return_to_origin_assumed,
      google_distance_ready,
      route_distance_km,
      route_distance_source,
      route_distance_quality
    )

  unique_route_patterns <- build_ccny_unique_route_patterns(google_inputs, route_summary_main)

  list(
    ccny_delivery_master = delivery_master,
    ccny_route_summary = route_summary_main,
    ccny_route_google_distance_inputs = google_inputs,
    ccny_unique_route_patterns = unique_route_patterns,
    ccny_route_distance_evidence = route_distance_evidence,
    ccny_collection_address_audit = collection_address_audit,
    ccny_non_delivery_payload_rows = ccny_non_delivery_payload_rows,
    ccny_route_distance_notes = build_ccny_route_distance_notes(delivery_master, route_summary_main, google_inputs)
  )
}

assign_simple_ccny_route_distances <- function(route_summary) {
  route_summary$route_distance_km <- dplyr::coalesce(
    route_summary$route_orders_actual_distance_km,
    route_summary$ccny_like_actual_distance_km
  )
  route_summary$route_distance_source <- dplyr::case_when(
    !is.na(route_summary$route_orders_actual_distance_km) ~ route_summary$route_orders_distance_source,
    !is.na(route_summary$ccny_like_actual_distance_km) ~ "ccny_like_home_source_by_route_slug",
    TRUE ~ NA_character_
  )
  route_summary$route_distance_quality <- dplyr::case_when(
    !is.na(route_summary$route_orders_actual_distance_km) ~ route_summary$route_orders_distance_quality,
    !is.na(route_summary$ccny_like_actual_distance_km) ~ "observed_context_route_distance",
    TRUE ~ "not_estimated"
  )
  invalid_zero_distance <- !is.na(route_summary$route_distance_km) & route_summary$route_distance_km <= 0
  route_summary$route_distance_km[invalid_zero_distance] <- NA_real_
  route_summary$route_distance_source[invalid_zero_distance] <- "invalid_zero_distance_removed"
  route_summary$route_distance_quality[invalid_zero_distance] <- "invalid_zero_distance"

  route_summary$vehicle_type <- dplyr::coalesce(route_summary$route_orders_vehicle_type, route_summary$ccny_like_vehicle_type)
  route_summary$vehicle_name <- dplyr::coalesce(route_summary$route_orders_vehicle_name, route_summary$ccny_like_vehicle_name)
  route_summary$vehicle_class <- dplyr::coalesce(
    extract_route_tag_value_vector(route_summary$route_orders_route_tag, "VehicleType"),
    route_summary$ccny_like_vehicle_class
  )
  route_summary$fuel_type <- dplyr::coalesce(route_summary$route_orders_fuel_type, route_summary$ccny_like_fuel_type)
  route_summary$start_address_for_routing <- route_summary$start_address_inferred

  observed <- route_summary[
    !is.na(route_summary$route_distance_km) &
      route_summary$route_distance_quality != "invalid_zero_distance",
  ]
  if (nrow(observed) == 0) {
    route_summary$route_distance_is_observed <- FALSE
    return(route_summary)
  }

  median_start_address_set <- observed |>
    dplyr::group_by(start_address_for_routing, route_collection_addresses_for_routing) |>
    dplyr::summarise(imputed_start_address_set = median(route_distance_km, na.rm = TRUE), .groups = "drop")
  median_address_set <- observed |>
    dplyr::group_by(route_collection_addresses_for_routing) |>
    dplyr::summarise(imputed_address_set = median(route_distance_km, na.rm = TRUE), .groups = "drop")
  median_address_count <- observed |>
    dplyr::group_by(route_collection_stop_count) |>
    dplyr::summarise(imputed_address_count = median(route_distance_km, na.rm = TRUE), .groups = "drop")

  route_summary <- route_summary |>
    dplyr::left_join(median_start_address_set, by = c("start_address_for_routing", "route_collection_addresses_for_routing")) |>
    dplyr::left_join(median_address_set, by = "route_collection_addresses_for_routing") |>
    dplyr::left_join(median_address_count, by = "route_collection_stop_count")

  needs_imputation <- is.na(route_summary$route_distance_km) &
    route_summary$route_distance_quality != "invalid_zero_distance"
  route_summary$route_distance_km[needs_imputation] <- dplyr::coalesce(
    route_summary$imputed_start_address_set[needs_imputation],
    route_summary$imputed_address_set[needs_imputation],
    route_summary$imputed_address_count[needs_imputation]
  )
  route_summary$route_distance_source[needs_imputation] <- dplyr::case_when(
    !is.na(route_summary$imputed_start_address_set[needs_imputation]) ~ "imputed_observed_ccny_same_start_and_collection_set",
    !is.na(route_summary$imputed_address_set[needs_imputation]) ~ "imputed_observed_ccny_same_collection_set",
    !is.na(route_summary$imputed_address_count[needs_imputation]) ~ "imputed_observed_ccny_same_collection_address_count",
    TRUE ~ NA_character_
  )
  route_summary$route_distance_quality[needs_imputation] <- dplyr::case_when(
    !is.na(route_summary$imputed_start_address_set[needs_imputation]) ~ "imputed_same_start_and_collection_set",
    !is.na(route_summary$imputed_address_set[needs_imputation]) ~ "imputed_same_collection_set",
    !is.na(route_summary$imputed_address_count[needs_imputation]) ~ "imputed_same_collection_address_count",
    TRUE ~ "not_estimated"
  )

  route_summary$route_distance_is_observed <- route_summary$route_distance_quality %in% c(
    "observed_actual",
    "observed_estimated",
    "observed_context_route_distance"
  )
  route_summary$imputed_start_address_set <- NULL
  route_summary$imputed_address_set <- NULL
  route_summary$imputed_address_count <- NULL
  route_summary
}

build_ccny_route_id <- function(source_sheet, ccny_block_id, route_slug) {
  route_slug <- ifelse(is.na(route_slug) | route_slug == "", "missing_route_slug", route_slug)
  paste(source_sheet, ccny_block_id, route_slug, sep = ":")
}

is_non_delivery_payload_row <- function(data) {
  missing_route <- !has_non_empty_value(data$RouteSlug)
  missing_delivery_markers <- !has_non_empty_value(data$ShipmentId) &
    !has_non_empty_value(data$Address) &
    !has_non_empty_value(data$Status) &
    !has_non_empty_value(data$StopType)
  missing_route & missing_delivery_markers
}

split_order_tags <- function(order_tags) {
  order_tags <- as.character(order_tags)
  lapply(order_tags, function(tags) {
    if (is.na(tags) || tags == "") {
      return(character(0))
    }
    parts <- trimws(unlist(strsplit(tags, ",[[:space:]]*")))
    parts[parts != ""]
  })
}

extract_order_tag_value <- function(order_tags, key) {
  tag_parts <- split_order_tags(order_tags)
  prefix <- paste0(key, ":")
  vapply(tag_parts, function(parts) {
    matched <- parts[startsWith(parts, prefix)]
    if (length(matched) == 0) {
      return(NA_character_)
    }
    sub(paste0("^", prefix), "", matched[1])
  }, character(1))
}

extract_order_tag_flag <- function(order_tags, pattern) {
  tag_parts <- split_order_tags(order_tags)
  vapply(tag_parts, function(parts) {
    matched <- parts[grepl(pattern, parts)]
    if (length(matched) == 0) {
      return(NA_character_)
    }
    matched[1]
  }, character(1))
}

has_order_tag <- function(order_tags, tag) {
  tag_parts <- split_order_tags(order_tags)
  vapply(tag_parts, function(parts) tag %in% parts, logical(1))
}

infer_start_address_for_routing <- function(raw_start_address, route_name) {
  raw_routing <- routing_address_from_raw(raw_start_address)
  inferred <- dplyr::case_when(
    has_non_empty_value(raw_routing) ~ raw_routing,
    grepl("^091", route_name) ~ "Nesbruveien 40 1396 Billingstad, Norway",
    grepl("^095", route_name) ~ "Strømsveien 303 Box 100 1081 Oslo, Norway",
    TRUE ~ NA_character_
  )
  inferred
}

canonical_route_address <- function(address) {
  address <- trimws(tolower(as.character(address)))
  address[address == "" | is.na(address)] <- NA_character_
  address <- gsub("[,]+", " ", address)
  address <- gsub("\\s+", " ", address)
  has_postcode <- !is.na(address) & grepl("\\b[0-9]{4}\\b", address)
  address[has_postcode] <- sub("^(.*?\\b[0-9]{4}\\b).*$", "\\1", address[has_postcode], perl = TRUE)
  trimws(address)
}

address_street_key <- function(address) {
  canonical <- canonical_route_address(address)
  ifelse(is.na(canonical), NA_character_, trimws(sub("\\s+[0-9]{4}$", "", canonical)))
}

extract_address_postcode <- function(address) {
  address <- as.character(address)
  match_pos <- regexpr("\\b[0-9]{4}\\b", address, perl = TRUE)
  match <- rep(NA_character_, length(address))
  has_match <- !is.na(match_pos) & match_pos > 0
  match[has_match] <- substr(
    address[has_match],
    match_pos[has_match],
    match_pos[has_match] + attr(match_pos, "match.length")[has_match] - 1L
  )
  match
}

routing_address_from_raw <- function(address) {
  street_key <- address_street_key(address)
  routing_street_key <- complete_ccny_missing_street_number(street_key)
  postcode <- extract_address_postcode(address)
  place <- route_place_from_postcode(postcode)
  ifelse(
    is.na(routing_street_key) | routing_street_key == "" | is.na(postcode) | postcode == "",
    NA_character_,
    paste(title_case_address(routing_street_key), postcode, route_place_country(place))
  )
}

complete_ccny_missing_street_number <- function(street_key) {
  dplyr::case_when(
    street_key == "bjølsengata" ~ "bjølsengata 1",
    street_key == "lysehagan" ~ "lysehagan 61",
    street_key == "vogtsgate 53" ~ "vogts gate 53",
    street_key == "møllergata 7" ~ "stortorvet 7",
    TRUE ~ street_key
  )
}

route_place_from_postcode <- function(postcode) {
  postcode <- as.character(postcode)
  dplyr::case_when(
    postcode == "1396" ~ "Billingstad",
    postcode == "1400" ~ "Ski",
    postcode == "1711" ~ "Sarpsborg",
    grepl("^(0[1-9]|1[0-2])", postcode) ~ "Oslo",
    TRUE ~ ""
  )
}

route_place_country <- function(place) {
  ifelse(is.na(place) | place == "", "Norway", paste0(place, ", Norway"))
}

title_case_address <- function(x) {
  vapply(strsplit(x, "\\s+"), function(parts) {
    paste(
      vapply(parts, function(part) {
        if (grepl("^[0-9]+$", part)) {
          return(part)
        }
        paste0(toupper(substr(part, 1, 1)), substr(part, 2, nchar(part)))
      }, character(1)),
      collapse = " "
    )
  }, character(1))
}

build_ccny_address_audit <- function(address) {
  data <- data.frame(
    raw_address = as.character(address),
    street_key = address_street_key(address),
    routing_street_key = complete_ccny_missing_street_number(address_street_key(address)),
    raw_postcode = extract_address_postcode(address),
    routing_address = routing_address_from_raw(address),
    stringsAsFactors = FALSE
  )

  postcode_counts <- data |>
    dplyr::filter(has_non_empty_value(street_key), has_non_empty_value(raw_postcode)) |>
    dplyr::group_by(street_key, raw_postcode) |>
    dplyr::summarise(postcode_rows = dplyr::n(), .groups = "drop")

  dominant_postcodes <- postcode_counts |>
    dplyr::arrange(street_key, dplyr::desc(postcode_rows), raw_postcode) |>
    dplyr::group_by(street_key) |>
    dplyr::summarise(
      corrected_postcode = dplyr::first(raw_postcode),
      postcode_variants = dplyr::n(),
      .groups = "drop"
    )

  data |>
    dplyr::group_by(raw_address, street_key, routing_street_key, raw_postcode, routing_address) |>
    dplyr::summarise(rows = dplyr::n(), .groups = "drop") |>
    dplyr::left_join(dominant_postcodes, by = "street_key") |>
    dplyr::mutate(
      postcode_corrected = has_non_empty_value(raw_postcode) &
        has_non_empty_value(corrected_postcode) &
        raw_postcode != corrected_postcode,
      correction_reason = dplyr::case_when(
        is.na(raw_address) | raw_address == "" ~ "missing_raw_address",
        postcode_corrected ~ "same_street_key_dominant_postcode",
        routing_street_key != street_key ~ "street_number_added_for_routing",
        postcode_variants > 1 ~ "same_street_key_postcode_checked",
        TRUE ~ "no_correction"
      ),
      routing_address = ifelse(
        has_non_empty_value(routing_street_key) & has_non_empty_value(corrected_postcode),
        paste(
          title_case_address(routing_street_key),
          corrected_postcode,
          route_place_country(route_place_from_postcode(corrected_postcode))
        ),
        routing_address
      )
    ) |>
    dplyr::arrange(street_key, raw_postcode, raw_address)
}

collapse_ordered_route_stops <- function(address, stop_number) {
  data <- data.frame(
    address = as.character(address),
    stop_number = suppressWarnings(as.numeric(stop_number)),
    stringsAsFactors = FALSE
  )
  data <- data[!is.na(data$address) & data$address != "", ]
  if (nrow(data) == 0) {
    return(NA_character_)
  }
  data <- data[order(is.na(data$stop_number), data$stop_number, data$address), ]
  paste(unique(data$address), collapse = " | ")
}

build_ccny_route_distance_notes <- function(delivery_master, route_summary, google_inputs) {
  c(
    "# CCNY Route Distance Notes",
    "",
    "## Purpose",
    "",
    "- Creates a simple CCNY delivery master from the pure CCNY workbook only.",
    "- Preserves route start address and collection-point addresses for every route.",
    "- Uses `ccny_like_home_source` only as route-distance evidence by `RouteSlug`; it does not contribute delivery rows or stop addresses.",
    "",
    "## Current Coverage",
    "",
    paste0("- CCNY master rows: ", nrow(delivery_master)),
    paste0("- CCNY route summary rows: ", nrow(route_summary)),
    paste0("- Routes with observed/context distance: ", sum(route_summary$route_distance_is_observed, na.rm = TRUE)),
    paste0("- Routes with imputed distance: ", sum(!route_summary$route_distance_is_observed & !is.na(route_summary$route_distance_km), na.rm = TRUE)),
    paste0("- Routes still missing distance: ", sum(is.na(route_summary$route_distance_km))),
    paste0("- Google distance input rows ready: ", sum(google_inputs$google_distance_ready, na.rm = TRUE)),
    "",
    "## Route Pattern Distance Reliability",
    "",
    "- `ccny_unique_route_patterns.csv` groups CCNY route-days by origin and ordered collection stops, with return to origin treated as an explicit assumption.",
    "- `route_distance_km_current_range` is `route_distance_km_current_max - route_distance_km_current_min` within each route pattern.",
    "- `current_distance_reliability_flag` uses this rule: `single_observation` for one route-day; `missing_current_distance` when no current distance exists; `low_within_pattern_variability` for 0-10 km range; `moderate_within_pattern_variability` for >10-25 km range; `high_within_pattern_variability` for >25 km range.",
    "- High within-pattern variability means the current distance evidence should be treated as provisional rather than a final physical route-distance estimate.",
    "",
    "## Outputs",
    "",
    "- `outputs/06_feature_engineering/data/ccny_delivery_master.csv`",
    "- `outputs/06_feature_engineering/data/ccny_route_summary.csv`",
    "- `outputs/05_external_enrichment/data/ccny_route_google_distance_inputs.csv`"
  )
}

preserve_existing_osm_route_pattern_columns <- function(route_patterns, existing_path) {
  osm_columns <- c(
    "osm_route_distance_km",
    "osm_route_duration_min",
    "osm_route_provider",
    "osm_route_profile",
    "osm_route_status",
    "osm_route_error",
    "osm_distance_retrieved_at",
    "current_median_minus_osm_km",
    "current_median_vs_osm_abs_diff_km",
    "current_median_vs_osm_pct_diff",
    "current_median_vs_osm_ratio",
    "current_vs_osm_distance_flag"
  )
  if (!file.exists(existing_path)) {
    return(route_patterns)
  }

  existing <- read.csv(existing_path, stringsAsFactors = FALSE)
  existing_osm_columns <- intersect(osm_columns, names(existing))
  if (length(existing_osm_columns) == 0) {
    return(route_patterns)
  }

  route_patterns |>
    dplyr::left_join(
      existing |>
        dplyr::select(ccny_route_pattern_id, dplyr::all_of(existing_osm_columns)),
      by = "ccny_route_pattern_id"
    )
}

build_ccny_unique_route_patterns <- function(google_inputs, route_summary) {
  pattern_base <- google_inputs |>
    dplyr::left_join(
      route_summary |>
        dplyr::select(
          ccny_route_id,
          collection_stop_count,
          completed_delivery_rows,
          completed_delivery_shipments,
          total_weight_kg,
          total_volume_m3
        ),
      by = "ccny_route_id"
    ) |>
    dplyr::mutate(
      route_pattern_key = paste(origin_address, stop_addresses, sep = " -> ")
    )

  pattern_summary <- pattern_base |>
    dplyr::group_by(
      route_pattern_key,
      origin_address,
      stop_addresses,
      return_to_origin_assumed,
      google_distance_ready
    ) |>
    dplyr::summarise(
      route_pattern_count = dplyr::n(),
      unique_route_slugs = dplyr::n_distinct(route_slug[has_non_empty_value(route_slug)]),
      unique_stop_count = first_non_missing_numeric(collection_stop_count),
      total_completed_delivery_rows = sum(completed_delivery_rows, na.rm = TRUE),
      total_completed_delivery_shipments = sum(completed_delivery_shipments, na.rm = TRUE),
      total_weight_kg = sum(total_weight_kg, na.rm = TRUE),
      total_volume_m3 = sum(total_volume_m3, na.rm = TRUE),
      example_ccny_route_id = first_non_missing_value(ccny_route_id),
      example_route_slug = first_non_missing_value(route_slug),
      example_route_date = first_non_missing_value(route_date),
      route_distance_km_current_median = median(route_distance_km, na.rm = TRUE),
      route_distance_km_current_min = min(route_distance_km, na.rm = TRUE),
      route_distance_km_current_max = max(route_distance_km, na.rm = TRUE),
      route_distance_km_current_q25 = as.numeric(stats::quantile(route_distance_km, probs = 0.25, na.rm = TRUE, names = FALSE)),
      route_distance_km_current_q75 = as.numeric(stats::quantile(route_distance_km, probs = 0.75, na.rm = TRUE, names = FALSE)),
      route_distance_km_current_sd = stats::sd(route_distance_km, na.rm = TRUE),
      distance_quality_mix = collapse_unique_values(route_distance_quality),
      distance_source_mix = collapse_unique_values(route_distance_source),
      route_ids = collapse_unique_values(ccny_route_id, max_values = 500L),
      .groups = "drop"
    ) |>
    dplyr::arrange(dplyr::desc(route_pattern_count), origin_address, stop_addresses)

  invalid_distance <- is.infinite(pattern_summary$route_distance_km_current_median) |
    is.nan(pattern_summary$route_distance_km_current_median)
  pattern_summary$route_distance_km_current_median[invalid_distance] <- NA_real_
  pattern_summary$route_distance_km_current_min[is.infinite(pattern_summary$route_distance_km_current_min)] <- NA_real_
  pattern_summary$route_distance_km_current_max[is.infinite(pattern_summary$route_distance_km_current_max)] <- NA_real_
  pattern_summary$route_distance_km_current_q25[is.infinite(pattern_summary$route_distance_km_current_q25)] <- NA_real_
  pattern_summary$route_distance_km_current_q75[is.infinite(pattern_summary$route_distance_km_current_q75)] <- NA_real_
  pattern_summary$route_distance_km_current_sd[is.nan(pattern_summary$route_distance_km_current_sd)] <- NA_real_

  pattern_summary |>
    dplyr::mutate(
      ccny_route_pattern_id = sprintf("ccny_pattern_%03d", dplyr::row_number()),
      route_distance_km_current_range = route_distance_km_current_max - route_distance_km_current_min,
      route_distance_km_current_iqr = route_distance_km_current_q75 - route_distance_km_current_q25,
      route_distance_km_current_cv = route_distance_km_current_sd / route_distance_km_current_median,
      current_distance_reliability_flag = dplyr::case_when(
        route_pattern_count <= 1 ~ "single_observation",
        is.na(route_distance_km_current_range) ~ "missing_current_distance",
        route_distance_km_current_range > 25 ~ "high_within_pattern_variability",
        route_distance_km_current_range > 10 ~ "moderate_within_pattern_variability",
        TRUE ~ "low_within_pattern_variability"
      )
    ) |>
    dplyr::select(
      ccny_route_pattern_id,
      route_pattern_count,
      origin_address,
      stop_addresses,
      return_to_origin_assumed,
      google_distance_ready,
      unique_stop_count,
      unique_route_slugs,
      total_completed_delivery_rows,
      total_completed_delivery_shipments,
      total_weight_kg,
      total_volume_m3,
      route_distance_km_current_median,
      route_distance_km_current_min,
      route_distance_km_current_max,
      route_distance_km_current_q25,
      route_distance_km_current_q75,
      route_distance_km_current_range,
      route_distance_km_current_iqr,
      route_distance_km_current_cv,
      current_distance_reliability_flag,
      distance_quality_mix,
      distance_source_mix,
      example_ccny_route_id,
      example_route_slug,
      example_route_date,
      route_ids
    )
}

attach_ccny_analysis_distance_layer <- function(ccny_simple) {
  required <- c(
    "ccny_route_pattern_id",
    "origin_address",
    "stop_addresses",
    "osm_route_distance_km",
    "osm_route_status",
    "current_median_minus_osm_km",
    "current_vs_osm_distance_flag"
  )
  if (!all(required %in% names(ccny_simple$ccny_unique_route_patterns))) {
    return(ccny_simple)
  }

  route_pattern_lookup <- ccny_simple$ccny_unique_route_patterns |>
    dplyr::select(
      ccny_route_pattern_id,
      origin_address,
      stop_addresses,
      osm_route_distance_km,
      osm_route_duration_min,
      osm_route_provider,
      osm_route_profile,
      osm_route_status,
      current_median_minus_osm_km,
      current_median_vs_osm_abs_diff_km,
      current_median_vs_osm_pct_diff,
      current_median_vs_osm_ratio,
      current_vs_osm_distance_flag
    )

  route_distance_layer <- ccny_simple$ccny_route_google_distance_inputs |>
    dplyr::select(ccny_route_id, origin_address, stop_addresses) |>
    dplyr::left_join(route_pattern_lookup, by = c("origin_address", "stop_addresses")) |>
    dplyr::mutate(
      recorded_route_distance_km = ccny_simple$ccny_route_summary$route_distance_km[
        match(ccny_route_id, ccny_simple$ccny_route_summary$ccny_route_id)
      ],
      recorded_route_distance_source = ccny_simple$ccny_route_summary$route_distance_source[
        match(ccny_route_id, ccny_simple$ccny_route_summary$ccny_route_id)
      ],
      recorded_route_distance_quality = ccny_simple$ccny_route_summary$route_distance_quality[
        match(ccny_route_id, ccny_simple$ccny_route_summary$ccny_route_id)
      ],
      route_distance_km_for_analysis = dplyr::if_else(
        !is.na(osm_route_status) & osm_route_status == "ok" & !is.na(osm_route_distance_km),
        osm_route_distance_km,
        NA_real_
      ),
      route_distance_source_for_analysis = dplyr::case_when(
        !is.na(route_distance_km_for_analysis) ~ "ors_route_pattern",
        TRUE ~ "missing_ors_route_pattern"
      ),
      route_distance_quality_for_analysis = dplyr::case_when(
        !is.na(route_distance_km_for_analysis) ~ "modelled_clean_route_pattern",
        TRUE ~ "missing_modelled_distance"
      ),
      route_distance_is_modelled_for_analysis = !is.na(route_distance_km_for_analysis),
      recorded_minus_modelled_distance_km = recorded_route_distance_km - route_distance_km_for_analysis,
      recorded_vs_modelled_distance_flag = current_vs_osm_distance_flag
    ) |>
    dplyr::select(
      ccny_route_id,
      ccny_route_pattern_id,
      route_distance_km_for_analysis,
      route_distance_source_for_analysis,
      route_distance_quality_for_analysis,
      route_distance_is_modelled_for_analysis,
      osm_route_distance_km,
      osm_route_duration_min,
      osm_route_provider,
      osm_route_profile,
      osm_route_status,
      recorded_route_distance_km,
      recorded_route_distance_source,
      recorded_route_distance_quality,
      recorded_minus_modelled_distance_km,
      current_median_minus_osm_km,
      current_median_vs_osm_abs_diff_km,
      current_median_vs_osm_pct_diff,
      current_median_vs_osm_ratio,
      recorded_vs_modelled_distance_flag
    )

  ccny_simple$ccny_route_summary <- ccny_simple$ccny_route_summary |>
    dplyr::left_join(route_distance_layer, by = "ccny_route_id")

  ccny_simple$ccny_delivery_master <- ccny_simple$ccny_delivery_master |>
    dplyr::left_join(route_distance_layer, by = "ccny_route_id")

  ccny_simple
}

attach_ccny_analysis_distance_to_route_effort <- function(route_effort_by_mode, ccny_route_summary) {
  if (!"route_distance_km_for_analysis" %in% names(ccny_route_summary)) {
    route_effort_by_mode$route_distance_km_for_analysis <- route_effort_by_mode$route_distance_km
    route_effort_by_mode$route_distance_source_for_analysis <- route_effort_by_mode$route_distance_source
    route_effort_by_mode$route_distance_quality_for_analysis <- route_effort_by_mode$route_distance_quality
    route_effort_by_mode$route_distance_is_modelled_for_analysis <- FALSE
    return(route_effort_by_mode)
  }

  analysis_distance <- ccny_route_summary |>
    dplyr::select(
      route_key = ccny_route_id,
      route_distance_km_for_analysis,
      route_distance_source_for_analysis,
      route_distance_quality_for_analysis,
      route_distance_is_modelled_for_analysis,
      ccny_route_pattern_id,
      recorded_route_distance_km,
      recorded_minus_modelled_distance_km,
      recorded_vs_modelled_distance_flag
    )

  route_effort_by_mode |>
    dplyr::left_join(analysis_distance, by = "route_key") |>
    dplyr::mutate(
      route_distance_km_for_analysis = dplyr::case_when(
        delivery_mode == "ccny" ~ route_distance_km_for_analysis,
        TRUE ~ route_distance_km
      ),
      route_distance_source_for_analysis = dplyr::case_when(
        delivery_mode == "ccny" ~ route_distance_source_for_analysis,
        delivery_mode == "home_delivery" ~ route_distance_source,
        TRUE ~ NA_character_
      ),
      route_distance_quality_for_analysis = dplyr::case_when(
        delivery_mode == "ccny" ~ route_distance_quality_for_analysis,
        delivery_mode == "home_delivery" ~ route_distance_quality,
        TRUE ~ NA_character_
      ),
      route_distance_is_modelled_for_analysis = dplyr::case_when(
        delivery_mode == "ccny" ~ route_distance_is_modelled_for_analysis,
        TRUE ~ FALSE
      )
    )
}

add_route_pilot_scope_flags <- function(route_effort_by_mode) {
  scope_rows <- lapply(seq_len(nrow(route_effort_by_mode)), function(i) {
    classify_route_pilot_scope(
      addresses = route_effort_by_mode$addresses[i],
      postcodes = route_effort_by_mode$postcodes[i]
    )
  })
  scope <- dplyr::bind_rows(scope_rows)
  dplyr::bind_cols(route_effort_by_mode, scope)
}

classify_route_pilot_scope <- function(addresses, postcodes) {
  address_values <- split_collapsed_values(addresses)
  postcode_values <- split_collapsed_values(postcodes)
  stop_count <- max(length(address_values), length(postcode_values))

  if (stop_count == 0) {
    return(data.frame(
      pilot_scope_status = "ambiguous_pilot_scope",
      pilot_scope_reason = "missing_route_geography",
      pilot_scope_rule = "all_stops_must_be_classified_as_oslo_pilot_scope",
      pilot_scope_stop_count = 0L,
      pilot_scope_in_scope_stop_count = 0L,
      pilot_scope_out_of_scope_stop_count = 0L,
      pilot_scope_ambiguous_stop_count = 0L,
      pilot_scope_out_of_scope_examples = NA_character_,
      pilot_scope_ambiguous_examples = NA_character_,
      stringsAsFactors = FALSE
    ))
  }

  stop_rows <- lapply(seq_len(stop_count), function(i) {
    address <- value_or_na(address_values, i)
    postcode <- value_or_na(postcode_values, i)
    classify_pilot_scope_stop(address, postcode)
  })
  stops <- dplyr::bind_rows(stop_rows)
  out_count <- sum(stops$scope_status == "out_of_scope")
  ambiguous_count <- sum(stops$scope_status == "ambiguous")
  in_count <- sum(stops$scope_status == "in_scope")

  status <- dplyr::case_when(
    out_count > 0 ~ "out_of_pilot_scope",
    ambiguous_count > 0 ~ "ambiguous_pilot_scope",
    TRUE ~ "in_pilot_scope"
  )
  reason <- dplyr::case_when(
    status == "out_of_pilot_scope" ~ "one_or_more_stops_outside_oslo_pilot_scope",
    status == "ambiguous_pilot_scope" ~ "one_or_more_stops_missing_or_ambiguous_for_scope",
    TRUE ~ "all_stops_classified_as_oslo_pilot_scope"
  )

  data.frame(
    pilot_scope_status = status,
    pilot_scope_reason = reason,
    pilot_scope_rule = "all_stops_must_be_classified_as_oslo_pilot_scope",
    pilot_scope_stop_count = nrow(stops),
    pilot_scope_in_scope_stop_count = in_count,
    pilot_scope_out_of_scope_stop_count = out_count,
    pilot_scope_ambiguous_stop_count = ambiguous_count,
    pilot_scope_out_of_scope_examples = collapse_unique_values(stops$location_text[stops$scope_status == "out_of_scope"], max_values = 5L),
    pilot_scope_ambiguous_examples = collapse_unique_values(stops$location_text[stops$scope_status == "ambiguous"], max_values = 5L),
    stringsAsFactors = FALSE
  )
}

classify_pilot_scope_stop <- function(address, postcode) {
  location_text <- trimws(paste(address, postcode, sep = " "))
  location_text <- gsub("\\s+", " ", location_text)
  address_postcode <- extract_postcode_from_text(address)
  source_postcode <- suppressWarnings(as.integer(gsub("[^0-9]", "", as.character(postcode))))
  postcode_int <- dplyr::coalesce(address_postcode, source_postcode)
  in_oslo_postcode_range <- !is.na(postcode_int) & postcode_int >= 1L & postcode_int <= 1295L
  has_oslo_text <- has_oslo_pilot_text(location_text)
  has_non_oslo_text <- has_non_oslo_text(location_text)

  scope_status <- dplyr::case_when(
    has_non_oslo_text ~ "out_of_scope",
    in_oslo_postcode_range & has_oslo_text ~ "in_scope",
    in_oslo_postcode_range & !has_non_oslo_text & has_non_empty_value(location_text) ~ "in_scope",
    !is.na(postcode_int) & !in_oslo_postcode_range ~ "out_of_scope",
    TRUE ~ "ambiguous"
  )
  reason <- dplyr::case_when(
    has_non_oslo_text ~ "explicit_non_oslo_location_text",
    in_oslo_postcode_range & has_oslo_text ~ "oslo_postcode_and_oslo_text",
    in_oslo_postcode_range & !has_non_oslo_text & has_non_empty_value(location_text) ~ "oslo_postcode_range_without_non_oslo_text",
    !is.na(postcode_int) & !in_oslo_postcode_range ~ "postcode_outside_oslo_range",
    TRUE ~ "missing_or_ambiguous_location"
  )

  data.frame(
    scope_status = scope_status,
    scope_reason = reason,
    address = ifelse(is.na(address), NA_character_, as.character(address)),
    postcode = ifelse(is.na(postcode), NA_character_, as.character(postcode)),
    postcode_int = postcode_int,
    location_text = ifelse(location_text == "", NA_character_, location_text),
    stringsAsFactors = FALSE
  )
}

extract_postcode_from_text <- function(text) {
  if (is.na(text) || text == "") {
    return(NA_integer_)
  }
  matches <- regmatches(as.character(text), gregexpr("\\b[0-9]{4}\\b", as.character(text), perl = TRUE))[[1]]
  matches <- matches[matches != ""]
  if (length(matches) == 0) {
    return(NA_integer_)
  }
  as.integer(matches[[length(matches)]])
}

has_oslo_pilot_text <- function(text) {
  text <- tolower(as.character(text))
  pattern <- paste(c(
    "oslo",
    "sentrum",
    "majorstuen",
    "grünerløkka",
    "grunerløkka",
    "grunerlokka",
    "frogner",
    "ullern",
    "sagene",
    "torshov",
    "gamle oslo",
    "bydel",
    "nordstrand",
    "holmlia",
    "prinsdal",
    "røa",
    "roa",
    "kjelsås",
    "kjelsas",
    "st\\.hanshaugen",
    "st hanshaugen",
    "linderud",
    "bjølsen",
    "bjolsen",
    "løren",
    "loren",
    "sinsen",
    "veitvet"
  ), collapse = "|")
  grepl(pattern, text)
}

has_non_oslo_text <- function(text) {
  text <- tolower(as.character(text))
  pattern <- paste(c(
    "sarpsborg",
    "\\bski\\b",
    "trondheim",
    "nordre toten",
    "kristiansand",
    "sjusjøen",
    "sjusjoen",
    "vikhammer",
    "kløfta",
    "klofta",
    "stavanger",
    "bryne",
    "skreia",
    "bergen",
    "kleppe",
    "revetal",
    "stavsjø",
    "stavsjo",
    "orre",
    "ågotnes",
    "agotnes",
    "jørpeland",
    "loddefjord",
    "kirkenær",
    "kirkenaer",
    "lillestrøm",
    "lillestrom"
  ), collapse = "|")
  grepl(pattern, text)
}

split_collapsed_values <- function(x) {
  if (is.na(x) || x == "") {
    return(character(0))
  }
  values <- trimws(strsplit(as.character(x), "\\|", fixed = FALSE)[[1]])
  values <- values[values != "" & !grepl("^\\.\\.\\. \\+", values)]
  values
}

value_or_na <- function(values, index) {
  if (index > length(values)) {
    return(NA_character_)
  }
  values[[index]]
}

build_operational_efficiency_pilot_scope_audit <- function(route_effort_by_mode) {
  route_effort_by_mode |>
    dplyr::select(
      delivery_mode,
      route_key,
      route_slug,
      route_id,
      route_date,
      completed_delivery_rows,
      unique_orders,
      unique_shipments,
      delivery_address_count,
      postcode_count,
      addresses,
      postcodes,
      route_distance_km_for_analysis,
      route_distance_source_for_analysis,
      route_distance_quality_for_analysis,
      pilot_scope_status,
      pilot_scope_reason,
      pilot_scope_rule,
      pilot_scope_stop_count,
      pilot_scope_in_scope_stop_count,
      pilot_scope_out_of_scope_stop_count,
      pilot_scope_ambiguous_stop_count,
      pilot_scope_out_of_scope_examples,
      pilot_scope_ambiguous_examples
    ) |>
    dplyr::arrange(delivery_mode, pilot_scope_status, route_date, route_key)
}

build_operational_efficiency_analysis_master <- function(route_effort_by_mode) {
  route_effort_by_mode |>
    dplyr::mutate(
      route_distance_km = route_distance_km_for_analysis,
      route_distance_source = route_distance_source_for_analysis,
      route_distance_quality = route_distance_quality_for_analysis,
      route_distance_is_modelled = route_distance_is_modelled_for_analysis,
      km_per_completed_delivery = safe_divide(route_distance_km, completed_delivery_rows),
      km_per_order = safe_divide(route_distance_km, unique_orders),
      km_per_shipment = safe_divide(route_distance_km, unique_shipments),
      km_per_kg = safe_divide(route_distance_km, total_weight_kg),
      km_per_m3 = safe_divide(route_distance_km, total_volume_m3),
      deliveries_per_route_km = safe_divide(completed_delivery_rows, route_distance_km)
    ) |>
    dplyr::select(
      delivery_mode,
      route_source,
      route_key,
      route_slug,
      route_id,
      ccny_block_id,
      ccny_route_pattern_id,
      route_date,
      source_year,
      source_week_num,
      pilot_scope_status,
      pilot_scope_reason,
      completed_delivery_rows,
      unique_orders,
      unique_shipments,
      delivery_address_count,
      route_distance_km,
      route_distance_source,
      route_distance_quality,
      route_distance_is_modelled,
      driver_id,
      vehicle_type,
      vehicle_name,
      vehicle_class,
      fuel_type,
      total_weight_kg,
      total_volume_m3,
      vehicle_capacity_kg,
      loaded_tonnes,
      load_factor,
      load_factor_at_or_above_75pct,
      load_factor_over_capacity,
      km_per_completed_delivery,
      km_per_order,
      km_per_shipment,
      km_per_kg,
      km_per_m3,
      deliveries_per_route_km
    )
}

build_primary_shipment_duplicate_audit <- function(shipments) {
  shipments |>
    dplyr::filter(
      included_in_primary_shipment_comparison,
      has_non_empty_value(shipment_id)
    ) |>
    dplyr::group_by(shipment_id) |>
    dplyr::summarise(
      rows = dplyr::n(),
      delivery_modes = collapse_unique_values(delivery_mode),
      delivery_mode_count = dplyr::n_distinct(delivery_mode[has_non_empty_value(delivery_mode)]),
      order_count = dplyr::n_distinct(order_id[has_non_empty_value(order_id)]),
      order_ids = collapse_unique_values(order_id, max_values = 50L),
      route_count = dplyr::n_distinct(route_slug[has_non_empty_value(route_slug)]),
      route_slugs = collapse_unique_values(route_slug, max_values = 100L),
      first_delivery_date = first_non_missing_value(sort(as.character(delivery_date))),
      last_delivery_date = first_non_missing_value(sort(as.character(delivery_date), decreasing = TRUE)),
      statuses = collapse_unique_values(status),
      stop_types = collapse_unique_values(stop_type),
      source_datasets = collapse_unique_values(source_dataset),
      source_records = collapse_unique_values(analysis_record_id, max_values = 100L),
      .groups = "drop"
    ) |>
    dplyr::filter(rows > 1) |>
    dplyr::mutate(
      duplicate_pattern = dplyr::case_when(
        delivery_mode_count > 1 ~ "same_shipment_across_delivery_modes",
        route_count > 1 ~ "same_shipment_on_multiple_routes",
        rows > 1 ~ "same_shipment_repeated_within_route",
        TRUE ~ "not_duplicate"
      )
    ) |>
    dplyr::arrange(dplyr::desc(rows), dplyr::desc(route_count), shipment_id)
}

build_operational_efficiency_output_readme <- function(
  ccny_simple,
  operational_efficiency_analysis_master,
  duplicate_shipment_audit,
  route_effort_by_mode,
  distance_efficiency_by_mode,
  vehicle_fuel_mix_by_mode,
  vehicle_load_factor_summary,
  vehicle_load_factor_summary_excluding_over_capacity,
  ccny_like_distance_evidence
) {
  c(
    "# Analysis-Ready Operational Efficiency Output Guide",
    "",
    "## Use These First",
    "",
    "- `outputs/07_analysis_ready/data/operational_efficiency/operational_efficiency_routes.csv`: primary clean route-level master for forward analysis. It contains only routes classified as in the Oslo/pilot scope, uses `route_distance_km` as the official analysis distance, and omits private address strings.",
    paste0("  - Current rows: ", nrow(operational_efficiency_analysis_master)),
    "- `outputs/07_analysis_ready/data/operational_efficiency/operational_efficiency_routes_all.csv`: all route-level records before the Oslo/pilot-scope filter. Use this for audit, sensitivity checks, or to revise the scope rule.",
    paste0("  - Current rows: ", nrow(route_effort_by_mode)),
    "- `outputs/06_feature_engineering/data/ccny_delivery_master.csv`: one row per real pure-CCNY delivery row. Use this when analysing orders, shipments, load, status, row-level tags, or membership in the same route.",
    paste0("  - Current rows: ", nrow(ccny_simple$ccny_delivery_master)),
    "- `outputs/06_feature_engineering/data/ccny_route_summary.csv`: one row per pure-CCNY route/block. Use this when analysing route distance, route stop combinations, route-level load, vehicle, fuel, and route-distance quality.",
    paste0("  - Current rows: ", nrow(ccny_simple$ccny_route_summary)),
    "- For CCNY, prefer `route_distance_km_for_analysis` in new analyses. It uses ORS routed distance by cleaned route pattern; `route_distance_km` is retained as recorded/context evidence for validation.",
    "- `outputs/06_feature_engineering/data/route_effort_by_mode.csv`: comparable route-level feature table for CCNY and home delivery.",
    paste0("  - Current rows: ", nrow(route_effort_by_mode)),
    "",
    "## Keep For Validation",
    "",
    "- `outputs/05_external_enrichment/data/ccny_route_google_distance_inputs.csv`: route origins and ordered stop addresses prepared for later API distance validation; `return_to_origin_assumed` marks the return-trip assumption.",
    paste0("  - Current rows: ", nrow(ccny_simple$ccny_route_google_distance_inputs)),
    "- `outputs/05_external_enrichment/data/ccny_unique_route_patterns.csv`: distinct origin-stop patterns to route once with an assumed return to origin, then join back to all CCNY route-days. After `R/07_route_pattern_osm.R` is run, this file also contains `osm_route_distance_km`, `osm_route_duration_min`, and current-versus-OSM distance comparison fields.",
    paste0("  - Current rows: ", nrow(ccny_simple$ccny_unique_route_patterns)),
    "- `outputs/05_external_enrichment/audit/ccny_route_distance_evidence.csv`: route-distance provenance showing route-orders evidence, ccny-like home-source evidence, imputation source, and final distance quality.",
    paste0("  - Current rows: ", nrow(ccny_simple$ccny_route_distance_evidence)),
    "- `outputs/05_external_enrichment/audit/ccny_collection_address_audit.csv`: raw-to-routing address audit used to document collection-point address standardisation.",
    paste0("  - Current rows: ", nrow(ccny_simple$ccny_collection_address_audit)),
    "- `outputs/03_cleaned_data/audit/ccny_non_delivery_payload_rows.csv`: excluded non-delivery/payload rows from the pure CCNY workbook. These are kept for reconciliation, not analysis.",
    paste0("  - Current rows: ", nrow(ccny_simple$ccny_non_delivery_payload_rows)),
    "- `outputs/05_external_enrichment/audit/ccny_like_home_route_distance_evidence.csv`: home-source rows that look CCNY-like and are used only as route-distance evidence by `RouteSlug`.",
    paste0("  - Current rows: ", nrow(ccny_like_distance_evidence)),
    "- `outputs/05_external_enrichment/audit/ccny_route_pattern_address_geocoding_audit.csv`: optional API-generated audit of route-pattern addresses sent to openrouteservice and labels/coordinates returned by openrouteservice.",
    "  - Created by `R/07_route_pattern_osm.R`; not regenerated by `run_analysis.R` because it requires an external API key and network access.",
    "- `outputs/05_external_enrichment/audit/ccny_route_pattern_geocoding_context_comparison.csv`: optional audit comparing route-pattern geocoding coordinates with coordinates in `Pick up point context.csv` where site names can be mapped to route addresses.",
    "  - Created by `R/07_route_pattern_osm.R`; not regenerated by `run_analysis.R` because it depends on the API geocoding audit.",
    "- `data/metadata/ccny_geocoding_manual_overrides.csv`: manual coordinate overrides applied during geocoding audit when openrouteservice returns a broad or incorrect coordinate.",
    "- `outputs/07_analysis_ready/audit/operational_efficiency/duplicate_shipment_id_audit.csv`: primary-comparison shipment IDs that appear more than once. Use this for count/provenance checks before collapsing to one row per shipment.",
    paste0("  - Current rows: ", nrow(duplicate_shipment_audit)),
    "- `outputs/07_analysis_ready/audit/operational_efficiency/operational_efficiency_pilot_scope_audit.csv`: route-level inclusion/exclusion audit for the Oslo/pilot-scope filter. It documents the rule, status, reason, stop counts, and examples of out-of-scope or ambiguous geography.",
    "- `outputs/05_external_enrichment/audit/figures/`: intermediate plots comparing current recorded route-distance evidence with ORS routed route-pattern distances.",
    "",
    "## Summary Outputs",
    "",
    "- `outputs/08_exploratory_analysis/tables/distance_efficiency_by_mode.csv`: compact summary of kilometres per delivery/order/kg/m3 by delivery mode and distance-quality/source.",
    paste0("  - Current rows: ", nrow(distance_efficiency_by_mode)),
    "- `outputs/08_exploratory_analysis/tables/vehicle_fuel_mix_by_mode.csv`: vehicle/fuel mix by delivery mode.",
    paste0("  - Current rows: ", nrow(vehicle_fuel_mix_by_mode)),
    "- `outputs/08_exploratory_analysis/tables/vehicle_load_factor_summary.csv`: route-departure load-factor summary using the 950 kg capacity assumption.",
    paste0("  - Current rows: ", nrow(vehicle_load_factor_summary)),
    "- `outputs/08_exploratory_analysis/tables/vehicle_load_factor_summary_excluding_over_capacity.csv`: conservative load-factor summary excluding route departures above 950 kg.",
    paste0("  - Current rows: ", nrow(vehicle_load_factor_summary_excluding_over_capacity)),
    "",
    "## Notes",
    "",
    "- `outputs/05_external_enrichment/docs/ccny_route_distance_notes.md`: notes specific to CCNY route-distance construction.",
    "- `outputs/08_exploratory_analysis/docs/operational_efficiency_notes.md`: notes for the broader CCNY versus home-delivery operational-efficiency layer.",
    "- `outputs/08_exploratory_analysis/docs/vehicle_load_factor_service_efficiency_notes.md`: load-factor method and results, created after payload harmonization is available.",
    "",
    "## Current Data Rules",
    "",
    "- CCNY delivery rows come only from the pure CCNY workbook.",
    "- Home-delivery private addresses are not used as CCNY delivery or stop addresses.",
    "- `ccny_like_home_source` contributes distance evidence only by `RouteSlug`; it never contributes CCNY delivery rows or collection stops.",
    "- `ccny_delivery_master.csv` keeps non-completed CCNY delivery rows for transparency, but `included_in_ccny_delivery_analysis` marks completed delivery rows used in analysis.",
    "- `outputs/07_analysis_ready/data/operational_efficiency/operational_efficiency_routes.csv` is the preferred starting point for route-level analysis and keeps only `pilot_scope_status == \"in_pilot_scope\"`.",
    "- The Oslo/pilot-scope rule is conservative: every route stop with available geography must classify as Oslo/pilot scope; any route with one or more out-of-scope stops is excluded from the primary table but kept in `operational_efficiency_routes_all.csv` and the scope audit.",
    "- `route_effort_by_mode.csv` is the fuller feature table with extra audit-oriented fields.",
    "- Vehicle load factor uses `total_weight_kg / 950`; the 75% load threshold is 712.5 kg, and over-capacity routes remain in the main result but are excluded in the conservative sensitivity table.",
    "- `ccny_route_summary.csv` and `ccny_route_google_distance_inputs.csv` remain the main files for route-distance validation and address-level tracing.",
    "- `ccny_unique_route_patterns.csv` flags current distance reliability by within-pattern range: `single_observation` for one route-day, `missing_current_distance` when no current distance exists, `low_within_pattern_variability` for 0-10 km range, `moderate_within_pattern_variability` for >10-25 km range, and `high_within_pattern_variability` for >25 km range.",
    "",
    "## Recommended Next Step",
    "",
    "- Start the route-level efficiency analysis from `outputs/07_analysis_ready/data/operational_efficiency/operational_efficiency_routes.csv`, using `operational_efficiency_routes_all.csv` and the scope audit for scope sensitivity checks."
  )
}

build_ccny_route_effort <- function(ccny_route_blocks, ccny_like_distance_evidence) {
  ccny <- ccny_route_blocks |>
    dplyr::filter(!is.na(completed_delivery_shipments), completed_delivery_shipments > 0) |>
    dplyr::left_join(
      ccny_like_distance_evidence |>
        dplyr::select(
          route_slug,
          ccny_like_route_actual_distance_km = route_actual_distance_km,
          ccny_like_evidence_rows = evidence_rows,
          ccny_like_unique_distance_values = unique_distance_values,
          ccny_like_route_vehicle_type = route_vehicle_type,
          ccny_like_route_vehicle_name = route_vehicle_name,
          ccny_like_route_fuel_type = route_fuel_type,
          ccny_like_route_vehicle_class = route_vehicle_class,
          ccny_like_route_tag = route_tag
        ),
      by = "route_slug"
    )

  ccny$route_distance_km <- dplyr::coalesce(
    ccny$route_actual_distance_km,
    ccny$ccny_like_route_actual_distance_km
  )
  ccny$route_distance_source <- dplyr::case_when(
    !is.na(ccny$route_actual_distance_km) ~ ccny$route_distance_source,
    !is.na(ccny$ccny_like_route_actual_distance_km) ~ "ccny_like_home_source_by_route_slug",
    TRUE ~ NA_character_
  )
  ccny$route_distance_quality <- dplyr::case_when(
    !is.na(ccny$route_actual_distance_km) ~ ccny$route_distance_quality,
    !is.na(ccny$ccny_like_route_actual_distance_km) ~ "observed_context_route_distance",
    TRUE ~ "not_estimated"
  )
  ccny$route_vehicle_type <- dplyr::coalesce(ccny$route_vehicle_type, ccny$ccny_like_route_vehicle_type)
  ccny$route_vehicle_name <- dplyr::coalesce(ccny$route_vehicle_name, ccny$ccny_like_route_vehicle_name)
  ccny$route_fuel_type <- dplyr::coalesce(ccny$route_fuel_type, ccny$ccny_like_route_fuel_type)
  ccny$route_vehicle_class <- dplyr::coalesce(
    extract_route_tag_value_vector(ccny$route_tag, "VehicleType"),
    ccny$ccny_like_route_vehicle_class
  )
  ccny$route_tag <- dplyr::coalesce(ccny$route_tag, ccny$ccny_like_route_tag)

  ccny <- impute_ccny_route_distances(ccny)

  data.frame(
    delivery_mode = "ccny",
    route_source = "pure_ccny_route_block",
    source_week_label = ccny$source_week_label,
    source_year = ccny$source_year,
    source_week_num = ccny$source_week_num,
    route_key = paste(ccny$source_sheet, ccny$ccny_block_id, ccny$route_slug, sep = ":"),
    route_slug = ccny$route_slug,
    route_id = NA_real_,
    ccny_block_id = ccny$ccny_block_id,
    route_date = as.character(as.Date(ccny$first_pickup)),
    completed_delivery_rows = ccny$completed_delivery_rows,
    unique_orders = ccny$completed_delivery_orders,
    unique_shipments = ccny$completed_delivery_shipments,
    delivery_address_count = ccny$unique_addresses,
    postcode_count = ccny$unique_postcodes,
    addresses = ccny$addresses,
    postcodes = ccny$postcodes,
    stop_numbers = ccny$stop_numbers,
    route_distance_km = ccny$route_distance_km,
    route_distance_source = ccny$route_distance_source,
    route_distance_quality = ccny$route_distance_quality,
    route_distance_is_observed = ccny$route_distance_quality %in% c(
      "observed_actual",
      "observed_estimated",
      "observed_context_route_distance"
    ),
    estimated_distance_km = ccny$route_estimated_distance_km,
    actual_driving_time_min = ccny$route_actual_driving_time_min,
    actual_total_time_min = ccny$route_actual_total_time_min,
    vehicle_type = ccny$route_vehicle_type,
    vehicle_name = ccny$route_vehicle_name,
    vehicle_class = ccny$route_vehicle_class,
    fuel_type = ccny$route_fuel_type,
    total_weight_kg = ccny$block_act_kg,
    total_volume_m3 = ccny$block_act_m3,
    km_per_completed_delivery = safe_divide(ccny$route_distance_km, ccny$completed_delivery_rows),
    km_per_order = safe_divide(ccny$route_distance_km, ccny$completed_delivery_orders),
    km_per_kg = safe_divide(ccny$route_distance_km, ccny$block_act_kg),
    km_per_m3 = safe_divide(ccny$route_distance_km, ccny$block_act_m3),
    deliveries_per_route_km = safe_divide(ccny$completed_delivery_rows, ccny$route_distance_km),
    stringsAsFactors = FALSE
  )
}

impute_ccny_route_distances <- function(ccny) {
  ccny$distance_imputation_group <- dplyr::case_when(
    !is.na(ccny$route_distance_km) ~ NA_character_,
    !is.na(ccny$unique_addresses) ~ paste0("address_count_", ccny$unique_addresses),
    !is.na(ccny$unique_postcodes) ~ paste0("postcode_count_", ccny$unique_postcodes),
    TRUE ~ "overall_ccny_observed"
  )

  observed <- ccny[!is.na(ccny$route_distance_km), ]
  if (nrow(observed) == 0) {
    return(ccny)
  }

  median_by_address_count <- observed |>
    dplyr::group_by(unique_addresses) |>
    dplyr::summarise(imputed_distance = median(route_distance_km, na.rm = TRUE), .groups = "drop")
  overall_median <- median(observed$route_distance_km, na.rm = TRUE)

  ccny <- ccny |>
    dplyr::left_join(median_by_address_count, by = "unique_addresses")

  needs_imputation <- is.na(ccny$route_distance_km)
  ccny$route_distance_km[needs_imputation] <- dplyr::coalesce(
    ccny$imputed_distance[needs_imputation],
    overall_median
  )
  ccny$route_distance_source[needs_imputation] <- ifelse(
    !is.na(ccny$imputed_distance[needs_imputation]),
    "imputed_median_observed_ccny_distance_by_address_count",
    "imputed_median_observed_ccny_distance_overall"
  )
  ccny$route_distance_quality[needs_imputation] <- ifelse(
    !is.na(ccny$imputed_distance[needs_imputation]),
    "imputed_address_count_median",
    "imputed_overall_median"
  )

  ccny$imputed_distance <- NULL
  ccny
}

build_home_delivery_route_effort <- function(shipments) {
  home <- shipments |>
    dplyr::filter(delivery_mode == "home_delivery", has_non_empty_value(route_slug)) |>
    dplyr::group_by(route_slug) |>
    dplyr::summarise(
      route_id = first_non_missing_numeric(route_id),
      route_date = first_non_missing_value(delivery_date),
      completed_delivery_rows = sum(included_in_primary_shipment_comparison),
      unique_orders = dplyr::n_distinct(order_id[included_in_primary_shipment_comparison & has_non_empty_value(order_id)]),
      unique_shipments = dplyr::n_distinct(shipment_id[included_in_primary_shipment_comparison & has_non_empty_value(shipment_id)]),
      delivery_address_count = dplyr::n_distinct(home_Address[included_in_primary_shipment_comparison & has_non_empty_value(home_Address)]),
      postcode_count = dplyr::n_distinct(postcode[included_in_primary_shipment_comparison & has_non_empty_value(postcode)]),
      addresses = collapse_unique_values(home_Address[included_in_primary_shipment_comparison], max_values = 100L),
      postcodes = collapse_unique_values(postcode[included_in_primary_shipment_comparison], max_values = 100L),
      stop_numbers = collapse_unique_values(home_StopNumber),
      route_distance_km = first_non_missing_numeric(route_distance_km_source_value),
      estimated_distance_km = first_non_missing_numeric(`home_EstimatedDistance (km)`),
      actual_driving_time_min = first_non_missing_numeric(`home_ActualDrivingTime (min)`),
      actual_total_time_min = first_non_missing_numeric(`home_ActualTotalTime (min)`),
      driver_id = collapse_unique_values(home_Driver),
      vehicle_type = first_non_missing_value(home_VehicleType),
      vehicle_name = first_non_missing_value(home_VehicleName),
      vehicle_class = extract_route_tag_value(first_non_missing_value(home_RouteTag), "VehicleType"),
      fuel_type = extract_route_tag_value(first_non_missing_value(home_RouteTag), "Fuel"),
      total_weight_kg = sum(weight_kg[included_in_primary_shipment_comparison], na.rm = TRUE),
      total_volume_m3 = sum(volume_m3[included_in_primary_shipment_comparison], na.rm = TRUE),
      .groups = "drop"
    ) |>
    dplyr::filter(completed_delivery_rows > 0)

  data.frame(
    delivery_mode = "home_delivery",
    route_source = "home_delivery_route",
    source_week_label = NA_character_,
    source_year = as.integer(format(parse_delivery_date(home$route_date), "%Y")),
    source_week_num = as.integer(format(parse_delivery_date(home$route_date), "%V")),
    route_key = home$route_slug,
    route_slug = home$route_slug,
    route_id = home$route_id,
    ccny_block_id = NA_integer_,
    route_date = as.character(parse_delivery_date(home$route_date)),
    completed_delivery_rows = home$completed_delivery_rows,
    unique_orders = home$unique_orders,
    unique_shipments = home$unique_shipments,
    delivery_address_count = home$delivery_address_count,
    postcode_count = home$postcode_count,
    addresses = home$addresses,
    postcodes = home$postcodes,
    stop_numbers = home$stop_numbers,
    route_distance_km = home$route_distance_km,
    route_distance_source = "home_delivery_route_actual_distance",
    route_distance_quality = ifelse(is.na(home$route_distance_km), "not_estimated", "observed_actual"),
    route_distance_is_observed = !is.na(home$route_distance_km),
    estimated_distance_km = home$estimated_distance_km,
    actual_driving_time_min = home$actual_driving_time_min,
    actual_total_time_min = home$actual_total_time_min,
    driver_id = home$driver_id,
    vehicle_type = home$vehicle_type,
    vehicle_name = home$vehicle_name,
    vehicle_class = home$vehicle_class,
    fuel_type = home$fuel_type,
    total_weight_kg = home$total_weight_kg,
    total_volume_m3 = home$total_volume_m3,
    km_per_completed_delivery = safe_divide(home$route_distance_km, home$completed_delivery_rows),
    km_per_order = safe_divide(home$route_distance_km, home$unique_orders),
    km_per_kg = safe_divide(home$route_distance_km, home$total_weight_kg),
    km_per_m3 = safe_divide(home$route_distance_km, home$total_volume_m3),
    deliveries_per_route_km = safe_divide(home$completed_delivery_rows, home$route_distance_km),
    stringsAsFactors = FALSE
  )
}

build_distance_efficiency_by_mode <- function(route_effort_by_mode) {
  route_effort_by_mode |>
    dplyr::group_by(delivery_mode, route_distance_quality, route_distance_source) |>
    dplyr::summarise(
      routes = dplyr::n(),
      completed_deliveries = sum(completed_delivery_rows, na.rm = TRUE),
      total_route_km = sum(route_distance_km, na.rm = TRUE),
      median_route_km = median(route_distance_km, na.rm = TRUE),
      mean_route_km = mean(route_distance_km, na.rm = TRUE),
      median_deliveries_per_route = median(completed_delivery_rows, na.rm = TRUE),
      km_per_completed_delivery = safe_divide(sum(route_distance_km, na.rm = TRUE), sum(completed_delivery_rows, na.rm = TRUE)),
      km_per_order = safe_divide(sum(route_distance_km, na.rm = TRUE), sum(unique_orders, na.rm = TRUE)),
      km_per_kg = safe_divide(sum(route_distance_km, na.rm = TRUE), sum(total_weight_kg, na.rm = TRUE)),
      km_per_m3 = safe_divide(sum(route_distance_km, na.rm = TRUE), sum(total_volume_m3, na.rm = TRUE)),
      .groups = "drop"
    ) |>
    dplyr::arrange(delivery_mode, route_distance_quality, route_distance_source)
}

build_vehicle_fuel_mix_by_mode <- function(route_effort_by_mode) {
  route_effort_by_mode |>
    dplyr::mutate(
      fuel_type = ifelse(is.na(fuel_type) | fuel_type == "", "Unknown", fuel_type),
      vehicle_type = ifelse(is.na(vehicle_type) | vehicle_type == "", "Unknown", vehicle_type),
      vehicle_class = ifelse(is.na(vehicle_class) | vehicle_class == "", "Unknown", vehicle_class)
    ) |>
    dplyr::group_by(delivery_mode, fuel_type, vehicle_type, vehicle_class) |>
    dplyr::summarise(
      routes = dplyr::n(),
      completed_deliveries = sum(completed_delivery_rows, na.rm = TRUE),
      route_km = sum(route_distance_km, na.rm = TRUE),
      route_km_observed = sum(route_distance_km[route_distance_is_observed], na.rm = TRUE),
      .groups = "drop"
    ) |>
    dplyr::arrange(delivery_mode, dplyr::desc(route_km), fuel_type, vehicle_type)
}

vehicle_load_capacity_kg <- function() {
  950
}

vehicle_load_factor_threshold <- function() {
  0.75
}

vehicle_load_factor_threshold_kg <- function(capacity_kg = vehicle_load_capacity_kg()) {
  capacity_kg * vehicle_load_factor_threshold()
}

add_vehicle_load_factor_fields <- function(routes, capacity_kg = vehicle_load_capacity_kg()) {
  routes |>
    dplyr::mutate(
      vehicle_capacity_kg = capacity_kg,
      loaded_tonnes = total_weight_kg / 1000,
      load_factor = safe_divide(total_weight_kg, vehicle_capacity_kg),
      load_factor_at_or_above_75pct = total_weight_kg >= vehicle_load_factor_threshold_kg(capacity_kg),
      load_factor_over_capacity = total_weight_kg > vehicle_capacity_kg
    )
}

build_vehicle_load_factor_summary <- function(routes,
                                              scenario,
                                              capacity_kg = vehicle_load_capacity_kg()) {
  routes |>
    add_vehicle_load_factor_fields(capacity_kg = capacity_kg) |>
    dplyr::group_by(delivery_mode) |>
    dplyr::summarise(
      scenario = scenario,
      vehicle_capacity_kg = capacity_kg,
      load_factor_threshold = vehicle_load_factor_threshold(),
      load_factor_threshold_kg = vehicle_load_factor_threshold_kg(capacity_kg),
      route_departures = dplyr::n(),
      completed_deliveries = sum(completed_delivery_rows, na.rm = TRUE),
      total_loaded_tonnes = round(sum(loaded_tonnes, na.rm = TRUE), 6),
      mean_loaded_tonnes_per_departure = round(mean(loaded_tonnes, na.rm = TRUE), 6),
      median_loaded_tonnes_per_departure = round(stats::median(loaded_tonnes, na.rm = TRUE), 6),
      mean_load_factor = round(mean(load_factor, na.rm = TRUE), 6),
      median_load_factor = round(stats::median(load_factor, na.rm = TRUE), 6),
      p75_load_factor = round(stats::quantile(load_factor, 0.75, na.rm = TRUE, names = FALSE), 6),
      p90_load_factor = round(stats::quantile(load_factor, 0.90, na.rm = TRUE, names = FALSE), 6),
      p95_load_factor = round(stats::quantile(load_factor, 0.95, na.rm = TRUE, names = FALSE), 6),
      max_load_factor = round(max(load_factor, na.rm = TRUE), 6),
      at_or_above_75_capacity_routes = sum(load_factor_at_or_above_75pct, na.rm = TRUE),
      share_at_or_above_75_capacity = round(safe_divide(at_or_above_75_capacity_routes, route_departures), 6),
      over_capacity_routes = sum(load_factor_over_capacity, na.rm = TRUE),
      share_over_capacity = round(safe_divide(over_capacity_routes, route_departures), 6),
      .groups = "drop"
    ) |>
    dplyr::select(
      scenario,
      delivery_mode,
      vehicle_capacity_kg,
      load_factor_threshold,
      load_factor_threshold_kg,
      route_departures,
      completed_deliveries,
      total_loaded_tonnes,
      mean_loaded_tonnes_per_departure,
      median_loaded_tonnes_per_departure,
      mean_load_factor,
      median_load_factor,
      p75_load_factor,
      p90_load_factor,
      p95_load_factor,
      max_load_factor,
      at_or_above_75_capacity_routes,
      share_at_or_above_75_capacity,
      over_capacity_routes,
      share_over_capacity
    ) |>
    dplyr::arrange(scenario, delivery_mode)
}

build_operational_efficiency_notes <- function(route_effort_by_mode,
                                               distance_efficiency_by_mode,
                                               vehicle_fuel_mix_by_mode,
                                               vehicle_load_factor_summary,
                                               vehicle_load_factor_summary_excluding_over_capacity) {
  ccny <- route_effort_by_mode[route_effort_by_mode$delivery_mode == "ccny", ]
  home <- route_effort_by_mode[route_effort_by_mode$delivery_mode == "home_delivery", ]

  c(
    "# Operational Efficiency Notes",
    "",
    "## Population Rule",
    "",
    "- CCNY delivery counts use only pure CCNY route blocks from the CCNY workbook.",
    "- `ccny_like_home_source` rows are not counted as CCNY deliveries; they are used only as route-distance context when the same `RouteSlug` appears.",
    "- Home delivery counts use `included_in_primary_shipment_comparison == TRUE`.",
    "- The primary route-efficiency table keeps only routes classified as `in_pilot_scope`; all routes are retained separately for audit and sensitivity checks.",
    "",
    "## Route Distance Handling",
    "",
    "- CCNY observed route distance first comes from `route_orders` by `RouteSlug`.",
    "- If missing, CCNY uses matching `ccny_like_home_source` route distance by `RouteSlug` as contextual observed route distance.",
    "- Remaining CCNY route distances are imputed from the median observed CCNY distance with the same delivery-address count; otherwise the overall observed CCNY median is used.",
    "- Route-distance quality and source fields are kept so observed-only and observed-plus-imputed sensitivity checks can be run later.",
    "",
    "## Current Coverage",
    "",
    paste0("- CCNY route blocks: ", nrow(ccny)),
    paste0("- CCNY route blocks with observed/context route distance: ", sum(ccny$route_distance_is_observed, na.rm = TRUE)),
    paste0("- CCNY route blocks with imputed distance: ", sum(!ccny$route_distance_is_observed, na.rm = TRUE)),
    paste0("- Home delivery routes: ", nrow(home)),
    paste0("- Home delivery routes with observed route distance: ", sum(home$route_distance_is_observed, na.rm = TRUE)),
    "",
    "## Vehicle Load-Factor Metric",
    "",
    "- Vehicle load factor uses a fixed assumed carrying capacity of 950 kg for every route departure.",
    "- One row in the scoped operational-efficiency route table is treated as one vehicle departure.",
    "- `loaded_tonnes` is `total_weight_kg / 1000`.",
    "- `load_factor` is `total_weight_kg / 950`.",
    "- The 75% load threshold is 712.5 kg.",
    "- Routes above 950 kg are retained in the main result, flagged as over capacity, and excluded only in the conservative sensitivity table.",
    paste0("- Main load-factor summary rows: ", nrow(vehicle_load_factor_summary)),
    paste0("- Conservative load-factor summary rows: ", nrow(vehicle_load_factor_summary_excluding_over_capacity)),
    "",
    "## Outputs",
    "",
    "- `outputs/06_feature_engineering/data/route_effort_by_mode.csv`",
    "- `outputs/07_analysis_ready/data/operational_efficiency/operational_efficiency_routes_all.csv`",
    "- `outputs/07_analysis_ready/data/operational_efficiency/operational_efficiency_routes.csv`",
    "- `outputs/07_analysis_ready/audit/operational_efficiency/operational_efficiency_pilot_scope_audit.csv`",
    "- `outputs/08_exploratory_analysis/tables/distance_efficiency_by_mode.csv`",
    "- `outputs/08_exploratory_analysis/tables/vehicle_fuel_mix_by_mode.csv`",
    "- `outputs/08_exploratory_analysis/tables/vehicle_load_factor_summary.csv`",
    "- `outputs/08_exploratory_analysis/tables/vehicle_load_factor_summary_excluding_over_capacity.csv`",
    "- `outputs/05_external_enrichment/audit/ccny_like_home_route_distance_evidence.csv`"
  )
}

safe_divide <- function(numerator, denominator) {
  ifelse(is.na(denominator) | denominator == 0, NA_real_, numerator / denominator)
}

extract_route_tag_value_vector <- function(route_tag, key) {
  vapply(route_tag, extract_route_tag_value, character(1), key = key)
}
