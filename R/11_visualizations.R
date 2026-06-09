build_visualizations <- function(analysis_tables, operational_efficiency, customer_behavior, config = codezero_config()) {
  route_distance_validation <- build_ccny_route_distance_validation_figures(config)

  list(
    purpose = "Create report-ready figures and review graphics.",
    ccny_route_distance_validation = route_distance_validation,
    output_dir = codezero_output_stage_dir(config, "exploratory_analysis", "figures")
  )
}

build_ccny_route_distance_validation_figures <- function(config = codezero_config()) {
  pattern_path <- file.path(
    codezero_output_stage_dir(config, "external_enrichment", "data"),
    "ccny_unique_route_patterns.csv"
  )
  figure_dir <- file.path(
    codezero_output_stage_dir(config, "external_enrichment", "audit"),
    "figures"
  )
  dir.create(figure_dir, recursive = TRUE, showWarnings = FALSE)

  if (!file.exists(pattern_path)) {
    return(list(
      status = "skipped",
      reason = "Missing ccny_unique_route_patterns.csv",
      output_dir = figure_dir
    ))
  }

  patterns <- read.csv(pattern_path, stringsAsFactors = FALSE)
  required_columns <- c(
    "ccny_route_pattern_id",
    "route_pattern_count",
    "route_distance_km_current_median",
    "osm_route_distance_km",
    "current_median_vs_osm_abs_diff_km",
    "current_median_vs_osm_pct_diff",
    "current_vs_osm_distance_flag",
    "current_distance_reliability_flag"
  )
  missing_columns <- setdiff(required_columns, names(patterns))
  if (length(missing_columns) > 0) {
    return(list(
      status = "skipped",
      reason = paste("Missing columns:", paste(missing_columns, collapse = ", ")),
      output_dir = figure_dir
    ))
  }

  plot_data <- patterns |>
    dplyr::filter(!is.na(route_distance_km_current_median), !is.na(osm_route_distance_km)) |>
    dplyr::mutate(
      current_vs_osm_distance_flag = factor(
        current_vs_osm_distance_flag,
        levels = c("small_difference", "moderate_difference", "large_difference", "missing_comparison")
      ),
      current_distance_reliability_flag = factor(
        current_distance_reliability_flag,
        levels = c(
          "low_within_pattern_variability",
          "moderate_within_pattern_variability",
          "high_within_pattern_variability",
          "single_observation",
          "missing_current_distance"
        )
      ),
      pattern_label = sub("^ccny_pattern_", "P", ccny_route_pattern_id),
      route_stop_label = wrap_plot_label(
        simplify_route_stop_label(stop_addresses),
        width = 34
      )
    )

  plot_data_path <- file.path(figure_dir, "ccny_route_distance_validation_plot_data.csv")
  write.csv(plot_data, plot_data_path, row.names = FALSE)

  route_day_path <- file.path(
    codezero_output_stage_dir(config, "external_enrichment", "data"),
    "ccny_route_google_distance_inputs.csv"
  )
  route_day_plot_data <- build_ccny_route_day_distance_plot_data(route_day_path, plot_data)

  max_distance <- max(c(plot_data$route_distance_km_current_median, plot_data$osm_route_distance_km), na.rm = TRUE)
  scatter <- ggplot2::ggplot(
    plot_data,
    ggplot2::aes(
      x = osm_route_distance_km,
      y = route_distance_km_current_median,
      color = current_vs_osm_distance_flag,
      size = route_pattern_count
    )
  ) +
    ggplot2::geom_abline(slope = 1, intercept = 0, linewidth = 0.6, linetype = "dashed", color = "grey45") +
    ggplot2::geom_point(alpha = 0.85) +
    ggplot2::geom_text(
      ggplot2::aes(label = pattern_label),
      size = 3,
      vjust = -0.9,
      check_overlap = TRUE,
      show.legend = FALSE
    ) +
    ggplot2::coord_equal(xlim = c(0, max_distance * 1.05), ylim = c(0, max_distance * 1.05)) +
    ggplot2::scale_color_manual(
      values = c(
        small_difference = "#2f7d59",
        moderate_difference = "#c27a11",
        large_difference = "#b23a48",
        missing_comparison = "grey60"
      ),
      drop = FALSE
    ) +
    ggplot2::scale_size_continuous(range = c(2.5, 8)) +
    ggplot2::labs(
      title = "CCNY route-pattern distance: recorded median vs ORS routed distance",
      subtitle = "Dashed line marks equality; point size is number of CCNY route-days using the pattern.",
      x = "ORS routed distance, km",
      y = "Current recorded median distance, km",
      color = "Difference flag",
      size = "Route-days"
    ) +
    ggplot2::theme_minimal(base_size = 12) +
    ggplot2::theme(legend.position = "bottom")

  scatter_path <- file.path(figure_dir, "ccny_recorded_vs_osm_route_distance.png")
  ggplot2::ggsave(scatter_path, scatter, width = 9, height = 7, dpi = 160)

  difference_plot <- ggplot2::ggplot(
    plot_data |>
      dplyr::arrange(current_median_vs_osm_abs_diff_km) |>
      dplyr::mutate(pattern_label = factor(pattern_label, levels = pattern_label)),
    ggplot2::aes(
      x = pattern_label,
      y = current_median_minus_osm_km,
      fill = current_vs_osm_distance_flag
    )
  ) +
    ggplot2::geom_hline(yintercept = 0, linewidth = 0.5, color = "grey35") +
    ggplot2::geom_col(width = 0.72) +
    ggplot2::coord_flip() +
    ggplot2::scale_fill_manual(
      values = c(
        small_difference = "#2f7d59",
        moderate_difference = "#c27a11",
        large_difference = "#b23a48",
        missing_comparison = "grey60"
      ),
      drop = FALSE
    ) +
    ggplot2::labs(
      title = "Difference between recorded median and ORS route distance",
      subtitle = "Positive values mean recorded median is longer than ORS; negative values mean shorter.",
      x = "Route pattern",
      y = "Recorded median minus ORS distance, km",
      fill = "Difference flag"
    ) +
    ggplot2::theme_minimal(base_size = 12) +
    ggplot2::theme(legend.position = "bottom")

  difference_path <- file.path(figure_dir, "ccny_current_minus_osm_route_distance.png")
  ggplot2::ggsave(difference_path, difference_plot, width = 9, height = 7, dpi = 160)

  boxplot_pattern_levels <- route_day_plot_data |>
    dplyr::group_by(route_stop_label) |>
    dplyr::summarise(osm_route_distance_km = dplyr::first(osm_route_distance_km), .groups = "drop") |>
    dplyr::arrange(osm_route_distance_km) |>
    dplyr::pull(route_stop_label)

  route_day_plot_data <- route_day_plot_data |>
    dplyr::mutate(route_stop_label = factor(route_stop_label, levels = boxplot_pattern_levels))
  osm_marker_data <- plot_data |>
    dplyr::mutate(route_stop_label = factor(route_stop_label, levels = boxplot_pattern_levels))

  iqr_plot <- ggplot2::ggplot(
    route_day_plot_data,
    ggplot2::aes(
      y = route_stop_label,
      x = route_distance_km,
      fill = current_vs_osm_distance_flag
    )
  ) +
    ggplot2::geom_boxplot(
      width = 0.55,
      outlier.shape = NA,
      alpha = 0.72,
      linewidth = 0.6,
      color = "grey25"
    ) +
    ggplot2::geom_point(
      position = ggplot2::position_jitter(width = 0, height = 0.12, seed = 42),
      size = 1.6,
      alpha = 0.42,
      color = "grey15",
      show.legend = FALSE
    ) +
    ggplot2::geom_point(
      data = osm_marker_data,
      ggplot2::aes(y = route_stop_label, x = osm_route_distance_km),
      inherit.aes = FALSE,
      shape = 124,
      size = 7,
      stroke = 1.3,
      color = "black"
    ) +
    ggplot2::scale_fill_manual(
      values = c(
        small_difference = "#2f7d59",
        moderate_difference = "#c27a11",
        large_difference = "#b23a48",
        missing_comparison = "grey60"
      ),
      drop = FALSE
    ) +
    ggplot2::labs(
      title = "Recorded route distances by pattern with ORS distance marker",
      subtitle = "Boxes show empirical IQR; dots are individual recorded route-days; black ticks show ORS routed distance.",
      x = "Distance, km",
      y = "Route pattern stops",
      fill = "Current vs ORS flag"
    ) +
    ggplot2::theme_minimal(base_size = 12) +
    ggplot2::theme(legend.position = "bottom")

  iqr_path <- file.path(figure_dir, "ccny_recorded_iqr_with_osm_distance.png")
  ggplot2::ggsave(iqr_path, iqr_plot, width = 9, height = 7, dpi = 160)

  reliability_plot <- ggplot2::ggplot(
    plot_data,
    ggplot2::aes(
      x = current_distance_reliability_flag,
      y = current_median_vs_osm_abs_diff_km,
      fill = current_vs_osm_distance_flag
    )
  ) +
    ggplot2::geom_col(position = ggplot2::position_dodge2(preserve = "single"), width = 0.72) +
    ggplot2::coord_flip() +
    ggplot2::scale_fill_manual(
      values = c(
        small_difference = "#2f7d59",
        moderate_difference = "#c27a11",
        large_difference = "#b23a48",
        missing_comparison = "grey60"
      ),
      drop = FALSE
    ) +
    ggplot2::labs(
      title = "Current-distance reliability flags versus ORS difference",
      subtitle = "Large within-pattern variability often signals that recorded distances are weak route-geometry evidence.",
      x = "Current-distance reliability flag",
      y = "Absolute difference from ORS, km",
      fill = "Difference flag"
    ) +
    ggplot2::theme_minimal(base_size = 12) +
    ggplot2::theme(legend.position = "bottom")

  reliability_path <- file.path(figure_dir, "ccny_distance_reliability_vs_osm_difference.png")
  ggplot2::ggsave(reliability_path, reliability_plot, width = 9, height = 6, dpi = 160)

  notes <- build_ccny_route_distance_validation_figure_notes(plot_data, c(scatter_path, difference_path, iqr_path, reliability_path))
  notes_path <- file.path(figure_dir, "ccny_route_distance_validation_figures.md")
  writeLines(notes, notes_path)

  list(
    status = "created",
    rows = nrow(plot_data),
    plot_data = plot_data_path,
    scatter_plot = scatter_path,
    difference_plot = difference_path,
    iqr_plot = iqr_path,
    reliability_plot = reliability_path,
    notes = notes_path,
    output_dir = figure_dir
  )
}

build_ccny_route_distance_validation_figure_notes <- function(plot_data, figure_paths) {
  c(
    "# CCNY Route Distance Validation Figures",
    "",
    "## Purpose",
    "",
    "- Visualise the intermediate comparison between current recorded route-distance evidence and ORS routed distances.",
    "- The unit is one unique CCNY route pattern, not one delivery row.",
    "- ORS distances use the audited final coordinates in `ccny_route_pattern_address_geocoding_audit.csv` and assume return to origin.",
    "",
    "## Current Summary",
    "",
    paste0("- Route patterns plotted: ", nrow(plot_data)),
    paste0("- Small current-vs-OSM differences: ", sum(plot_data$current_vs_osm_distance_flag == "small_difference", na.rm = TRUE)),
    paste0("- Moderate current-vs-OSM differences: ", sum(plot_data$current_vs_osm_distance_flag == "moderate_difference", na.rm = TRUE)),
    paste0("- Large current-vs-OSM differences: ", sum(plot_data$current_vs_osm_distance_flag == "large_difference", na.rm = TRUE)),
    "",
    "## Figures",
    "",
    paste0("- `", basename(figure_paths[[1]]), "`: recorded median distance versus ORS routed distance."),
    paste0("- `", basename(figure_paths[[2]]), "`: signed difference, recorded median minus ORS distance."),
    paste0("- `", basename(figure_paths[[3]]), "`: route-day recorded distances as dots, empirical boxplots/IQR by route pattern, and ORS routed distance markers."),
    paste0("- `", basename(figure_paths[[4]]), "`: absolute ORS difference by current-distance reliability flag.")
  )
}

build_ccny_route_day_distance_plot_data <- function(route_day_path, pattern_plot_data) {
  if (!file.exists(route_day_path)) {
    stop("Missing ccny_route_google_distance_inputs.csv for route-day plot data.", call. = FALSE)
  }

  route_days <- read.csv(route_day_path, stringsAsFactors = FALSE)
  route_days |>
    dplyr::mutate(route_pattern_key = paste(origin_address, stop_addresses, sep = " -> ")) |>
    dplyr::left_join(
      pattern_plot_data |>
        dplyr::mutate(route_pattern_key = paste(origin_address, stop_addresses, sep = " -> ")) |>
        dplyr::select(
          route_pattern_key,
          ccny_route_pattern_id,
          pattern_label,
          route_stop_label,
          route_pattern_count,
          osm_route_distance_km,
          current_vs_osm_distance_flag,
          current_distance_reliability_flag
        ),
      by = "route_pattern_key"
    ) |>
    dplyr::filter(!is.na(ccny_route_pattern_id), !is.na(route_distance_km)) |>
    dplyr::select(
      ccny_route_id,
      route_slug,
      route_date,
      ccny_route_pattern_id,
      pattern_label,
      route_stop_label,
      route_pattern_count,
      route_distance_km,
      route_distance_source,
      route_distance_quality,
      osm_route_distance_km,
      current_vs_osm_distance_flag,
      current_distance_reliability_flag
    )
}

wrap_plot_label <- function(x, width = 58) {
  vapply(x, function(value) {
    paste(strwrap(value, width = width), collapse = "\n")
  }, character(1))
}

simplify_route_stop_label <- function(stop_addresses) {
  vapply(strsplit(stop_addresses, " \\| "), function(stops) {
    clean_stops <- vapply(stops, simplify_single_stop_label, character(1))
    paste(unique(clean_stops), collapse = " -> ")
  }, character(1))
}

simplify_single_stop_label <- function(stop_address) {
  stop_address <- trimws(stop_address)
  stop_address <- sub(", Norway$", "", stop_address)
  stop_address <- sub("\\s+[0-9]{4}\\s+.*$", "", stop_address)
  stop_address <- sub("\\s+[0-9]+[A-Za-z]?$", "", stop_address)
  trimws(stop_address)
}
