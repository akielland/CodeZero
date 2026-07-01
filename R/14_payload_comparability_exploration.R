run_payload_comparability_exploration <- function(analysis_tables,
                                                  operational_efficiency,
                                                  config = codezero_config(),
                                                  harmonization_rule = "ccny_p95") {
  ensure_codezero_output_stage(config, "analysis_ready", subdirs = c("data", "audit", "docs"))
  ensure_codezero_output_stage(config, "exploratory_analysis", subdirs = c("tables", "figures", "audit", "docs"))
  ensure_codezero_output_stage(config, "decision_outputs", subdirs = c("tables", "figures", "briefs"))

  analysis_ready_data_dir <- codezero_output_stage_dir(config, "analysis_ready", "data")
  analysis_ready_audit_dir <- codezero_output_stage_dir(config, "analysis_ready", "audit")
  analysis_ready_docs_dir <- codezero_output_stage_dir(config, "analysis_ready", "docs")
  operational_efficiency_audit_dir <- codezero_analysis_ready_topic_dir(config, "audit", "operational_efficiency")
  payload_comparability_data_dir <- file.path(analysis_ready_data_dir, "payload_comparability")
  payload_comparability_audit_dir <- file.path(analysis_ready_audit_dir, "payload_comparability")
  payload_harmonized_data_dir <- file.path(analysis_ready_data_dir, "payload_harmonized")
  payload_harmonized_audit_dir <- file.path(analysis_ready_audit_dir, "payload_harmonized")
  payload_harmonized_docs_dir <- file.path(analysis_ready_docs_dir, "payload_harmonized")
  exploratory_root_tables_dir <- codezero_output_stage_dir(config, "exploratory_analysis", "tables")
  exploratory_root_docs_dir <- codezero_output_stage_dir(config, "exploratory_analysis", "docs")
  exploratory_payload_dir <- file.path(codezero_output_stage_dir(config, "exploratory_analysis"), "payload_comparability")
  exploratory_tables_dir <- file.path(exploratory_payload_dir, "tables")
  exploratory_figures_dir <- file.path(exploratory_payload_dir, "figures")
  exploratory_docs_dir <- file.path(exploratory_payload_dir, "docs")
  decision_tables_dir <- codezero_output_stage_dir(config, "decision_outputs", "tables")
  decision_figures_dir <- codezero_output_stage_dir(config, "decision_outputs", "figures")
  decision_briefs_dir <- codezero_output_stage_dir(config, "decision_outputs", "briefs")
  dir.create(payload_comparability_data_dir, recursive = TRUE, showWarnings = FALSE)
  dir.create(payload_comparability_audit_dir, recursive = TRUE, showWarnings = FALSE)
  dir.create(payload_harmonized_data_dir, recursive = TRUE, showWarnings = FALSE)
  dir.create(payload_harmonized_audit_dir, recursive = TRUE, showWarnings = FALSE)
  dir.create(payload_harmonized_docs_dir, recursive = TRUE, showWarnings = FALSE)
  dir.create(exploratory_tables_dir, recursive = TRUE, showWarnings = FALSE)
  dir.create(exploratory_figures_dir, recursive = TRUE, showWarnings = FALSE)
  dir.create(exploratory_docs_dir, recursive = TRUE, showWarnings = FALSE)

  scoped_routes <- load_payload_scoped_routes(operational_efficiency, config)
  shipments <- load_payload_shipments(analysis_tables, config)
  scoped_delivery_rows <- build_scoped_payload_delivery_rows(shipments, scoped_routes)
  route_payload_features <- build_route_payload_features(scoped_routes, scoped_delivery_rows)
  route_join_audit <- build_payload_route_join_audit(shipments, scoped_delivery_rows, scoped_routes)

  delivery_summary <- build_payload_delivery_summary(scoped_delivery_rows)
  delivery_band_distribution <- build_payload_delivery_band_distribution(scoped_delivery_rows)
  route_summary <- build_payload_route_summary(route_payload_features)
  route_band_distribution <- build_payload_route_band_distribution(route_payload_features)
  common_support_candidates <- build_payload_common_support_candidates(route_payload_features)
  harmonized <- build_payload_harmonized_routes(
    route_payload_features,
    common_support_candidates,
    harmonization_rule = harmonization_rule
  )
  harmonized_mode_comparison <- build_payload_harmonized_mode_comparison(
    route_payload_features,
    harmonized$payload_harmonized_routes
  )
  vehicle_load_factor_over_capacity_audit <- build_vehicle_load_factor_over_capacity_audit(route_payload_features)
  vehicle_load_factor_summary_payload_harmonized <- build_vehicle_load_factor_summary(
    harmonized$payload_harmonized_routes,
    scenario = paste0("payload_harmonized_", harmonization_rule)
  )
  vehicle_load_factor_notes <- build_vehicle_load_factor_notes(
    build_vehicle_load_factor_summary(route_payload_features, scenario = "full_scoped_routes"),
    build_vehicle_load_factor_summary(
      route_payload_features |>
        dplyr::filter(!load_factor_over_capacity),
      scenario = "full_scoped_routes_excluding_over_capacity"
    ),
    vehicle_load_factor_summary_payload_harmonized,
    vehicle_load_factor_over_capacity_audit,
    harmonized$rule_row,
    harmonization_rule = harmonization_rule
  )
  decision_descriptive_summary <- build_operational_efficiency_decision_descriptive_summary(
    scoped_delivery_rows,
    route_payload_features,
    harmonized$payload_harmonized_routes
  )
  notes <- build_payload_comparability_notes(
    delivery_summary,
    delivery_band_distribution,
    route_summary,
    common_support_candidates,
    harmonized$rule_row,
    harmonized$harmonization_audit
  )
  harmonization_notes <- build_payload_harmonization_notes(
    harmonized$rule_row,
    harmonized$payload_harmonized_routes,
    harmonized$harmonization_audit,
    harmonized_mode_comparison
  )
  milestone_brief <- build_payload_milestone_brief(
    harmonized$rule_row,
    harmonized_mode_comparison,
    harmonized$harmonization_audit
  )
  figures <- build_payload_comparability_figures(
    scoped_delivery_rows,
    route_payload_features,
    exploratory_figures_dir
  )
  milestone_figure <- build_payload_milestone_figure(
    harmonized_mode_comparison,
    decision_figures_dir
  )
  payload_distribution_decision_figure <- build_payload_distribution_decision_figure(
    route_payload_features,
    harmonized$rule_row,
    decision_figures_dir
  )
  payload_count_histogram_decision_figure <- build_payload_count_histogram_decision_figure(
    route_payload_features,
    harmonized$rule_row,
    decision_figures_dir
  )
  payload_retention_decision_figure <- build_payload_retention_decision_figure(
    common_support_candidates,
    decision_figures_dir
  )
  payload_scope_count_decision_figure <- build_payload_scope_count_decision_figure(
    harmonized$harmonization_audit,
    decision_figures_dir
  )

  write.csv(
    route_payload_features,
    file.path(payload_comparability_data_dir, "operational_efficiency_routes_payload_features.csv"),
    row.names = FALSE
  )
  write.csv(
    route_join_audit,
    file.path(payload_comparability_audit_dir, "payload_route_join_audit.csv"),
    row.names = FALSE
  )
  write.csv(
    harmonized$payload_harmonized_routes,
    file.path(payload_harmonized_data_dir, paste0("operational_efficiency_routes_payload_harmonized_", harmonization_rule, ".csv")),
    row.names = FALSE
  )
  write.csv(
    harmonized$harmonization_audit,
    file.path(payload_harmonized_audit_dir, paste0("payload_harmonization_audit_", harmonization_rule, ".csv")),
    row.names = FALSE
  )
  write.csv(
    delivery_summary,
    file.path(exploratory_tables_dir, "payload_delivery_summary_by_mode.csv"),
    row.names = FALSE
  )
  write.csv(
    delivery_band_distribution,
    file.path(exploratory_tables_dir, "payload_delivery_band_distribution_by_mode.csv"),
    row.names = FALSE
  )
  write.csv(
    route_summary,
    file.path(exploratory_tables_dir, "payload_route_summary_by_mode.csv"),
    row.names = FALSE
  )
  write.csv(
    route_band_distribution,
    file.path(exploratory_tables_dir, "payload_route_band_distribution_by_mode.csv"),
    row.names = FALSE
  )
  write.csv(
    common_support_candidates,
    file.path(exploratory_tables_dir, "payload_common_support_candidates.csv"),
    row.names = FALSE
  )
  write.csv(
    harmonized_mode_comparison,
    file.path(exploratory_tables_dir, paste0("payload_harmonized_mode_comparison_", harmonization_rule, ".csv")),
    row.names = FALSE
  )
  write.csv(
    harmonized_mode_comparison,
    file.path(decision_tables_dir, paste0("operational_efficiency_payload_harmonized_milestone_", harmonization_rule, ".csv")),
    row.names = FALSE
  )
  write.csv(
    vehicle_load_factor_summary_payload_harmonized,
    file.path(exploratory_root_tables_dir, paste0("vehicle_load_factor_summary_payload_harmonized_", harmonization_rule, ".csv")),
    row.names = FALSE
  )
  write.csv(
    vehicle_load_factor_over_capacity_audit,
    file.path(operational_efficiency_audit_dir, "vehicle_load_factor_over_capacity_audit.csv"),
    row.names = FALSE
  )
  write.csv(
    decision_descriptive_summary,
    file.path(decision_tables_dir, paste0("operational_efficiency_descriptive_summary_", harmonization_rule, ".csv")),
    row.names = FALSE
  )
  writeLines(
    notes,
    file.path(exploratory_docs_dir, "payload_comparability_exploration_notes.md")
  )
  writeLines(
    harmonization_notes,
    file.path(payload_harmonized_docs_dir, paste0("payload_harmonization_notes_", harmonization_rule, ".md"))
  )
  writeLines(
    milestone_brief,
    file.path(decision_briefs_dir, paste0("operational_efficiency_payload_harmonized_milestone_", harmonization_rule, ".md"))
  )
  writeLines(
    vehicle_load_factor_notes,
    file.path(exploratory_root_docs_dir, "vehicle_load_factor_service_efficiency_notes.md")
  )

  list(
    purpose = "Exploratory payload comparability analysis for route-efficiency comparisons.",
    scoped_delivery_rows = scoped_delivery_rows,
    route_payload_features = route_payload_features,
    route_join_audit = route_join_audit,
    delivery_summary = delivery_summary,
    delivery_band_distribution = delivery_band_distribution,
    route_summary = route_summary,
    route_band_distribution = route_band_distribution,
    common_support_candidates = common_support_candidates,
    payload_harmonized_routes = harmonized$payload_harmonized_routes,
    payload_harmonization_audit = harmonized$harmonization_audit,
    payload_harmonized_mode_comparison = harmonized_mode_comparison,
    vehicle_load_factor_summary_payload_harmonized = vehicle_load_factor_summary_payload_harmonized,
    vehicle_load_factor_over_capacity_audit = vehicle_load_factor_over_capacity_audit,
    vehicle_load_factor_notes = vehicle_load_factor_notes,
    decision_descriptive_summary = decision_descriptive_summary,
    harmonization_rule = harmonized$rule_row,
    notes = notes,
    harmonization_notes = harmonization_notes,
    milestone_brief = milestone_brief,
    figures = figures
      |> c(
        payload_milestone = milestone_figure,
        payload_distribution_decision = payload_distribution_decision_figure,
        payload_count_histogram_decision = payload_count_histogram_decision_figure,
        payload_retention_decision = payload_retention_decision_figure,
        payload_scope_count_decision = payload_scope_count_decision_figure
      )
  )
}

load_payload_scoped_routes <- function(operational_efficiency, config) {
  if (!is.null(operational_efficiency) &&
      !is.null(operational_efficiency$operational_efficiency_analysis_master)) {
    return(operational_efficiency$operational_efficiency_analysis_master)
  }

  path <- file.path(
    codezero_analysis_ready_topic_dir(config, "data", "operational_efficiency"),
    "operational_efficiency_routes.csv"
  )
  if (!file.exists(path)) {
    stop("Missing scoped route table: ", path, call. = FALSE)
  }
  read.csv(path, check.names = FALSE)
}

load_payload_shipments <- function(analysis_tables, config) {
  if (!is.null(analysis_tables) &&
      !is.null(analysis_tables$ikea_delivery_shipments_analysis_candidate)) {
    return(analysis_tables$ikea_delivery_shipments_analysis_candidate)
  }

  path <- file.path(
    codezero_output_stage_dir(config, "harmonized_data", "data"),
    "ikea_delivery_shipments_analysis_candidate.csv"
  )
  if (!file.exists(path)) {
    stop("Missing harmonized shipment table: ", path, call. = FALSE)
  }
  read.csv(path, check.names = FALSE)
}

build_scoped_payload_delivery_rows <- function(shipments, scoped_routes) {
  route_lookup <- scoped_routes |>
    dplyr::mutate(
      route_date_only = as.character(as.Date(route_date)),
      payload_route_join_key = dplyr::case_when(
        delivery_mode == "ccny" ~ paste(delivery_mode, route_slug, route_date_only, sep = "::"),
        delivery_mode == "home_delivery" ~ paste(delivery_mode, route_id, sep = "::"),
        TRUE ~ NA_character_
      )
    ) |>
    dplyr::select(
      payload_route_join_key,
      route_key,
      route_distance_km,
      completed_delivery_rows,
      pilot_scope_status
    )

  shipments |>
    dplyr::filter(included_in_primary_shipment_comparison) |>
    dplyr::mutate(
      delivery_date_only = as.character(as.Date(delivery_date)),
      payload_route_join_key = dplyr::case_when(
        delivery_mode == "ccny" ~ paste(delivery_mode, route_slug, delivery_date_only, sep = "::"),
        delivery_mode == "home_delivery" ~ paste(delivery_mode, route_id, sep = "::"),
        TRUE ~ NA_character_
      ),
      weight_kg = as.numeric(weight_kg),
      volume_m3 = as.numeric(volume_m3),
      payload_weight_band = classify_payload_weight_band(weight_kg),
      payload_volume_band = classify_payload_volume_band(volume_m3)
    ) |>
    dplyr::inner_join(route_lookup, by = "payload_route_join_key")
}

build_route_payload_features <- function(scoped_routes, scoped_delivery_rows) {
  route_payload <- scoped_delivery_rows |>
    dplyr::group_by(route_key) |>
    dplyr::summarise(
      payload_delivery_rows = dplyr::n(),
      payload_deliveries_with_weight = sum(!is.na(weight_kg)),
      payload_deliveries_with_volume = sum(!is.na(volume_m3)),
      payload_total_weight_kg = sum(weight_kg, na.rm = TRUE),
      payload_total_volume_m3 = sum(volume_m3, na.rm = TRUE),
      payload_max_delivery_weight_kg = payload_max(weight_kg),
      payload_max_delivery_volume_m3 = payload_max(volume_m3),
      payload_mean_delivery_weight_kg = mean(weight_kg, na.rm = TRUE),
      payload_mean_delivery_volume_m3 = mean(volume_m3, na.rm = TRUE),
      payload_median_delivery_weight_kg = stats::median(weight_kg, na.rm = TRUE),
      payload_median_delivery_volume_m3 = stats::median(volume_m3, na.rm = TRUE),
      payload_p90_delivery_weight_kg = payload_quantile(weight_kg, 0.90),
      payload_p90_delivery_volume_m3 = payload_quantile(volume_m3, 0.90),
      payload_max_weight_band = classify_payload_weight_band(payload_max(weight_kg)),
      payload_max_volume_band = classify_payload_volume_band(payload_max(volume_m3)),
      .groups = "drop"
    ) |>
    dplyr::mutate(
      dplyr::across(
        c(
          payload_max_delivery_weight_kg,
          payload_max_delivery_volume_m3,
          payload_mean_delivery_weight_kg,
          payload_mean_delivery_volume_m3,
          payload_median_delivery_weight_kg,
          payload_median_delivery_volume_m3,
          payload_p90_delivery_weight_kg,
          payload_p90_delivery_volume_m3
        ),
        ~ ifelse(is.infinite(.x), NA_real_, .x)
      )
    )

  scoped_routes |>
    dplyr::left_join(route_payload, by = "route_key") |>
    dplyr::mutate(
      payload_route_join_status = dplyr::if_else(
        is.na(payload_delivery_rows),
        "missing_delivery_rows",
        "matched_delivery_rows"
      ),
      payload_weight_matches_route_total = abs(total_weight_kg - payload_total_weight_kg) < 0.0001,
      payload_volume_matches_route_total = abs(total_volume_m3 - payload_total_volume_m3) < 0.000001
    ) |>
    add_vehicle_load_factor_fields()
}

build_payload_route_join_audit <- function(shipments, scoped_delivery_rows, scoped_routes) {
  primary_shipments <- shipments |>
    dplyr::filter(included_in_primary_shipment_comparison) |>
    dplyr::mutate(
      delivery_date_only = as.character(as.Date(delivery_date)),
      payload_route_join_key = dplyr::case_when(
        delivery_mode == "ccny" ~ paste(delivery_mode, route_slug, delivery_date_only, sep = "::"),
        delivery_mode == "home_delivery" ~ paste(delivery_mode, route_id, sep = "::"),
        TRUE ~ NA_character_
      )
    )

  matched_keys <- unique(scoped_delivery_rows$payload_route_join_key)
  scoped_keys <- scoped_routes |>
    dplyr::mutate(
      route_date_only = as.character(as.Date(route_date)),
      payload_route_join_key = dplyr::case_when(
        delivery_mode == "ccny" ~ paste(delivery_mode, route_slug, route_date_only, sep = "::"),
        delivery_mode == "home_delivery" ~ paste(delivery_mode, route_id, sep = "::"),
        TRUE ~ NA_character_
      )
    )

  row_audit <- primary_shipments |>
    dplyr::mutate(
      join_status = dplyr::if_else(
        payload_route_join_key %in% matched_keys,
        "matched_to_scoped_route",
        "outside_scoped_route_table"
      )
    ) |>
    dplyr::group_by(delivery_mode, join_status) |>
    dplyr::summarise(
      delivery_rows = dplyr::n(),
      unique_route_keys = dplyr::n_distinct(payload_route_join_key),
      .groups = "drop"
    )

  route_audit <- scoped_keys |>
    dplyr::mutate(
      join_status = dplyr::if_else(
        payload_route_join_key %in% matched_keys,
        "matched_to_delivery_rows",
        "missing_delivery_rows"
      )
    ) |>
    dplyr::group_by(delivery_mode, join_status) |>
    dplyr::summarise(
      route_rows = dplyr::n(),
      .groups = "drop"
    )

  dplyr::full_join(row_audit, route_audit, by = c("delivery_mode", "join_status")) |>
    dplyr::arrange(delivery_mode, join_status)
}

build_payload_delivery_summary <- function(scoped_delivery_rows) {
  metrics <- c("weight_kg", "volume_m3")
  labels <- c("Delivery weight, kg", "Delivery volume, m3")
  rows <- list()
  row_index <- 1L

  for (mode in sort(unique(scoped_delivery_rows$delivery_mode))) {
    data <- scoped_delivery_rows[scoped_delivery_rows$delivery_mode == mode, , drop = FALSE]
    for (i in seq_along(metrics)) {
      values <- as.numeric(data[[metrics[i]]])
      values <- values[!is.na(values)]
      rows[[row_index]] <- data.frame(
        delivery_mode = mode,
        metric = metrics[i],
        metric_label = labels[i],
        delivery_rows = nrow(data),
        non_missing_rows = length(values),
        mean = round(mean(values, na.rm = TRUE), 6),
        median = round(stats::median(values, na.rm = TRUE), 6),
        p75 = round(payload_quantile(values, 0.75), 6),
        p90 = round(payload_quantile(values, 0.90), 6),
        p95 = round(payload_quantile(values, 0.95), 6),
        p99 = round(payload_quantile(values, 0.99), 6),
      max = round(payload_max(values), 6),
        stringsAsFactors = FALSE
      )
      row_index <- row_index + 1L
    }
  }

  dplyr::bind_rows(rows)
}

build_payload_delivery_band_distribution <- function(scoped_delivery_rows) {
  weight_rows <- build_payload_band_distribution(
    scoped_delivery_rows,
    band_column = "payload_weight_band",
    band_type = "delivery_weight_kg"
  )
  volume_rows <- build_payload_band_distribution(
    scoped_delivery_rows,
    band_column = "payload_volume_band",
    band_type = "delivery_volume_m3"
  )
  dplyr::bind_rows(weight_rows, volume_rows)
}

build_payload_band_distribution <- function(data, band_column, band_type) {
  total_by_mode <- data |>
    dplyr::group_by(delivery_mode) |>
    dplyr::summarise(total_rows = dplyr::n(), .groups = "drop")

  data |>
    dplyr::group_by(delivery_mode, band = .data[[band_column]]) |>
    dplyr::summarise(rows = dplyr::n(), .groups = "drop") |>
    dplyr::left_join(total_by_mode, by = "delivery_mode") |>
    dplyr::mutate(
      band_type = band_type,
      share_of_mode_rows = round(payload_safe_ratio(rows, total_rows), 6)
    ) |>
    dplyr::select(band_type, delivery_mode, band, rows, total_rows, share_of_mode_rows) |>
    dplyr::arrange(band_type, delivery_mode, band)
}

build_payload_route_summary <- function(route_payload_features) {
  metrics <- c(
    "payload_total_weight_kg",
    "payload_total_volume_m3",
    "payload_max_delivery_weight_kg",
    "payload_max_delivery_volume_m3",
    "payload_mean_delivery_weight_kg",
    "payload_mean_delivery_volume_m3"
  )
  labels <- c(
    "Route total weight, kg",
    "Route total volume, m3",
    "Route max delivery weight, kg",
    "Route max delivery volume, m3",
    "Route mean delivery weight, kg",
    "Route mean delivery volume, m3"
  )

  rows <- list()
  row_index <- 1L
  for (mode in sort(unique(route_payload_features$delivery_mode))) {
    data <- route_payload_features[route_payload_features$delivery_mode == mode, , drop = FALSE]
    for (i in seq_along(metrics)) {
      values <- as.numeric(data[[metrics[i]]])
      values <- values[!is.na(values)]
      rows[[row_index]] <- data.frame(
        delivery_mode = mode,
        metric = metrics[i],
        metric_label = labels[i],
        route_rows = nrow(data),
        non_missing_routes = length(values),
        mean = round(mean(values, na.rm = TRUE), 6),
        median = round(stats::median(values, na.rm = TRUE), 6),
        p75 = round(payload_quantile(values, 0.75), 6),
        p90 = round(payload_quantile(values, 0.90), 6),
        p95 = round(payload_quantile(values, 0.95), 6),
        p99 = round(payload_quantile(values, 0.99), 6),
      max = round(payload_max(values), 6),
        stringsAsFactors = FALSE
      )
      row_index <- row_index + 1L
    }
  }

  dplyr::bind_rows(rows)
}

build_payload_route_band_distribution <- function(route_payload_features) {
  weight_rows <- build_payload_band_distribution(
    route_payload_features,
    band_column = "payload_max_weight_band",
    band_type = "route_max_delivery_weight_kg"
  )
  volume_rows <- build_payload_band_distribution(
    route_payload_features,
    band_column = "payload_max_volume_band",
    band_type = "route_max_delivery_volume_m3"
  )
  dplyr::bind_rows(weight_rows, volume_rows)
}

build_payload_common_support_candidates <- function(route_payload_features) {
  ccny <- route_payload_features[route_payload_features$delivery_mode == "ccny", , drop = FALSE]
  rules <- data.frame(
    candidate_rule = c("ccny_p90", "ccny_p95", "ccny_p99", "ccny_max"),
    weight_threshold_kg = c(
      payload_quantile(ccny$payload_max_delivery_weight_kg, 0.90),
      payload_quantile(ccny$payload_max_delivery_weight_kg, 0.95),
      payload_quantile(ccny$payload_max_delivery_weight_kg, 0.99),
      payload_max(ccny$payload_max_delivery_weight_kg)
    ),
    volume_threshold_m3 = c(
      payload_quantile(ccny$payload_max_delivery_volume_m3, 0.90),
      payload_quantile(ccny$payload_max_delivery_volume_m3, 0.95),
      payload_quantile(ccny$payload_max_delivery_volume_m3, 0.99),
      payload_max(ccny$payload_max_delivery_volume_m3)
    ),
    stringsAsFactors = FALSE
  )

  rows <- list()
  row_index <- 1L
  for (i in seq_len(nrow(rules))) {
    for (mode in sort(unique(route_payload_features$delivery_mode))) {
      data <- route_payload_features[route_payload_features$delivery_mode == mode, , drop = FALSE]
      retained <- !is.na(data$payload_max_delivery_weight_kg) &
        !is.na(data$payload_max_delivery_volume_m3) &
        data$payload_max_delivery_weight_kg <= rules$weight_threshold_kg[i] &
        data$payload_max_delivery_volume_m3 <= rules$volume_threshold_m3[i]
      rows[[row_index]] <- data.frame(
        candidate_rule = rules$candidate_rule[i],
        delivery_mode = mode,
        weight_threshold_kg = round(rules$weight_threshold_kg[i], 6),
        volume_threshold_m3 = round(rules$volume_threshold_m3[i], 6),
        retained_routes = sum(retained, na.rm = TRUE),
        total_routes = nrow(data),
        retained_route_share = round(payload_safe_ratio(sum(retained, na.rm = TRUE), nrow(data)), 6),
        retained_deliveries = sum(data$completed_delivery_rows[retained], na.rm = TRUE),
        total_deliveries = sum(data$completed_delivery_rows, na.rm = TRUE),
        retained_delivery_share = round(payload_safe_ratio(
          sum(data$completed_delivery_rows[retained], na.rm = TRUE),
          sum(data$completed_delivery_rows, na.rm = TRUE)
        ), 6),
        aggregate_km_per_delivery_retained = round(payload_safe_ratio(
          sum(data$route_distance_km[retained], na.rm = TRUE),
          sum(data$completed_delivery_rows[retained], na.rm = TRUE)
        ), 6),
        stringsAsFactors = FALSE
      )
      row_index <- row_index + 1L
    }
  }

  dplyr::bind_rows(rows)
}

build_payload_harmonized_routes <- function(route_payload_features,
                                            common_support_candidates,
                                            harmonization_rule = "ccny_p95") {
  rule_rows <- common_support_candidates |>
    dplyr::filter(candidate_rule == harmonization_rule)
  if (nrow(rule_rows) == 0) {
    stop("Unknown payload harmonization rule: ", harmonization_rule, call. = FALSE)
  }
  rule_row <- rule_rows[rule_rows$delivery_mode == "ccny", , drop = FALSE]
  if (nrow(rule_row) != 1) {
    stop("Payload harmonization rule must have one CCNY threshold row.", call. = FALSE)
  }

  audit <- route_payload_features |>
    dplyr::mutate(
      payload_harmonization_rule = harmonization_rule,
      payload_harmonization_weight_threshold_kg = rule_row$weight_threshold_kg,
      payload_harmonization_volume_threshold_m3 = rule_row$volume_threshold_m3,
      payload_weight_above_threshold = !is.na(payload_max_delivery_weight_kg) &
        payload_max_delivery_weight_kg > rule_row$weight_threshold_kg,
      payload_volume_above_threshold = !is.na(payload_max_delivery_volume_m3) &
        payload_max_delivery_volume_m3 > rule_row$volume_threshold_m3,
      payload_harmonization_status = dplyr::case_when(
        is.na(payload_max_delivery_weight_kg) | is.na(payload_max_delivery_volume_m3) ~ "missing_payload_measure",
        payload_weight_above_threshold | payload_volume_above_threshold ~ "out_of_payload_harmonized_scope",
        TRUE ~ "in_payload_harmonized_scope"
      ),
      payload_harmonization_reason = dplyr::case_when(
        payload_harmonization_status == "missing_payload_measure" ~ "missing_max_delivery_weight_or_volume",
        payload_weight_above_threshold & payload_volume_above_threshold ~ "max_delivery_weight_and_volume_above_ccny_common_support",
        payload_weight_above_threshold ~ "max_delivery_weight_above_ccny_common_support",
        payload_volume_above_threshold ~ "max_delivery_volume_above_ccny_common_support",
        TRUE ~ "within_ccny_common_support"
      )
    ) |>
    dplyr::select(
      delivery_mode,
      route_key,
      route_slug,
      route_id,
      route_date,
      completed_delivery_rows,
      unique_orders,
      unique_shipments,
      route_distance_km,
      total_weight_kg,
      total_volume_m3,
      vehicle_capacity_kg,
      loaded_tonnes,
      load_factor,
      load_factor_at_or_above_75pct,
      load_factor_over_capacity,
      payload_delivery_rows,
      payload_max_delivery_weight_kg,
      payload_max_delivery_volume_m3,
      payload_total_weight_kg,
      payload_total_volume_m3,
      payload_max_weight_band,
      payload_max_volume_band,
      payload_harmonization_rule,
      payload_harmonization_weight_threshold_kg,
      payload_harmonization_volume_threshold_m3,
      payload_harmonization_status,
      payload_harmonization_reason
    ) |>
    dplyr::arrange(delivery_mode, payload_harmonization_status, route_date, route_key)

  list(
    rule_row = rule_row,
    harmonization_audit = audit,
    payload_harmonized_routes = audit |>
      dplyr::filter(payload_harmonization_status == "in_payload_harmonized_scope")
  )
}

build_payload_harmonized_mode_comparison <- function(full_routes, payload_harmonized_routes) {
  full_summary <- build_payload_mode_summary(full_routes) |>
    dplyr::mutate(scenario = "full_oslo_pilot_scope")
  harmonized_summary <- build_payload_mode_summary(payload_harmonized_routes) |>
    dplyr::mutate(scenario = "payload_harmonized_scope")

  dplyr::bind_rows(full_summary, harmonized_summary) |>
    dplyr::select(
      scenario,
      delivery_mode,
      route_count,
      total_deliveries,
      total_route_km,
      total_weight_kg,
      total_volume_m3,
      median_route_distance_km,
      aggregate_km_per_delivery,
      aggregate_km_per_kg,
      aggregate_km_per_m3
    ) |>
    dplyr::arrange(scenario, delivery_mode)
}

build_operational_efficiency_decision_descriptive_summary <- function(scoped_delivery_rows,
                                                                      full_routes,
                                                                      payload_harmonized_routes) {
  full_summary <- build_operational_efficiency_scenario_descriptive_summary(
    routes = full_routes,
    scoped_delivery_rows = scoped_delivery_rows,
    scenario = "full_oslo_pilot_scope"
  )
  harmonized_summary <- build_operational_efficiency_scenario_descriptive_summary(
    routes = payload_harmonized_routes,
    scoped_delivery_rows = scoped_delivery_rows,
    scenario = "payload_harmonized_scope"
  )

  dplyr::bind_rows(full_summary, harmonized_summary) |>
    dplyr::arrange(scenario, delivery_mode)
}

build_operational_efficiency_scenario_descriptive_summary <- function(routes,
                                                                      scoped_delivery_rows,
                                                                      scenario) {
  route_keys <- unique(routes$route_key)
  deliveries <- scoped_delivery_rows |>
    dplyr::filter(route_key %in% route_keys)

  rows <- lapply(split(routes, routes$delivery_mode), function(route_data) {
    mode <- payload_first_value(route_data$delivery_mode)
    delivery_data <- deliveries[deliveries$delivery_mode == mode, , drop = FALSE]
    route_km <- as.numeric(route_data$route_distance_km)
    km_per_delivery <- if ("km_per_completed_delivery" %in% names(route_data)) {
      as.numeric(route_data$km_per_completed_delivery)
    } else {
      payload_safe_ratio(as.numeric(route_data$route_distance_km), as.numeric(route_data$completed_delivery_rows))
    }
    delivery_weight <- as.numeric(delivery_data$weight_kg)
    delivery_volume <- as.numeric(delivery_data$volume_m3)

    data.frame(
      scenario = scenario,
      delivery_mode = mode,
      route_count = nrow(route_data),
      delivery_count = sum(route_data$completed_delivery_rows, na.rm = TRUE),
      total_route_km = round(sum(route_data$route_distance_km, na.rm = TRUE), 3),
      mean_route_distance_km = round(mean(route_km, na.rm = TRUE), 3),
      median_route_distance_km = round(stats::median(route_km, na.rm = TRUE), 3),
      mean_km_per_delivery = round(mean(km_per_delivery, na.rm = TRUE), 6),
      median_km_per_delivery = round(stats::median(km_per_delivery, na.rm = TRUE), 6),
      aggregate_km_per_delivery = round(payload_safe_ratio(
        sum(route_data$route_distance_km, na.rm = TRUE),
        sum(route_data$completed_delivery_rows, na.rm = TRUE)
      ), 6),
      mean_deliveries_per_route = round(mean(route_data$completed_delivery_rows, na.rm = TRUE), 3),
      median_deliveries_per_route = round(stats::median(route_data$completed_delivery_rows, na.rm = TRUE), 3),
      mean_delivery_weight_kg = round(mean(delivery_weight, na.rm = TRUE), 6),
      median_delivery_weight_kg = round(stats::median(delivery_weight, na.rm = TRUE), 6),
      p95_delivery_weight_kg = round(payload_quantile(delivery_weight, 0.95), 6),
      mean_delivery_volume_m3 = round(mean(delivery_volume, na.rm = TRUE), 6),
      median_delivery_volume_m3 = round(stats::median(delivery_volume, na.rm = TRUE), 6),
      p95_delivery_volume_m3 = round(payload_quantile(delivery_volume, 0.95), 6),
      mean_route_total_weight_kg = round(mean(route_data$payload_total_weight_kg, na.rm = TRUE), 6),
      median_route_total_weight_kg = round(stats::median(route_data$payload_total_weight_kg, na.rm = TRUE), 6),
      mean_route_max_delivery_weight_kg = round(mean(route_data$payload_max_delivery_weight_kg, na.rm = TRUE), 6),
      median_route_max_delivery_weight_kg = round(stats::median(route_data$payload_max_delivery_weight_kg, na.rm = TRUE), 6),
      stringsAsFactors = FALSE
    )
  })

  dplyr::bind_rows(rows)
}

build_payload_mode_summary <- function(routes) {
  rows <- lapply(split(routes, routes$delivery_mode), function(data) {
    total_route_km <- sum(data$route_distance_km, na.rm = TRUE)
    total_deliveries <- sum(data$completed_delivery_rows, na.rm = TRUE)
    total_weight_kg <- sum(data$total_weight_kg, na.rm = TRUE)
    total_volume_m3 <- sum(data$total_volume_m3, na.rm = TRUE)

    data.frame(
      delivery_mode = payload_first_value(data$delivery_mode),
      route_count = nrow(data),
      total_deliveries = total_deliveries,
      total_route_km = round(total_route_km, 3),
      total_weight_kg = round(total_weight_kg, 3),
      total_volume_m3 = round(total_volume_m3, 6),
      median_route_distance_km = round(stats::median(data$route_distance_km, na.rm = TRUE), 3),
      aggregate_km_per_delivery = round(payload_safe_ratio(total_route_km, total_deliveries), 6),
      aggregate_km_per_kg = round(payload_safe_ratio(total_route_km, total_weight_kg), 9),
      aggregate_km_per_m3 = round(payload_safe_ratio(total_route_km, total_volume_m3), 6),
      stringsAsFactors = FALSE
    )
  })

  dplyr::bind_rows(rows)
}

build_payload_comparability_notes <- function(delivery_summary,
                                              delivery_band_distribution,
                                              route_summary,
                                              common_support_candidates,
                                              selected_rule,
                                              harmonization_audit) {
  ccny_weight <- delivery_summary[delivery_summary$delivery_mode == "ccny" & delivery_summary$metric == "weight_kg", , drop = FALSE]
  home_weight <- delivery_summary[delivery_summary$delivery_mode == "home_delivery" & delivery_summary$metric == "weight_kg", , drop = FALSE]
  ccny_volume <- delivery_summary[delivery_summary$delivery_mode == "ccny" & delivery_summary$metric == "volume_m3", , drop = FALSE]
  home_volume <- delivery_summary[delivery_summary$delivery_mode == "home_delivery" & delivery_summary$metric == "volume_m3", , drop = FALSE]
  ccny_route_max_weight <- route_summary[route_summary$delivery_mode == "ccny" & route_summary$metric == "payload_max_delivery_weight_kg", , drop = FALSE]
  home_route_max_weight <- route_summary[route_summary$delivery_mode == "home_delivery" & route_summary$metric == "payload_max_delivery_weight_kg", , drop = FALSE]
  p95_candidates <- common_support_candidates[common_support_candidates$candidate_rule == "ccny_p95", , drop = FALSE]
  p95_ccny <- p95_candidates[p95_candidates$delivery_mode == "ccny", , drop = FALSE]
  p95_home <- p95_candidates[p95_candidates$delivery_mode == "home_delivery", , drop = FALSE]
  selected_audit <- harmonization_audit[harmonization_audit$payload_harmonization_status == "in_payload_harmonized_scope", , drop = FALSE]
  selected_ccny_routes <- sum(selected_audit$delivery_mode == "ccny")
  selected_home_routes <- sum(selected_audit$delivery_mode == "home_delivery")

  c(
    "# Payload Comparability Exploration Notes",
    "",
    "## Purpose",
    "",
    "- This is exploratory comparison-design work, not destructive cleaning and not final sensitivity analysis.",
    "- `payload` means the logistics load carried by a delivery or route: weight and volume.",
    "- The goal is to assess whether CCNY and home delivery are carrying comparable payloads before defining a payload-comparable route-efficiency sample.",
    "",
    "## Input",
    "",
    "- Delivery-level payload values come from `outputs/04_harmonized_data/data/ikea_delivery_shipments_analysis_candidate.csv`.",
    "- The population is restricted to routes already present in `outputs/07_analysis_ready/data/operational_efficiency/operational_efficiency_routes.csv`, the Oslo/pilot-scope primary route table.",
    "- A reusable route-level payload feature table is written to `outputs/07_analysis_ready/data/payload_comparability/operational_efficiency_routes_payload_features.csv`.",
    "",
    "## Delivery-Level Payload",
    "",
    paste0("- CCNY delivery weight median/p95/max: ", ccny_weight$median, " / ", ccny_weight$p95, " / ", ccny_weight$max, " kg."),
    paste0("- Home-delivery weight median/p95/max: ", home_weight$median, " / ", home_weight$p95, " / ", home_weight$max, " kg."),
    paste0("- CCNY delivery volume median/p95/max: ", ccny_volume$median, " / ", ccny_volume$p95, " / ", ccny_volume$max, " m3."),
    paste0("- Home-delivery volume median/p95/max: ", home_volume$median, " / ", home_volume$p95, " / ", home_volume$max, " m3."),
    "",
    "## Route-Level Payload",
    "",
    paste0("- CCNY route max-delivery-weight median/p95/max: ", ccny_route_max_weight$median, " / ", ccny_route_max_weight$p95, " / ", ccny_route_max_weight$max, " kg."),
    paste0("- Home-delivery route max-delivery-weight median/p95/max: ", home_route_max_weight$median, " / ", home_route_max_weight$p95, " / ", home_route_max_weight$max, " kg."),
    "",
    "## Common-Support Candidates",
    "",
    paste0("- Using the CCNY p95 route max-payload rule retains ", p95_ccny$retained_routes, " of ", p95_ccny$total_routes, " CCNY routes and ", p95_home$retained_routes, " of ", p95_home$total_routes, " home-delivery routes."),
    paste0("- The CCNY p95 candidate thresholds are ", p95_ccny$weight_threshold_kg, " kg for max single-delivery weight and ", p95_ccny$volume_threshold_m3, " m3 for max single-delivery volume."),
    paste0("- The selected payload-harmonized comparison rule is `", selected_rule$candidate_rule, "`, retaining ", selected_ccny_routes, " CCNY routes and ", selected_home_routes, " home-delivery routes."),
    "",
    "## Interpretation",
    "",
    "- If home delivery carries many heavier or larger deliveries outside CCNY common support, the all-route comparison is not a fully harmonized counterfactual comparison.",
    "- The full Oslo/pilot-scope comparison remains part of the story. The payload-harmonized table answers the narrower like-for-like comparison question.",
    "",
    "## Outputs",
    "",
    "- `outputs/07_analysis_ready/data/payload_comparability/operational_efficiency_routes_payload_features.csv`",
    "- `outputs/07_analysis_ready/data/payload_harmonized/operational_efficiency_routes_payload_harmonized_ccny_p95.csv`",
    "- `outputs/07_analysis_ready/audit/payload_comparability/payload_route_join_audit.csv`",
    "- `outputs/07_analysis_ready/audit/payload_harmonized/payload_harmonization_audit_ccny_p95.csv`",
    "- `outputs/08_exploratory_analysis/payload_comparability/tables/`",
    "- `outputs/08_exploratory_analysis/payload_comparability/figures/`",
    "- `outputs/08_exploratory_analysis/payload_comparability/docs/`"
  )
}

build_payload_harmonization_notes <- function(selected_rule,
                                              payload_harmonized_routes,
                                              harmonization_audit,
                                              harmonized_mode_comparison) {
  status_summary <- harmonization_audit |>
    dplyr::group_by(delivery_mode, payload_harmonization_status) |>
    dplyr::summarise(
      routes = dplyr::n(),
      deliveries = sum(completed_delivery_rows, na.rm = TRUE),
      .groups = "drop"
    )
  retained <- status_summary[status_summary$payload_harmonization_status == "in_payload_harmonized_scope", , drop = FALSE]
  ccny_retained <- retained[retained$delivery_mode == "ccny", , drop = FALSE]
  home_retained <- retained[retained$delivery_mode == "home_delivery", , drop = FALSE]
  full <- harmonized_mode_comparison[harmonized_mode_comparison$scenario == "full_oslo_pilot_scope", , drop = FALSE]
  harmonized <- harmonized_mode_comparison[harmonized_mode_comparison$scenario == "payload_harmonized_scope", , drop = FALSE]
  ccny_harmonized <- harmonized[harmonized$delivery_mode == "ccny", , drop = FALSE]
  home_harmonized <- harmonized[harmonized$delivery_mode == "home_delivery", , drop = FALSE]

  c(
    "# Payload-Harmonized Route Comparison Notes",
    "",
    "## Purpose",
    "",
    "- This table defines a like-for-like route comparison set using observed CCNY payload support.",
    "- It does not replace the full Oslo/pilot-scope comparison. The full comparison remains the observed operational portfolio result.",
    "",
    "## Rule",
    "",
    paste0("- Selected rule: `", selected_rule$candidate_rule, "`."),
    paste0("- Include routes only when the maximum single-delivery weight is <= ", selected_rule$weight_threshold_kg, " kg and the maximum single-delivery volume is <= ", selected_rule$volume_threshold_m3, " m3."),
    "- The rule is route-level because route distance cannot be defensibly allocated to one delivery without extra assumptions.",
    "",
    "## Retained Population",
    "",
    paste0("- CCNY retained routes/deliveries: ", ccny_retained$routes, " / ", ccny_retained$deliveries, "."),
    paste0("- Home-delivery retained routes/deliveries: ", home_retained$routes, " / ", home_retained$deliveries, "."),
    "",
    "## Full Versus Payload-Harmonized Result",
    "",
    paste0("- Payload-harmonized CCNY aggregate km per delivery: ", ccny_harmonized$aggregate_km_per_delivery, "."),
    paste0("- Payload-harmonized home-delivery aggregate km per delivery: ", home_harmonized$aggregate_km_per_delivery, "."),
    paste0("- Full-scope comparison remains available in `outputs/07_analysis_ready/data/operational_efficiency/operational_efficiency_routes.csv`; it contains ", sum(full$route_count), " routes."),
    "",
    "## Outputs",
    "",
    "- `outputs/07_analysis_ready/data/payload_harmonized/operational_efficiency_routes_payload_harmonized_ccny_p95.csv`",
    "- `outputs/07_analysis_ready/audit/payload_harmonized/payload_harmonization_audit_ccny_p95.csv`",
    "- `outputs/07_analysis_ready/docs/payload_harmonized/payload_harmonization_notes_ccny_p95.md`",
    "- `outputs/08_exploratory_analysis/payload_comparability/tables/payload_harmonized_mode_comparison_ccny_p95.csv`"
  )
}

build_payload_milestone_brief <- function(selected_rule,
                                          harmonized_mode_comparison,
                                          harmonization_audit) {
  full <- harmonized_mode_comparison[harmonized_mode_comparison$scenario == "full_oslo_pilot_scope", , drop = FALSE]
  harmonized <- harmonized_mode_comparison[harmonized_mode_comparison$scenario == "payload_harmonized_scope", , drop = FALSE]
  full_ccny <- full[full$delivery_mode == "ccny", , drop = FALSE]
  full_home <- full[full$delivery_mode == "home_delivery", , drop = FALSE]
  harmonized_ccny <- harmonized[harmonized$delivery_mode == "ccny", , drop = FALSE]
  harmonized_home <- harmonized[harmonized$delivery_mode == "home_delivery", , drop = FALSE]

  audit_summary <- harmonization_audit |>
    dplyr::group_by(delivery_mode, payload_harmonization_status) |>
    dplyr::summarise(
      routes = dplyr::n(),
      deliveries = sum(completed_delivery_rows, na.rm = TRUE),
      .groups = "drop"
    )
  retained <- audit_summary[audit_summary$payload_harmonization_status == "in_payload_harmonized_scope", , drop = FALSE]
  retained_ccny <- retained[retained$delivery_mode == "ccny", , drop = FALSE]
  retained_home <- retained[retained$delivery_mode == "home_delivery", , drop = FALSE]

  full_ratio <- payload_safe_ratio(full_home$aggregate_km_per_delivery, full_ccny$aggregate_km_per_delivery)
  harmonized_ratio <- payload_safe_ratio(harmonized_home$aggregate_km_per_delivery, harmonized_ccny$aggregate_km_per_delivery)

  c(
    "# Milestone: Operational Efficiency Finding After Payload Harmonization",
    "",
    "## Finding",
    "",
    "- CCNY uses substantially fewer route kilometres per delivery than home delivery in the observed Oslo/pilot-scope operation.",
    "- The same direction holds after restricting the comparison to routes within observed CCNY payload common support.",
    "- This is the first route-efficiency finding that is ready to carry forward as a project result, with clear caveats.",
    "",
    "## Why This Matters",
    "",
    "- The full comparison answers the real operational portfolio question: what happened in the observed operation.",
    "- The payload-harmonized comparison answers a narrower like-for-like question: what happens when we compare routes carrying delivery sizes that CCNY plausibly served.",
    "- Both belong in the story. The payload distributions are themselves an important result because home delivery carries many heavier and larger deliveries.",
    "",
    "## How To Read Km Per Delivery",
    "",
    "- `aggregate_km_per_delivery` is total route kilometres divided by total completed deliveries. It answers the portfolio question: across the whole observed operation, how many route kilometres were used per delivery?",
    "- `mean_km_per_delivery` first calculates `route_distance_km / completed_delivery_rows` for each route, then takes the mean across routes. It answers the typical-route average question and gives each route equal weight.",
    "- `median_km_per_delivery` also starts from route-level `route_distance_km / completed_delivery_rows`, then takes the median across routes. It is useful because route-level ratios are skewed.",
    "- For headline operational-efficiency claims, use `aggregate_km_per_delivery`. For descriptive context, report the route-level mean and median as well.",
    "",
    "## Full Oslo/Pilot-Scope Comparison",
    "",
    paste0("- CCNY: ", full_ccny$route_count, " routes, ", full_ccny$total_deliveries, " deliveries, ", full_ccny$aggregate_km_per_delivery, " km per delivery."),
    paste0("- Home delivery: ", full_home$route_count, " routes, ", full_home$total_deliveries, " deliveries, ", full_home$aggregate_km_per_delivery, " km per delivery."),
    paste0("- Home delivery is ", round(full_ratio, 2), " times higher than CCNY on aggregate km per delivery in the full scoped comparison."),
    "",
    "## Payload-Harmonized Comparison",
    "",
    paste0("- Rule: `", selected_rule$candidate_rule, "`; maximum single-delivery weight <= ", selected_rule$weight_threshold_kg, " kg and maximum single-delivery volume <= ", selected_rule$volume_threshold_m3, " m3."),
    paste0("- CCNY retained: ", retained_ccny$routes, " routes and ", retained_ccny$deliveries, " deliveries."),
    paste0("- Home delivery retained: ", retained_home$routes, " routes and ", retained_home$deliveries, " deliveries."),
    paste0("- CCNY: ", harmonized_ccny$aggregate_km_per_delivery, " km per delivery."),
    paste0("- Home delivery: ", harmonized_home$aggregate_km_per_delivery, " km per delivery."),
    paste0("- Home delivery is ", round(harmonized_ratio, 2), " times higher than CCNY on aggregate km per delivery in the payload-harmonized comparison."),
    "",
    "## Statistical Interpretation",
    "",
    "- This is not a formal weight-adjusted regression result.",
    "- It is a common-support comparison: the analysis avoids comparing CCNY with home-delivery routes carrying payloads outside the observed CCNY service envelope.",
    "- Because the direction of the result is stable across the full scoped comparison and the payload-harmonized comparison, the finding is stronger than the original descriptive result alone.",
    "- The result should not be interpreted as evidence that all home-delivery activity can be replaced by CCNY. It supports a narrower claim about routes in the CCNY-plausible payload range.",
    "",
    "## Files",
    "",
    "- `outputs/12_decision_outputs/figures/operational_efficiency_full_vs_payload_harmonized_ccny_p95.png`",
    "- `outputs/12_decision_outputs/figures/payload_distribution_difference_by_mode.png`",
    "- `outputs/12_decision_outputs/figures/payload_route_count_histogram_by_mode.png`",
    "- `outputs/12_decision_outputs/figures/payload_common_support_retention_by_rule.png`",
    "- `outputs/12_decision_outputs/figures/payload_harmonization_scope_counts_ccny_p95.png`",
    "- `outputs/12_decision_outputs/tables/operational_efficiency_descriptive_summary_ccny_p95.csv`",
    "- `outputs/12_decision_outputs/tables/operational_efficiency_payload_harmonized_milestone_ccny_p95.csv`",
    "- `outputs/07_analysis_ready/data/payload_harmonized/operational_efficiency_routes_payload_harmonized_ccny_p95.csv`",
    "- `outputs/07_analysis_ready/audit/payload_harmonized/payload_harmonization_audit_ccny_p95.csv`"
  )
}

build_payload_milestone_figure <- function(harmonized_mode_comparison, decision_figures_dir) {
  figure_path <- file.path(
    decision_figures_dir,
    "operational_efficiency_full_vs_payload_harmonized_ccny_p95.png"
  )
  plot_data <- harmonized_mode_comparison |>
    dplyr::mutate(
      scenario_label = dplyr::case_when(
        scenario == "full_oslo_pilot_scope" ~ "Full Oslo/pilot scope",
        scenario == "payload_harmonized_scope" ~ "Payload-harmonized scope",
        TRUE ~ scenario
      ),
      delivery_mode_label = dplyr::case_when(
        delivery_mode == "ccny" ~ "CCNY",
        delivery_mode == "home_delivery" ~ "Home delivery",
        TRUE ~ delivery_mode
      ),
      value_label = paste0(round(aggregate_km_per_delivery, 1), " km")
    )

  plot <- ggplot2::ggplot(
    plot_data,
    ggplot2::aes(x = scenario_label, y = aggregate_km_per_delivery, fill = delivery_mode_label)
  ) +
    ggplot2::geom_col(position = ggplot2::position_dodge(width = 0.72), width = 0.62) +
    ggplot2::geom_text(
      ggplot2::aes(label = value_label),
      position = ggplot2::position_dodge(width = 0.72),
      vjust = -0.35,
      size = 3.7
    ) +
    ggplot2::scale_fill_manual(values = c("CCNY" = "#2f6f73", "Home delivery" = "#b8553c")) +
    ggplot2::scale_y_continuous(expand = ggplot2::expansion(mult = c(0, 0.16))) +
    ggplot2::labs(
      title = "CCNY Has Lower Route Kilometres per Delivery",
      subtitle = "The direction holds in the full Oslo/pilot-scope comparison and after payload harmonization",
      x = NULL,
      y = "Aggregate route km per delivery",
      fill = NULL,
      caption = "Payload-harmonized rule: CCNY p95 common support for max single-delivery weight and volume."
    ) +
    ggplot2::theme_minimal(base_size = 13) +
    ggplot2::theme(
      plot.title = ggplot2::element_text(face = "bold", size = 17),
      plot.subtitle = ggplot2::element_text(size = 11),
      legend.position = "top",
      panel.grid.major.x = ggplot2::element_blank(),
      panel.grid.minor = ggplot2::element_blank()
    )

  ggplot2::ggsave(figure_path, plot, width = 9.5, height = 5.6, dpi = 180)
  figure_path
}

build_payload_distribution_decision_figure <- function(route_payload_features,
                                                       selected_rule,
                                                       decision_figures_dir) {
  figure_path <- file.path(
    decision_figures_dir,
    "payload_distribution_difference_by_mode.png"
  )
  plot_data <- route_payload_features |>
    dplyr::filter(
      !is.na(payload_max_delivery_weight_kg),
      payload_max_delivery_weight_kg > 0
    ) |>
    dplyr::mutate(
      delivery_mode_label = dplyr::case_when(
        delivery_mode == "ccny" ~ "CCNY",
        delivery_mode == "home_delivery" ~ "Home delivery",
        TRUE ~ delivery_mode
      ),
      delivery_mode_label = factor(delivery_mode_label, levels = c("CCNY", "Home delivery"))
    )

  threshold_label <- paste0("CCNY p95 threshold: ", round(selected_rule$weight_threshold_kg, 0), " kg")
  route_counts <- plot_data |>
    dplyr::group_by(delivery_mode_label) |>
    dplyr::summarise(routes = dplyr::n(), .groups = "drop")
  ccny_routes <- route_counts$routes[route_counts$delivery_mode_label == "CCNY"]
  home_routes <- route_counts$routes[route_counts$delivery_mode_label == "Home delivery"]

  plot <- ggplot2::ggplot(
    plot_data,
    ggplot2::aes(
      x = payload_max_delivery_weight_kg,
      color = delivery_mode_label,
      fill = delivery_mode_label
    )
  ) +
    ggplot2::geom_density(
      alpha = 0.24,
      linewidth = 1.2,
      adjust = 1.05
    ) +
    ggplot2::geom_vline(
      xintercept = selected_rule$weight_threshold_kg,
      linetype = "dashed",
      linewidth = 0.9,
      color = "#333333"
    ) +
    ggplot2::annotate(
      "text",
      x = selected_rule$weight_threshold_kg,
      y = Inf,
      label = threshold_label,
      hjust = -0.05,
      vjust = 1.7,
      size = 3.8,
      color = "#333333"
    ) +
    ggplot2::scale_x_log10() +
    ggplot2::scale_y_continuous(labels = NULL) +
    ggplot2::scale_color_manual(values = c("CCNY" = "#2f6f73", "Home delivery" = "#b8553c")) +
    ggplot2::scale_fill_manual(values = c("CCNY" = "#2f6f73", "Home delivery" = "#b8553c")) +
    ggplot2::labs(
      title = "Payload Distributions Differ by Delivery Mode",
      subtitle = "Home-delivery routes often contain much heavier single deliveries; the dashed line marks the default CCNY common-support threshold",
      x = "Maximum single-delivery weight on route, kg (log scale)",
      y = "Normalized density",
      color = NULL,
      fill = NULL,
      caption = paste0(
        "Payload metric: route-level maximum single-delivery weight. ",
        "Density curves are normalized within delivery mode; route counts are CCNY n=",
        ccny_routes,
        ", home delivery n=",
        home_routes,
        "."
      )
    ) +
    ggplot2::theme_minimal(base_size = 13) +
    ggplot2::theme(
      plot.title = ggplot2::element_text(face = "bold", size = 17),
      plot.subtitle = ggplot2::element_text(size = 11),
      legend.position = "top",
      panel.grid.minor = ggplot2::element_blank()
    )

  ggplot2::ggsave(figure_path, plot, width = 9.5, height = 5.6, dpi = 180)
  figure_path
}

build_payload_count_histogram_decision_figure <- function(route_payload_features,
                                                          selected_rule,
                                                          decision_figures_dir) {
  figure_path <- file.path(
    decision_figures_dir,
    "payload_route_count_histogram_by_mode.png"
  )
  plot_data <- route_payload_features |>
    dplyr::filter(
      !is.na(payload_max_delivery_weight_kg),
      payload_max_delivery_weight_kg > 0
    ) |>
    dplyr::mutate(
      delivery_mode_label = dplyr::case_when(
        delivery_mode == "ccny" ~ "CCNY",
        delivery_mode == "home_delivery" ~ "Home delivery",
        TRUE ~ delivery_mode
      ),
      delivery_mode_label = factor(delivery_mode_label, levels = c("CCNY", "Home delivery"))
    )

  threshold_label <- paste0("CCNY p95 threshold: ", round(selected_rule$weight_threshold_kg, 0), " kg")

  plot <- ggplot2::ggplot(
    plot_data,
    ggplot2::aes(x = payload_max_delivery_weight_kg, fill = delivery_mode_label)
  ) +
    ggplot2::geom_histogram(bins = 36, alpha = 0.8, color = "white", linewidth = 0.2) +
    ggplot2::geom_vline(
      xintercept = selected_rule$weight_threshold_kg,
      linetype = "dashed",
      linewidth = 0.85,
      color = "#333333"
    ) +
    ggplot2::annotate(
      "text",
      x = selected_rule$weight_threshold_kg,
      y = Inf,
      label = threshold_label,
      hjust = -0.05,
      vjust = 1.7,
      size = 3.5,
      color = "#333333"
    ) +
    ggplot2::facet_wrap(~delivery_mode_label, ncol = 1, scales = "free_y") +
    ggplot2::scale_x_log10() +
    ggplot2::scale_fill_manual(values = c("CCNY" = "#2f6f73", "Home delivery" = "#b8553c")) +
    ggplot2::labs(
      title = "Route Counts Show the Payload Scale Difference",
      subtitle = "Raw counts are shown separately by mode because home delivery has many more scoped routes",
      x = "Maximum single-delivery weight on route, kg (log scale)",
      y = "Route count",
      fill = NULL,
      caption = "Payload metric: route-level maximum single-delivery weight. Facets use independent y-axis scales."
    ) +
    ggplot2::theme_minimal(base_size = 13) +
    ggplot2::theme(
      plot.title = ggplot2::element_text(face = "bold", size = 17),
      plot.subtitle = ggplot2::element_text(size = 11),
      legend.position = "none",
      strip.text = ggplot2::element_text(face = "bold", size = 12),
      panel.grid.minor = ggplot2::element_blank()
    )

  ggplot2::ggsave(figure_path, plot, width = 9.5, height = 6.6, dpi = 180)
  figure_path
}

build_payload_retention_decision_figure <- function(common_support_candidates,
                                                    decision_figures_dir) {
  figure_path <- file.path(
    decision_figures_dir,
    "payload_common_support_retention_by_rule.png"
  )
  plot_data <- common_support_candidates |>
    dplyr::mutate(
      rule_label = dplyr::case_when(
        candidate_rule == "ccny_p90" ~ "CCNY p90",
        candidate_rule == "ccny_p95" ~ "CCNY p95",
        candidate_rule == "ccny_p99" ~ "CCNY p99",
        candidate_rule == "ccny_max" ~ "CCNY max",
        TRUE ~ candidate_rule
      ),
      rule_label = factor(rule_label, levels = c("CCNY p90", "CCNY p95", "CCNY p99", "CCNY max")),
      delivery_mode_label = dplyr::case_when(
        delivery_mode == "ccny" ~ "CCNY",
        delivery_mode == "home_delivery" ~ "Home delivery",
        TRUE ~ delivery_mode
      ),
      delivery_mode_label = factor(delivery_mode_label, levels = c("CCNY", "Home delivery")),
      retained_label = paste0(retained_routes, "/", total_routes)
    )

  plot <- ggplot2::ggplot(
    plot_data,
    ggplot2::aes(x = rule_label, y = retained_route_share, fill = delivery_mode_label)
  ) +
    ggplot2::geom_col(position = ggplot2::position_dodge(width = 0.72), width = 0.62) +
    ggplot2::geom_text(
      ggplot2::aes(label = retained_label),
      position = ggplot2::position_dodge(width = 0.72),
      vjust = -0.35,
      size = 3.3
    ) +
    ggplot2::scale_fill_manual(values = c("CCNY" = "#2f6f73", "Home delivery" = "#b8553c")) +
    ggplot2::scale_y_continuous(
      labels = function(x) paste0(round(100 * x), "%"),
      limits = c(0, 1.08),
      expand = ggplot2::expansion(mult = c(0, 0))
    ) +
    ggplot2::labs(
      title = "Payload Rule Choice Changes the Comparable Home-Delivery Sample",
      subtitle = "CCNY p95 is the default rule; stricter rules retain less home-delivery activity",
      x = "Candidate common-support rule",
      y = "Retained route share",
      fill = NULL,
      caption = "Labels show retained routes / total scoped routes."
    ) +
    ggplot2::theme_minimal(base_size = 13) +
    ggplot2::theme(
      plot.title = ggplot2::element_text(face = "bold", size = 17),
      plot.subtitle = ggplot2::element_text(size = 11),
      legend.position = "top",
      panel.grid.major.x = ggplot2::element_blank(),
      panel.grid.minor = ggplot2::element_blank()
    )

  ggplot2::ggsave(figure_path, plot, width = 9.5, height = 5.6, dpi = 180)
  figure_path
}

build_payload_scope_count_decision_figure <- function(harmonization_audit,
                                                      decision_figures_dir) {
  figure_path <- file.path(
    decision_figures_dir,
    "payload_harmonization_scope_counts_ccny_p95.png"
  )
  plot_data <- harmonization_audit |>
    dplyr::mutate(
      delivery_mode_label = dplyr::case_when(
        delivery_mode == "ccny" ~ "CCNY",
        delivery_mode == "home_delivery" ~ "Home delivery",
        TRUE ~ delivery_mode
      ),
      payload_harmonization_status_label = dplyr::case_when(
        payload_harmonization_status == "in_payload_harmonized_scope" ~ "In payload scope",
        payload_harmonization_status == "out_of_payload_harmonized_scope" ~ "Out of payload scope",
        payload_harmonization_status == "missing_payload_measure" ~ "Missing payload",
        TRUE ~ payload_harmonization_status
      )
    ) |>
    dplyr::group_by(delivery_mode_label, payload_harmonization_status_label) |>
    dplyr::summarise(routes = dplyr::n(), .groups = "drop") |>
    dplyr::mutate(
      delivery_mode_label = factor(delivery_mode_label, levels = c("CCNY", "Home delivery")),
      payload_harmonization_status_label = factor(
        payload_harmonization_status_label,
        levels = c("In payload scope", "Out of payload scope", "Missing payload")
      )
    )

  plot <- ggplot2::ggplot(
    plot_data,
    ggplot2::aes(x = delivery_mode_label, y = routes, fill = payload_harmonization_status_label)
  ) +
    ggplot2::geom_col(width = 0.58) +
    ggplot2::geom_text(
      ggplot2::aes(label = routes),
      position = ggplot2::position_stack(vjust = 0.5),
      color = "white",
      size = 3.7
    ) +
    ggplot2::scale_fill_manual(values = c(
      "In payload scope" = "#2f6f73",
      "Out of payload scope" = "#b8553c",
      "Missing payload" = "#7c7c7c"
    )) +
    ggplot2::labs(
      title = "Most Home-Delivery Routes Fall Outside the Default Payload Scope",
      subtitle = "Route counts under the CCNY p95 common-support rule",
      x = NULL,
      y = "Routes",
      fill = NULL,
      caption = "Default rule: maximum single-delivery weight and volume must be within CCNY p95 route-level common support."
    ) +
    ggplot2::theme_minimal(base_size = 13) +
    ggplot2::theme(
      plot.title = ggplot2::element_text(face = "bold", size = 17),
      plot.subtitle = ggplot2::element_text(size = 11),
      legend.position = "top",
      panel.grid.major.x = ggplot2::element_blank(),
      panel.grid.minor = ggplot2::element_blank()
    )

  ggplot2::ggsave(figure_path, plot, width = 9.5, height = 5.6, dpi = 180)
  figure_path
}

build_payload_comparability_figures <- function(scoped_delivery_rows,
                                                route_payload_features,
                                                figures_dir) {
  delivery_weight_path <- file.path(figures_dir, "payload_delivery_weight_distribution.png")
  delivery_volume_path <- file.path(figures_dir, "payload_delivery_volume_distribution.png")
  route_max_weight_path <- file.path(figures_dir, "payload_route_max_weight_distribution.png")

  weight_data <- scoped_delivery_rows |>
    dplyr::filter(!is.na(weight_kg), weight_kg > 0)
  volume_data <- scoped_delivery_rows |>
    dplyr::filter(!is.na(volume_m3), volume_m3 > 0)
  route_weight_data <- route_payload_features |>
    dplyr::filter(!is.na(payload_max_delivery_weight_kg), payload_max_delivery_weight_kg > 0)

  weight_plot <- ggplot2::ggplot(weight_data, ggplot2::aes(x = weight_kg, fill = delivery_mode)) +
    ggplot2::geom_histogram(position = "identity", bins = 45, alpha = 0.45) +
    ggplot2::scale_x_log10() +
    ggplot2::labs(
      title = "Delivery Weight Distribution by Mode",
      x = "Delivery weight, kg (log scale)",
      y = "Delivery rows",
      fill = "Mode"
    ) +
    ggplot2::theme_minimal(base_size = 12)

  volume_plot <- ggplot2::ggplot(volume_data, ggplot2::aes(x = volume_m3, fill = delivery_mode)) +
    ggplot2::geom_histogram(position = "identity", bins = 45, alpha = 0.45) +
    ggplot2::scale_x_log10() +
    ggplot2::labs(
      title = "Delivery Volume Distribution by Mode",
      x = "Delivery volume, m3 (log scale)",
      y = "Delivery rows",
      fill = "Mode"
    ) +
    ggplot2::theme_minimal(base_size = 12)

  route_weight_plot <- ggplot2::ggplot(route_weight_data, ggplot2::aes(x = payload_max_delivery_weight_kg, fill = delivery_mode)) +
    ggplot2::geom_histogram(position = "identity", bins = 45, alpha = 0.45) +
    ggplot2::scale_x_log10() +
    ggplot2::labs(
      title = "Route Maximum Delivery Weight by Mode",
      x = "Maximum single-delivery weight on route, kg (log scale)",
      y = "Routes",
      fill = "Mode"
    ) +
    ggplot2::theme_minimal(base_size = 12)

  ggplot2::ggsave(delivery_weight_path, weight_plot, width = 9, height = 5.5, dpi = 160)
  ggplot2::ggsave(delivery_volume_path, volume_plot, width = 9, height = 5.5, dpi = 160)
  ggplot2::ggsave(route_max_weight_path, route_weight_plot, width = 9, height = 5.5, dpi = 160)

  c(
    delivery_weight_distribution = delivery_weight_path,
    delivery_volume_distribution = delivery_volume_path,
    route_max_weight_distribution = route_max_weight_path
  )
}

build_vehicle_load_factor_over_capacity_audit <- function(route_payload_features,
                                                          capacity_kg = vehicle_load_capacity_kg()) {
  route_payload_features |>
    add_vehicle_load_factor_fields(capacity_kg = capacity_kg) |>
    dplyr::filter(load_factor_over_capacity) |>
    dplyr::mutate(
      over_capacity_excess_kg = total_weight_kg - capacity_kg,
      over_capacity_excess_tonnes = over_capacity_excess_kg / 1000,
      over_capacity_driver = dplyr::case_when(
        !is.na(payload_max_delivery_weight_kg) & payload_max_delivery_weight_kg > capacity_kg ~ "single_delivery_over_capacity",
        !is.na(payload_max_delivery_weight_kg) & payload_max_delivery_weight_kg <= capacity_kg ~ "cumulative_route_load_over_capacity",
        TRUE ~ "missing_single_delivery_weight"
      ),
      payload_total_match_status = dplyr::case_when(
        !is.na(payload_weight_matches_route_total) & payload_weight_matches_route_total ~ "route_total_matches_delivery_payload",
        !is.na(payload_weight_matches_route_total) & !payload_weight_matches_route_total ~ "route_total_differs_from_delivery_payload",
        TRUE ~ "payload_match_not_available"
      )
    ) |>
    dplyr::select(
      delivery_mode,
      route_key,
      route_slug,
      route_id,
      route_date,
      vehicle_name,
      vehicle_class,
      fuel_type,
      completed_delivery_rows,
      unique_orders,
      unique_shipments,
      vehicle_capacity_kg,
      total_weight_kg,
      loaded_tonnes,
      load_factor,
      over_capacity_excess_kg,
      over_capacity_excess_tonnes,
      payload_max_delivery_weight_kg,
      payload_total_weight_kg,
      payload_deliveries_with_weight,
      payload_delivery_rows,
      payload_weight_matches_route_total,
      payload_total_match_status,
      over_capacity_driver
    ) |>
    dplyr::arrange(delivery_mode, dplyr::desc(total_weight_kg), route_date, route_key)
}

build_vehicle_load_factor_notes <- function(full_summary,
                                            conservative_summary,
                                            payload_harmonized_summary,
                                            over_capacity_audit,
                                            harmonization_rule_row,
                                            harmonization_rule = "ccny_p95") {
  full_ccny <- vehicle_load_summary_row(full_summary, "ccny")
  full_home <- vehicle_load_summary_row(full_summary, "home_delivery")
  conservative_ccny <- vehicle_load_summary_row(conservative_summary, "ccny")
  conservative_home <- vehicle_load_summary_row(conservative_summary, "home_delivery")
  payload_ccny <- vehicle_load_summary_row(payload_harmonized_summary, "ccny")
  payload_home <- vehicle_load_summary_row(payload_harmonized_summary, "home_delivery")
  overload_class_summary <- over_capacity_audit |>
    dplyr::group_by(delivery_mode, over_capacity_driver) |>
    dplyr::summarise(routes = dplyr::n(), .groups = "drop") |>
    dplyr::arrange(delivery_mode, over_capacity_driver)
  overload_class_lines <- if (nrow(overload_class_summary) == 0) {
    "- No over-capacity routes were found."
  } else {
    paste0(
      "- ",
      overload_class_summary$delivery_mode,
      ", ",
      overload_class_summary$over_capacity_driver,
      ": ",
      overload_class_summary$routes,
      " routes."
    )
  }

  c(
    "# Vehicle Load-Factor Service-Efficiency Notes",
    "",
    "## Purpose",
    "",
    "This note adds a route-departure load-utilization view to the operational-efficiency analysis. It answers how heavily delivery vehicles were loaded when departing for delivery routes, using route rows as vehicle departures.",
    "",
    "This is service-efficiency evidence only. It is not an emissions estimate and does not support a final net-impact claim.",
    "",
    "## Definitions",
    "",
    "- One row in the scoped operational-efficiency route table is treated as one vehicle departure.",
    "- All vehicles are assigned the same maximum carrying capacity: 950 kg.",
    "- `loaded_tonnes = total_weight_kg / 1000`.",
    "- `load_factor = total_weight_kg / 950`.",
    "- The 75% threshold is 712.5 kg.",
    "- `load_factor_at_or_above_75pct` is true when `total_weight_kg >= 712.5`.",
    "- `load_factor_over_capacity` is true when `total_weight_kg > 950`.",
    "",
    "## Payload-Harmonized Scope",
    "",
    paste0(
      "The existing `",
      harmonization_rule,
      "` payload-harmonized dataset removes routes whose maximum single delivery is outside CCNY common support: weight > ",
      vehicle_fmt_number(harmonization_rule_row$weight_threshold_kg, 3),
      " kg or volume > ",
      vehicle_fmt_number(harmonization_rule_row$volume_threshold_m3, 6),
      " m3."
    ),
    "",
    "This is not a global removal of the largest weights. It is a route-level common-support rule using both maximum single-delivery weight and maximum single-delivery volume.",
    "",
    "## Main Results: Full Scoped Routes",
    "",
    paste0(
      "- CCNY route departures at or above 75% load factor: ",
      vehicle_count_share(full_ccny$at_or_above_75_capacity_routes, full_ccny$route_departures, full_ccny$share_at_or_above_75_capacity),
      ". Over-capacity routes: ",
      vehicle_count_share(full_ccny$over_capacity_routes, full_ccny$route_departures, full_ccny$share_over_capacity),
      "."
    ),
    paste0(
      "- Home-delivery route departures at or above 75% load factor: ",
      vehicle_count_share(full_home$at_or_above_75_capacity_routes, full_home$route_departures, full_home$share_at_or_above_75_capacity),
      ". Over-capacity routes: ",
      vehicle_count_share(full_home$over_capacity_routes, full_home$route_departures, full_home$share_over_capacity),
      "."
    ),
    paste0(
      "- Mean loaded tonnes per route departure: CCNY ",
      vehicle_fmt_number(full_ccny$mean_loaded_tonnes_per_departure, 3),
      "; home delivery ",
      vehicle_fmt_number(full_home$mean_loaded_tonnes_per_departure, 3),
      "."
    ),
    "",
    "## Conservative Result Excluding Over-Capacity Routes",
    "",
    paste0(
      "- CCNY route departures at or above 75% load factor: ",
      vehicle_count_share(conservative_ccny$at_or_above_75_capacity_routes, conservative_ccny$route_departures, conservative_ccny$share_at_or_above_75_capacity),
      "."
    ),
    paste0(
      "- Home-delivery route departures at or above 75% load factor: ",
      vehicle_count_share(conservative_home$at_or_above_75_capacity_routes, conservative_home$route_departures, conservative_home$share_at_or_above_75_capacity),
      "."
    ),
    "",
    "## Payload-Harmonized Result",
    "",
    paste0(
      "- Payload-harmonized `",
      harmonization_rule,
      "` over-capacity routes: CCNY ",
      vehicle_count_share(payload_ccny$over_capacity_routes, payload_ccny$route_departures, payload_ccny$share_over_capacity),
      "; home delivery ",
      vehicle_count_share(payload_home$over_capacity_routes, payload_home$route_departures, payload_home$share_over_capacity),
      "."
    ),
    paste0(
      "- Payload-harmonized `",
      harmonization_rule,
      "` route departures at or above 75% load factor: CCNY ",
      vehicle_count_share(payload_ccny$at_or_above_75_capacity_routes, payload_ccny$route_departures, payload_ccny$share_at_or_above_75_capacity),
      "; home delivery ",
      vehicle_count_share(payload_home$at_or_above_75_capacity_routes, payload_home$route_departures, payload_home$share_at_or_above_75_capacity),
      "."
    ),
    "",
    "## Why Some Routes Exceed 950 kg",
    "",
    "Routes above 950 kg are retained in the main result because they are observed route payload totals under the shared capacity assumption. They are audited separately and excluded only in the conservative sensitivity.",
    "",
    overload_class_lines,
    "",
    "The audit distinguishes routes where one delivery alone exceeds 950 kg from routes where several deliveries cumulatively exceed 950 kg. It also records whether the route total matches delivery-row payload totals.",
    "",
    "## Output Files",
    "",
    "- `outputs/08_exploratory_analysis/tables/vehicle_load_factor_summary.csv`",
    "- `outputs/08_exploratory_analysis/tables/vehicle_load_factor_summary_excluding_over_capacity.csv`",
    paste0("- `outputs/08_exploratory_analysis/tables/vehicle_load_factor_summary_payload_harmonized_", harmonization_rule, ".csv`"),
    "- `outputs/07_analysis_ready/audit/operational_efficiency/vehicle_load_factor_over_capacity_audit.csv`"
  )
}

vehicle_load_summary_row <- function(summary, delivery_mode) {
  row <- summary[summary$delivery_mode == delivery_mode, , drop = FALSE]
  if (nrow(row) == 0) {
    stop("Missing vehicle load-factor summary row for delivery_mode = ", delivery_mode, call. = FALSE)
  }
  row[1, , drop = FALSE]
}

vehicle_fmt_number <- function(x, digits = 2) {
  format(round(as.numeric(x), digits), nsmall = digits, trim = TRUE, scientific = FALSE)
}

vehicle_fmt_share <- function(x) {
  paste0(vehicle_fmt_number(100 * as.numeric(x), 2), "%")
}

vehicle_count_share <- function(count, total, share) {
  paste0(as.integer(count), " / ", as.integer(total), " (", vehicle_fmt_share(share), ")")
}

classify_payload_weight_band <- function(weight_kg) {
  dplyr::case_when(
    is.na(weight_kg) ~ "missing",
    weight_kg <= 10 ~ "00_0_to_10_kg",
    weight_kg <= 25 ~ "01_10_to_25_kg",
    weight_kg <= 50 ~ "02_25_to_50_kg",
    weight_kg <= 100 ~ "03_50_to_100_kg",
    TRUE ~ "04_100_plus_kg"
  )
}

classify_payload_volume_band <- function(volume_m3) {
  dplyr::case_when(
    is.na(volume_m3) ~ "missing",
    volume_m3 <= 0.05 ~ "00_0_to_0.05_m3",
    volume_m3 <= 0.15 ~ "01_0.05_to_0.15_m3",
    volume_m3 <= 0.50 ~ "02_0.15_to_0.50_m3",
    volume_m3 <= 1.00 ~ "03_0.50_to_1.00_m3",
    TRUE ~ "04_1.00_plus_m3"
  )
}

payload_quantile <- function(values, probability) {
  values <- as.numeric(values)
  values <- values[!is.na(values)]
  if (length(values) == 0) {
    return(NA_real_)
  }
  as.numeric(stats::quantile(values, probability, names = FALSE))
}

payload_max <- function(values) {
  values <- as.numeric(values)
  values <- values[!is.na(values)]
  if (length(values) == 0) {
    return(NA_real_)
  }
  max(values)
}

payload_first_value <- function(values) {
  values <- values[!is.na(values)]
  if (length(values) == 0) {
    return(NA_character_)
  }
  values[[1]]
}

payload_safe_ratio <- function(numerator, denominator) {
  ifelse(is.na(denominator) | denominator == 0, NA_real_, numerator / denominator)
}
