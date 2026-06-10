customer_behavior_metrics <- function(analysis_tables, config = codezero_config()) {
  ensure_codezero_output_stage(config, "analysis_ready", subdirs = c("data", "audit", "docs"))
  ensure_codezero_output_stage(config, "exploratory_analysis", subdirs = c("tables", "figures", "audit", "docs"))

  analysis_ready_data_dir <- codezero_output_stage_dir(config, "analysis_ready", "data")
  analysis_ready_audit_dir <- codezero_output_stage_dir(config, "analysis_ready", "audit")
  customer_dir <- file.path(codezero_output_stage_dir(config, "exploratory_analysis"), "customer_behavior")
  tables_dir <- file.path(customer_dir, "tables")
  figures_dir <- file.path(customer_dir, "figures")
  docs_dir <- file.path(customer_dir, "docs")
  pickup_point_dir <- file.path(customer_dir, "pickup_point_comparison")
  pickup_point_tables_dir <- file.path(pickup_point_dir, "tables")
  pickup_point_figures_dir <- file.path(pickup_point_dir, "figures")
  pickup_point_docs_dir <- file.path(pickup_point_dir, "docs")
  dir.create(tables_dir, recursive = TRUE, showWarnings = FALSE)
  dir.create(figures_dir, recursive = TRUE, showWarnings = FALSE)
  dir.create(docs_dir, recursive = TRUE, showWarnings = FALSE)
  dir.create(pickup_point_tables_dir, recursive = TRUE, showWarnings = FALSE)
  dir.create(pickup_point_figures_dir, recursive = TRUE, showWarnings = FALSE)
  dir.create(pickup_point_docs_dir, recursive = TRUE, showWarnings = FALSE)

  survey <- load_customer_survey(analysis_tables, config)
  pickup_context <- load_customer_pickup_context(analysis_tables, config)
  driver_observations <- load_customer_driver_observations(analysis_tables, config)

  survey_overview <- build_survey_response_overview(survey)
  survey_single_choice <- build_survey_single_choice_distributions(survey)
  survey_checkboxes <- build_survey_checkbox_distributions(survey)
  pickup_summary <- build_pickup_context_summary(pickup_context)
  pickup_sites <- build_pickup_context_site_table(pickup_context)
  driver_summary <- build_driver_observation_summary(driver_observations)
  driver_locations <- build_driver_observation_location_summary(driver_observations)
  pickup_point_comparison <- build_customer_pickup_point_comparison(driver_locations, pickup_sites)
  pickup_point_join_audit <- build_customer_pickup_point_join_audit(driver_locations, pickup_sites)
  pickup_point_daily_modes <- build_pickup_point_daily_mode_shares(driver_observations)
  pickup_point_mode_correlations <- build_pickup_point_mode_correlations(pickup_point_comparison)
  pickup_point_between_site_variation <- build_pickup_point_between_site_variation(pickup_point_comparison)
  pickup_point_daily_mode_variation <- build_pickup_point_daily_mode_variation(pickup_point_daily_modes)
  pickup_point_notes <- build_pickup_point_comparison_notes(
    pickup_point_comparison,
    pickup_point_join_audit,
    pickup_point_between_site_variation,
    pickup_point_daily_mode_variation
  )
  notes <- build_customer_behavior_descriptive_notes(
    survey_overview,
    survey_single_choice,
    survey_checkboxes,
    pickup_summary,
    driver_summary
  )
  figures <- build_customer_behavior_figures(
    survey_single_choice,
    survey_checkboxes,
    pickup_sites,
    driver_summary,
    figures_dir
  )
  pickup_point_figures <- build_pickup_point_comparison_figures(
    pickup_point_comparison,
    pickup_point_daily_modes,
    pickup_point_daily_mode_variation,
    pickup_point_figures_dir
  )

  write.csv(survey_overview, file.path(tables_dir, "survey_response_overview.csv"), row.names = FALSE)
  write.csv(survey_single_choice, file.path(tables_dir, "survey_single_choice_distributions.csv"), row.names = FALSE)
  write.csv(survey_checkboxes, file.path(tables_dir, "survey_checkbox_distributions.csv"), row.names = FALSE)
  write.csv(pickup_summary, file.path(tables_dir, "pickup_context_summary.csv"), row.names = FALSE)
  write.csv(pickup_sites, file.path(tables_dir, "pickup_context_sites.csv"), row.names = FALSE)
  write.csv(driver_summary, file.path(tables_dir, "driver_observation_summary.csv"), row.names = FALSE)
  write.csv(driver_locations, file.path(tables_dir, "driver_observation_location_summary.csv"), row.names = FALSE)
  write.csv(
    pickup_point_comparison,
    file.path(analysis_ready_data_dir, "customer_behavior_pickup_point_comparison.csv"),
    row.names = FALSE
  )
  write.csv(
    pickup_point_join_audit,
    file.path(analysis_ready_audit_dir, "customer_behavior_pickup_point_join_audit.csv"),
    row.names = FALSE
  )
  write.csv(
    pickup_point_comparison,
    file.path(pickup_point_tables_dir, "pickup_point_mode_context_comparison.csv"),
    row.names = FALSE
  )
  write.csv(
    pickup_point_daily_modes,
    file.path(pickup_point_tables_dir, "pickup_point_daily_mode_shares.csv"),
    row.names = FALSE
  )
  write.csv(
    pickup_point_mode_correlations,
    file.path(pickup_point_tables_dir, "pickup_point_mode_context_correlations.csv"),
    row.names = FALSE
  )
  write.csv(
    pickup_point_between_site_variation,
    file.path(pickup_point_tables_dir, "pickup_point_between_site_variation.csv"),
    row.names = FALSE
  )
  write.csv(
    pickup_point_daily_mode_variation,
    file.path(pickup_point_tables_dir, "pickup_point_daily_mode_variation.csv"),
    row.names = FALSE
  )
  writeLines(notes, file.path(docs_dir, "customer_behavior_descriptive_notes.md"))
  writeLines(pickup_point_notes, file.path(pickup_point_docs_dir, "pickup_point_comparison_notes.md"))

  list(
    claim_family = "customer_behavior",
    purpose = "Descriptive analysis of survey, pickup-point context, and driver-observation data.",
    survey_response_overview = survey_overview,
    survey_single_choice_distributions = survey_single_choice,
    survey_checkbox_distributions = survey_checkboxes,
    pickup_context_summary = pickup_summary,
    pickup_context_sites = pickup_sites,
    driver_observation_summary = driver_summary,
    driver_observation_location_summary = driver_locations,
    pickup_point_comparison = pickup_point_comparison,
    pickup_point_join_audit = pickup_point_join_audit,
    pickup_point_daily_mode_shares = pickup_point_daily_modes,
    pickup_point_mode_correlations = pickup_point_mode_correlations,
    pickup_point_between_site_variation = pickup_point_between_site_variation,
    pickup_point_daily_mode_variation = pickup_point_daily_mode_variation,
    notes = notes,
    pickup_point_notes = pickup_point_notes,
    figures = figures,
    pickup_point_figures = pickup_point_figures,
    output_dir = customer_dir
  )
}

load_customer_survey <- function(analysis_tables, config) {
  if (!is.null(analysis_tables) && !is.null(analysis_tables$clean_survey$survey_clean)) {
    return(analysis_tables$clean_survey$survey_clean)
  }
  path <- file.path(codezero_output_stage_dir(config, "cleaned_data", "data"), "survey_clean.csv")
  if (!file.exists(path)) {
    stop("Missing cleaned survey table: ", path, call. = FALSE)
  }
  read.csv(path, check.names = FALSE)
}

load_customer_pickup_context <- function(analysis_tables, config) {
  if (!is.null(analysis_tables) && !is.null(analysis_tables$clean_survey$pickup_context_clean)) {
    return(analysis_tables$clean_survey$pickup_context_clean)
  }
  path <- file.path(codezero_output_stage_dir(config, "cleaned_data", "data"), "pickup_context_clean.csv")
  if (!file.exists(path)) {
    stop("Missing cleaned pickup context table: ", path, call. = FALSE)
  }
  read.csv(path, check.names = FALSE)
}

load_customer_driver_observations <- function(analysis_tables, config) {
  if (!is.null(analysis_tables) && !is.null(analysis_tables$clean_survey$driver_observations_clean)) {
    return(analysis_tables$clean_survey$driver_observations_clean)
  }
  path <- file.path(codezero_output_stage_dir(config, "cleaned_data", "data"), "driver_observations_clean.csv")
  if (!file.exists(path)) {
    stop("Missing cleaned driver-observation table: ", path, call. = FALSE)
  }
  read.csv(path, check.names = FALSE)
}

build_survey_response_overview <- function(survey) {
  submitted <- as.Date(survey$Vdatesub)
  data.frame(
    metric = c(
      "responses",
      "complete_responses",
      "first_submission_date",
      "last_submission_date",
      "survey_columns",
      "labelled_questions",
      "checkbox_columns"
    ),
    value = c(
      nrow(survey),
      sum(as.character(survey$Vstatus) == "Complete", na.rm = TRUE),
      as.character(min(submitted, na.rm = TRUE)),
      as.character(max(submitted, na.rm = TRUE)),
      ncol(survey),
      sum(vapply(survey, function(x) !is.null(attr(x, "label")) && nzchar(attr(x, "label")), logical(1))),
      sum(vapply(survey, is_survey_checkbox, logical(1)))
    ),
    stringsAsFactors = FALSE
  )
}

build_survey_single_choice_distributions <- function(survey) {
  columns <- names(survey)[vapply(survey, is_survey_single_choice, logical(1))]
  dplyr::bind_rows(lapply(columns, function(column) {
    values <- survey[[column]]
    value_labels <- survey_value_label_lookup(values)
    table_values <- as.character(as.numeric(values))
    table_values[is.na(table_values)] <- NA_character_
    counts <- as.data.frame(table(table_values, useNA = "ifany"), stringsAsFactors = FALSE)
    names(counts) <- c("value", "n")
    counts$value <- as.character(counts$value)
    counts$response <- ifelse(
      counts$value %in% names(value_labels),
      unname(value_labels[counts$value]),
      counts$value
    )
    counts$response[is.na(counts$value) | counts$value == "<NA>"] <- "Missing"
    counts$column <- column
    counts$question <- survey_variable_label(values)
    counts$pct_of_responses <- round(100 * counts$n / nrow(survey), 1)
    counts[, c("column", "question", "value", "response", "n", "pct_of_responses")]
  }))
}

build_survey_checkbox_distributions <- function(survey) {
  checkbox_columns <- names(survey)[vapply(survey, is_survey_checkbox, logical(1))]
  dplyr::bind_rows(lapply(checkbox_columns, function(column) {
    checked <- sum(as.numeric(survey[[column]]) == 1, na.rm = TRUE)
    data.frame(
      column = column,
      question = checkbox_question_text(survey_variable_label(survey[[column]])),
      option = checkbox_option_text(survey_variable_label(survey[[column]])),
      checked = checked,
      total_responses = nrow(survey),
      pct_of_responses = round(100 * checked / nrow(survey), 1),
      stringsAsFactors = FALSE
    )
  }))
}

build_pickup_context_summary <- function(pickup_context) {
  metrics <- c(
    "sites",
    "median_population_within_250m",
    "median_population_within_1km",
    "median_distance_to_closest_pt_m",
    "min_distance_to_closest_pt_m",
    "max_distance_to_closest_pt_m",
    "sites_with_parking_availability"
  )
  values <- c(
    nrow(pickup_context),
    round(stats::median(as.numeric(pickup_context$population_within_250m), na.rm = TRUE), 1),
    round(stats::median(as.numeric(pickup_context$population_within_1km), na.rm = TRUE), 1),
    round(stats::median(as.numeric(pickup_context$dist_to_closest_PT), na.rm = TRUE), 1),
    round(min(as.numeric(pickup_context$dist_to_closest_PT), na.rm = TRUE), 1),
    round(max(as.numeric(pickup_context$dist_to_closest_PT), na.rm = TRUE), 1),
    sum(!is.na(pickup_context$parking_availability) & pickup_context$parking_availability != "")
  )
  data.frame(metric = metrics, value = values, stringsAsFactors = FALSE)
}

build_pickup_context_site_table <- function(pickup_context) {
  pickup_context |>
    dplyr::transmute(
      site_id,
      name = trimws(name),
      population_within_250m = as.numeric(population_within_250m),
      population_within_1km = as.numeric(population_within_1km),
      dist_to_closest_pt_m = as.numeric(dist_to_closest_PT),
      dist_to_bus_m = as.numeric(dist_to_bus_m),
      parking_availability
    ) |>
    dplyr::arrange(dist_to_closest_pt_m, name)
}

build_driver_observation_summary <- function(driver_observations) {
  count_columns <- c("walked", "cycled", "drove_car", "could_not_carry_order", "unknown", "not_picked_up", "cancelled")
  total_orders <- sum(driver_observations$orders, na.rm = TRUE)

  dplyr::bind_rows(lapply(count_columns, function(column) {
    observed <- sum(driver_observations[[column]], na.rm = TRUE)
    data.frame(
      metric = column,
      observed_count = observed,
      total_orders = total_orders,
      pct_of_orders = round(100 * observed / total_orders, 1),
      stringsAsFactors = FALSE
    )
  })) |>
    dplyr::bind_rows(data.frame(
      metric = "orders",
      observed_count = total_orders,
      total_orders = total_orders,
      pct_of_orders = 100,
      stringsAsFactors = FALSE
    )) |>
    dplyr::arrange(dplyr::desc(observed_count))
}

build_driver_observation_location_summary <- function(driver_observations) {
  driver_observations |>
    dplyr::group_by(location) |>
    dplyr::summarise(
      observation_days = dplyr::n(),
      first_observation_date = safe_min_date(observation_date),
      last_observation_date = safe_max_date(observation_date),
      orders = sum(orders, na.rm = TRUE),
      walked = sum(walked, na.rm = TRUE),
      cycled = sum(cycled, na.rm = TRUE),
      drove_car = sum(drove_car, na.rm = TRUE),
      could_not_carry_order = sum(could_not_carry_order, na.rm = TRUE),
      unknown = sum(unknown, na.rm = TRUE),
      not_picked_up = sum(not_picked_up, na.rm = TRUE),
      cancelled = sum(cancelled, na.rm = TRUE),
      .groups = "drop"
    ) |>
    dplyr::mutate(
      walked_pct = round(100 * walked / orders, 1),
      cycled_pct = round(100 * cycled / orders, 1),
      drove_car_pct = round(100 * drove_car / orders, 1)
    ) |>
    dplyr::arrange(dplyr::desc(orders), location)
}

build_customer_pickup_point_comparison <- function(driver_locations, pickup_sites) {
  driver <- driver_locations |>
    dplyr::mutate(
      pickup_context_name = driver_location_to_pickup_context_name(location),
      active_mode_orders = walked + cycled + drove_car,
      active_mode_denominator = dplyr::if_else(active_mode_orders > 0, active_mode_orders, NA_real_),
      walked_share_all_orders = round(100 * walked / orders, 1),
      cycled_share_all_orders = round(100 * cycled / orders, 1),
      car_share_all_orders = round(100 * drove_car / orders, 1),
      low_car_share_all_orders = round(100 * (walked + cycled) / orders, 1),
      no_pickup_share_all_orders = round(100 * not_picked_up / orders, 1),
      unknown_share_all_orders = round(100 * unknown / orders, 1),
      walked_share_active_modes = round(100 * walked / active_mode_denominator, 1),
      cycled_share_active_modes = round(100 * cycled / active_mode_denominator, 1),
      car_share_active_modes = round(100 * drove_car / active_mode_denominator, 1)
    )

  pickup <- pickup_sites |>
    dplyr::mutate(pickup_context_name = name)

  driver |>
    dplyr::left_join(pickup, by = "pickup_context_name") |>
    dplyr::select(
      location,
      pickup_context_name,
      site_id,
      observation_days,
      first_observation_date,
      last_observation_date,
      orders,
      walked,
      cycled,
      drove_car,
      unknown,
      not_picked_up,
      cancelled,
      walked_share_all_orders,
      cycled_share_all_orders,
      car_share_all_orders,
      low_car_share_all_orders,
      no_pickup_share_all_orders,
      unknown_share_all_orders,
      walked_share_active_modes,
      cycled_share_active_modes,
      car_share_active_modes,
      population_within_250m,
      population_within_1km,
      dist_to_closest_pt_m,
      dist_to_bus_m,
      parking_availability
    ) |>
    dplyr::arrange(dplyr::desc(orders), location)
}

build_customer_pickup_point_join_audit <- function(driver_locations, pickup_sites) {
  driver_map <- driver_locations |>
    dplyr::transmute(
      source = "driver_observations",
      driver_location = location,
      pickup_context_name = driver_location_to_pickup_context_name(location),
      orders,
      match_status = dplyr::if_else(pickup_context_name %in% pickup_sites$name, "matched", "unmatched_driver_location")
    )

  pickup_missing <- pickup_sites |>
    dplyr::filter(!name %in% driver_map$pickup_context_name) |>
    dplyr::transmute(
      source = "pickup_context",
      driver_location = NA_character_,
      pickup_context_name = name,
      orders = NA_real_,
      match_status = "unmatched_pickup_context_site"
    )

  dplyr::bind_rows(driver_map, pickup_missing) |>
    dplyr::arrange(match_status, pickup_context_name)
}

build_pickup_point_daily_mode_shares <- function(driver_observations) {
  driver_observations |>
    dplyr::mutate(
      active_mode_orders = walked + cycled + drove_car,
      walked_share_all_orders = 100 * walked / orders,
      cycled_share_all_orders = 100 * cycled / orders,
      car_share_all_orders = 100 * drove_car / orders,
      low_car_share_all_orders = 100 * (walked + cycled) / orders,
      no_pickup_share_all_orders = 100 * not_picked_up / orders,
      unknown_share_all_orders = 100 * unknown / orders,
      walked_share_active_modes = dplyr::if_else(active_mode_orders > 0, 100 * walked / active_mode_orders, NA_real_),
      cycled_share_active_modes = dplyr::if_else(active_mode_orders > 0, 100 * cycled / active_mode_orders, NA_real_),
      car_share_active_modes = dplyr::if_else(active_mode_orders > 0, 100 * drove_car / active_mode_orders, NA_real_)
    ) |>
    dplyr::select(
      source_sheet,
      source_row_number,
      observation_date,
      date_quality,
      location,
      orders,
      walked,
      cycled,
      drove_car,
      unknown,
      not_picked_up,
      cancelled,
      walked_share_all_orders,
      cycled_share_all_orders,
      car_share_all_orders,
      low_car_share_all_orders,
      no_pickup_share_all_orders,
      unknown_share_all_orders,
      walked_share_active_modes,
      cycled_share_active_modes,
      car_share_active_modes
    ) |>
    dplyr::arrange(location, observation_date, source_sheet, source_row_number)
}

build_pickup_point_mode_correlations <- function(pickup_point_comparison) {
  mode_metrics <- c(
    "walked_share_all_orders",
    "cycled_share_all_orders",
    "car_share_all_orders",
    "low_car_share_all_orders"
  )
  context_metrics <- c(
    "population_within_250m",
    "population_within_1km",
    "dist_to_closest_pt_m"
  )

  rows <- list()
  row_index <- 1L
  for (mode_metric in mode_metrics) {
    for (context_metric in context_metrics) {
      data <- pickup_point_comparison[, c(mode_metric, context_metric), drop = FALSE]
      complete <- stats::complete.cases(data)
      rows[[row_index]] <- data.frame(
        mode_metric = mode_metric,
        context_metric = context_metric,
        n_pickup_points = sum(complete),
        pearson_correlation = if (sum(complete) >= 3) {
          round(stats::cor(data[[mode_metric]][complete], data[[context_metric]][complete]), 3)
        } else {
          NA_real_
        },
        stringsAsFactors = FALSE
      )
      row_index <- row_index + 1L
    }
  }

  dplyr::bind_rows(rows)
}

build_pickup_point_between_site_variation <- function(pickup_point_comparison) {
  metrics <- data.frame(
    metric = c(
      "walked_share_all_orders",
      "cycled_share_all_orders",
      "car_share_all_orders",
      "low_car_share_all_orders",
      "no_pickup_share_all_orders",
      "unknown_share_all_orders"
    ),
    label = c(
      "Walking share",
      "Cycling share",
      "Car share",
      "Walk/cycle share",
      "Not picked up share",
      "Unknown share"
    ),
    stringsAsFactors = FALSE
  )

  dplyr::bind_rows(lapply(seq_len(nrow(metrics)), function(i) {
    values <- pickup_point_comparison[[metrics$metric[i]]]
    values <- values[!is.na(values)]
    data.frame(
      metric = metrics$metric[i],
      label = metrics$label[i],
      n_pickup_points = length(values),
      min = round(min(values), 3),
      q25 = round(as.numeric(stats::quantile(values, 0.25, names = FALSE)), 3),
      median = round(stats::median(values), 3),
      mean = round(mean(values), 3),
      q75 = round(as.numeric(stats::quantile(values, 0.75, names = FALSE)), 3),
      max = round(max(values), 3),
      range = round(max(values) - min(values), 3),
      sd = round(stats::sd(values), 3),
      iqr = round(stats::IQR(values), 3),
      coefficient_of_variation = if (mean(values) != 0) round(stats::sd(values) / mean(values), 3) else NA_real_,
      stringsAsFactors = FALSE
    )
  }))
}

build_pickup_point_daily_mode_variation <- function(pickup_point_daily_modes) {
  metrics <- data.frame(
    metric = c(
      "walked_share_all_orders",
      "cycled_share_all_orders",
      "car_share_all_orders",
      "low_car_share_all_orders",
      "no_pickup_share_all_orders",
      "unknown_share_all_orders"
    ),
    label = c(
      "Walking share",
      "Cycling share",
      "Car share",
      "Walk/cycle share",
      "Not picked up share",
      "Unknown share"
    ),
    stringsAsFactors = FALSE
  )

  rows <- list()
  row_index <- 1L
  for (location in sort(unique(pickup_point_daily_modes$location))) {
    data <- pickup_point_daily_modes[pickup_point_daily_modes$location == location, , drop = FALSE]
    for (i in seq_len(nrow(metrics))) {
      metric <- metrics$metric[i]
      values <- data[[metric]]
      values <- values[!is.na(values)]
      if (length(values) == 0) {
        next
      }

      rows[[row_index]] <- data.frame(
        location = location,
        metric = metric,
        label = metrics$label[i],
        observation_days = length(values),
        total_orders = sum(data$orders, na.rm = TRUE),
        min = round(min(values), 3),
        q25 = round(as.numeric(stats::quantile(values, 0.25, names = FALSE)), 3),
        median = round(stats::median(values), 3),
        mean_unweighted_daily = round(mean(values), 3),
        q75 = round(as.numeric(stats::quantile(values, 0.75, names = FALSE)), 3),
        max = round(max(values), 3),
        range = round(max(values) - min(values), 3),
        sd = round(stats::sd(values), 3),
        iqr = round(stats::IQR(values), 3),
        stringsAsFactors = FALSE
      )
      row_index <- row_index + 1L
    }
  }

  dplyr::bind_rows(rows) |>
    dplyr::arrange(metric, location)
}

driver_location_to_pickup_context_name <- function(location) {
  dplyr::recode(
    location,
    "Bjølsen, Bjølsen gata" = "Bjølsen",
    "Frogner, Middelthuns gate" = "Frognerbadet parkering",
    "Grønland, Hollendergata" = "Grønland",
    "Grünerløkka, Sofienberggata" = "Grûnerløkka",
    "Hauketo, Nedre prinsdalsvei" = "Hauketo stasjon parkering",
    "Majorstuen. Bogstadveien" = "Majorstuen",
    "Oslo Sentrum, Stortorvet" = "Stortorvet",
    "Rosenholm, Holmliaveien" = "Rosenholm",
    "Torshov, Vogtsgate 53" = "Torshov",
    "Ullern, Lysehagan" = "Ullern Idrettspark",
    .default = location
  )
}

safe_min_date <- function(x) {
  x <- x[!is.na(x)]
  if (length(x) == 0) {
    return(as.Date(NA))
  }
  min(x)
}

safe_max_date <- function(x) {
  x <- x[!is.na(x)]
  if (length(x) == 0) {
    return(as.Date(NA))
  }
  max(x)
}

build_customer_behavior_descriptive_notes <- function(survey_overview,
                                                      survey_single_choice,
                                                      survey_checkboxes,
                                                      pickup_summary,
                                                      driver_summary) {
  responses <- survey_overview$value[survey_overview$metric == "responses"]
  complete <- survey_overview$value[survey_overview$metric == "complete_responses"]
  satisfaction <- top_single_choice_share(survey_single_choice, "var106", c("Ganske fornøyd", "Svært fornøyd"))
  nps <- compute_nps_from_distribution(survey_single_choice)
  walked <- checkbox_share(survey_checkboxes, "var101O333")
  fossil_car <- checkbox_share(survey_checkboxes, "var101O322")
  alternative_store <- checkbox_share(survey_checkboxes, "var103O341")
  sites <- pickup_summary$value[pickup_summary$metric == "sites"]
  pt_median <- pickup_summary$value[pickup_summary$metric == "median_distance_to_closest_pt_m"]
  driver_walked <- driver_summary$pct_of_orders[driver_summary$metric == "walked"]
  driver_cycled <- driver_summary$pct_of_orders[driver_summary$metric == "cycled"]
  driver_car <- driver_summary$pct_of_orders[driver_summary$metric == "drove_car"]
  driver_orders <- driver_summary$total_orders[driver_summary$metric == "orders"]

  c(
    "# Customer Behavior Descriptive Notes",
    "",
    "## Scope",
    "",
    paste0("- Survey responses: ", responses, " total; ", complete, " marked complete."),
    paste0("- Pickup-point context: ", sites, " sites described."),
    "- Driver observations: aggregated pickup-mode observations from the customer pickup logs.",
    "",
    "## Main Descriptive Read",
    "",
    paste0("- Satisfaction is high: ", satisfaction, "% selected 'Ganske fornøyd' or 'Svært fornøyd'."),
    paste0("- Net promoter score from the 0-10 recommendation question is ", nps, "."),
    paste0("- ", alternative_store, "% said they would otherwise have gone to an IKEA store."),
    paste0("- ", walked, "% reported walking to the pickup point; ", fossil_car, "% reported using a fossil car."),
    paste0("- Pickup points are close to public transport in the context file: median closest PT distance is ", pt_median, " meters."),
    paste0("- Driver observations cover ", driver_orders, " observed orders and record ", driver_walked, "% walking, ", driver_cycled, "% cycling, and ", driver_car, "% car."),
    "",
    "## Output Tables",
    "",
    "- `survey_response_overview.csv`",
    "- `survey_single_choice_distributions.csv`",
    "- `survey_checkbox_distributions.csv`",
    "- `pickup_context_summary.csv`",
    "- `pickup_context_sites.csv`",
    "- `driver_observation_summary.csv`",
    "- `driver_observation_location_summary.csv`",
    "",
    "## Caveats",
    "",
    "- Survey percentages are descriptive and use all 141 survey rows as the denominator for checkbox questions.",
    "- Driver-observation percentages use the aggregated order count as denominator and should be treated as observed pickup behavior, not a complete survey substitute.",
    "- Pickup-point context is site-level context and is not yet joined to individual survey respondents."
  )
}

build_customer_behavior_figures <- function(survey_single_choice,
                                            survey_checkboxes,
                                            pickup_sites,
                                            driver_summary,
                                            figures_dir) {
  outputs <- c()

  satisfaction <- survey_single_choice |>
    dplyr::filter(column == "var106", response != "Missing")
  satisfaction_path <- file.path(figures_dir, "survey_satisfaction_distribution.png")
  ggplot2::ggplot(satisfaction, ggplot2::aes(x = stats::reorder(response, as.numeric(value)), y = n)) +
    ggplot2::geom_col(fill = "#2f6f73") +
    ggplot2::coord_flip() +
    ggplot2::labs(x = NULL, y = "Responses", title = "Survey satisfaction") +
    ggplot2::theme_minimal(base_size = 11)
  ggplot2::ggsave(satisfaction_path, width = 7, height = 4, dpi = 160)
  outputs["survey_satisfaction"] <- satisfaction_path

  transport_columns <- c("var101O322", "var101O323", "var101O324", "var101O325", "var101O326", "var101O327", "var101O328", "var101O329", "var101O333")
  transport <- survey_checkboxes |>
    dplyr::filter(column %in% transport_columns) |>
    dplyr::arrange(dplyr::desc(checked))
  transport_path <- file.path(figures_dir, "survey_transport_to_pickup_modes.png")
  ggplot2::ggplot(transport, ggplot2::aes(x = stats::reorder(option, checked), y = checked)) +
    ggplot2::geom_col(fill = "#6b8f3a") +
    ggplot2::coord_flip() +
    ggplot2::labs(x = NULL, y = "Checked responses", title = "Transport used to reach pickup point") +
    ggplot2::theme_minimal(base_size = 11)
  ggplot2::ggsave(transport_path, width = 7, height = 4.5, dpi = 160)
  outputs["survey_transport_to_pickup"] <- transport_path

  pickup_path <- file.path(figures_dir, "pickup_context_population_access.png")
  ggplot2::ggplot(pickup_sites, ggplot2::aes(x = population_within_1km, y = dist_to_closest_pt_m)) +
    ggplot2::geom_point(size = 2.6, color = "#8f4f2f") +
    ggplot2::labs(x = "Population within 1 km", y = "Distance to closest PT (m)", title = "Pickup-point population and public transport access") +
    ggplot2::theme_minimal(base_size = 11)
  ggplot2::ggsave(pickup_path, width = 7, height = 4, dpi = 160)
  outputs["pickup_context_population_access"] <- pickup_path

  driver_plot <- driver_summary |>
    dplyr::filter(metric %in% c("walked", "cycled", "drove_car", "could_not_carry_order", "unknown"))
  driver_path <- file.path(figures_dir, "driver_observed_pickup_mode_share.png")
  ggplot2::ggplot(driver_plot, ggplot2::aes(x = stats::reorder(metric, pct_of_orders), y = pct_of_orders)) +
    ggplot2::geom_col(fill = "#4d668f") +
    ggplot2::coord_flip() +
    ggplot2::labs(x = NULL, y = "Percent of observed orders", title = "Driver-observed pickup behavior") +
    ggplot2::theme_minimal(base_size = 11)
  ggplot2::ggsave(driver_path, width = 7, height = 4, dpi = 160)
  outputs["driver_observed_pickup_mode_share"] <- driver_path

  driver_count_plot <- driver_summary |>
    dplyr::filter(metric %in% c("walked", "cycled", "drove_car", "not_picked_up", "cancelled")) |>
    dplyr::mutate(
      mode_label = dplyr::recode(
        metric,
        walked = "Walked",
        cycled = "Cycled",
        drove_car = "Drove car",
        not_picked_up = "Not picked up",
        cancelled = "Cancelled"
      ),
      mode_label = factor(mode_label, levels = c("Walked", "Cycled", "Drove car", "Not picked up", "Cancelled"))
    )
  driver_count_path <- file.path(figures_dir, "driver_observed_pickup_mode_counts.png")
  ggplot2::ggplot(driver_count_plot, ggplot2::aes(x = mode_label, y = observed_count)) +
    ggplot2::geom_col(fill = "#4f7f54", width = 0.68) +
    ggplot2::labs(x = NULL, y = "Observed count", title = "Driver-observed pickup modes") +
    ggplot2::theme_minimal(base_size = 11)
  ggplot2::ggsave(driver_count_path, width = 7, height = 4, dpi = 160)
  outputs["driver_observed_pickup_mode_counts"] <- driver_count_path

  outputs
}

build_pickup_point_comparison_figures <- function(pickup_point_comparison,
                                                  pickup_point_daily_modes,
                                                  pickup_point_daily_mode_variation,
                                                  figures_dir) {
  outputs <- c()

  bar_data <- pickup_point_comparison |>
    dplyr::select(
      location,
      walked_share_all_orders,
      cycled_share_all_orders,
      car_share_all_orders
    ) |>
    as.data.frame() |>
    stats::reshape(
      varying = c("walked_share_all_orders", "cycled_share_all_orders", "car_share_all_orders"),
      v.names = "share",
      timevar = "mode",
      times = c("Walked", "Cycled", "Car"),
      direction = "long"
    )
  bar_data$mode <- factor(bar_data$mode, levels = c("Walked", "Cycled", "Car"))

  bar_path <- file.path(figures_dir, "pickup_point_mode_share_bars.png")
  ggplot2::ggplot(
    bar_data,
    ggplot2::aes(x = stats::reorder(location, share, max), y = share, fill = mode)
  ) +
    ggplot2::geom_col(position = "dodge", width = 0.72) +
    ggplot2::coord_flip() +
    ggplot2::scale_fill_manual(values = c(Walked = "#4f7f54", Cycled = "#4d668f", Car = "#9a5a3c")) +
    ggplot2::labs(x = NULL, y = "Percent of observed orders", fill = NULL, title = "Pickup-point mode shares") +
    ggplot2::theme_minimal(base_size = 11)
  ggplot2::ggsave(bar_path, width = 8, height = 5.2, dpi = 160)
  outputs["pickup_point_mode_share_bars"] <- bar_path

  daily_box_data <- pickup_point_daily_modes |>
    dplyr::filter(!is.na(observation_date), orders > 0) |>
    dplyr::select(
      location,
      orders,
      walked_share_all_orders,
      cycled_share_all_orders,
      car_share_all_orders
    ) |>
    as.data.frame() |>
    stats::reshape(
      varying = c("walked_share_all_orders", "cycled_share_all_orders", "car_share_all_orders"),
      v.names = "share",
      timevar = "mode",
      times = c("Walked", "Cycled", "Car"),
      direction = "long"
    )
  daily_box_data$mode <- factor(daily_box_data$mode, levels = c("Walked", "Cycled", "Car"))

  box_path <- file.path(figures_dir, "pickup_point_daily_mode_share_boxplots.png")
  ggplot2::ggplot(daily_box_data, ggplot2::aes(x = location, y = share, fill = mode)) +
    ggplot2::geom_boxplot(outlier.alpha = 0.35, width = 0.62) +
    ggplot2::coord_flip() +
    ggplot2::facet_wrap(~mode, ncol = 1) +
    ggplot2::scale_fill_manual(values = c(Walked = "#4f7f54", Cycled = "#4d668f", Car = "#9a5a3c")) +
    ggplot2::labs(x = NULL, y = "Daily percent of observed orders", title = "Daily pickup-mode variability by point") +
    ggplot2::theme_minimal(base_size = 11) +
    ggplot2::theme(legend.position = "none")
  ggplot2::ggsave(box_path, width = 8, height = 8, dpi = 160)
  outputs["pickup_point_daily_mode_share_boxplots"] <- box_path

  sd_bar_data <- pickup_point_daily_mode_variation |>
    dplyr::filter(metric %in% c("walked_share_all_orders", "car_share_all_orders")) |>
    dplyr::mutate(
      mode = dplyr::recode(
        metric,
        walked_share_all_orders = "Walked",
        car_share_all_orders = "Car"
      ),
      upper_sd = pmin(mean_unweighted_daily + sd, 100)
    )

  sd_bar_path <- file.path(figures_dir, "pickup_point_daily_mean_share_with_sd.png")
  ggplot2::ggplot(sd_bar_data, ggplot2::aes(x = stats::reorder(location, mean_unweighted_daily), y = mean_unweighted_daily)) +
    ggplot2::geom_col(fill = "#5c7f87", width = 0.68) +
    ggplot2::geom_linerange(
      ggplot2::aes(ymin = mean_unweighted_daily, ymax = upper_sd),
      linewidth = 0.5
    ) +
    ggplot2::geom_errorbar(
      ggplot2::aes(ymin = upper_sd, ymax = upper_sd),
      width = 0.22,
      linewidth = 0.5
    ) +
    ggplot2::coord_flip() +
    ggplot2::facet_wrap(~mode, ncol = 1, scales = "free_y") +
    ggplot2::labs(
      x = NULL,
      y = "Mean daily share with upward SD",
      title = "Daily mode-share variation by pickup point"
    ) +
    ggplot2::theme_minimal(base_size = 11)
  ggplot2::ggsave(sd_bar_path, width = 8, height = 7, dpi = 160)
  outputs["pickup_point_daily_mean_share_with_sd"] <- sd_bar_path

  between_site_share_data <- pickup_point_comparison |>
    dplyr::select(location, walked_share_all_orders, car_share_all_orders) |>
    as.data.frame() |>
    stats::reshape(
      varying = c("walked_share_all_orders", "car_share_all_orders"),
      v.names = "share",
      timevar = "mode",
      times = c("Walked", "Car"),
      direction = "long"
    )
  between_site_share_data$mode <- factor(between_site_share_data$mode, levels = c("Walked", "Car"))
  between_site_stats <- between_site_share_data |>
    dplyr::group_by(mode) |>
    dplyr::summarise(
      mean_share = mean(share, na.rm = TRUE),
      sd_share = stats::sd(share, na.rm = TRUE),
      lower = pmax(mean_share - sd_share, 0),
      upper = pmin(mean_share + sd_share, 100),
      .groups = "drop"
    )

  between_site_share_path <- file.path(figures_dir, "pickup_point_aggregated_share_with_between_site_sd.png")
  ggplot2::ggplot(between_site_share_data, ggplot2::aes(x = stats::reorder(location, share), y = share)) +
    ggplot2::geom_rect(
      data = between_site_stats,
      ggplot2::aes(xmin = -Inf, xmax = Inf, ymin = lower, ymax = upper),
      inherit.aes = FALSE,
      fill = "#d8e2df",
      alpha = 0.65
    ) +
    ggplot2::geom_hline(
      data = between_site_stats,
      ggplot2::aes(yintercept = mean_share),
      linewidth = 0.5,
      color = "#334c52"
    ) +
    ggplot2::geom_col(fill = "#5c7f87", width = 0.68) +
    ggplot2::coord_flip() +
    ggplot2::facet_wrap(~mode, ncol = 1, scales = "free_y") +
    ggplot2::labs(
      x = NULL,
      y = "Aggregated share, percent of observed orders",
      title = "Pickup-point shares with between-site SD band"
    ) +
    ggplot2::theme_minimal(base_size = 11)
  ggplot2::ggsave(between_site_share_path, width = 8, height = 7, dpi = 160)
  outputs["pickup_point_aggregated_share_with_between_site_sd"] <- between_site_share_path

  mode_count_data <- pickup_point_comparison |>
    dplyr::select(location, walked, cycled, drove_car) |>
    as.data.frame() |>
    stats::reshape(
      varying = c("walked", "cycled", "drove_car"),
      v.names = "site_count",
      timevar = "mode",
      times = c("Walked", "Cycled", "Drove car"),
      direction = "long"
    )
  mode_count_data$mode <- factor(mode_count_data$mode, levels = c("Walked", "Cycled", "Drove car"))
  mode_count_summary <- mode_count_data |>
    dplyr::group_by(mode) |>
    dplyr::summarise(
      total_count = sum(site_count, na.rm = TRUE),
      mean_site_count = mean(site_count, na.rm = TRUE),
      sd_site_count = stats::sd(site_count, na.rm = TRUE),
      upper_sd = total_count + sd_site_count,
      .groups = "drop"
    )

  mode_count_sd_path <- file.path(figures_dir, "pickup_point_total_mode_counts_with_site_sd.png")
  ggplot2::ggplot(mode_count_summary, ggplot2::aes(x = mode, y = total_count)) +
    ggplot2::geom_col(fill = "#4f7f54", width = 0.64) +
    ggplot2::geom_linerange(
      ggplot2::aes(ymin = total_count, ymax = upper_sd),
      linewidth = 0.5
    ) +
    ggplot2::geom_errorbar(
      ggplot2::aes(ymin = upper_sd, ymax = upper_sd),
      width = 0.18,
      linewidth = 0.5
    ) +
    ggplot2::labs(
      x = NULL,
      y = "Observed count, with upward site-count SD",
      title = "Total observed pickup modes and site-level count variation"
    ) +
    ggplot2::theme_minimal(base_size = 11)
  ggplot2::ggsave(mode_count_sd_path, width = 7, height = 4, dpi = 160)
  outputs["pickup_point_total_mode_counts_with_site_sd"] <- mode_count_sd_path

  walk_pop_path <- file.path(figures_dir, "pickup_point_walk_share_vs_population.png")
  ggplot2::ggplot(
    pickup_point_comparison,
    ggplot2::aes(x = population_within_1km, y = walked_share_all_orders)
  ) +
    ggplot2::geom_point(ggplot2::aes(size = orders, color = parking_availability), alpha = 0.85) +
    ggplot2::geom_text(ggplot2::aes(label = pickup_context_name), vjust = -0.8, size = 3) +
    ggplot2::scale_color_manual(values = c(high = "#9a5a3c", low = "#4f7f54")) +
    ggplot2::labs(
      x = "Population within 1 km",
      y = "Walking share, percent of observed orders",
      color = "Parking",
      size = "Orders",
      title = "Walking share and local population"
    ) +
    ggplot2::theme_minimal(base_size = 11)
  ggplot2::ggsave(walk_pop_path, width = 7.5, height = 5, dpi = 160)
  outputs["pickup_point_walk_share_vs_population"] <- walk_pop_path

  car_pt_path <- file.path(figures_dir, "pickup_point_car_share_vs_public_transport_distance.png")
  ggplot2::ggplot(
    pickup_point_comparison,
    ggplot2::aes(x = dist_to_closest_pt_m, y = car_share_all_orders)
  ) +
    ggplot2::geom_point(ggplot2::aes(size = orders, color = parking_availability), alpha = 0.85) +
    ggplot2::geom_text(ggplot2::aes(label = pickup_context_name), vjust = -0.8, size = 3) +
    ggplot2::scale_color_manual(values = c(high = "#9a5a3c", low = "#4f7f54")) +
    ggplot2::labs(
      x = "Distance to closest public transport (m)",
      y = "Car share, percent of observed orders",
      color = "Parking",
      size = "Orders",
      title = "Car share and public transport distance"
    ) +
    ggplot2::theme_minimal(base_size = 11)
  ggplot2::ggsave(car_pt_path, width = 7.5, height = 5, dpi = 160)
  outputs["pickup_point_car_share_vs_public_transport_distance"] <- car_pt_path

  outputs
}

build_pickup_point_comparison_notes <- function(pickup_point_comparison,
                                                pickup_point_join_audit,
                                                pickup_point_between_site_variation,
                                                pickup_point_daily_mode_variation) {
  unmatched <- pickup_point_join_audit[pickup_point_join_audit$match_status != "matched", , drop = FALSE]
  top_walk <- pickup_point_comparison |>
    dplyr::arrange(dplyr::desc(walked_share_all_orders)) |>
    dplyr::slice(1)
  top_car <- pickup_point_comparison |>
    dplyr::arrange(dplyr::desc(car_share_all_orders)) |>
    dplyr::slice(1)
  between_walk <- pickup_point_between_site_variation[
    pickup_point_between_site_variation$metric == "walked_share_all_orders",
    ,
    drop = FALSE
  ]
  between_car <- pickup_point_between_site_variation[
    pickup_point_between_site_variation$metric == "car_share_all_orders",
    ,
    drop = FALSE
  ]
  highest_daily_car_sd <- pickup_point_daily_mode_variation |>
    dplyr::filter(metric == "car_share_all_orders") |>
    dplyr::arrange(dplyr::desc(sd)) |>
    dplyr::slice(1)

  c(
    "# Pickup-Point Comparison Notes",
    "",
    "## Purpose",
    "",
    "This is a descriptive, hypothesis-generating comparison of pickup-point context and observed pickup modes.",
    "",
    "## Join Status",
    "",
    paste0("- Driver-observation pickup points matched to context rows: ", sum(pickup_point_join_audit$match_status == "matched"), "."),
    paste0("- Unmatched rows in join audit: ", nrow(unmatched), "."),
    "",
    "## First Read",
    "",
    paste0("- Highest walking share: ", top_walk$pickup_context_name, " at ", top_walk$walked_share_all_orders, "% of observed orders."),
    paste0("- Highest car share: ", top_car$pickup_context_name, " at ", top_car$car_share_all_orders, "% of observed orders."),
    paste0("- Across pickup points, walking-share range is ", between_walk$range, " percentage points and SD is ", between_walk$sd, "."),
    paste0("- Across pickup points, car-share range is ", between_car$range, " percentage points and SD is ", between_car$sd, "."),
    paste0("- Highest within-point daily car-share SD is at ", highest_daily_car_sd$location, " with SD ", highest_daily_car_sd$sd, "."),
    "",
    "## Why Both Bars And Boxplots",
    "",
    "- The bar chart compares average mode shares across the 10 pickup points.",
    "- The boxplots show date-level variation within each pickup point, so one unusual day does not hide behind the average.",
    "- The variation tables quantify both between-point differences and within-point date-level instability.",
    "",
    "## Caveat",
    "",
    "There are only 10 pickup points, so correlations and scatterplots are descriptive signals, not causal evidence."
  )
}

is_survey_single_choice <- function(x) {
  labels <- attr(x, "labels")
  !is.null(labels) && !is_survey_checkbox(x)
}

survey_value_label_lookup <- function(x) {
  labels <- attr(x, "labels")
  if (is.null(labels)) {
    return(character())
  }
  out <- names(labels)
  names(out) <- as.character(as.numeric(labels))
  out
}

checkbox_question_text <- function(label) {
  parts <- strsplit(label, ":", fixed = TRUE)[[1]]
  if (length(parts) < 2) {
    return(label)
  }
  trimws(paste(parts[-1], collapse = ":"))
}

checkbox_option_text <- function(label) {
  parts <- strsplit(label, ":", fixed = TRUE)[[1]]
  trimws(parts[[1]])
}

top_single_choice_share <- function(distribution, column, positive_responses) {
  data <- distribution[distribution$column == column, , drop = FALSE]
  denom <- sum(data$n[data$response != "Missing"], na.rm = TRUE)
  numerator <- sum(data$n[data$response %in% positive_responses], na.rm = TRUE)
  round(100 * numerator / denom, 1)
}

checkbox_share <- function(distribution, column) {
  value <- distribution$pct_of_responses[distribution$column == column]
  if (length(value) == 0) {
    return(NA_real_)
  }
  value[[1]]
}

compute_nps_from_distribution <- function(distribution) {
  data <- distribution[distribution$column == "var90" & distribution$response != "Missing", , drop = FALSE]
  scores <- suppressWarnings(as.numeric(data$value))
  total <- sum(data$n, na.rm = TRUE)
  promoters <- sum(data$n[scores >= 9], na.rm = TRUE)
  detractors <- sum(data$n[scores <= 6], na.rm = TRUE)
  round(100 * (promoters - detractors) / total, 1)
}
