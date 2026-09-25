# Monthly completed-delivery figure for the current Level 3 populations.
#
# Script flow:
#   1. Load the canonical route-level dataset.
#   2. Validate counts and the nested home-delivery populations.
#   3. Aggregate verified completed-delivery positions by calendar month.
#   4. Create the grouped/stacked bar chart and its audit outputs.
#
# For ordinary use, call run_monthly_deliveries_by_delivery_mode(). The other
# functions are kept separate so the calculations and figure can be tested or
# modified independently.

# -----------------------------------------------------------------------------
# Pipeline entry point
# -----------------------------------------------------------------------------

#' Generate the monthly completed-delivery table and figure
#'
#' This is the main function to run from RStudio. It loads the current Level 3
#' route dataset, builds the monthly counts, saves the audit tables and ggplot,
#' and writes short documentation beside the outputs.
#'
#' @param modeling_results Optional in-memory output from run_modeling(). When
#'   omitted, the function reads the existing Level 3 route CSV from outputs/.
#' @param config Project configuration returned by codezero_config().
#'
#' @return A list containing the monthly tables, summary, output paths, and
#'   generated notes. The function also writes these outputs to disk.
run_monthly_deliveries_by_delivery_mode <- function(
    modeling_results = NULL,
    config = codezero_config()) {
  output_dir <- file.path(
    codezero_output_stage_dir(config, "decision_outputs"),
    "monthly_deliveries_by_delivery_mode"
  )
  tables_dir <- file.path(output_dir, "tables")
  figures_dir <- file.path(output_dir, "figures")
  docs_dir <- file.path(output_dir, "docs")
  for (directory in c(output_dir, tables_dir, figures_dir, docs_dir)) {
    dir.create(directory, recursive = TRUE, showWarnings = FALSE)
  }

  route_dataset <- load_monthly_deliveries_level3_route_dataset(
    modeling_results = modeling_results,
    config = config
  )
  monthly_table <- build_monthly_deliveries_by_delivery_mode(route_dataset)
  monthly_segments <- build_monthly_delivery_bar_segments(monthly_table)
  summary <- summarize_monthly_deliveries_by_delivery_mode(monthly_table)

  table_path <- file.path(
    tables_dir,
    "monthly_completed_deliveries_by_delivery_mode.csv"
  )
  segment_path <- file.path(
    tables_dir,
    "monthly_completed_deliveries_bar_segments.csv"
  )
  figure_path <- file.path(getwd(),
    figures_dir,
    "monthly_completed_deliveries_by_delivery_mode.png"
  )
  ccny_only_figure_path <- file.path(
    figures_dir,
    "monthly_completed_deliveries_ccny_only.png"
  )
  notes_path <- file.path(
    docs_dir,
    "monthly_completed_deliveries_by_delivery_mode_notes.md"
  )

  write.csv(monthly_table, table_path, row.names = FALSE, na = "")
  write.csv(monthly_segments, segment_path, row.names = FALSE, na = "")
  
  build_monthly_deliveries_by_delivery_mode_figure(
    monthly_table,
    figure_path
  )
  build_monthly_ccny_only_figure(
    monthly_table,
    ccny_only_figure_path
  )
  notes <- build_monthly_deliveries_by_delivery_mode_notes(
    monthly_table,
    summary
  )
  writeLines(notes, notes_path)
  writeLines(
    c(
      "# Monthly Completed Deliveries By Delivery Mode",
      "",
      paste(
        "This folder contains the publication-facing monthly table and grouped",
        "bar chart for central-seven CCNY and the nested Level 3 home-delivery",
        "populations."
      ),
      "",
      "- The CCNY bar uses the central-seven reference population.",
      paste(
        "- The complete home bar is the full Oslo/pilot Level 3 population;",
        "its lower segment is the central 7 / 3 km Level 3 route subset."
      ),
      paste(
        "- The upper home segment is the arithmetic remainder of the full",
        "home population after removing that nested central-route subset."
      ),
      "- Counts are verified completed-delivery positions, not unique commercial OrderIds.",
      paste(
        "- Observed selected route dates run from 13 October 2025 to 2 May 2026",
        "for CCNY and from 1 October 2025 to 30 April 2026 for home delivery."
      ),
      "- May 2026 is partial and contains only two selected CCNY routes dated 2 May.",
      paste(
        "- The CCNY-only figure is a simpler October 2025-April 2026 view;",
        "it excludes the partial May observations."
      ),
      "",
      "See the notes file for scope definitions and interpretation guardrails."
    ),
    file.path(output_dir, "README.md")
  )

  list(
    claim_family = "monthly_deliveries_by_delivery_mode",
    purpose = paste(
      "Describe verified completed-delivery positions by calendar month for",
      "central-seven CCNY and nested central/full Level 3 home populations."
    ),
    monthly_table = monthly_table,
    monthly_segments = monthly_segments,
    summary = summary,
    table_path = table_path,
    segment_path = segment_path,
    figure_path = figure_path,
    ccny_only_figure_path = ccny_only_figure_path,
    notes = notes,
    notes_path = notes_path,
    output_dir = output_dir
  )
}

# -----------------------------------------------------------------------------
# Data loading and validation
# -----------------------------------------------------------------------------

#' Load the canonical Level 3 route dataset
#'
#' Uses an in-memory modeling result when available; otherwise reads the
#' generated route-level CSV. This makes the function work both inside the full
#' pipeline and as a standalone RStudio rerun for figure editing.
#'
#' @param modeling_results Optional in-memory output from run_modeling().
#' @param config Project configuration returned by codezero_config().
#'
#' @return A route-level data frame containing the Level 3 analysis groups.
load_monthly_deliveries_level3_route_dataset <- function(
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

#' Validate the route data used by the monthly chart
#'
#' Checks required columns, dates, positive integer delivery counts, unique
#' route-record identifiers, and the key nesting assumption behind the stacked
#' home bar. Every central home route must also occur in the full home group
#' with the same date and completed-delivery count.
#'
#' @param route_dataset Canonical Level 3 route-level data frame.
#'
#' @return The three selected analysis groups with parsed dates and numeric
#'   delivery counts.
validate_monthly_delivery_route_dataset <- function(route_dataset) {
  required <- c(
    "analysis_group_id", "analysis_group_label", "delivery_mode",
    "evidence_level", "route_record_id", "route_key", "route_date",
    "analysis_delivery_count"
  )
  missing_fields <- setdiff(required, names(route_dataset))
  if (length(missing_fields) > 0) {
    stop(
      "Monthly delivery analysis is missing fields: ",
      paste(missing_fields, collapse = ", "),
      call. = FALSE
    )
  }

  selected_groups <- c(
    "ccny_central7_reference",
    "home_central7_3km_l3",
    "home_full_oslo_pilot_l3"
  )
  selected <- route_dataset[
    route_dataset$analysis_group_id %in% selected_groups,
    ,
    drop = FALSE
  ]
  if (!setequal(unique(selected$analysis_group_id), selected_groups)) {
    stop(
      paste(
        "Monthly delivery analysis requires central-seven CCNY, central 7 / 3 km",
        "home, and full Oslo/pilot home Level 3 groups."
      ),
      call. = FALSE
    )
  }
  if (anyDuplicated(selected$route_record_id)) {
    stop("Monthly delivery analysis requires unique route_record_id values.", call. = FALSE)
  }

  selected$route_date_parsed <- as.Date(selected$route_date)
  if (any(is.na(selected$route_date_parsed))) {
    stop("Monthly delivery analysis found missing or invalid route dates.", call. = FALSE)
  }
  selected$analysis_delivery_count <- suppressWarnings(as.numeric(
    selected$analysis_delivery_count
  ))
  count_is_valid <- is.finite(selected$analysis_delivery_count) &
    selected$analysis_delivery_count > 0 &
    abs(selected$analysis_delivery_count - round(selected$analysis_delivery_count)) < 1e-8
  if (!all(count_is_valid)) {
    stop(
      "Monthly delivery analysis requires positive integer completed-delivery counts.",
      call. = FALSE
    )
  }

  full_home <- selected[
    selected$analysis_group_id == "home_full_oslo_pilot_l3",
    ,
    drop = FALSE
  ]
  central_home <- selected[
    selected$analysis_group_id == "home_central7_3km_l3",
    ,
    drop = FALSE
  ]
  full_match <- match(central_home$route_key, full_home$route_key)
  if (any(is.na(full_match))) {
    stop(
      "Central home Level 3 routes must be nested within the full home population.",
      call. = FALSE
    )
  }
  matched_full <- full_home[full_match, , drop = FALSE]
  if (any(central_home$route_date_parsed != matched_full$route_date_parsed) ||
      any(central_home$analysis_delivery_count != matched_full$analysis_delivery_count)) {
    stop(
      paste(
        "Central and full home Level 3 copies must agree on route date and",
        "completed-delivery count before the monthly stack is calculated."
      ),
      call. = FALSE
    )
  }

  selected
}

# -----------------------------------------------------------------------------
# Monthly calculations
# -----------------------------------------------------------------------------

#' Build one auditable row per calendar month
#'
#' Aggregates central-seven CCNY, full Oslo/pilot home delivery, and the nested
#' central 7 / 3 km home route subset. The upper home-bar segment is calculated
#' as full home minus the nested central subset.
#'
#' @param route_dataset Canonical Level 3 route-level data frame.
#'
#' @return A wide monthly table containing delivery counts, route counts,
#'   coverage flags, observed date ranges, and interpretation metadata.
build_monthly_deliveries_by_delivery_mode <- function(route_dataset) {
  selected <- validate_monthly_delivery_route_dataset(route_dataset)
  selected$month_start <- as.Date(format(selected$route_date_parsed, "%Y-%m-01"))

  aggregate_group <- function(group_id, prefix) {
    rows <- selected[selected$analysis_group_id == group_id, , drop = FALSE] |>
      dplyr::group_by(month_start) |>
      dplyr::summarise(
        completed_deliveries = sum(analysis_delivery_count),
        route_count = dplyr::n_distinct(route_record_id),
        first_route_date = min(route_date_parsed),
        last_route_date = max(route_date_parsed),
        .groups = "drop"
      )
    names(rows)[-1] <- paste0(prefix, names(rows)[-1])
    rows
  }

  months <- seq(
    min(selected$month_start),
    max(selected$month_start),
    by = "month"
  )
  out <- data.frame(month_start = months)
  out <- dplyr::left_join(
    out,
    aggregate_group("ccny_central7_reference", "ccny_central7_"),
    by = "month_start"
  )
  out <- dplyr::left_join(
    out,
    aggregate_group("home_full_oslo_pilot_l3", "home_full_oslo_"),
    by = "month_start"
  )
  out <- dplyr::left_join(
    out,
    aggregate_group("home_central7_3km_l3", "home_central7_3km_"),
    by = "month_start"
  )

  out$analysis_month <- format(out$month_start, "%Y-%m")
  out$month_end <- seq(out$month_start[1L], by = "month", length.out = nrow(out) + 1L)[-1L] - 1
  out$ccny_central7_observed <- !is.na(out$ccny_central7_completed_deliveries)
  out$home_full_oslo_observed <- !is.na(out$home_full_oslo_completed_deliveries)
  out$home_central7_3km_observed <- !is.na(out$home_central7_3km_completed_deliveries)

  central_for_remainder <- ifelse(
    out$home_full_oslo_observed & !out$home_central7_3km_observed,
    0,
    out$home_central7_3km_completed_deliveries
  )
  out$home_full_remainder_completed_deliveries <-
    out$home_full_oslo_completed_deliveries - central_for_remainder
  out$home_full_remainder_route_count <-
    out$home_full_oslo_route_count - ifelse(
      out$home_full_oslo_observed & !out$home_central7_3km_observed,
      0,
      out$home_central7_3km_route_count
    )
  if (any(out$home_full_remainder_completed_deliveries < 0, na.rm = TRUE) ||
      any(out$home_full_remainder_route_count < 0, na.rm = TRUE)) {
    stop(
      "Central home counts cannot exceed the full home Level 3 counts.",
      call. = FALSE
    )
  }

  out$count_definition <- paste(
    "verified completed-delivery positions used as N in the current",
    "operational Level 3 analysis"
  )
  out$home_stack_definition <- paste(
    "full Oslo/pilot home Level 3 total split into the central 7 / 3 km",
    "all-visible-stops-inside route subset and the arithmetic remainder"
  )
  out$missing_month_treatment <- paste(
    "missing means no selected route observed for the group-month;",
    "not imputed as zero service"
  )
  selected_data_end <- max(selected$route_date_parsed)
  trailing_month_is_partial <- selected_data_end < max(out$month_end)
  out$period_note <- paste(
    "calendar month; observed route-date coverage varies by selected population;",
    "see group-specific first and last route dates"
  )
  if (trailing_month_is_partial) {
    out$period_note[out$month_start == max(out$month_start)] <- paste0(
      "partial trailing calendar month; selected data end ",
      format(selected_data_end, "%Y-%m-%d")
    )
  }

  integer_columns <- c(
    "ccny_central7_completed_deliveries", "ccny_central7_route_count",
    "home_full_oslo_completed_deliveries", "home_full_oslo_route_count",
    "home_central7_3km_completed_deliveries", "home_central7_3km_route_count",
    "home_full_remainder_completed_deliveries", "home_full_remainder_route_count"
  )
  for (field in integer_columns) out[[field]] <- as.integer(out[[field]])

  out |>
    dplyr::select(
      analysis_month,
      month_start,
      month_end,
      ccny_central7_completed_deliveries,
      ccny_central7_route_count,
      ccny_central7_observed,
      home_central7_3km_completed_deliveries,
      home_central7_3km_route_count,
      home_central7_3km_observed,
      home_full_remainder_completed_deliveries,
      home_full_remainder_route_count,
      home_full_oslo_completed_deliveries,
      home_full_oslo_route_count,
      home_full_oslo_observed,
      ccny_central7_first_route_date,
      ccny_central7_last_route_date,
      home_full_oslo_first_route_date,
      home_full_oslo_last_route_date,
      home_central7_3km_first_route_date,
      home_central7_3km_last_route_date,
      count_definition,
      home_stack_definition,
      missing_month_treatment,
      period_note
    )
}

#' Reshape monthly counts into the three plotted bar segments
#'
#' @param monthly_table Output from build_monthly_deliveries_by_delivery_mode().
#'
#' @return A long data frame with one row per month and visual segment.
build_monthly_delivery_bar_segments <- function(monthly_table) {
  bind_segment <- function(mode, segment, count, observed) {
    data.frame(
      analysis_month = monthly_table$analysis_month,
      month_start = monthly_table$month_start,
      delivery_mode = mode,
      segment = segment,
      completed_deliveries = as.integer(count),
      observed_in_selected_scope = observed,
      stringsAsFactors = FALSE
    )
  }

  dplyr::bind_rows(
    bind_segment(
      "CCNY",
      "CCNY: central seven pickup points",
      monthly_table$ccny_central7_completed_deliveries,
      monthly_table$ccny_central7_observed
    ),
    bind_segment(
      "Home delivery",
      "Home: central 7 / 3 km route subset",
      monthly_table$home_central7_3km_completed_deliveries,
      monthly_table$home_central7_3km_observed
    ),
    bind_segment(
      "Home delivery",
      "Home: remainder of full Oslo/pilot Level 3",
      monthly_table$home_full_remainder_completed_deliveries,
      monthly_table$home_full_oslo_observed
    )
  ) |>
    dplyr::arrange(month_start, delivery_mode, segment)
}

#' Summarize full-period delivery totals for the plotted populations
#'
#' @param monthly_table Output from build_monthly_deliveries_by_delivery_mode().
#'
#' @return A compact data frame of completed-delivery totals and observed months.
summarize_monthly_deliveries_by_delivery_mode <- function(monthly_table) {
  data.frame(
    population = c(
      "CCNY: central seven pickup points",
      "Home: central 7 / 3 km route subset",
      "Home: remainder of full Oslo/pilot Level 3",
      "Home: full Oslo/pilot Level 3 total"
    ),
    completed_deliveries = c(
      sum(monthly_table$ccny_central7_completed_deliveries, na.rm = TRUE),
      sum(monthly_table$home_central7_3km_completed_deliveries, na.rm = TRUE),
      sum(monthly_table$home_full_remainder_completed_deliveries, na.rm = TRUE),
      sum(monthly_table$home_full_oslo_completed_deliveries, na.rm = TRUE)
    ),
    observed_calendar_months = c(
      sum(monthly_table$ccny_central7_observed),
      sum(monthly_table$home_central7_3km_observed),
      sum(monthly_table$home_full_oslo_observed),
      sum(monthly_table$home_full_oslo_observed)
    ),
    stringsAsFactors = FALSE
  )
}

# -----------------------------------------------------------------------------
# Figure construction
# -----------------------------------------------------------------------------

#' Create and save the grouped monthly bar chart
#'
#' Draws one CCNY bar and one home-delivery bar per month. The home total is
#' drawn first in yellow, then the nested central subset is overlaid from zero
#' in red. This produces a stacked appearance while keeping the complete home
#' total explicit and easy to label.
#'
#' Most visual edits belong in this function: colors, titles, labels, bar width,
#' theme settings, and output dimensions.
#'
#' @param monthly_table Output from build_monthly_deliveries_by_delivery_mode().
#' @param figure_path Destination path for the PNG figure.
#'
#' @return The figure path invisibly. The main effect is writing the PNG file.
build_monthly_deliveries_by_delivery_mode_figure <- function(
    monthly_table,
    figure_path) {
  month_index <- seq_len(nrow(monthly_table))
  bar_width <- 0.36
  ccny_x <- month_index - 0.21
  home_x <- month_index + 0.21

  # The first layer draws the complete height of each bar. For home delivery,
  # this is the full Oslo/pilot Level 3 total shown in yellow.
  totals <- dplyr::bind_rows(
    data.frame(
      x = ccny_x,
      completed_deliveries = monthly_table$ccny_central7_completed_deliveries,
      fill_group = "CCNY: central seven pickup points",
      stringsAsFactors = FALSE
    ),
    data.frame(
      x = home_x,
      completed_deliveries = monthly_table$home_full_oslo_completed_deliveries,
      fill_group = "Home: remainder of full Oslo/pilot Level 3",
      stringsAsFactors = FALSE
    )
  )
  # Overlay the nested central-home count from zero. The visible yellow area is
  # therefore the exact full-minus-central remainder.
  central_overlay <- data.frame(
    x = home_x,
    completed_deliveries = monthly_table$home_central7_3km_completed_deliveries,
    fill_group = "Home: central 7 / 3 km route subset",
    stringsAsFactors = FALSE
  )
  totals <- totals[is.finite(totals$completed_deliveries), , drop = FALSE]
  central_overlay <- central_overlay[
    is.finite(central_overlay$completed_deliveries),
    ,
    drop = FALSE
  ]
  total_labels <- totals
  central_labels <- central_overlay

  valid_dates <- function(x) as.Date(x[!is.na(x)])
  ccny_dates <- c(
    valid_dates(monthly_table$ccny_central7_first_route_date),
    valid_dates(monthly_table$ccny_central7_last_route_date)
  )
  home_dates <- c(
    valid_dates(monthly_table$home_full_oslo_first_route_date),
    valid_dates(monthly_table$home_full_oslo_last_route_date)
  )
  coverage_caption <- sprintf(
    paste(
      "Observed selected route dates: CCNY %s to %s; home delivery %s to %s.",
      "May 2026 is partial and has no selected home route."
    ),
    format(min(ccny_dates), "%d %b %Y"),
    format(max(ccny_dates), "%d %b %Y"),
    format(min(home_dates), "%d %b %Y"),
    format(max(home_dates), "%d %b %Y")
  )

  month_number <- as.integer(format(monthly_table$month_start, "%m"))
  year_number <- format(monthly_table$month_start, "%Y")
  month_names <- c(
    "Jan", "Feb", "Mar", "Apr", "May", "Jun",
    "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"
  )
  axis_labels <- paste0(month_names[month_number], "\n", year_number)

  plot <- ggplot2::ggplot() +
    ggplot2::geom_col(
      data = totals,
      ggplot2::aes(x = x, y = completed_deliveries, fill = fill_group),
      width = bar_width,
      color = "white",
      linewidth = 0.25
    ) +
    ggplot2::geom_col(
      data = central_overlay,
      ggplot2::aes(x = x, y = completed_deliveries, fill = fill_group),
      width = bar_width,
      color = "white",
      linewidth = 0.25
    ) +
    ggplot2::geom_text(
      data = central_labels,
      ggplot2::aes(
        x = x,
        y = completed_deliveries / 2,
        label = completed_deliveries
      ),
      color = "white",
      fontface = "bold",
      size = 2.8
    ) +
    ggplot2::geom_text(
      data = total_labels,
      ggplot2::aes(x = x, y = completed_deliveries, label = completed_deliveries),
      vjust = -0.35,
      size = 3.2,
      color = "#303030"
    ) +
    ggplot2::scale_fill_manual(
      values = c(
        "CCNY: central seven pickup points" = "#0058A3",
        "Home: central 7 / 3 km route subset" = "#C44E52",
        "Home: remainder of full Oslo/pilot Level 3" = "#F2C14E"
      ),
      breaks = c(
        "CCNY: central seven pickup points",
        "Home: central 7 / 3 km route subset",
        "Home: remainder of full Oslo/pilot Level 3"
      )
    ) +
    ggplot2::scale_x_continuous(
      breaks = month_index,
      labels = axis_labels,
      expand = ggplot2::expansion(mult = c(0.02, 0.03))
    ) +
    ggplot2::scale_y_continuous(
      limits = c(0, NA),
      expand = ggplot2::expansion(mult = c(0, 0.08)),
      labels = function(x) format(x, big.mark = ",", scientific = FALSE, trim = TRUE)
    ) +
    ggplot2::labs(
      # title = "Monthly completed deliveries by delivery mode",
      # subtitle = paste(
      #  "Central-seven CCNY beside full Oslo/pilot Level 3 home delivery;",
      #  "the home bar highlights the central 7 / 3 km route subset"
      # ),
      x = NULL,
      y = "Number of deliveries",
      fill = NULL,
      # caption = paste0(
      #  "Counts are the operational Level 3 delivery denominator, not unique commercial OrderIds.\n",
      #  coverage_caption
      # )
    ) +
    ggplot2::theme_minimal(base_size = 12) +
    ggplot2::theme(
      plot.title = ggplot2::element_text(face = "bold", size = 15),
      plot.subtitle = ggplot2::element_text(size = 10.5),
      legend.position = "top",
      legend.text = ggplot2::element_text(size = 9),
      panel.grid.major.x = ggplot2::element_blank(),
      panel.grid.minor = ggplot2::element_blank(),
      axis.text.x = ggplot2::element_text(size = 10),
      plot.caption = ggplot2::element_text(hjust = 0, size = 8.5)
    )

  ggplot2::ggsave(
    filename = figure_path,
    plot = plot,
    width = 11,
    height = 6.8,
    dpi = 220
  )
  invisible(figure_path)
}

#' Prepare the data for the simpler CCNY-only chart
#'
#' Keeps observed central-seven CCNY months from the beginning of the pilot
#' through April 2026. May is excluded because it contains only a partial month
#' of selected CCNY observations.
#'
#' @param monthly_table Output from build_monthly_deliveries_by_delivery_mode().
#' @param final_month Last month to include, written as `YYYY-MM`.
#'
#' @return A data frame with one row and one CCNY delivery count per month.
build_monthly_ccny_only_plot_data <- function(
    monthly_table,
    final_month = "2026-04") {
  required <- c(
    "analysis_month", "month_start",
    "ccny_central7_completed_deliveries", "ccny_central7_observed"
  )
  missing <- setdiff(required, names(monthly_table))
  if (length(missing) > 0L) {
    stop(
      "CCNY-only figure data are missing required columns: ",
      paste(missing, collapse = ", "),
      call. = FALSE
    )
  }

  keep <- monthly_table$ccny_central7_observed &
    monthly_table$analysis_month <= final_month
  plot_data <- monthly_table[
    keep,
    c("analysis_month", "month_start", "ccny_central7_completed_deliveries"),
    drop = FALSE
  ]
  names(plot_data)[names(plot_data) == "ccny_central7_completed_deliveries"] <-
    "completed_deliveries"
  plot_data$month_start <- as.Date(plot_data$month_start)
  plot_data <- plot_data[order(plot_data$month_start), , drop = FALSE]
  rownames(plot_data) <- NULL

  if (nrow(plot_data) == 0L) {
    stop("No observed CCNY months are available for the simpler figure.", call. = FALSE)
  }
  plot_data
}

#' Create and save the simpler CCNY-only monthly bar chart
#'
#' The figure has one blue bar per month, excludes the partial May observations,
#' and intentionally contains no title, subtitle, caption, legend, or bar labels.
#' Only the axis labels and tick values are shown.
#'
#' @param monthly_table Output from build_monthly_deliveries_by_delivery_mode().
#' @param figure_path Destination path for the PNG figure.
#' @param final_month Last month to include, written as `YYYY-MM`.
#'
#' @return The figure path invisibly. The main effect is writing the PNG file.
build_monthly_ccny_only_figure <- function(
    monthly_table,
    figure_path,
    final_month = "2026-04") {
  plot_data <- build_monthly_ccny_only_plot_data(
    monthly_table,
    final_month = final_month
  )

  month_number <- as.integer(format(plot_data$month_start, "%m"))
  year_number <- format(plot_data$month_start, "%Y")
  month_names <- c(
    "Jan", "Feb", "Mar", "Apr", "May", "Jun",
    "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"
  )
  axis_labels <- paste0(month_names[month_number], "\n", year_number)

  plot <- ggplot2::ggplot(
    plot_data,
    ggplot2::aes(x = month_start, y = completed_deliveries)
  ) +
    ggplot2::geom_col(
      fill = "#0058A3",
      width = 20
    ) +
    ggplot2::scale_x_date(
      breaks = plot_data$month_start,
      labels = axis_labels,
      expand = ggplot2::expansion(mult = c(0.03, 0.03))
    ) +
    ggplot2::scale_y_continuous(
      limits = c(0, NA),
      expand = ggplot2::expansion(mult = c(0, 0.04)),
      labels = function(x) format(x, big.mark = ",", scientific = FALSE, trim = TRUE)
    ) +
    ggplot2::labs(
      x = NULL,
      y = "Number of deliveries"
    ) +
    ggplot2::theme_minimal(base_size = 12) +
    ggplot2::theme(
      legend.position = "none",
      panel.grid.major.x = ggplot2::element_blank(),
      panel.grid.minor = ggplot2::element_blank(),
      axis.text.x = ggplot2::element_text(size = 10)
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

# -----------------------------------------------------------------------------
# Human-readable output notes
# -----------------------------------------------------------------------------

#' Build the documentation saved beside the monthly table and figure
#'
#' @param monthly_table Output from build_monthly_deliveries_by_delivery_mode().
#' @param summary Output from summarize_monthly_deliveries_by_delivery_mode().
#'
#' @return A character vector suitable for writeLines().
build_monthly_deliveries_by_delivery_mode_notes <- function(
    monthly_table,
    summary) {
  value_for <- function(population) {
    row <- summary[summary$population == population, , drop = FALSE]
    if (nrow(row) != 1L) stop("Expected one summary row for ", population, call. = FALSE)
    row$completed_deliveries[[1L]]
  }
  date_range <- function(first_dates, last_dates) {
    dates <- as.Date(c(first_dates, last_dates))
    dates <- dates[!is.na(dates)]
    paste(
      format(min(dates), "%d %B %Y"),
      "through",
      format(max(dates), "%d %B %Y")
    )
  }
  ccny_date_range <- date_range(
    monthly_table$ccny_central7_first_route_date,
    monthly_table$ccny_central7_last_route_date
  )
  home_date_range <- date_range(
    monthly_table$home_full_oslo_first_route_date,
    monthly_table$home_full_oslo_last_route_date
  )

  c(
    "# Monthly Completed Deliveries By Delivery Mode",
    "",
    "## Figure Design",
    "",
    paste(
      "Each calendar month has two adjacent bars. The blue bar is central-seven",
      "CCNY. The complete home-delivery bar is the full Oslo/pilot Level 3 total;",
      "the red lower segment is the central 7 / 3 km Level 3 route subset and",
      "the yellow upper segment is the arithmetic remainder."
    ),
    "",
    "## Count And Population Definitions",
    "",
    paste(
      "A delivery is one verified completed-delivery position used as N in the",
      "current operational Level 3 analysis. It is an operational order proxy,",
      "not a count of unique commercial OrderIds."
    ),
    "",
    sprintf(
      "- Central-seven CCNY: %d completed deliveries.",
      value_for("CCNY: central seven pickup points")
    ),
    sprintf(
      "- Full Oslo/pilot home Level 3: %d completed deliveries.",
      value_for("Home: full Oslo/pilot Level 3 total")
    ),
    sprintf(
      "- Central 7 / 3 km home Level 3 route subset: %d completed deliveries.",
      value_for("Home: central 7 / 3 km route subset")
    ),
    sprintf(
      "- Arithmetic remainder of the full home population: %d completed deliveries.",
      value_for("Home: remainder of full Oslo/pilot Level 3")
    ),
    "",
    paste(
      "The 48 central home routes are exact members of the 487-route full home",
      "population and reconcile on route key, date, and delivery count before",
      "subtraction. The central definition is route-based: all visible geocodable",
      "delivery stops on the selected route are inside the seven-circle area. The",
      "remainder must not be described as a count of individually verified stops",
      "outside the area, because mixed-geography routes can remain in it."
    ),
    "",
    "## Calendar Coverage",
    "",
    paste(
      "Calendar months run from October 2025 through May 2026. Observed selected",
      "route dates cover", ccny_date_range, "for CCNY and", home_date_range,
      "for home delivery. May is partial: the selected data contain two",
      "central-seven CCNY routes dated 2 May and no selected home route in that",
      "month. Missing selected group-months are left missing rather than",
      "interpreted as zero service."
    ),
    "",
    "## Interpretation Guardrails",
    "",
    paste(
      "The chart describes selected Level 3 analytical populations. It is not",
      "a count of all commercial demand, a mode-share estimate, a balanced panel,",
      "or causal evidence. Home delivery is subject to the strict continuous",
      "Pickup-to-Return record rule; CCNY has no directly analogous completeness",
      "screen. The CCNY bar covers the seven central sites, not the historical",
      "all-ten-site pilot population."
    ),
    "",
    "## Outputs",
    "",
    "- `tables/monthly_completed_deliveries_by_delivery_mode.csv`",
    "- `tables/monthly_completed_deliveries_bar_segments.csv`",
    "- `figures/monthly_completed_deliveries_by_delivery_mode.png`",
    "- `figures/monthly_completed_deliveries_ccny_only.png` (October-April only)"
  )
}
