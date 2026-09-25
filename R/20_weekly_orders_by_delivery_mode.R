run_weekly_orders_by_delivery_mode <- function(
    modeling_results = NULL,
    config = codezero_config()) {
  output_dir <- file.path(
    codezero_output_stage_dir(config, "decision_outputs"),
    "weekly_orders_by_delivery_mode"
  )
  tables_dir <- file.path(output_dir, "tables")
  figures_dir <- file.path(output_dir, "figures")
  docs_dir <- file.path(output_dir, "docs")
  for (directory in c(output_dir, tables_dir, figures_dir, docs_dir)) {
    dir.create(directory, recursive = TRUE, showWarnings = FALSE)
  }

  route_dataset <- load_weekly_orders_level3_route_dataset(
    modeling_results = modeling_results,
    config = config
  )
  weekly_long <- build_weekly_orders_by_delivery_mode(route_dataset)
  weekly_table <- build_weekly_orders_wide_table(weekly_long)
  weekly_summary <- summarize_weekly_orders_by_delivery_mode(weekly_long)
  ccny_weekly_trend <- fit_ccny_weekly_delivery_trend(weekly_long)
  figure_path <- file.path(
    figures_dir,
    "weekly_completed_orders_by_delivery_mode.png"
  )
  trend_figure_path <- file.path(
    figures_dir,
    "ccny_weekly_completed_delivery_trend.png"
  )
  build_weekly_orders_by_delivery_mode_figure(weekly_long, figure_path)
  build_ccny_weekly_delivery_trend_figure(
    ccny_weekly_trend,
    trend_figure_path
  )
  notes <- build_weekly_orders_by_delivery_mode_notes(
    weekly_summary,
    ccny_weekly_trend$model_summary
  )

  table_path <- file.path(
    tables_dir,
    "weekly_completed_orders_by_delivery_mode.csv"
  )
  trend_data_path <- file.path(
    tables_dir,
    "ccny_weekly_delivery_trend_data.csv"
  )
  trend_model_path <- file.path(
    tables_dir,
    "ccny_weekly_delivery_trend_models.csv"
  )
  write.csv(weekly_table, table_path, row.names = FALSE, na = "")
  write.csv(
    ccny_weekly_trend$weekly_data,
    trend_data_path,
    row.names = FALSE,
    na = ""
  )
  write.csv(
    ccny_weekly_trend$model_summary,
    trend_model_path,
    row.names = FALSE,
    na = ""
  )
  writeLines(notes, file.path(docs_dir, "weekly_completed_orders_by_delivery_mode_notes.md"))
  writeLines(
    c(
      "# Weekly Completed Orders By Delivery Mode",
      "",
      "This folder contains the publication-facing weekly order-count table and figure for the current primary Level 3 comparison.",
      "",
      "- CCNY: 204 central-seven reference routes with 2,025 verified completed-delivery positions.",
      "- Home delivery: 48 central 3 km Level 3 routes with 347 verified completed-delivery positions.",
      "- `tables/weekly_completed_orders_by_delivery_mode.csv` contains the exact weekly counts.",
      "- `figures/weekly_completed_orders_by_delivery_mode.png` visualizes the weekly series.",
      paste(
        "- `tables/ccny_weekly_delivery_trend_models.csv` reports the exploratory",
        "CCNY weekly trend models and specification sensitivities."
      ),
      paste(
        "- `figures/ccny_weekly_completed_delivery_trend.png` shows the observed",
        "CCNY weekly counts and the primary negative-binomial trend."
      ),
      "- `docs/weekly_completed_orders_by_delivery_mode_notes.md` records definitions and limitations.",
      "",
      "The counts describe the selected analytical population, not all service demand. Blank cells mean that no route meeting the selected Level 3 definition was observed for that mode-week; blanks are not imputed as zero."
    ),
    file.path(output_dir, "README.md")
  )

  list(
    claim_family = "weekly_orders_by_delivery_mode",
    purpose = paste(
      "Describe verified completed-delivery positions by ISO week for the",
      "primary central-seven CCNY versus central 3 km home Level 3 comparison."
    ),
    weekly_long = weekly_long,
    weekly_table = weekly_table,
    weekly_summary = weekly_summary,
    ccny_weekly_trend = ccny_weekly_trend,
    table_path = table_path,
    figure_path = figure_path,
    trend_data_path = trend_data_path,
    trend_model_path = trend_model_path,
    trend_figure_path = trend_figure_path,
    notes = notes,
    output_dir = output_dir
  )
}

load_weekly_orders_level3_route_dataset <- function(
    modeling_results = NULL,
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
    stop("Missing Level 3 operational route dataset: ", path, call. = FALSE)
  }
  read.csv(path, stringsAsFactors = FALSE, check.names = FALSE)
}

build_weekly_orders_by_delivery_mode <- function(route_dataset) {
  required <- c(
    "analysis_group_id", "analysis_group_label", "delivery_mode",
    "evidence_level", "route_record_id", "route_date", "route_year_week",
    "analysis_delivery_count"
  )
  missing_fields <- setdiff(required, names(route_dataset))
  if (length(missing_fields) > 0) {
    stop(
      "Weekly order analysis is missing fields: ",
      paste(missing_fields, collapse = ", "),
      call. = FALSE
    )
  }

  selected_groups <- c("ccny_central7_reference", "home_central7_3km_l3")
  selected <- route_dataset[
    route_dataset$analysis_group_id %in% selected_groups,
    ,
    drop = FALSE
  ]
  if (!setequal(unique(selected$analysis_group_id), selected_groups)) {
    stop(
      "Weekly order analysis requires both central-seven CCNY and central 3 km home groups.",
      call. = FALSE
    )
  }
  if (anyDuplicated(selected$route_record_id)) {
    stop("Weekly order analysis requires unique route_record_id values.", call. = FALSE)
  }

  selected$route_date_parsed <- as.Date(selected$route_date)
  if (any(is.na(selected$route_date_parsed))) {
    stop("Weekly order analysis found missing or invalid route dates.", call. = FALSE)
  }
  selected$analysis_delivery_count <- suppressWarnings(as.numeric(
    selected$analysis_delivery_count
  ))
  count_is_valid <- is.finite(selected$analysis_delivery_count) &
    selected$analysis_delivery_count > 0 &
    abs(selected$analysis_delivery_count - round(selected$analysis_delivery_count)) < 1e-8
  if (!all(count_is_valid)) {
    stop(
      "Weekly order analysis requires positive integer completed-delivery counts.",
      call. = FALSE
    )
  }

  derived_year_week <- paste0(
    format(selected$route_date_parsed, "%G"),
    "-W",
    format(selected$route_date_parsed, "%V")
  )
  if (any(as.character(selected$route_year_week) != derived_year_week)) {
    stop("Stored and date-derived ISO weeks do not reconcile.", call. = FALSE)
  }
  selected$week_start <- selected$route_date_parsed -
    (as.integer(format(selected$route_date_parsed, "%u")) - 1L)

  weekly_observed <- selected |>
    dplyr::group_by(
      delivery_mode,
      analysis_group_id,
      analysis_group_label,
      evidence_level,
      week_start
    ) |>
    dplyr::summarise(
      completed_order_count = sum(analysis_delivery_count),
      route_count = dplyr::n_distinct(route_record_id),
      .groups = "drop"
    )

  mode_lookup <- data.frame(
    delivery_mode = c("ccny", "home_delivery"),
    delivery_mode_label = c("CCNY", "Home delivery"),
    analysis_group_id = c("ccny_central7_reference", "home_central7_3km_l3"),
    analysis_group_label = c(
      "CCNY (Central 7 reference)",
      "Home Delivery (Central 7 / 3 km; Level 3)"
    ),
    evidence_level = c("CCNY_reference", "L3_strict_continuous"),
    stringsAsFactors = FALSE
  )
  weeks <- seq(
    min(selected$week_start),
    max(selected$week_start),
    by = "7 days"
  )
  grid <- expand.grid(
    week_start = as.character(weeks),
    delivery_mode = mode_lookup$delivery_mode,
    KEEP.OUT.ATTRS = FALSE,
    stringsAsFactors = FALSE
  )
  grid$week_start <- as.Date(grid$week_start)
  grid <- dplyr::left_join(grid, mode_lookup, by = "delivery_mode")
  weekly_observed <- weekly_observed |>
    dplyr::select(delivery_mode, week_start, completed_order_count, route_count)
  out <- dplyr::left_join(
    grid,
    weekly_observed,
    by = c("delivery_mode", "week_start")
  )
  out$week_end <- out$week_start + 6
  out$route_year_week <- paste0(
    format(out$week_start, "%G"),
    "-W",
    format(out$week_start, "%V")
  )
  out$observed_in_selected_scope <- !is.na(out$completed_order_count)
  out$analysis_scope_id <- "central7_3km_l3"
  out$count_definition <- paste(
    "verified completed-delivery positions used as N in the current",
    "operational Level 3 analysis"
  )
  out$missing_week_treatment <- paste(
    "missing means no selected route observed for the mode-week;",
    "not imputed as zero service"
  )
  out <- out |>
    dplyr::arrange(week_start, match(delivery_mode, c("ccny", "home_delivery"))) |>
    dplyr::select(
      analysis_scope_id,
      route_year_week,
      week_start,
      week_end,
      delivery_mode,
      delivery_mode_label,
      analysis_group_id,
      analysis_group_label,
      evidence_level,
      completed_order_count,
      route_count,
      observed_in_selected_scope,
      count_definition,
      missing_week_treatment
    )
  out$completed_order_count <- as.integer(out$completed_order_count)
  out$route_count <- as.integer(out$route_count)
  out
}

build_weekly_orders_wide_table <- function(weekly_long) {
  key <- unique(weekly_long[, c(
    "analysis_scope_id", "route_year_week", "week_start", "week_end"
  )])
  key <- key[order(key$week_start), , drop = FALSE]

  mode_columns <- function(mode, prefix) {
    rows <- weekly_long[weekly_long$delivery_mode == mode, c(
      "route_year_week", "completed_order_count", "route_count",
      "observed_in_selected_scope"
    ), drop = FALSE]
    names(rows)[-1] <- paste0(prefix, names(rows)[-1])
    rows
  }
  out <- dplyr::left_join(
    key,
    mode_columns("ccny", "ccny_"),
    by = "route_year_week"
  )
  out <- dplyr::left_join(
    out,
    mode_columns("home_delivery", "home_delivery_"),
    by = "route_year_week"
  )
  out$order_count_definition <- paste(
    "verified completed-delivery positions used as N in the current",
    "operational Level 3 analysis"
  )
  out$blank_cell_interpretation <- paste(
    "no selected route observed for that mode-week;",
    "blank is not zero service"
  )
  out
}

summarize_weekly_orders_by_delivery_mode <- function(weekly_long) {
  weekly_long |>
    dplyr::filter(observed_in_selected_scope) |>
    dplyr::group_by(delivery_mode, delivery_mode_label) |>
    dplyr::summarise(
      observed_week_count = dplyr::n(),
      first_observed_week = min(week_start),
      last_observed_week = max(week_start),
      total_completed_orders = sum(completed_order_count),
      mean_completed_orders_per_observed_week = mean(completed_order_count),
      median_completed_orders_per_observed_week = stats::median(completed_order_count),
      minimum_completed_orders_in_observed_week = min(completed_order_count),
      maximum_completed_orders_in_observed_week = max(completed_order_count),
      .groups = "drop"
    )
}

# Build the model-ready CCNY series without filling unobserved weeks with zero.
# The current selected CCNY data contain records in all 29 consecutive ISO
# weeks, so the model does not have to make a missing-week assumption.
build_ccny_weekly_delivery_trend_data <- function(weekly_long) {
  required <- c(
    "week_start", "week_end", "delivery_mode", "completed_order_count",
    "route_count", "observed_in_selected_scope"
  )
  missing_fields <- setdiff(required, names(weekly_long))
  if (length(missing_fields) > 0L) {
    stop(
      "CCNY weekly trend data are missing fields: ",
      paste(missing_fields, collapse = ", "),
      call. = FALSE
    )
  }

  out <- weekly_long[
    weekly_long$delivery_mode == "ccny" &
      weekly_long$observed_in_selected_scope,
    c("week_start", "week_end", "completed_order_count", "route_count"),
    drop = FALSE
  ]
  out <- out[order(out$week_start), , drop = FALSE]
  expected_weeks <- seq(min(out$week_start), max(out$week_start), by = "7 days")
  if (nrow(out) != length(expected_weeks) ||
      !all(as.Date(out$week_start) == expected_weeks)) {
    stop(
      paste(
        "The CCNY weekly trend requires consecutive observed weeks.",
        "An unobserved selected week must remain missing and cannot be modelled as zero."
      ),
      call. = FALSE
    )
  }

  out$week_start <- as.Date(out$week_start)
  out$week_end <- as.Date(out$week_end)
  out$week_index <- seq.int(0L, nrow(out) - 1L)
  names(out)[names(out) == "completed_order_count"] <- "completed_deliveries"

  # These are calendar weeks containing Norwegian national holidays during the
  # observed period. This is a sensitivity indicator, not a verified CCNY
  # operating-day schedule and therefore not used as an exposure offset.
  holiday_dates <- as.Date(c(
    "2025-12-25", "2025-12-26", "2026-01-01",
    "2026-04-02", "2026-04-03", "2026-04-06"
  ))
  out$holiday_dates <- vapply(
    seq_len(nrow(out)),
    function(i) {
      dates <- holiday_dates[
        holiday_dates >= out$week_start[[i]] &
          holiday_dates <= out$week_end[[i]]
      ]
      paste(format(dates, "%Y-%m-%d"), collapse = ";")
    },
    character(1)
  )
  out$holiday_affected_week <- nzchar(out$holiday_dates)
  rownames(out) <- NULL
  out
}

# Fit a primary overdispersed count model and transparent specification checks.
# The target is change in recorded completed-delivery volume, not unique users.
fit_ccny_weekly_delivery_trend <- function(weekly_long) {
  if (!requireNamespace("MASS", quietly = TRUE)) {
    stop("Package 'MASS' is required for the weekly count model.", call. = FALSE)
  }
  data <- build_ccny_weekly_delivery_trend_data(weekly_long)

  primary <- MASS::glm.nb(
    completed_deliveries ~ week_index,
    data = data
  )
  holiday_sensitivity <- MASS::glm.nb(
    completed_deliveries ~ week_index + holiday_affected_week,
    data = data
  )
  quasi_sensitivity <- stats::glm(
    completed_deliveries ~ week_index,
    family = stats::quasipoisson(link = "log"),
    data = data
  )
  linear_sensitivity <- stats::lm(
    completed_deliveries ~ week_index,
    data = data
  )

  residual_diagnostics <- function(model, type = "pearson") {
    residual <- if (inherits(model, "glm")) {
      stats::residuals(model, type = type)
    } else {
      stats::residuals(model)
    }
    c(
      dispersion = sum(residual^2) / stats::df.residual(model),
      lag1_correlation = stats::cor(residual[-1L], residual[-length(residual)])
    )
  }
  log_model_row <- function(
      model,
      model_id,
      role,
      family_label,
      formula_label,
      holiday_adjusted,
      use_t = FALSE) {
    coefficient <- stats::coef(model)[["week_index"]]
    standard_error <- sqrt(stats::vcov(model)["week_index", "week_index"])
    critical <- if (use_t) {
      stats::qt(0.975, df = stats::df.residual(model))
    } else {
      stats::qnorm(0.975)
    }
    p_value <- summary(model)$coefficients["week_index", 4L]
    interval <- coefficient + c(-1, 1) * critical * standard_error
    diagnostic <- residual_diagnostics(model)
    data.frame(
      model_id = model_id,
      model_role = role,
      model_family = family_label,
      model_formula = formula_label,
      n_weeks = nrow(data),
      holiday_week_adjusted = holiday_adjusted,
      weekly_rate_ratio = exp(coefficient),
      weekly_percent_change = 100 * (exp(coefficient) - 1),
      weekly_rate_ratio_ci_low = exp(interval[[1L]]),
      weekly_rate_ratio_ci_high = exp(interval[[2L]]),
      additive_deliveries_per_week = NA_real_,
      additive_ci_low = NA_real_,
      additive_ci_high = NA_real_,
      trend_p_value = p_value,
      negative_binomial_theta = if (inherits(model, "negbin")) model$theta else NA_real_,
      residual_dispersion = diagnostic[["dispersion"]],
      lag1_residual_correlation = diagnostic[["lag1_correlation"]],
      stringsAsFactors = FALSE
    )
  }

  linear_coefficient <- stats::coef(linear_sensitivity)[["week_index"]]
  linear_standard_error <- sqrt(
    stats::vcov(linear_sensitivity)["week_index", "week_index"]
  )
  linear_interval <- linear_coefficient + c(-1, 1) *
    stats::qt(0.975, df = stats::df.residual(linear_sensitivity)) *
    linear_standard_error
  linear_diagnostic <- residual_diagnostics(linear_sensitivity)
  linear_row <- data.frame(
    model_id = "linear_unadjusted",
    model_role = "model-family sensitivity",
    model_family = "Gaussian linear regression",
    model_formula = "completed_deliveries ~ week_index",
    n_weeks = nrow(data),
    holiday_week_adjusted = FALSE,
    weekly_rate_ratio = NA_real_,
    weekly_percent_change = NA_real_,
    weekly_rate_ratio_ci_low = NA_real_,
    weekly_rate_ratio_ci_high = NA_real_,
    additive_deliveries_per_week = linear_coefficient,
    additive_ci_low = linear_interval[[1L]],
    additive_ci_high = linear_interval[[2L]],
    trend_p_value = summary(linear_sensitivity)$coefficients["week_index", 4L],
    negative_binomial_theta = NA_real_,
    residual_dispersion = linear_diagnostic[["dispersion"]],
    lag1_residual_correlation = linear_diagnostic[["lag1_correlation"]],
    stringsAsFactors = FALSE
  )

  model_summary <- dplyr::bind_rows(
    log_model_row(
      primary,
      "negative_binomial_unadjusted",
      "primary exploratory model",
      "Negative binomial with log link",
      "completed_deliveries ~ week_index",
      FALSE
    ),
    log_model_row(
      holiday_sensitivity,
      "negative_binomial_holiday_adjusted",
      "calendar-holiday sensitivity",
      "Negative binomial with log link",
      "completed_deliveries ~ week_index + holiday_affected_week",
      TRUE
    ),
    log_model_row(
      quasi_sensitivity,
      "quasipoisson_unadjusted",
      "dispersion sensitivity",
      "Quasi-Poisson with log link",
      "completed_deliveries ~ week_index",
      FALSE,
      use_t = TRUE
    ),
    linear_row
  )
  model_summary$first_week_start <- min(data$week_start)
  model_summary$last_week_end <- max(data$week_end)
  model_summary$outcome_definition <- paste(
    "weekly verified completed-delivery positions in the central-seven",
    "CCNY reference population"
  )
  model_summary$claim_status <- paste(
    "exploratory temporal association; not unique-customer adoption,",
    "a forecast, or a causal effect"
  )

  prediction <- stats::predict(primary, newdata = data, type = "link", se.fit = TRUE)
  data$primary_fitted_count <- exp(prediction$fit)
  data$primary_fitted_ci_low <- exp(prediction$fit - stats::qnorm(0.975) * prediction$se.fit)
  data$primary_fitted_ci_high <- exp(prediction$fit + stats::qnorm(0.975) * prediction$se.fit)

  list(
    weekly_data = data,
    model_summary = model_summary,
    primary_model = primary,
    holiday_sensitivity_model = holiday_sensitivity,
    quasi_sensitivity_model = quasi_sensitivity,
    linear_sensitivity_model = linear_sensitivity
  )
}

# Save a simple CCNY-only weekly figure with the primary fitted trend. It has no
# title, subtitle, caption, legend, or point labels; only axis text is retained.
build_ccny_weekly_delivery_trend_figure <- function(trend_result, figure_path) {
  data <- trend_result$weekly_data
  breaks <- data$week_start[seq(1L, nrow(data), by = 4L)]
  plot <- ggplot2::ggplot(
    data,
    ggplot2::aes(x = week_start, y = completed_deliveries)
  ) +
    ggplot2::geom_ribbon(
      ggplot2::aes(
        ymin = primary_fitted_ci_low,
        ymax = primary_fitted_ci_high
      ),
      fill = "#9ECAE1",
      alpha = 0.35
    ) +
    ggplot2::geom_line(color = "#A6A6A6", linewidth = 0.55) +
    ggplot2::geom_point(color = "#0058A3", size = 2.1) +
    ggplot2::geom_line(
      ggplot2::aes(y = primary_fitted_count),
      color = "#0058A3",
      linewidth = 1.05
    ) +
    ggplot2::scale_x_date(
      breaks = breaks,
      labels = function(x) paste0(format(x, "%G"), "-W", format(x, "%V")),
      expand = ggplot2::expansion(mult = c(0.01, 0.02))
    ) +
    ggplot2::scale_y_continuous(
      limits = c(0, NA),
      expand = ggplot2::expansion(mult = c(0, 0.05))
    ) +
    ggplot2::labs(
      x = "ISO week",
      y = "Number of deliveries"
    ) +
    ggplot2::theme_minimal(base_size = 12) +
    ggplot2::theme(
      axis.text.x = ggplot2::element_text(angle = 45, hjust = 1),
      panel.grid.minor = ggplot2::element_blank(),
      panel.grid.major.x = ggplot2::element_blank()
    )
  ggplot2::ggsave(
    filename = figure_path,
    plot = plot,
    width = 9,
    height = 5.5,
    dpi = 220
  )
  invisible(figure_path)
}

build_weekly_orders_by_delivery_mode_figure <- function(weekly_long, figure_path) {
  plot_data <- weekly_long |>
    dplyr::arrange(delivery_mode, week_start)
  plot_data$observed_segment <- NA_integer_
  for (mode in unique(plot_data$delivery_mode)) {
    mode_rows <- which(
      plot_data$delivery_mode == mode &
        plot_data$observed_in_selected_scope
    )
    week_positions <- match(
      plot_data$week_start[mode_rows],
      sort(unique(plot_data$week_start))
    )
    plot_data$observed_segment[mode_rows] <- cumsum(
      c(1L, as.integer(diff(week_positions) > 1L))
    )
  }
  observed <- plot_data[plot_data$observed_in_selected_scope, , drop = FALSE]
  breaks <- sort(unique(plot_data$week_start))
  breaks <- breaks[seq(1L, length(breaks), by = 4L)]

  plot <- ggplot2::ggplot(
    observed,
    ggplot2::aes(
      x = week_start,
      y = completed_order_count,
      color = delivery_mode_label
    )
  ) +
    ggplot2::geom_line(
      ggplot2::aes(group = interaction(delivery_mode, observed_segment)),
      linewidth = 0.9
    ) +
    ggplot2::geom_point(size = 2.2) +
    ggplot2::scale_color_manual(
      values = c("CCNY" = "#0072B2", "Home delivery" = "#D55E00")
    ) +
    ggplot2::scale_x_date(
      breaks = breaks,
      labels = function(x) paste0(format(x, "%G"), "-W", format(x, "%V")),
      expand = ggplot2::expansion(mult = c(0.01, 0.02))
    ) +
    ggplot2::scale_y_continuous(
      limits = c(0, NA),
      expand = ggplot2::expansion(mult = c(0, 0.06))
    ) +
    ggplot2::labs(
      title = "Weekly completed orders in the primary Level 3 comparison",
      subtitle = paste(
        "Central-seven CCNY and central 3 km home delivery;",
        "line breaks indicate weeks without an eligible selected route"
      ),
      x = "ISO week",
      y = "Verified completed-delivery positions",
      color = "Delivery mode",
      caption = paste(
        "Counts are the operational order proxy used as N in the selected Level 3 sample.",
        "Missing weeks are not zero-filled and the chart is not a total-demand comparison."
      )
    ) +
    ggplot2::theme_minimal(base_size = 12) +
    ggplot2::theme(
      plot.title = ggplot2::element_text(face = "bold", size = 15),
      plot.subtitle = ggplot2::element_text(size = 10.5),
      axis.text.x = ggplot2::element_text(angle = 45, hjust = 1),
      legend.position = "top",
      panel.grid.minor = ggplot2::element_blank(),
      plot.caption = ggplot2::element_text(hjust = 0, size = 9)
    )
  ggplot2::ggsave(
    filename = figure_path,
    plot = plot,
    width = 10,
    height = 6.4,
    dpi = 200
  )
  invisible(figure_path)
}

build_weekly_orders_by_delivery_mode_notes <- function(
    weekly_summary,
    trend_summary) {
  row_for_mode <- function(mode) {
    row <- weekly_summary[weekly_summary$delivery_mode == mode, , drop = FALSE]
    if (nrow(row) != 1L) {
      stop("Expected one weekly summary row for ", mode, call. = FALSE)
    }
    row
  }
  ccny <- row_for_mode("ccny")
  home <- row_for_mode("home_delivery")
  trend_row <- function(model_id) {
    row <- trend_summary[trend_summary$model_id == model_id, , drop = FALSE]
    if (nrow(row) != 1L) stop("Expected one trend row for ", model_id, call. = FALSE)
    row
  }
  primary_trend <- trend_row("negative_binomial_unadjusted")
  holiday_trend <- trend_row("negative_binomial_holiday_adjusted")
  quasi_trend <- trend_row("quasipoisson_unadjusted")
  linear_trend <- trend_row("linear_unadjusted")

  c(
    "# Weekly Completed Orders By Delivery Mode",
    "",
    "## Scope And Count Definition",
    "",
    paste(
      "The table and figure use the current primary Level 3 comparison:",
      "central-seven CCNY and central 3 km home delivery. An order is counted",
      "as one verified completed-delivery position, the operational denominator",
      "used as N in the Level 3 route analysis."
    ),
    "",
    paste(
      "The survey correction from 141 to 122 respondents does not itself change",
      "operational order counts. This output uses the operational central-seven",
      "scope, which already excludes Ullern, Rosenholm, and Hauketo."
    ),
    "",
    "## Descriptive Results",
    "",
    sprintf(
      "- CCNY contributes %d completed orders across %d observed weeks (mean %.1f, median %.1f, range %d-%d per observed week).",
      ccny$total_completed_orders,
      ccny$observed_week_count,
      ccny$mean_completed_orders_per_observed_week,
      ccny$median_completed_orders_per_observed_week,
      ccny$minimum_completed_orders_in_observed_week,
      ccny$maximum_completed_orders_in_observed_week
    ),
    sprintf(
      "- Home delivery contributes %d completed orders across %d observed weeks (mean %.1f, median %.1f, range %d-%d per observed week).",
      home$total_completed_orders,
      home$observed_week_count,
      home$mean_completed_orders_per_observed_week,
      home$median_completed_orders_per_observed_week,
      home$minimum_completed_orders_in_observed_week,
      home$maximum_completed_orders_in_observed_week
    ),
    "",
    "## Exploratory CCNY Weekly Trend Model",
    "",
    sprintf(
      paste(
        "The primary negative-binomial model uses all %d consecutive observed",
        "CCNY weeks and estimates a %.2f%% multiplicative increase per week",
        "(rate ratio %.4f; 95%% CI %.4f to %.4f; p = %.3f)."
      ),
      primary_trend$n_weeks,
      primary_trend$weekly_percent_change,
      primary_trend$weekly_rate_ratio,
      primary_trend$weekly_rate_ratio_ci_low,
      primary_trend$weekly_rate_ratio_ci_high,
      primary_trend$trend_p_value
    ),
    sprintf(
      paste(
        "The unadjusted quasi-Poisson sensitivity estimates %.2f%% per week",
        "(p = %.3f), while ordinary linear regression estimates %.2f additional",
        "deliveries per week (95%% CI %.2f to %.2f; p = %.3f)."
      ),
      quasi_trend$weekly_percent_change,
      quasi_trend$trend_p_value,
      linear_trend$additive_deliveries_per_week,
      linear_trend$additive_ci_low,
      linear_trend$additive_ci_high,
      linear_trend$trend_p_value
    ),
    sprintf(
      paste(
        "A negative-binomial sensitivity marking the four ISO weeks that contain",
        "Norwegian national holidays estimates %.2f%% per week (rate ratio %.4f;",
        "95%% CI %.4f to %.4f; p = %.3f). The holiday indicator is not a verified",
        "operating-day schedule and is not used as an exposure offset."
      ),
      holiday_trend$weekly_percent_change,
      holiday_trend$weekly_rate_ratio,
      holiday_trend$weekly_rate_ratio_ci_low,
      holiday_trend$weekly_rate_ratio_ci_high,
      holiday_trend$trend_p_value
    ),
    paste(
      "All specifications point upward, but whether the conventional 0.05",
      "threshold is crossed depends on model family and holiday handling.",
      "The result is therefore an exploratory temporal association rather than",
      "a claim-ready adoption effect."
    ),
    "",
    "## Interpretation Guardrails",
    "",
    paste(
      "The home series is sparse because it includes only continuous Pickup-to-Return",
      "Level 3 records inside the central 3 km comparison area. The CCNY reference",
      "does not have an analogous home-specific StopNumber completeness screen."
    ),
    "",
    paste(
      "A blank mode-week means that no route meeting the selected analytical",
      "definition was observed in that week. It is not treated as zero service.",
      "The chart therefore describes the selected analytical sample and must not",
      "be interpreted as total weekly market demand, mode share, or a causal trend."
    ),
    "",
    "## Outputs",
    "",
    "- `tables/weekly_completed_orders_by_delivery_mode.csv`",
    "- `tables/ccny_weekly_delivery_trend_data.csv`",
    "- `tables/ccny_weekly_delivery_trend_models.csv`",
    "- `figures/weekly_completed_orders_by_delivery_mode.png`",
    "- `figures/ccny_weekly_completed_delivery_trend.png`"
  )
}
