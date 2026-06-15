run_exploratory_analysis <- function(operational_efficiency = NULL, config = codezero_config()) {
  ensure_codezero_output_stage(config, "exploratory_analysis", subdirs = c("tables", "figures", "audit", "docs"))

  tables_dir <- codezero_output_stage_dir(config, "exploratory_analysis", "tables")
  figures_dir <- codezero_output_stage_dir(config, "exploratory_analysis", "figures")
  audit_dir <- codezero_output_stage_dir(config, "exploratory_analysis", "audit")
  docs_dir <- codezero_output_stage_dir(config, "exploratory_analysis", "docs")

  routes <- load_operational_efficiency_routes(operational_efficiency, config)
  metric_specs <- operational_efficiency_metric_specs()

  mode_summary <- build_operational_efficiency_mode_summary(routes)
  distribution_summary <- build_operational_efficiency_distribution_summary(routes, metric_specs)
  outlier_audit <- build_operational_efficiency_outlier_audit(routes, metric_specs)
  top_extreme_routes <- build_operational_efficiency_top_extreme_routes(routes, metric_specs)
  influence_summary <- build_operational_efficiency_outlier_influence(routes, outlier_audit)
  notes <- build_operational_efficiency_exploration_notes(
    routes,
    mode_summary,
    outlier_audit,
    influence_summary
  )

  write.csv(
    mode_summary,
    file.path(tables_dir, "operational_efficiency_mode_summary.csv"),
    row.names = FALSE
  )
  write.csv(
    distribution_summary,
    file.path(tables_dir, "operational_efficiency_distribution_summary.csv"),
    row.names = FALSE
  )
  write.csv(
    influence_summary,
    file.path(tables_dir, "operational_efficiency_outlier_influence_summary.csv"),
    row.names = FALSE
  )
  write.csv(
    outlier_audit,
    file.path(audit_dir, "operational_efficiency_outlier_routes.csv"),
    row.names = FALSE
  )
  write.csv(
    top_extreme_routes,
    file.path(audit_dir, "operational_efficiency_top_extreme_routes.csv"),
    row.names = FALSE
  )
  writeLines(
    notes,
    file.path(docs_dir, "operational_efficiency_exploration_notes.md")
  )

  figure_outputs <- build_operational_efficiency_exploration_figures(routes, metric_specs, figures_dir)

  list(
    purpose = "First descriptive route-level operational-efficiency analysis.",
    route_input = routes,
    mode_summary = mode_summary,
    distribution_summary = distribution_summary,
    outlier_routes = outlier_audit,
    top_extreme_routes = top_extreme_routes,
    outlier_influence_summary = influence_summary,
    notes = notes,
    figures = figure_outputs,
    output_dir = codezero_output_stage_dir(config, "exploratory_analysis")
  )
}

load_operational_efficiency_routes <- function(operational_efficiency, config) {
  if (!is.null(operational_efficiency) &&
      !is.null(operational_efficiency$operational_efficiency_analysis_master)) {
    return(operational_efficiency$operational_efficiency_analysis_master)
  }

  path <- file.path(
    codezero_analysis_ready_topic_dir(config, "data", "operational_efficiency"),
    "operational_efficiency_routes.csv"
  )
  if (!file.exists(path)) {
    stop("Missing analysis-ready route table: ", path, call. = FALSE)
  }

  read.csv(path, check.names = FALSE)
}

operational_efficiency_metric_specs <- function() {
  data.frame(
    metric = c(
      "route_distance_km",
      "completed_delivery_rows",
      "km_per_completed_delivery",
      "km_per_order",
      "km_per_shipment",
      "km_per_kg",
      "km_per_m3",
      "deliveries_per_route_km"
    ),
    label = c(
      "Route distance, km",
      "Deliveries per route",
      "Km per delivery",
      "Km per order",
      "Km per shipment",
      "Km per kg",
      "Km per m3",
      "Deliveries per route-km"
    ),
    direction = c("high", "high", "high", "high", "high", "high", "high", "low"),
    stringsAsFactors = FALSE
  )
}

build_operational_efficiency_mode_summary <- function(routes) {
  rows <- lapply(split(routes, routes$delivery_mode), function(data) {
    total_route_km <- sum(data$route_distance_km, na.rm = TRUE)
    total_deliveries <- sum(data$completed_delivery_rows, na.rm = TRUE)
    total_orders <- sum(data$unique_orders, na.rm = TRUE)
    total_shipments <- sum(data$unique_shipments, na.rm = TRUE)
    total_weight_kg <- sum(data$total_weight_kg, na.rm = TRUE)
    total_volume_m3 <- sum(data$total_volume_m3, na.rm = TRUE)

    data.frame(
      delivery_mode = first_value(data$delivery_mode),
      route_count = nrow(data),
      total_deliveries = total_deliveries,
      total_orders = total_orders,
      total_shipments = total_shipments,
      total_route_km = round(total_route_km, 3),
      mean_route_distance_km = round(mean(data$route_distance_km, na.rm = TRUE), 3),
      median_route_distance_km = round(stats::median(data$route_distance_km, na.rm = TRUE), 3),
      mean_deliveries_per_route = round(mean(data$completed_delivery_rows, na.rm = TRUE), 3),
      median_deliveries_per_route = round(stats::median(data$completed_delivery_rows, na.rm = TRUE), 3),
      aggregate_km_per_delivery = round(safe_ratio(total_route_km, total_deliveries), 6),
      aggregate_km_per_order = round(safe_ratio(total_route_km, total_orders), 6),
      aggregate_km_per_shipment = round(safe_ratio(total_route_km, total_shipments), 6),
      aggregate_km_per_kg = round(safe_ratio(total_route_km, total_weight_kg), 9),
      aggregate_km_per_m3 = round(safe_ratio(total_route_km, total_volume_m3), 6),
      aggregate_deliveries_per_route_km = round(safe_ratio(total_deliveries, total_route_km), 9),
      route_median_km_per_delivery = round(stats::median(data$km_per_completed_delivery, na.rm = TRUE), 6),
      route_median_km_per_order = round(stats::median(data$km_per_order, na.rm = TRUE), 6),
      route_median_km_per_shipment = round(stats::median(data$km_per_shipment, na.rm = TRUE), 6),
      route_median_km_per_kg = round(stats::median(data$km_per_kg, na.rm = TRUE), 9),
      route_median_km_per_m3 = round(stats::median(data$km_per_m3, na.rm = TRUE), 6),
      total_weight_kg = round(total_weight_kg, 3),
      total_volume_m3 = round(total_volume_m3, 6),
      stringsAsFactors = FALSE
    )
  })

  dplyr::bind_rows(rows) |>
    dplyr::arrange(delivery_mode)
}

build_operational_efficiency_distribution_summary <- function(routes, metric_specs) {
  rows <- list()
  row_index <- 1L

  for (mode in sort(unique(routes$delivery_mode))) {
    data <- routes[routes$delivery_mode == mode, , drop = FALSE]
    for (i in seq_len(nrow(metric_specs))) {
      metric <- metric_specs$metric[i]
      values <- as.numeric(data[[metric]])
      values <- values[!is.na(values)]
      if (length(values) == 0) {
        next
      }

      rows[[row_index]] <- data.frame(
        delivery_mode = mode,
        metric = metric,
        metric_label = metric_specs$label[i],
        n_routes = length(values),
        mean = round(mean(values), 6),
        median = round(stats::median(values), 6),
        sd = round(stats::sd(values), 6),
        min = round(min(values), 6),
        q25 = round(as.numeric(stats::quantile(values, 0.25, names = FALSE)), 6),
        q75 = round(as.numeric(stats::quantile(values, 0.75, names = FALSE)), 6),
        p90 = round(as.numeric(stats::quantile(values, 0.90, names = FALSE)), 6),
        p95 = round(as.numeric(stats::quantile(values, 0.95, names = FALSE)), 6),
        max = round(max(values), 6),
        stringsAsFactors = FALSE
      )
      row_index <- row_index + 1L
    }
  }

  dplyr::bind_rows(rows)
}

build_operational_efficiency_outlier_audit <- function(routes, metric_specs) {
  audit_rows <- list()
  row_index <- 1L

  for (mode in sort(unique(routes$delivery_mode))) {
    data <- routes[routes$delivery_mode == mode, , drop = FALSE]
    for (i in seq_len(nrow(metric_specs))) {
      metric <- metric_specs$metric[i]
      values <- as.numeric(data[[metric]])
      thresholds <- robust_outlier_threshold(values, metric_specs$direction[i])

      if (is.na(thresholds$threshold)) {
        next
      }

      is_outlier <- if (metric_specs$direction[i] == "low") {
        values < thresholds$threshold
      } else {
        values > thresholds$threshold
      }
      is_outlier[is.na(is_outlier)] <- FALSE
      if (!any(is_outlier)) {
        next
      }

      outliers <- data[is_outlier, , drop = FALSE]
      outliers$outlier_metric <- metric
      outliers$outlier_metric_label <- metric_specs$label[i]
      outliers$outlier_direction <- metric_specs$direction[i]
      outliers$outlier_value <- values[is_outlier]
      outliers$outlier_threshold <- thresholds$threshold
      outliers$outlier_q25 <- thresholds$q25
      outliers$outlier_q75 <- thresholds$q75
      outliers$outlier_iqr <- thresholds$iqr

      audit_rows[[row_index]] <- outliers
      row_index <- row_index + 1L
    }
  }

  audit <- dplyr::bind_rows(audit_rows)
  if (nrow(audit) == 0) {
    return(data.frame())
  }

  audit |>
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
      km_per_completed_delivery,
      km_per_order,
      km_per_shipment,
      km_per_kg,
      km_per_m3,
      deliveries_per_route_km,
      route_distance_source,
      route_distance_quality,
      route_distance_is_modelled,
      outlier_metric,
      outlier_metric_label,
      outlier_direction,
      outlier_value,
      outlier_threshold,
      outlier_q25,
      outlier_q75,
      outlier_iqr
    ) |>
    dplyr::arrange(delivery_mode, outlier_metric, dplyr::desc(outlier_value))
}

build_operational_efficiency_top_extreme_routes <- function(routes, metric_specs, n = 10L) {
  rows <- list()
  row_index <- 1L
  for (mode in sort(unique(routes$delivery_mode))) {
    data <- routes[routes$delivery_mode == mode, , drop = FALSE]
    for (i in seq_len(nrow(metric_specs))) {
      metric <- metric_specs$metric[i]
      values <- as.numeric(data[[metric]])
      if (all(is.na(values))) {
        next
      }
      order_index <- if (metric_specs$direction[i] == "low") {
        order(values, na.last = NA)
      } else {
        order(values, decreasing = TRUE, na.last = NA)
      }
      keep <- head(order_index, n)
      top <- data[keep, , drop = FALSE]
      top$metric <- metric
      top$metric_label <- metric_specs$label[i]
      top$rank_within_mode_metric <- seq_len(nrow(top))
      top$metric_value <- as.numeric(top[[metric]])
      rows[[row_index]] <- top
      row_index <- row_index + 1L
    }
  }

  dplyr::bind_rows(rows) |>
    dplyr::select(
      delivery_mode,
      metric,
      metric_label,
      rank_within_mode_metric,
      metric_value,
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
      route_distance_source,
      route_distance_quality,
      route_distance_is_modelled
    )
}

build_operational_efficiency_outlier_influence <- function(routes, outlier_audit) {
  if (nrow(outlier_audit) == 0) {
    routes$extreme_route_flag <- FALSE
  } else {
    outlier_keys <- unique(paste(outlier_audit$delivery_mode, outlier_audit$route_key, sep = "\r"))
    routes$extreme_route_flag <- paste(routes$delivery_mode, routes$route_key, sep = "\r") %in% outlier_keys
  }

  all_summary <- build_operational_efficiency_mode_summary(routes)
  all_summary$scenario <- "all_routes"
  all_summary$excluded_extreme_routes <- 0L

  trimmed <- routes[!routes$extreme_route_flag, , drop = FALSE]
  trimmed_summary <- build_operational_efficiency_mode_summary(trimmed)
  trimmed_summary$scenario <- "excluding_iqr_extreme_routes"
  excluded_counts <- data.frame(
    delivery_mode = names(tapply(routes$extreme_route_flag, routes$delivery_mode, sum)),
    excluded_extreme_routes = as.integer(tapply(routes$extreme_route_flag, routes$delivery_mode, sum)),
    stringsAsFactors = FALSE
  )
  trimmed_summary <- dplyr::left_join(trimmed_summary, excluded_counts, by = "delivery_mode")
  trimmed_summary$excluded_extreme_routes[is.na(trimmed_summary$excluded_extreme_routes)] <- 0L

  combined <- dplyr::bind_rows(all_summary, trimmed_summary)
  baseline <- all_summary |>
    dplyr::select(
      delivery_mode,
      baseline_aggregate_km_per_delivery = aggregate_km_per_delivery,
      baseline_aggregate_km_per_order = aggregate_km_per_order,
      baseline_aggregate_km_per_shipment = aggregate_km_per_shipment,
      baseline_aggregate_km_per_kg = aggregate_km_per_kg,
      baseline_aggregate_km_per_m3 = aggregate_km_per_m3,
      baseline_median_route_distance_km = median_route_distance_km
    )

  combined |>
    dplyr::left_join(baseline, by = "delivery_mode") |>
    dplyr::mutate(
      pct_change_km_per_delivery_vs_all = round(
        100 * safe_ratio(aggregate_km_per_delivery - baseline_aggregate_km_per_delivery, baseline_aggregate_km_per_delivery),
        3
      ),
      pct_change_km_per_order_vs_all = round(
        100 * safe_ratio(aggregate_km_per_order - baseline_aggregate_km_per_order, baseline_aggregate_km_per_order),
        3
      ),
      pct_change_km_per_shipment_vs_all = round(
        100 * safe_ratio(aggregate_km_per_shipment - baseline_aggregate_km_per_shipment, baseline_aggregate_km_per_shipment),
        3
      ),
      pct_change_km_per_kg_vs_all = round(
        100 * safe_ratio(aggregate_km_per_kg - baseline_aggregate_km_per_kg, baseline_aggregate_km_per_kg),
        3
      ),
      pct_change_km_per_m3_vs_all = round(
        100 * safe_ratio(aggregate_km_per_m3 - baseline_aggregate_km_per_m3, baseline_aggregate_km_per_m3),
        3
      ),
      pct_change_median_route_distance_vs_all = round(
        100 * safe_ratio(median_route_distance_km - baseline_median_route_distance_km, baseline_median_route_distance_km),
        3
      )
    ) |>
    dplyr::select(
      scenario,
      delivery_mode,
      route_count,
      excluded_extreme_routes,
      total_deliveries,
      total_route_km,
      median_route_distance_km,
      aggregate_km_per_delivery,
      aggregate_km_per_order,
      aggregate_km_per_shipment,
      aggregate_km_per_kg,
      aggregate_km_per_m3,
      pct_change_km_per_delivery_vs_all,
      pct_change_km_per_order_vs_all,
      pct_change_km_per_shipment_vs_all,
      pct_change_km_per_kg_vs_all,
      pct_change_km_per_m3_vs_all,
      pct_change_median_route_distance_vs_all
    ) |>
    dplyr::arrange(delivery_mode, scenario)
}

build_operational_efficiency_exploration_figures <- function(routes, metric_specs, figures_dir) {
  dir.create(figures_dir, recursive = TRUE, showWarnings = FALSE)

  metric_plot_data <- build_metric_plot_data(routes, metric_specs)
  plot_data_path <- file.path(figures_dir, "operational_efficiency_distribution_plot_data.csv")
  write.csv(metric_plot_data, plot_data_path, row.names = FALSE)

  route_distance_plot <- ggplot2::ggplot(
    metric_plot_data[metric_plot_data$metric == "route_distance_km" & metric_plot_data$value > 0, ],
    ggplot2::aes(x = value, fill = delivery_mode)
  ) +
    ggplot2::geom_histogram(alpha = 0.65, bins = 45, position = "identity") +
    ggplot2::scale_x_log10() +
    ggplot2::labs(
      title = "Route distance distribution",
      subtitle = "Log-scaled x-axis because home-delivery route distance has a long right tail.",
      x = "Route distance, km (log scale)",
      y = "Routes",
      fill = "Delivery mode"
    ) +
    ggplot2::theme_minimal(base_size = 12) +
    ggplot2::theme(legend.position = "bottom")

  route_distance_path <- file.path(figures_dir, "operational_efficiency_route_distance_distribution.png")
  ggplot2::ggsave(route_distance_path, route_distance_plot, width = 9, height = 6, dpi = 160)

  km_per_delivery_plot <- ggplot2::ggplot(
    metric_plot_data[metric_plot_data$metric == "km_per_completed_delivery" & metric_plot_data$value > 0, ],
    ggplot2::aes(x = value, fill = delivery_mode)
  ) +
    ggplot2::geom_histogram(alpha = 0.65, bins = 45, position = "identity") +
    ggplot2::scale_x_log10() +
    ggplot2::labs(
      title = "Km per delivery distribution",
      subtitle = "Log-scaled x-axis to keep extreme routes visible without hiding the central distribution.",
      x = "Km per delivery (log scale)",
      y = "Routes",
      fill = "Delivery mode"
    ) +
    ggplot2::theme_minimal(base_size = 12) +
    ggplot2::theme(legend.position = "bottom")

  km_per_delivery_path <- file.path(figures_dir, "operational_efficiency_km_per_delivery_distribution.png")
  ggplot2::ggsave(km_per_delivery_path, km_per_delivery_plot, width = 9, height = 6, dpi = 160)

  efficiency_metrics <- c("km_per_completed_delivery", "km_per_order", "km_per_shipment", "km_per_kg", "km_per_m3")
  box_data <- metric_plot_data[
    metric_plot_data$metric %in% efficiency_metrics & !is.na(metric_plot_data$value) & metric_plot_data$value > 0,
  ]
  box_data$metric_label <- factor(
    box_data$metric_label,
    levels = metric_specs$label[metric_specs$metric %in% efficiency_metrics]
  )

  box_plot <- ggplot2::ggplot(
    box_data,
    ggplot2::aes(x = delivery_mode, y = value, fill = delivery_mode)
  ) +
    ggplot2::geom_boxplot(outlier.alpha = 0.35) +
    ggplot2::scale_y_log10() +
    ggplot2::facet_wrap(ggplot2::vars(metric_label), scales = "free_y") +
    ggplot2::labs(
      title = "Distance-efficiency metrics by delivery mode",
      subtitle = "Route-level values; y-axes are log-scaled because several metrics have long tails.",
      x = NULL,
      y = "Route-level metric value (log scale)",
      fill = "Delivery mode"
    ) +
    ggplot2::theme_minimal(base_size = 12) +
    ggplot2::theme(legend.position = "none")

  box_plot_path <- file.path(figures_dir, "operational_efficiency_metric_boxplots.png")
  ggplot2::ggsave(box_plot_path, box_plot, width = 11, height = 7, dpi = 160)

  deliveries_plot <- ggplot2::ggplot(
    routes,
    ggplot2::aes(x = completed_delivery_rows, fill = delivery_mode)
  ) +
    ggplot2::geom_histogram(binwidth = 1, alpha = 0.65, position = "identity", boundary = 0) +
    ggplot2::labs(
      title = "Deliveries per route distribution",
      x = "Completed deliveries per route",
      y = "Routes",
      fill = "Delivery mode"
    ) +
    ggplot2::theme_minimal(base_size = 12) +
    ggplot2::theme(legend.position = "bottom")

  deliveries_path <- file.path(figures_dir, "operational_efficiency_deliveries_per_route_distribution.png")
  ggplot2::ggsave(deliveries_path, deliveries_plot, width = 9, height = 6, dpi = 160)

  data.frame(
    output = c(
      "plot_data",
      "route_distance_distribution",
      "km_per_delivery_distribution",
      "metric_boxplots",
      "deliveries_per_route_distribution"
    ),
    path = c(
      plot_data_path,
      route_distance_path,
      km_per_delivery_path,
      box_plot_path,
      deliveries_path
    ),
    stringsAsFactors = FALSE
  )
}

build_metric_plot_data <- function(routes, metric_specs) {
  rows <- list()
  for (i in seq_len(nrow(metric_specs))) {
    metric <- metric_specs$metric[i]
    rows[[i]] <- data.frame(
      delivery_mode = routes$delivery_mode,
      route_key = routes$route_key,
      metric = metric,
      metric_label = metric_specs$label[i],
      value = as.numeric(routes[[metric]]),
      stringsAsFactors = FALSE
    )
  }
  dplyr::bind_rows(rows)
}

build_operational_efficiency_exploration_notes <- function(routes,
                                                           mode_summary,
                                                           outlier_audit,
                                                           influence_summary) {
  ccny_summary <- mode_summary[mode_summary$delivery_mode == "ccny", , drop = FALSE]
  home_summary <- mode_summary[mode_summary$delivery_mode == "home_delivery", , drop = FALSE]
  trimmed <- influence_summary[influence_summary$scenario == "excluding_iqr_extreme_routes", , drop = FALSE]
  ccny_trimmed <- trimmed[trimmed$delivery_mode == "ccny", , drop = FALSE]
  home_trimmed <- trimmed[trimmed$delivery_mode == "home_delivery", , drop = FALSE]

  c(
    "# Operational Efficiency Exploration Notes",
    "",
    "## Input",
    "",
    "- Analysis starts from `outputs/07_analysis_ready/data/operational_efficiency/operational_efficiency_routes.csv`, the primary Oslo/pilot-scope route table.",
    "- The input is route-level, not shipment-level. `ShipmentId` duplicates are handled upstream and should not be deduplicated here.",
    "- CCNY `route_distance_km` uses ORS/openrouteservice route-pattern distance. Home delivery `route_distance_km` uses recorded route distance.",
    "- Routes outside the Oslo/pilot scope are not part of this primary descriptive comparison; they are preserved upstream in `outputs/07_analysis_ready/data/operational_efficiency/operational_efficiency_routes_all.csv` and audited in `outputs/07_analysis_ready/audit/operational_efficiency/operational_efficiency_pilot_scope_audit.csv`.",
    "",
    "## Descriptive Comparison",
    "",
    paste0("- CCNY routes: ", ccny_summary$route_count, "; home-delivery routes: ", home_summary$route_count, "."),
    paste0("- CCNY total deliveries: ", ccny_summary$total_deliveries, "; home-delivery total deliveries: ", home_summary$total_deliveries, "."),
    paste0("- CCNY aggregate km per delivery: ", ccny_summary$aggregate_km_per_delivery, "."),
    paste0("- Home-delivery aggregate km per delivery: ", home_summary$aggregate_km_per_delivery, "."),
    paste0("- CCNY median route distance: ", ccny_summary$median_route_distance_km, " km."),
    paste0("- Home-delivery median route distance: ", home_summary$median_route_distance_km, " km."),
    "",
    "## Outlier Influence",
    "",
    paste0("- IQR extreme-route audit rows: ", nrow(outlier_audit), "."),
    paste0("- CCNY extreme routes excluded in sensitivity: ", ccny_trimmed$excluded_extreme_routes, "."),
    paste0("- Home-delivery extreme routes excluded in sensitivity: ", home_trimmed$excluded_extreme_routes, "."),
    paste0("- CCNY km-per-delivery change after excluding extreme routes: ", ccny_trimmed$pct_change_km_per_delivery_vs_all, "%."),
    paste0("- Home-delivery km-per-delivery change after excluding extreme routes: ", home_trimmed$pct_change_km_per_delivery_vs_all, "%."),
    "",
    "## Interpretation Guardrails",
    "",
    "- These are operational distance-efficiency results only; CO2 calculations are intentionally not included.",
    "- Home-delivery OSM routing is intentionally not included in this first analysis.",
    "- Oslo/pilot-scope restrictions are applied before this stage. Future sensitivity work can compare against the all-routes table.",
    "- The outlier tables should be reviewed before using means or aggregate ratios as final claims.",
    "",
    "## Outputs",
    "",
    "- `outputs/08_exploratory_analysis/tables/operational_efficiency_mode_summary.csv`",
    "- `outputs/08_exploratory_analysis/tables/operational_efficiency_distribution_summary.csv`",
    "- `outputs/08_exploratory_analysis/tables/operational_efficiency_outlier_influence_summary.csv`",
    "- `outputs/08_exploratory_analysis/audit/operational_efficiency_outlier_routes.csv`",
    "- `outputs/08_exploratory_analysis/audit/operational_efficiency_top_extreme_routes.csv`",
    "- `outputs/08_exploratory_analysis/figures/`"
  )
}

robust_outlier_threshold <- function(values, direction) {
  values <- values[!is.na(values)]
  if (length(values) < 4) {
    return(list(q25 = NA_real_, q75 = NA_real_, iqr = NA_real_, threshold = NA_real_))
  }
  q25 <- as.numeric(stats::quantile(values, 0.25, names = FALSE))
  q75 <- as.numeric(stats::quantile(values, 0.75, names = FALSE))
  iqr <- q75 - q25
  threshold <- if (direction == "low") {
    q25 - 1.5 * iqr
  } else {
    q75 + 1.5 * iqr
  }
  list(q25 = q25, q75 = q75, iqr = iqr, threshold = threshold)
}

safe_ratio <- function(numerator, denominator) {
  ifelse(is.na(denominator) | denominator == 0, NA_real_, numerator / denominator)
}

first_value <- function(x) {
  x[!is.na(x)][1]
}
