run_customer_car_break_even <- function(
    modeling_results = NULL,
    store_zone_access = NULL,
    config = codezero_config()) {
  output_dir <- file.path(
    codezero_output_stage_dir(config, "decision_outputs"),
    "customer_car_break_even"
  )
  tables_dir <- file.path(output_dir, "tables")
  figures_dir <- file.path(output_dir, "figures")
  docs_dir <- file.path(output_dir, "docs")
  for (directory in c(output_dir, tables_dir, figures_dir, docs_dir)) {
    dir.create(directory, recursive = TRUE, showWarnings = FALSE)
  }

  level3_comparison <- load_customer_car_break_even_level3_comparison(
    modeling_results = modeling_results,
    config = config
  )
  primary_inputs <- validate_customer_car_break_even_inputs(level3_comparison)
  scenario_table <- build_customer_car_break_even_scenarios(primary_inputs)
  central_summary <- summarize_customer_car_break_even(
    scenario_table,
    primary_inputs,
    "central7_3km_l3"
  )
  supporting_summary <- summarize_customer_car_break_even(
    scenario_table,
    primary_inputs,
    "central7_ccny_vs_full_oslo_home_l3"
  )
  historical_summary <- summarize_customer_car_break_even(
    scenario_table,
    primary_inputs,
    "full_oslo_pilot_l3"
  )
  zone_comparison <- load_customer_car_break_even_zone_comparison(
    store_zone_access = store_zone_access,
    config = config
  )
  zone_sensitivity <- build_customer_car_break_even_zone_sensitivity(
    central_summary,
    zone_comparison
  )

  table_path <- file.path(
    tables_dir,
    "customer_car_break_even_scenarios.csv"
  )
  zone_table_path <- file.path(
    tables_dir,
    "customer_car_break_even_in_zone_sensitivity.csv"
  )
  figure_path <- file.path(
    figures_dir,
    "customer_car_break_even_central7.png"
  )
  notes_path <- file.path(
    docs_dir,
    "customer_car_break_even_notes.md"
  )
  write.csv(scenario_table, table_path, row.names = FALSE, na = "")
  write.csv(zone_sensitivity, zone_table_path, row.names = FALSE, na = "")
  build_customer_car_break_even_figure(
    primary_inputs,
    scenario_table,
    figure_path
  )
  writeLines(
    build_customer_car_break_even_notes(
      central_summary,
      supporting_summary,
      historical_summary,
      scenario_table,
      zone_sensitivity
    ),
    notes_path
  )
  writeLines(
    c(
      "# Customer-Car Break-Even Analysis",
      "",
      paste(
        "This folder contains the formal vehicle-kilometre break-even calculation",
        "for customer driving to central-seven CCNY pickup points."
      ),
      "",
      "- `tables/customer_car_break_even_scenarios.csv` gives exact thresholds for alternative average marginal customer-car distances.",
      "- `tables/customer_car_break_even_in_zone_sensitivity.csv` gives a bounded fixed-gate sensitivity for the unknown share of customer car travel occurring inside the analytical seven-circle zone.",
      "- `figures/customer_car_break_even_central7.png` shows how total CCNY vehicle-km changes as the share of car-using orders increases.",
      "- `docs/customer_car_break_even_notes.md` records formulas, findings, interpretation, and guardrails.",
      "",
      paste(
        "The primary comparison is observed central-seven CCNY route km per delivery",
        "versus central 3 km home-delivery Level 3 route km per delivery. The full",
        "Oslo/pilot home comparison is included only as a geographically unmatched",
        "supporting benchmark."
      ),
      "",
      paste(
        "This is exploratory vehicle-km arithmetic. It is not an emissions result,",
        "a congestion model, a causal estimate, or a final net-impact assessment."
      )
    ),
    file.path(output_dir, "README.md")
  )

  list(
    claim_family = "customer_car_break_even",
    purpose = paste(
      "Estimate how much marginal customer car travel can be added before",
      "CCNY reaches the observed home-delivery route-km benchmark."
    ),
    scenario_table = scenario_table,
    zone_sensitivity = zone_sensitivity,
    central_summary = central_summary,
    supporting_summary = supporting_summary,
    historical_summary = historical_summary,
    table_path = table_path,
    zone_table_path = zone_table_path,
    figure_path = figure_path,
    notes_path = notes_path,
    output_dir = output_dir
  )
}

load_customer_car_break_even_zone_comparison <- function(
    store_zone_access = NULL,
    config = codezero_config()) {
  if (!is.null(store_zone_access) && !is.null(store_zone_access$comparison)) {
    return(store_zone_access$comparison)
  }
  path <- file.path(
    codezero_output_stage_dir(config, "sensitivity_validation"),
    "store_zone_access",
    "tables",
    "store_zone_access_comparison.csv"
  )
  if (!file.exists(path)) {
    stop("Missing fixed-gate store-zone comparison: ", path, call. = FALSE)
  }
  read.csv(path, stringsAsFactors = FALSE, check.names = FALSE)
}

load_customer_car_break_even_level3_comparison <- function(
    modeling_results = NULL,
    config = codezero_config()) {
  if (!is.null(modeling_results) &&
      !is.null(modeling_results$customer_current_footprint) &&
      !is.null(modeling_results$customer_current_footprint$level3_comparison) &&
      !is.null(modeling_results$home_delivery_stop_number_sensitivity) &&
      !is.null(modeling_results$home_delivery_stop_number_sensitivity$level3_p3_reporting_summary)) {
    return(build_customer_car_break_even_level3_comparison(
      modeling_results$customer_current_footprint$level3_comparison,
      modeling_results$home_delivery_stop_number_sensitivity$level3_p3_reporting_summary
    ))
  }

  current_path <- file.path(
    codezero_output_stage_dir(config, "exploratory_analysis"),
    "customer_behavior",
    "current_footprint_v2",
    "tables",
    "customer_current_footprint_level3_comparison.csv"
  )
  reporting_path <- file.path(
    codezero_output_stage_dir(config, "statistical_analysis"),
    "home_delivery_stop_number_sensitivity",
    "tables",
    "level3_p3_reporting_summary.csv"
  )
  if (!file.exists(current_path)) {
    stop(
      "Missing current-footprint Level 3 comparison: ",
      current_path,
      call. = FALSE
    )
  }
  if (!file.exists(reporting_path)) {
    stop(
      "Missing canonical Level 3 reporting summary: ",
      reporting_path,
      call. = FALSE
    )
  }
  build_customer_car_break_even_level3_comparison(
    read.csv(current_path, stringsAsFactors = FALSE, check.names = FALSE),
    read.csv(reporting_path, stringsAsFactors = FALSE, check.names = FALSE)
  )
}

build_customer_car_break_even_level3_comparison <- function(
    current_footprint_comparison,
    level3_reporting_summary) {
  current_primary <- current_footprint_comparison[
    current_footprint_comparison$scenario_id == "primary",
    ,
    drop = FALSE
  ]
  central <- current_primary[
    current_primary$model_scope_id == "central7_3km_l3",
    ,
    drop = FALSE
  ]
  historical <- current_primary[
    current_primary$model_scope_id == "full_oslo_pilot_l3",
    ,
    drop = FALSE
  ]
  supporting_reporting <- level3_reporting_summary[
    level3_reporting_summary$model_scope_id ==
      "central7_ccny_vs_full_oslo_home_l3",
    ,
    drop = FALSE
  ]
  if (nrow(central) != 1L ||
      nrow(historical) != 1L ||
      nrow(supporting_reporting) != 1L) {
    stop(
      paste(
        "Break-even input construction requires one central current-footprint row,",
        "one historical all-site row, and one central-seven versus full-Oslo",
        "canonical reporting row."
      ),
      call. = FALSE
    )
  }

  supporting <- central
  supporting$model_scope_id <- supporting_reporting$model_scope_id
  supporting$model_scope_label <- supporting_reporting$model_scope_label
  supporting$observed_ccny_km_per_delivery <-
    supporting_reporting$observed_ccny_km_per_delivery
  supporting$observed_home_km_per_delivery <-
    supporting_reporting$observed_home_km_per_delivery
  supporting$current_ccny_footprint_km_per_delivery <-
    supporting$observed_ccny_km_per_delivery +
    supporting$marginal_customer_car_km_per_order

  dplyr::bind_rows(central, supporting, historical)
}

validate_customer_car_break_even_inputs <- function(level3_comparison) {
  required <- c(
    "model_scope_id", "model_scope_label", "scenario_id",
    "n_mode_eligible", "n_any_car",
    "survey_any_car_share_pct", "marginal_customer_car_km_per_order",
    "mean_marginal_car_km_among_included_car_users",
    "observed_ccny_km_per_delivery", "observed_home_km_per_delivery",
    "current_ccny_footprint_km_per_delivery"
  )
  missing_fields <- setdiff(required, names(level3_comparison))
  if (length(missing_fields) > 0) {
    stop(
      "Customer-car break-even input is missing fields: ",
      paste(missing_fields, collapse = ", "),
      call. = FALSE
    )
  }

  scope_ids <- c(
    "central7_3km_l3",
    "central7_ccny_vs_full_oslo_home_l3",
    "full_oslo_pilot_l3"
  )
  primary <- level3_comparison[
    level3_comparison$model_scope_id %in% scope_ids &
      level3_comparison$scenario_id == "primary",
    ,
    drop = FALSE
  ]
  counts <- table(factor(primary$model_scope_id, levels = scope_ids))
  if (!all(counts == 1L)) {
    stop(
      paste(
        "Customer-car break-even analysis requires one primary row for the central",
        "comparison, the central-seven versus full-Oslo benchmark, and the historical",
        "all-site comparison."
      ),
      call. = FALSE
    )
  }

  numeric_fields <- c(
    "n_mode_eligible", "n_any_car", "survey_any_car_share_pct",
    "marginal_customer_car_km_per_order",
    "mean_marginal_car_km_among_included_car_users",
    "observed_ccny_km_per_delivery", "observed_home_km_per_delivery",
    "current_ccny_footprint_km_per_delivery"
  )
  for (field in numeric_fields) {
    primary[[field]] <- suppressWarnings(as.numeric(primary[[field]]))
  }
  if (any(!is.finite(as.matrix(primary[, numeric_fields, drop = FALSE])))) {
    stop("Customer-car break-even inputs must be finite numeric values.", call. = FALSE)
  }
  if (any(primary$n_mode_eligible <= 0) ||
      any(primary$n_any_car < 0) ||
      any(primary$n_any_car > primary$n_mode_eligible)) {
    stop("Customer-car break-even survey counts are inconsistent.", call. = FALSE)
  }
  if (any(primary$observed_home_km_per_delivery <=
          primary$observed_ccny_km_per_delivery)) {
    stop(
      "Observed home km/delivery must exceed observed CCNY km/delivery for a positive break-even headroom.",
      call. = FALSE
    )
  }

  exact_share <- primary$n_any_car / primary$n_mode_eligible
  reconstructed_addition <- exact_share *
    primary$mean_marginal_car_km_among_included_car_users
  if (any(abs(
    reconstructed_addition - primary$marginal_customer_car_km_per_order
  ) > 1e-5)) {
    stop(
      "Survey car share and mean marginal car km do not reconcile to customer car km/order.",
      call. = FALSE
    )
  }
  reconstructed_total <- primary$observed_ccny_km_per_delivery +
    primary$marginal_customer_car_km_per_order
  if (any(abs(
    reconstructed_total - primary$current_ccny_footprint_km_per_delivery
  ) > 1e-5)) {
    stop(
      "Current CCNY footprint does not reconcile to route plus customer car km.",
      call. = FALSE
    )
  }

  primary$current_car_share_fraction <- exact_share
  primary$current_car_share_pct_exact <- 100 * exact_share
  primary$customer_car_headroom_km_per_order <-
    primary$observed_home_km_per_delivery -
    primary$observed_ccny_km_per_delivery
  primary$comparison_role <- c(
    central7_3km_l3 = "primary_central_comparison",
    central7_ccny_vs_full_oslo_home_l3 =
      "supporting_geographically_unmatched_benchmark",
    full_oslo_pilot_l3 = "historical_all_site_pilot_context"
  )[primary$model_scope_id]
  primary[match(scope_ids, primary$model_scope_id), , drop = FALSE]
}

build_customer_car_break_even_scenarios <- function(primary_inputs) {
  current_distance <- unique(round(
    primary_inputs$mean_marginal_car_km_among_included_car_users,
    6
  ))
  if (length(current_distance) != 1L) {
    stop(
      "Primary Level 3 scopes must use one shared current survey trip profile.",
      call. = FALSE
    )
  }
  profiles <- data.frame(
    distance_scenario_id = c(
      "current_observed_profile", "marginal_3km", "marginal_4km",
      "marginal_6km", "marginal_8km", "marginal_10km",
      "marginal_12km", "marginal_15km", "marginal_20km"
    ),
    distance_scenario_label = c(
      sprintf("Current survey trip profile (%.3f km)", current_distance),
      "3 km marginal customer-car travel",
      "4 km marginal customer-car travel",
      "6 km marginal customer-car travel",
      "8 km marginal customer-car travel",
      "10 km marginal customer-car travel",
      "12 km marginal customer-car travel",
      "15 km marginal customer-car travel",
      "20 km marginal customer-car travel"
    ),
    scenario_role = c(
      "observed_current_profile",
      rep("what_if_distance_sensitivity", 8)
    ),
    average_marginal_car_km_per_car_using_order = c(
      current_distance, 3, 4, 6, 8, 10, 12, 15, 20
    ),
    stringsAsFactors = FALSE
  )

  input_fields <- c(
    "model_scope_id", "model_scope_label", "comparison_role",
    "n_mode_eligible", "n_any_car",
    "current_car_share_fraction", "current_car_share_pct_exact",
    "mean_marginal_car_km_among_included_car_users",
    "observed_ccny_km_per_delivery", "observed_home_km_per_delivery",
    "customer_car_headroom_km_per_order",
    "marginal_customer_car_km_per_order",
    "current_ccny_footprint_km_per_delivery"
  )
  out <- merge(
    primary_inputs[, input_fields, drop = FALSE],
    profiles,
    by = NULL,
    sort = FALSE
  )
  out$break_even_car_share_fraction <-
    out$customer_car_headroom_km_per_order /
    out$average_marginal_car_km_per_car_using_order
  out$break_even_car_share_pct <- 100 * out$break_even_car_share_fraction
  out$break_even_feasible_at_or_below_100pct <-
    out$break_even_car_share_fraction <= 1
  out$expected_car_using_orders_at_break_even <-
    out$break_even_car_share_fraction * out$n_mode_eligible
  out$minimum_whole_car_using_orders_to_reach_or_exceed_break_even <- ifelse(
    out$break_even_feasible_at_or_below_100pct,
    ceiling(out$expected_car_using_orders_at_break_even - 1e-12),
    NA_real_
  )
  out$additional_car_share_percentage_points_from_current <-
    out$break_even_car_share_pct - out$current_car_share_pct_exact
  out$ccny_total_km_per_order_at_current_share <-
    out$observed_ccny_km_per_delivery +
    out$current_car_share_fraction *
    out$average_marginal_car_km_per_car_using_order
  out$ccny_home_ratio_at_current_share <-
    out$ccny_total_km_per_order_at_current_share /
    out$observed_home_km_per_delivery
  out$status_at_current_share <- ifelse(
    out$ccny_total_km_per_order_at_current_share <
      out$observed_home_km_per_delivery,
    "below_home_vehicle_km",
    ifelse(
      out$ccny_total_km_per_order_at_current_share ==
        out$observed_home_km_per_delivery,
      "equal_to_home_vehicle_km",
      "above_home_vehicle_km"
    )
  )
  out$calculation_definition <- paste(
    "total CCNY vehicle-km/order = observed CCNY route km/delivery +",
    "car-using-order share × average marginal customer car km/car-using order"
  )
  out$interpretation_status <- paste(
    "exploratory vehicle-km break-even; not emissions, congestion, causal,",
    "or final net-impact evidence"
  )

  keep <- c(
    "model_scope_id", "model_scope_label", "comparison_role",
    "distance_scenario_id",
    "distance_scenario_label", "scenario_role", "n_mode_eligible",
    "n_any_car", "current_car_share_pct_exact",
    "average_marginal_car_km_per_car_using_order",
    "observed_ccny_km_per_delivery", "observed_home_km_per_delivery",
    "customer_car_headroom_km_per_order",
    "marginal_customer_car_km_per_order",
    "current_ccny_footprint_km_per_delivery",
    "break_even_car_share_pct",
    "break_even_feasible_at_or_below_100pct",
    "expected_car_using_orders_at_break_even",
    "minimum_whole_car_using_orders_to_reach_or_exceed_break_even",
    "additional_car_share_percentage_points_from_current",
    "ccny_total_km_per_order_at_current_share",
    "ccny_home_ratio_at_current_share", "status_at_current_share",
    "calculation_definition", "interpretation_status"
  )
  out <- out[, keep, drop = FALSE]
  scope_order <- match(
    out$model_scope_id,
    c(
      "central7_3km_l3",
      "central7_ccny_vs_full_oslo_home_l3",
      "full_oslo_pilot_l3"
    )
  )
  scenario_order <- match(
    out$distance_scenario_id,
    profiles$distance_scenario_id
  )
  out <- out[order(scope_order, scenario_order), , drop = FALSE]
  rownames(out) <- NULL
  out
}

summarize_customer_car_break_even <- function(
    scenario_table,
    primary_inputs,
    model_scope_id) {
  current <- scenario_table[
    scenario_table$model_scope_id == model_scope_id &
      scenario_table$distance_scenario_id == "current_observed_profile",
    ,
    drop = FALSE
  ]
  input <- primary_inputs[
    primary_inputs$model_scope_id == model_scope_id,
    ,
    drop = FALSE
  ]
  if (nrow(current) != 1L || nrow(input) != 1L) {
    stop("Break-even summary scope did not resolve uniquely.", call. = FALSE)
  }
  data.frame(
    model_scope_id = model_scope_id,
    comparison_role = input$comparison_role,
    n_mode_eligible = input$n_mode_eligible,
    current_car_using_orders = input$n_any_car,
    current_car_share_pct = input$current_car_share_pct_exact,
    current_average_marginal_km_per_car_using_order =
      input$mean_marginal_car_km_among_included_car_users,
    observed_ccny_route_km_per_delivery = input$observed_ccny_km_per_delivery,
    current_customer_car_km_per_order =
      input$marginal_customer_car_km_per_order,
    current_total_ccny_km_per_order =
      input$current_ccny_footprint_km_per_delivery,
    observed_home_km_per_delivery = input$observed_home_km_per_delivery,
    current_ccny_minus_home_km_per_order =
      input$current_ccny_footprint_km_per_delivery -
      input$observed_home_km_per_delivery,
    customer_car_headroom_km_per_order =
      input$customer_car_headroom_km_per_order,
    current_customer_car_addition_pct_of_headroom =
      100 * input$marginal_customer_car_km_per_order /
      input$customer_car_headroom_km_per_order,
    break_even_car_share_pct_at_current_trip_profile =
      current$break_even_car_share_pct,
    expected_car_using_orders_at_break_even =
      current$expected_car_using_orders_at_break_even,
    minimum_whole_car_using_orders_to_reach_or_exceed_break_even =
      current$minimum_whole_car_using_orders_to_reach_or_exceed_break_even,
    maximum_average_marginal_car_km_if_all_orders_use_car =
      input$customer_car_headroom_km_per_order,
    maximum_average_marginal_car_km_at_current_car_share =
      input$customer_car_headroom_km_per_order /
      input$current_car_share_fraction,
    stringsAsFactors = FALSE
  )
}

build_customer_car_break_even_zone_sensitivity <- function(
    central_summary,
    zone_comparison) {
  required <- c(
    "analysis_scope", "estimated_in_zone_ccny_km_per_delivery",
    "estimated_in_zone_home_km_per_delivery",
    "estimated_home_minus_ccny_in_zone_km_per_delivery"
  )
  missing_fields <- setdiff(required, names(zone_comparison))
  if (length(missing_fields) > 0 || nrow(zone_comparison) != 1L) {
    stop(
      "Fixed-gate in-zone break-even requires one comparison row with all required fields.",
      call. = FALSE
    )
  }
  for (field in required[-1]) {
    zone_comparison[[field]] <- suppressWarnings(as.numeric(zone_comparison[[field]]))
  }
  if (any(!is.finite(as.matrix(zone_comparison[, required[-1], drop = FALSE])))) {
    stop("Fixed-gate in-zone comparison values must be finite.", call. = FALSE)
  }
  reconstructed_headroom <-
    zone_comparison$estimated_in_zone_home_km_per_delivery -
    zone_comparison$estimated_in_zone_ccny_km_per_delivery
  if (abs(
    reconstructed_headroom -
      zone_comparison$estimated_home_minus_ccny_in_zone_km_per_delivery
  ) > 1e-6) {
    stop("Fixed-gate in-zone headroom does not reconcile.", call. = FALSE)
  }

  out <- data.frame(
    analysis_scope = zone_comparison$analysis_scope,
    comparison_role = "secondary_fixed_gate_zone_sensitivity",
    customer_car_km_inside_zone_fraction_assumption = c(1, 0.75, 0.5),
    stringsAsFactors = FALSE
  )
  out$customer_car_km_inside_zone_pct_assumption <-
    100 * out$customer_car_km_inside_zone_fraction_assumption
  out$estimated_in_zone_ccny_route_km_per_delivery <-
    zone_comparison$estimated_in_zone_ccny_km_per_delivery
  out$estimated_in_zone_home_route_km_per_delivery <-
    zone_comparison$estimated_in_zone_home_km_per_delivery
  out$estimated_in_zone_customer_car_headroom_km_per_order <-
    reconstructed_headroom
  out$current_average_marginal_customer_car_km_per_car_using_order <-
    central_summary$current_average_marginal_km_per_car_using_order
  out$assumed_in_zone_marginal_customer_car_km_per_car_using_order <-
    out$customer_car_km_inside_zone_fraction_assumption *
    central_summary$current_average_marginal_km_per_car_using_order
  out$break_even_car_share_pct <-
    100 * reconstructed_headroom /
    out$assumed_in_zone_marginal_customer_car_km_per_car_using_order
  out$break_even_feasible_at_or_below_100pct <-
    out$break_even_car_share_pct <= 100
  out$current_car_share_pct <- central_summary$current_car_share_pct
  out$current_estimated_in_zone_customer_car_km_per_order <-
    central_summary$current_car_share_pct / 100 *
    out$assumed_in_zone_marginal_customer_car_km_per_car_using_order
  out$current_estimated_total_in_zone_ccny_km_per_order <-
    zone_comparison$estimated_in_zone_ccny_km_per_delivery +
    out$current_estimated_in_zone_customer_car_km_per_order
  out$interpretation_status <- paste(
    "bounded analytical-zone sensitivity; seven-circle fixed-gate zone is not",
    "the Oslo boundary and customer routes are not observed"
  )
  out
}

build_customer_car_break_even_figure <- function(
    primary_inputs,
    scenario_table,
    figure_path) {
  central <- primary_inputs[
    primary_inputs$model_scope_id == "central7_3km_l3",
    ,
    drop = FALSE
  ]
  current_distance <- central$mean_marginal_car_km_among_included_car_users
  profiles <- data.frame(
    profile_id = c("current", "marginal_10km", "marginal_15km"),
    profile_label = c(
      sprintf("Current trip profile (%.2f km)", current_distance),
      "10 km per car-using order",
      "15 km per car-using order"
    ),
    average_marginal_km = c(current_distance, 10, 15),
    stringsAsFactors = FALSE
  )
  profiles$profile_label <- factor(
    profiles$profile_label,
    levels = profiles$profile_label
  )
  share_grid <- data.frame(car_share_pct = seq(0, 100, by = 0.5))
  plot_data <- merge(share_grid, profiles, all = TRUE, sort = FALSE)
  plot_data$total_ccny_vehicle_km_per_order <-
    central$observed_ccny_km_per_delivery +
    plot_data$car_share_pct / 100 * plot_data$average_marginal_km

  break_rows <- data.frame(
    profile_id = profiles$profile_id,
    profile_label = profiles$profile_label,
    average_marginal_km = profiles$average_marginal_km,
    car_share_pct = 100 * central$customer_car_headroom_km_per_order /
      profiles$average_marginal_km,
    total_ccny_vehicle_km_per_order = central$observed_home_km_per_delivery,
    stringsAsFactors = FALSE
  )
  break_rows$threshold_label <- sprintf("%.1f%%", break_rows$car_share_pct)
  current_point <- data.frame(
    car_share_pct = central$current_car_share_pct_exact,
    total_ccny_vehicle_km_per_order =
      central$current_ccny_footprint_km_per_delivery,
    label = sprintf(
      "Current: %.1f%% car; %.2f km/order",
      central$current_car_share_pct_exact,
      central$current_ccny_footprint_km_per_delivery
    ),
    stringsAsFactors = FALSE
  )

  colors <- c(
    "Current trip profile (5.27 km)" = "#0072B2",
    "10 km per car-using order" = "#E69F00",
    "15 km per car-using order" = "#D55E00"
  )
  names(colors)[[1]] <- as.character(profiles$profile_label[[1]])
  plot <- ggplot2::ggplot(
    plot_data,
    ggplot2::aes(
      x = car_share_pct,
      y = total_ccny_vehicle_km_per_order,
      color = profile_label
    )
  ) +
    ggplot2::geom_hline(
      yintercept = central$observed_home_km_per_delivery,
      linewidth = 0.9,
      linetype = "dashed",
      color = "#333333"
    ) +
    ggplot2::geom_line(linewidth = 1.1) +
    ggplot2::geom_point(
      data = break_rows,
      ggplot2::aes(x = car_share_pct, y = total_ccny_vehicle_km_per_order),
      size = 2.8,
      show.legend = FALSE
    ) +
    ggplot2::geom_text(
      data = break_rows,
      ggplot2::aes(
        x = car_share_pct,
        y = total_ccny_vehicle_km_per_order,
        label = threshold_label,
        color = profile_label
      ),
      vjust = -0.8,
      fontface = "bold",
      size = 3.5,
      show.legend = FALSE
    ) +
    ggplot2::geom_point(
      data = current_point,
      ggplot2::aes(x = car_share_pct, y = total_ccny_vehicle_km_per_order),
      inherit.aes = FALSE,
      shape = 21,
      fill = "white",
      color = "#0072B2",
      stroke = 1.2,
      size = 3.5
    ) +
    ggplot2::annotate(
      "text",
      x = current_point$car_share_pct + 2.5,
      y = current_point$total_ccny_vehicle_km_per_order - 0.3,
      label = current_point$label,
      hjust = 0,
      color = "#0072B2",
      size = 3.5
    ) +
    ggplot2::annotate(
      "text",
      x = 98,
      y = central$observed_home_km_per_delivery - 0.3,
      label = sprintf(
        "Home delivery benchmark: %.2f km/delivery",
        central$observed_home_km_per_delivery
      ),
      hjust = 1,
      vjust = 1,
      color = "#333333",
      size = 3.6
    ) +
    ggplot2::scale_color_manual(values = colors, drop = FALSE) +
    ggplot2::scale_x_continuous(
      breaks = seq(0, 100, by = 10),
      labels = function(x) paste0(x, "%"),
      limits = c(0, 100),
      expand = ggplot2::expansion(mult = c(0, 0.01))
    ) +
    ggplot2::scale_y_continuous(
      limits = c(0, NA),
      expand = ggplot2::expansion(mult = c(0, 0.07))
    ) +
    ggplot2::labs(
      title = "When customer car travel offsets CCNY's route-km advantage",
      subtitle = paste(
        "Central-seven CCNY versus central 3 km home Level 3; labels mark",
        "the car-share break-even for each marginal-distance profile"
      ),
      x = "Share of CCNY orders using a car",
      y = "Total vehicle-km per order",
      color = "Average marginal customer car travel",
      caption = paste(
        "Vehicle-km arithmetic only. Customer travel is marginal added distance,",
        "not necessarily the full trip. Selected samples are origin-unmatched and noncausal."
      )
    ) +
    ggplot2::theme_minimal(base_size = 12) +
    ggplot2::theme(
      plot.title = ggplot2::element_text(face = "bold", size = 15),
      plot.subtitle = ggplot2::element_text(size = 10.5),
      legend.position = "top",
      panel.grid.minor = ggplot2::element_blank(),
      plot.caption = ggplot2::element_text(hjust = 0, size = 9)
    )
  ggplot2::ggsave(
    filename = figure_path,
    plot = plot,
    width = 10.5,
    height = 6.5,
    dpi = 200
  )
  invisible(figure_path)
}

build_customer_car_break_even_notes <- function(
    central_summary,
    supporting_summary,
    historical_summary,
    scenario_table,
    zone_sensitivity) {
  central_scenarios <- scenario_table[
    scenario_table$model_scope_id == "central7_3km_l3",
    ,
    drop = FALSE
  ]
  scenario_line <- function(id) {
    row <- central_scenarios[
      central_scenarios$distance_scenario_id == id,
      ,
      drop = FALSE
    ]
    sprintf(
      "- At %.0f marginal km per car-using order, break-even is %.1f%% car use.",
      row$average_marginal_car_km_per_car_using_order,
      row$break_even_car_share_pct
    )
  }
  c(
    "# Customer-Car Break-Even: Methods And Findings",
    "",
    "## Question",
    "",
    paste(
      "How much marginal customer car travel can central-seven CCNY add before",
      "its total vehicle-km per order reaches the observed central home-delivery",
      "Level 3 route-km benchmark?"
    ),
    "",
    "## Calculation",
    "",
    "For car-use share `p` and average marginal car distance `d`:",
    "",
    "`total CCNY vehicle-km/order = observed CCNY route km/delivery + p × d`",
    "",
    "The break-even share is:",
    "",
    "`p* = (observed home km/delivery - observed CCNY route km/delivery) / d`",
    "",
    paste(
      "The customer distance is *marginal* added driving. A dedicated pickup trip",
      "can contribute its estimated car legs, while a pickup combined with another",
      "errand contributes only the estimated extra travel attributable to CCNY."
    ),
    "",
    "## Primary central result",
    "",
    sprintf(
      paste(
        "Observed central-seven CCNY route intensity is %.6f km/delivery and",
        "observed central 3 km home intensity is %.6f km/delivery. This leaves",
        "%.6f km/order of customer-car headroom."
      ),
      central_summary$observed_ccny_route_km_per_delivery,
      central_summary$observed_home_km_per_delivery,
      central_summary$customer_car_headroom_km_per_order
    ),
    "",
    sprintf(
      paste(
        "The current 122-response survey scope has %d mode-eligible responses,",
        "of which %d use a car on at least one pickup leg (%.1f%%). Their estimated",
        "mean marginal car distance is %.3f km per car-using order, giving %.6f",
        "customer car km per eligible order and %.6f total CCNY vehicle-km/order."
      ),
      central_summary$n_mode_eligible,
      central_summary$current_car_using_orders,
      central_summary$current_car_share_pct,
      central_summary$current_average_marginal_km_per_car_using_order,
      central_summary$current_customer_car_km_per_order,
      central_summary$current_total_ccny_km_per_order
    ),
    "",
    sprintf(
      paste(
        "At the current marginal-distance profile, break-even occurs at %.1f%%",
        "car use: %.1f of %d eligible orders in expectation, or at least %d whole",
        "car-using orders under this fixed-profile arithmetic. The current customer",
        "car addition uses %.1f%% of the available route-km headroom."
      ),
      central_summary$break_even_car_share_pct_at_current_trip_profile,
      central_summary$expected_car_using_orders_at_break_even,
      central_summary$n_mode_eligible,
      central_summary$minimum_whole_car_using_orders_to_reach_or_exceed_break_even,
      central_summary$current_customer_car_addition_pct_of_headroom
    ),
    "",
    paste(
      "If every order used a car, the average marginal customer distance would",
      sprintf(
        "need to remain below %.3f km for CCNY to stay below the home benchmark.",
        central_summary$maximum_average_marginal_car_km_if_all_orders_use_car
      )
    ),
    sprintf(
      paste(
        "At the current %.1f%% car share, the corresponding distance break-even",
        "is %.3f km per car-using order."
      ),
      central_summary$current_car_share_pct,
      central_summary$maximum_average_marginal_car_km_at_current_car_share
    ),
    "",
    "Selected distance sensitivities:",
    "",
    scenario_line("marginal_4km"),
    scenario_line("marginal_8km"),
    scenario_line("marginal_10km"),
    scenario_line("marginal_15km"),
    scenario_line("marginal_20km"),
    "",
    "## Supporting broad benchmark",
    "",
    sprintf(
      paste(
        "Using the same central-seven CCNY baseline against total Oslo/pilot home",
        "delivery (%.6f km/order), the headroom is %.6f km/order and",
        "the current-profile break-even car share is %.1f%%. This is deliberately",
        "destination-geography unmatched and is supporting sensitivity evidence,",
        "not the primary central comparison."
      ),
      supporting_summary$observed_home_km_per_delivery,
      supporting_summary$customer_car_headroom_km_per_order,
      supporting_summary$break_even_car_share_pct_at_current_trip_profile
    ),
    sprintf(
      paste(
        "For historical all-ten-site pilot context, the CCNY baseline is %.6f",
        "km/order and the corresponding current-profile break-even share is %.1f%%."
      ),
      historical_summary$observed_ccny_route_km_per_delivery,
      historical_summary$break_even_car_share_pct_at_current_trip_profile
    ),
    "",
    "## Analytical-zone sensitivity",
    "",
    sprintf(
      paste(
        "The existing fixed-gate route decomposition estimates %.6f in-zone km",
        "per CCNY delivery and %.6f per home delivery, leaving %.6f km/order of",
        "in-zone customer-car headroom. The seven-circle zone is not the Oslo",
        "municipal boundary."
      ),
      zone_sensitivity$estimated_in_zone_ccny_route_km_per_delivery[[1]],
      zone_sensitivity$estimated_in_zone_home_route_km_per_delivery[[1]],
      zone_sensitivity$estimated_in_zone_customer_car_headroom_km_per_order[[1]]
    ),
    "",
    sprintf(
      paste(
        "If 100%% of the current-profile customer car distance occurred inside this",
        "analytical zone, the break-even car share would be %.1f%%. If 75%% occurred",
        "inside, it would be %.1f%%; if 50%% occurred inside, the threshold would be",
        "%.1f%% and could not be reached with at most 100%% car use under the fixed",
        "current distance profile."
      ),
      zone_sensitivity$break_even_car_share_pct[
        zone_sensitivity$customer_car_km_inside_zone_fraction_assumption == 1
      ],
      zone_sensitivity$break_even_car_share_pct[
        zone_sensitivity$customer_car_km_inside_zone_fraction_assumption == 0.75
      ],
      zone_sensitivity$break_even_car_share_pct[
        zone_sensitivity$customer_car_km_inside_zone_fraction_assumption == 0.5
      ]
    ),
    "",
    paste(
      "These fractions are bounds, not estimates. Exact inside-Oslo customer-car",
      "thresholds require customer origins and routes plus an official boundary."
    ),
    "",
    "## What else matters",
    "",
    paste(
      "- **Trip chaining:** marginal added distance matters more than whether a car",
      "was used at all. A pickup on an existing trip can add little driving."
    ),
    paste(
      "- **Trip length and geography:** more drivers taking short local trips can",
      "be less consequential than fewer drivers taking long dedicated trips. The",
      "survey has no home-coordinate route reconstruction."
    ),
    paste(
      "- **Home-delivery and CCNY route response:** route km per delivery may change",
      "with order volume, route density, vehicle loads, pickup-point placement, and",
      "network design. This calculation holds both observed route benchmarks fixed."
    ),
    paste(
      "- **Vehicle and energy mix:** equal vehicle-km need not imply equal greenhouse",
      "gas emissions, energy use, or non-exhaust particles when customer cars and",
      "delivery vehicles differ."
    ),
    paste(
      "- **Traffic pressure:** vehicle size, parking and dwell time, curb use, time",
      "of day, and road segment matter. Vehicle-km is not a congestion model."
    ),
    paste(
      "- **Order consolidation and occupancy:** one trip can collect multiple orders",
      "or serve several people. The current arithmetic treats one eligible response",
      "as one order-equivalent."
    ),
    paste(
      "- **Counterfactual behavior:** if CCNY disappears, customers may use home",
      "delivery, drive to a store, use parcel delivery, postpone, or not purchase.",
      "Those alternatives belong in a system comparison, not this single break-even."
    ),
    paste(
      "- **Access and equity:** walking, cycling and transit access, convenience,",
      "price, safety, and who can use the service are relevant even when they do not",
      "enter the vehicle-km threshold."
    ),
    "",
    "## Guardrails",
    "",
    paste(
      "The calculation uses observed aggregate route km per completed delivery,",
      "not P3 standardized model means. P3 is an adjusted association and is not",
      "an additive physical distance ledger."
    ),
    paste(
      "The central home and CCNY samples remain origin-unmatched and selected. The",
      "survey car-distance estimate is time- and mode-based, not GPS-observed, and",
      "does not reveal what portion of customer driving occurs inside the Oslo zone."
    ),
    paste(
      "Accordingly, these are exploratory thresholds for vehicle-km only. They are",
      "not emissions, congestion, causal, forecasting, or final net-impact results."
    )
  )
}
