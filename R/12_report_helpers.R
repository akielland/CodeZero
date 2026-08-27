build_report_inputs <- function(analysis_tables = NULL,
                                operational_efficiency = NULL,
                                customer_behavior = NULL,
                                emissions_scenarios = NULL,
                                config = codezero_config(),
                                pickup_area_coverage = NULL,
                                delivery_time = NULL,
                                traffic_congestion = NULL,
                                modeling_results = NULL) {
  ensure_codezero_output_stage(config, "reports", subdirs = c("tables", "figures", "docs"))
  reports_dir <- codezero_output_stage_dir(config, "reports")
  tables_dir <- file.path(reports_dir, "tables")
  figures_dir <- file.path(reports_dir, "figures", "codezero_report")
  docs_dir <- file.path(reports_dir, "docs")
  dir.create(tables_dir, recursive = TRUE, showWarnings = FALSE)
  dir.create(figures_dir, recursive = TRUE, showWarnings = FALSE)
  dir.create(docs_dir, recursive = TRUE, showWarnings = FALSE)

  route_km_comparison <- build_codezero_report_route_km_comparison(config)
  central7_kpis <- build_codezero_report_central7_kpis(config)
  customer_vehicle_km <- build_codezero_report_customer_vehicle_km_summary(config)
  customer_pickup_modes <- build_codezero_report_customer_pickup_modes(config)
  payload_summary <- build_codezero_report_payload_summary(config)
  calculation_methods <- build_codezero_report_calculation_methods(config)
  figure_manifest <- build_codezero_report_figures(
    config = config,
    figures_dir = figures_dir,
    route_km_comparison = route_km_comparison,
    central7_kpis = central7_kpis,
    customer_vehicle_km = customer_vehicle_km,
    customer_pickup_modes = customer_pickup_modes
  )
  notes <- build_codezero_report_input_notes(figure_manifest)

  write.csv(route_km_comparison, file.path(tables_dir, "codezero_report_route_km_comparison.csv"), row.names = FALSE)
  write.csv(central7_kpis, file.path(tables_dir, "codezero_report_central7_kpis.csv"), row.names = FALSE)
  write.csv(customer_vehicle_km, file.path(tables_dir, "codezero_report_customer_vehicle_km_summary.csv"), row.names = FALSE)
  write.csv(customer_pickup_modes, file.path(tables_dir, "codezero_report_customer_pickup_modes.csv"), row.names = FALSE)
  write.csv(payload_summary, file.path(tables_dir, "codezero_report_payload_summary.csv"), row.names = FALSE)
  write.csv(calculation_methods, file.path(tables_dir, "codezero_report_calculation_methods.csv"), row.names = FALSE)
  write.csv(figure_manifest, file.path(tables_dir, "codezero_report_figure_manifest.csv"), row.names = FALSE)
  writeLines(notes, file.path(docs_dir, "codezero_report_inputs_notes.md"))

  list(
    purpose = "Collect report-ready tables and curated figures for the living CodeZero pilot report.",
    route_km_comparison = route_km_comparison,
    central7_kpis = central7_kpis,
    customer_vehicle_km = customer_vehicle_km,
    customer_pickup_modes = customer_pickup_modes,
    payload_summary = payload_summary,
    calculation_methods = calculation_methods,
    figure_manifest = figure_manifest,
    output_dir = reports_dir
  )
}

build_codezero_report_route_km_comparison <- function(config = codezero_config()) {
  ops <- codezero_report_read_csv(
    config,
    "decision_outputs",
    "tables",
    "operational_efficiency_payload_harmonized_milestone_ccny_p95.csv"
  )
  area <- codezero_report_read_csv(
    config,
    "exploratory_analysis",
    "pickup_area_coverage",
    "tables",
    "ccny_home_delivery_area_normalized_benchmark.csv"
  )
  area_keep <- area[
    area$operational_scope == "full_oslo_pilot_scope" &
      area$pickup_point_group == "central_7_pickup_points" &
      area$catchment_radius_m == 3000 &
      area$route_inclusion_rule %in% c("all_ccny_pickup_stops_in_central_7", "all_stops_inside_selected_catchment") &
      area$geography_track %in% c("ccny_pickup_catchment_reference", "publishable_postcode_centroid_first_pass"),
    ,
    drop = FALSE
  ]
  broad <- data.frame(
    scope = ifelse(
      ops$scenario == "full_oslo_pilot_scope",
      "Full Oslo/pilot scope",
      "Payload-harmonized ccny_p95"
    ),
    scope_role = ifelse(ops$scenario == "full_oslo_pilot_scope", "broad_context", "payload_sensitivity"),
    delivery_mode = ops$delivery_mode,
    route_count = ops$route_count,
    delivery_count = ops$total_deliveries,
    total_route_km = ops$total_route_km,
    km_per_delivery = ops$aggregate_km_per_delivery,
    geography_status = "not_area_filtered",
    interpretation_status = ifelse(
      ops$scenario == "full_oslo_pilot_scope",
      "carry_forward_descriptive_finding",
      "carry_forward_payload_common_support_finding"
    ),
    stringsAsFactors = FALSE
  )
  central <- data.frame(
    scope = "Central 7 pickup points / 3 km",
    scope_role = "main_urban_core_case",
    delivery_mode = area_keep$delivery_mode,
    route_count = area_keep$route_count,
    delivery_count = area_keep$delivery_count,
    total_route_km = area_keep$total_route_km,
    km_per_delivery = area_keep$km_per_delivery,
    geography_status = ifelse(
      area_keep$delivery_mode == "ccny",
      "all_ccny_pickup_stops_in_central_7",
      "publishable_postcode_centroid_all_stops_inside_3km"
    ),
    interpretation_status = "exploratory_area_filtered_comparison",
    stringsAsFactors = FALSE
  )
  dplyr::bind_rows(broad, central) |>
    dplyr::mutate(
      delivery_mode_label = dplyr::recode(
        delivery_mode,
        ccny = "CCNY",
        home_delivery = "Home delivery"
      )
    )
}

build_codezero_report_central7_kpis <- function(config = codezero_config()) {
  route <- build_codezero_report_route_km_comparison(config)
  route <- route[route$scope_role == "main_urban_core_case", , drop = FALSE]
  time <- codezero_report_read_csv(
    config,
    "exploratory_analysis",
    "delivery_time",
    "tables",
    "delivery_company_time_comparison_central7.csv"
  )
  drivers <- codezero_report_read_csv(
    config,
    "statistical_analysis",
    "home_delivery_stop_number_sensitivity",
    "tables",
    "level3_operational_service_summary.csv"
  )
  drivers <- drivers[
    drivers$analysis_group_id %in% c("home_central7_3km_l3", "ccny_central7_reference"),
    ,
    drop = FALSE
  ]
  pm <- codezero_report_read_csv(
    config,
    "decision_outputs",
    "tables",
    "delivery_van_pm_by_scope_mode.csv"
  )
  congestion <- codezero_report_read_csv(
    config,
    "exploratory_analysis",
    "traffic_congestion",
    "tables",
    "delivery_vehicle_congestion_pressure_comparison.csv"
  )

  pm <- pm[
    pm$sample_scope == "central7_3km_catchment_scope" &
      pm$pm_scenario == "baseline_midpoint_ssb_provisional",
    ,
    drop = FALSE
  ]
  congestion <- congestion[congestion$occupancy_scenario == "baseline_delivery_van", , drop = FALSE][1, , drop = FALSE]

  dplyr::bind_rows(
    data.frame(
      metric_id = "route_km_per_delivery",
      metric = "Route km per delivery",
      unit = "km/delivery",
      delivery_mode = route$delivery_mode,
      value = route$km_per_delivery,
      evidence_status = "exploratory_area_filtered_comparison",
      stringsAsFactors = FALSE
    ),
    data.frame(
      metric_id = "vehicle_minutes_per_delivery",
      metric = "Vehicle minutes per delivery",
      unit = "min/delivery",
      delivery_mode = time$delivery_mode,
      value = time$aggregate_minutes_per_completed_delivery,
      evidence_status = time$interpretation_status,
      stringsAsFactors = FALSE
    ),
    data.frame(
      metric_id = "driver_week_units_per_100_deliveries",
      metric = "Mean weekly driver units per 100 deliveries",
      unit = "units/100 deliveries",
      delivery_mode = drivers$delivery_mode,
      value = drivers$mean_weekly_driver_units_per_100_deliveries,
      evidence_status = drivers$driver_interpretation,
      stringsAsFactors = FALSE
    ),
    data.frame(
      metric_id = "vehicle_week_units_per_100_deliveries",
      metric = "Mean weekly vehicle units per 100 deliveries",
      unit = "units/100 deliveries",
      delivery_mode = drivers$delivery_mode,
      value = drivers$mean_weekly_vehicle_units_per_100_deliveries,
      evidence_status = drivers$vehicle_interpretation,
      stringsAsFactors = FALSE
    ),
    data.frame(
      metric_id = "delivery_van_pm_per_delivery",
      metric = "First-pass delivery-van PM",
      unit = "g PM/delivery",
      delivery_mode = pm$delivery_mode,
      value = pm$baseline_pm_g_per_delivery,
      evidence_status = pm$interpretation_status,
      stringsAsFactors = FALSE
    ),
    data.frame(
      metric_id = "delivery_vehicle_footprint_minutes",
      metric = "Delivery-vehicle footprint-minutes",
      unit = "m2-min/delivery",
      delivery_mode = c("home_delivery", "ccny"),
      value = c(
        congestion$home_congestion_pressure_m2_min_per_delivery,
        congestion$ccny_congestion_pressure_m2_min_per_delivery
      ),
      evidence_status = congestion$interpretation_status,
      stringsAsFactors = FALSE
    )
  ) |>
    dplyr::mutate(
      delivery_mode_label = dplyr::recode(
        delivery_mode,
        ccny = "CCNY",
        home_delivery = "Home delivery"
      )
    )
}

build_codezero_report_customer_vehicle_km_summary <- function(config = codezero_config()) {
  current <- codezero_report_read_csv(
    config,
    "exploratory_analysis",
    "customer_behavior",
    "current_footprint_v2",
    "tables",
    "customer_current_footprint_level3_comparison.csv"
  )
  counterfactual <- codezero_report_read_csv(
    config,
    "exploratory_analysis",
    "customer_behavior",
    "counterfactual_v2",
    "tables",
    "counterfactual_v2_level3_comparison.csv"
  )
  current <- current[
    current$model_scope_id == "central7_3km_l3",
    ,
    drop = FALSE
  ]
  counterfactual <- counterfactual[
    counterfactual$model_scope_id == "central7_3km_l3",
    ,
    drop = FALSE
  ]
  readable_scenario <- function(x) {
    dplyr::recode(
      x,
      primary = "Primary",
      speed_15_kmh = "Car speed 15 km/h",
      speed_25_kmh = "Car speed 25 km/h",
      literal_21_30_label = "Literal 21-30 min label",
      extra_over_10_as_10_min = ">10 min set to 10",
      extra_over_10_as_30_min = ">10 min set to 30",
      mixed_mode_car_share_0pct = "Mixed-mode car share 0%",
      mixed_mode_car_share_100pct = "Mixed-mode car share 100%",
      unknown_trip_as_combined_zero = "Unknown trip as combined/zero",
      unknown_trip_as_dedicated = "Unknown trip as dedicated",
      store_car_share_current_pickup_proxy = "Store car share 40.8%",
      store_car_share_all_car = "Store car share 100%",
      store_choice_all_billingstad = "All Billingstad",
      store_choice_all_furuset = "All Furuset",
      .default = x
    )
  }
  current_summary <- data.frame(
    comparison_family = "central7_3km_current_footprint_v2",
    comparison_family_label = "Current CCNY footprint",
    scenario = current$scenario_id,
    scenario_label = readable_scenario(current$scenario_id),
    scenario_role = current$scenario_role,
    ccny_vehicle_km_per_delivery = current$current_ccny_footprint_km_per_delivery,
    counterfactual_vehicle_km_per_delivery = NA_real_,
    delta_vehicle_km_per_delivery = NA_real_,
    interpretation_status = current$comparison_status,
    stringsAsFactors = FALSE
  )
  counterfactual_summary <- data.frame(
    comparison_family = "without_ccny_counterfactual_v2",
    comparison_family_label = "Without-CCNY counterfactual",
    scenario = counterfactual$scenario_id,
    scenario_label = readable_scenario(counterfactual$scenario_id),
    scenario_role = counterfactual$scenario_role,
    ccny_vehicle_km_per_delivery = counterfactual$current_ccny_footprint_km_per_delivery,
    counterfactual_vehicle_km_per_delivery = counterfactual$counterfactual_vehicle_km_per_original_ccny_order,
    delta_vehicle_km_per_delivery = counterfactual$exploratory_counterfactual_minus_current_km_per_order,
    interpretation_status = counterfactual$comparison_status,
    stringsAsFactors = FALSE
  )
  dplyr::bind_rows(current_summary, counterfactual_summary)
}

build_codezero_report_customer_pickup_modes <- function(config = codezero_config()) {
  driver <- codezero_report_read_csv(
    config,
    "exploratory_analysis",
    "customer_behavior",
    "tables",
    "driver_observation_summary.csv"
  )
  keep <- driver$metric %in% c("walked", "drove_car", "cycled", "not_picked_up", "unknown")
  data.frame(
    source = "driver_observation",
    pickup_mode = driver$metric[keep],
    pickup_mode_label = dplyr::recode(
      driver$metric[keep],
      walked = "Walked",
      drove_car = "Car",
      cycled = "Bicycle",
      not_picked_up = "Not picked up",
      unknown = "Unknown"
    ),
    observed_count = driver$observed_count[keep],
    total_orders = driver$total_orders[keep],
    pct_of_orders = driver$pct_of_orders[keep],
    interpretation_status = "driver_observed_pickup_mode_descriptive",
    stringsAsFactors = FALSE
  )
}

build_codezero_report_payload_summary <- function(config = codezero_config()) {
  delivery <- codezero_report_read_csv(
    config,
    "exploratory_analysis",
    "payload_comparability",
    "tables",
    "payload_delivery_summary_by_mode.csv"
  )
  route <- codezero_report_read_csv(
    config,
    "exploratory_analysis",
    "payload_comparability",
    "tables",
    "payload_route_summary_by_mode.csv"
  )
  support <- codezero_report_read_csv(
    config,
    "exploratory_analysis",
    "payload_comparability",
    "tables",
    "payload_common_support_candidates.csv"
  )

  delivery_keep <- delivery[
    delivery$metric %in% c("weight_kg", "volume_m3"),
    ,
    drop = FALSE
  ]
  route_keep <- route[
    route$metric %in% c("payload_max_delivery_weight_kg", "payload_max_delivery_volume_m3"),
    ,
    drop = FALSE
  ]
  support_keep <- support[support$candidate_rule == "ccny_p95", , drop = FALSE]

  delivery_rows <- data.frame(
    section = "delivery_payload",
    item = delivery_keep$metric_label,
    delivery_mode = delivery_keep$delivery_mode,
    median = delivery_keep$median,
    p95 = delivery_keep$p95,
    max = delivery_keep$max,
    retained_routes = NA_integer_,
    total_routes = NA_integer_,
    retained_route_share = NA_real_,
    retained_deliveries = NA_integer_,
    total_deliveries = NA_integer_,
    retained_delivery_share = NA_real_,
    threshold = NA_real_,
    interpretation_status = "descriptive_payload_distribution",
    stringsAsFactors = FALSE
  )
  route_rows <- data.frame(
    section = "route_payload",
    item = route_keep$metric_label,
    delivery_mode = route_keep$delivery_mode,
    median = route_keep$median,
    p95 = route_keep$p95,
    max = route_keep$max,
    retained_routes = NA_integer_,
    total_routes = NA_integer_,
    retained_route_share = NA_real_,
    retained_deliveries = NA_integer_,
    total_deliveries = NA_integer_,
    retained_delivery_share = NA_real_,
    threshold = NA_real_,
    interpretation_status = "route_level_payload_distribution",
    stringsAsFactors = FALSE
  )
  support_rows <- data.frame(
    section = "ccny_p95_common_support",
    item = "Routes retained by max single-delivery weight and volume rule",
    delivery_mode = support_keep$delivery_mode,
    median = NA_real_,
    p95 = NA_real_,
    max = NA_real_,
    retained_routes = support_keep$retained_routes,
    total_routes = support_keep$total_routes,
    retained_route_share = support_keep$retained_route_share,
    retained_deliveries = support_keep$retained_deliveries,
    total_deliveries = support_keep$total_deliveries,
    retained_delivery_share = support_keep$retained_delivery_share,
    threshold = NA_real_,
    interpretation_status = "ccny_p95_common_support_filter_not_raw_data_deletion",
    stringsAsFactors = FALSE
  )
  threshold_rows <- data.frame(
    section = "ccny_p95_threshold",
    item = c("Max single-delivery weight threshold, kg", "Max single-delivery volume threshold, m3"),
    delivery_mode = "both_modes",
    median = NA_real_,
    p95 = NA_real_,
    max = NA_real_,
    retained_routes = NA_integer_,
    total_routes = NA_integer_,
    retained_route_share = NA_real_,
    retained_deliveries = NA_integer_,
    total_deliveries = NA_integer_,
    retained_delivery_share = NA_real_,
    threshold = c(support_keep$weight_threshold_kg[[1]], support_keep$volume_threshold_m3[[1]]),
    interpretation_status = "route_retained_when_both_thresholds_are_satisfied",
    stringsAsFactors = FALSE
  )

  dplyr::bind_rows(delivery_rows, route_rows, support_rows, threshold_rows) |>
    dplyr::mutate(
      delivery_mode_label = dplyr::recode(
        delivery_mode,
        ccny = "CCNY",
        home_delivery = "Home delivery",
        both_modes = "Both modes"
      )
    )
}

build_codezero_report_calculation_methods <- function(config = codezero_config()) {
  data.frame(
    calculation = c(
      "Travelled distance",
      "Delivery time",
      "Customer journey kilometres",
      "Without-CCNY counterfactual kilometres"
    ),
    source_fields = c(
      "route_distance_km, completed_delivery_rows",
      "Home: Pickup/Return ActualArrival; CCNY: RouteStart/RouteEnd",
      "Observed Level 3 CCNY route-km and respondent-level marginal customer car-km",
      "Survey fractional allocation, routed pickup-point-to-Billingstad/Furuset distances, store-car proxy, scope-specific Level 3 home km"
    ),
    headline_formula = c(
      "aggregate_km_per_delivery = total_route_km / completed_deliveries",
      "aggregate_minutes_per_delivery = total_delivery_company_vehicle_minutes / completed_deliveries_with_time",
      "current_ccny_footprint_km/order = observed_ccny_route_km/delivery + marginal_customer_car_km/order",
      "counterfactual_km/order = sum(fractional_option_share * quantified_vehicle_km_per_option)"
    ),
    report_scope = c(
      "Full, payload-harmonized, and central 7 / 3 km route comparisons",
      "Central 7 / 3 km delivery-company route-window comparison",
      "Full and central Level 3 respondent-level current-footprint scenarios",
      "Full and central without-CCNY counterfactual v2"
    ),
    claim_status = c(
      "Operational route-efficiency evidence",
      "Exploratory delivery-company time only",
      "Exploratory vehicle-km scenario only",
      "Exploratory vehicle-km scenario only"
    ),
    guardrail = c(
      "Route distance is route-level and must not be summed at stop/order grain.",
      "Customer pickup time, waiting time, and customer time burden are excluded.",
      "Customer origin addresses are not observed; travel time is converted under explicit speed and trip-chain assumptions.",
      "Fractional allocation, 50/50 store choice, store-car participation, and omitted alternatives are scenario assumptions rather than observed counterfactual behavior."
    ),
    stringsAsFactors = FALSE
  )
}

build_codezero_report_figures <- function(config,
                                          figures_dir,
                                          route_km_comparison,
                                          central7_kpis,
                                          customer_vehicle_km,
                                          customer_pickup_modes) {
  manifest <- list()
  index <- 1L

  map_source <- file.path(
    codezero_output_stage_dir(config, "exploratory_analysis"),
    "pickup_area_coverage",
    "figures",
    "ccny_pickup_area_osm_map_central_7_3km.png"
  )
  map_target <- file.path(figures_dir, "figure_01_central7_3km_oslo_map.png")
  if (file.exists(map_source)) {
    file.copy(map_source, map_target, overwrite = TRUE)
  }
  manifest[[index]] <- codezero_report_figure_manifest_row(
    "figure_01_central7_3km_oslo_map",
    map_target,
    "Central 7 pickup points with 3 km catchments",
    "copied_from_existing_exploratory_map"
  )
  index <- index + 1L

  route_path <- file.path(figures_dir, "figure_02_route_km_per_delivery_comparison.png")
  build_codezero_report_route_km_figure(route_km_comparison, route_path)
  manifest[[index]] <- codezero_report_figure_manifest_row(
    "figure_02_route_km_per_delivery_comparison",
    route_path,
    "Route km per delivery across broad and central 7 / 3 km scopes",
    "generated_from_report_route_km_table"
  )
  index <- index + 1L

  kpi_path <- file.path(figures_dir, "figure_03_central7_3km_kpi_panel.png")
  build_codezero_report_central7_kpi_figure(central7_kpis, kpi_path)
  manifest[[index]] <- codezero_report_figure_manifest_row(
    "figure_03_central7_3km_kpi_panel",
    kpi_path,
    "Central 7 / 3 km KPI comparison panel",
    "generated_from_report_kpi_table"
  )
  index <- index + 1L

  customer_path <- file.path(figures_dir, "figure_04_customer_vehicle_km_sensitivity.png")
  build_codezero_report_customer_vehicle_km_figure(customer_vehicle_km, customer_path)
  manifest[[index]] <- codezero_report_figure_manifest_row(
    "figure_04_customer_vehicle_km_sensitivity",
    customer_path,
    "Customer pickup and counterfactual vehicle-km sensitivity",
    "generated_from_customer_vehicle_km_tables"
  )
  index <- index + 1L

  mode_path <- file.path(figures_dir, "figure_05_driver_observed_pickup_modes.png")
  build_codezero_report_pickup_mode_figure(customer_pickup_modes, mode_path)
  manifest[[index]] <- codezero_report_figure_manifest_row(
    "figure_05_driver_observed_pickup_modes",
    mode_path,
    "Driver-observed customer pickup modes",
    "generated_from_driver_observation_summary"
  )
  index <- index + 1L

  payload_source <- file.path(
    codezero_output_stage_dir(config, "decision_outputs"),
    "figures",
    "payload_common_support_retention_by_rule.png"
  )
  payload_target <- file.path(figures_dir, "figure_06_payload_common_support_retention.png")
  if (file.exists(payload_source)) {
    file.copy(payload_source, payload_target, overwrite = TRUE)
  }
  manifest[[index]] <- codezero_report_figure_manifest_row(
    "figure_06_payload_common_support_retention",
    payload_target,
    "Payload common-support route retention by rule",
    "copied_from_decision_output_payload_figure"
  )

  dplyr::bind_rows(manifest)
}

build_codezero_report_route_km_figure <- function(route_km_comparison, path) {
  plot_data <- route_km_comparison |>
    dplyr::mutate(
      scope = factor(scope, levels = c("Full Oslo/pilot scope", "Payload-harmonized ccny_p95", "Central 7 pickup points / 3 km")),
      delivery_mode_label = factor(delivery_mode_label, levels = c("CCNY", "Home delivery"))
    )
  figure <- ggplot2::ggplot(plot_data, ggplot2::aes(x = scope, y = km_per_delivery, fill = delivery_mode_label)) +
    ggplot2::geom_col(position = ggplot2::position_dodge(width = 0.72), width = 0.62) +
    ggplot2::coord_flip() +
    ggplot2::scale_fill_manual(values = c("CCNY" = "#2f6f73", "Home delivery" = "#b8583b")) +
    ggplot2::labs(
      title = "Route kilometres per delivery",
      subtitle = "Central 7 / 3 km is the main urban-core comparison; broader scopes provide context.",
      x = NULL,
      y = "Route km per completed delivery",
      fill = NULL
    ) +
    ggplot2::theme_minimal(base_size = 12) +
    ggplot2::theme(legend.position = "bottom")
  ggplot2::ggsave(path, figure, width = 8.5, height = 5.2, dpi = 180)
  path
}

build_codezero_report_central7_kpi_figure <- function(central7_kpis, path) {
  plot_data <- central7_kpis |>
    dplyr::mutate(
      metric = factor(metric, levels = unique(metric)),
      delivery_mode_label = factor(delivery_mode_label, levels = c("CCNY", "Home delivery"))
    )
  figure <- ggplot2::ggplot(plot_data, ggplot2::aes(x = delivery_mode_label, y = value, fill = delivery_mode_label)) +
    ggplot2::geom_col(width = 0.62) +
    ggplot2::facet_wrap(~ metric, scales = "free_y", ncol = 2) +
    ggplot2::scale_fill_manual(values = c("CCNY" = "#2f6f73", "Home delivery" = "#b8583b")) +
    ggplot2::labs(
      title = "Central 7 / 3 km operational indicators",
      subtitle = "All panels are delivery-company-side indicators unless otherwise noted in the report.",
      x = NULL,
      y = NULL,
      fill = NULL
    ) +
    ggplot2::theme_minimal(base_size = 11) +
    ggplot2::theme(legend.position = "bottom")
  ggplot2::ggsave(path, figure, width = 9, height = 6.2, dpi = 180)
  path
}

build_codezero_report_customer_vehicle_km_figure <- function(customer_vehicle_km, path) {
  plot_data <- customer_vehicle_km |>
    dplyr::mutate(
      vehicle_km_per_delivery = dplyr::if_else(
        comparison_family == "without_ccny_counterfactual_v2",
        counterfactual_vehicle_km_per_delivery,
        ccny_vehicle_km_per_delivery
      ),
      scenario_label = factor(scenario_label, levels = rev(unique(scenario_label))),
      scenario_role = dplyr::recode(
        scenario_role,
        primary = "Primary",
        one_factor_sensitivity = "One-factor sensitivity"
      )
    )
  figure <- ggplot2::ggplot(
    plot_data,
    ggplot2::aes(x = scenario_label, y = vehicle_km_per_delivery, fill = scenario_role)
  ) +
    ggplot2::geom_col(width = 0.65) +
    ggplot2::coord_flip() +
    ggplot2::facet_wrap(~ comparison_family_label, scales = "free_y") +
    ggplot2::scale_fill_manual(values = c("Primary" = "#2f6f73", "One-factor sensitivity" = "#9eb6b5")) +
    ggplot2::labs(
      title = "Central 7 / 3 km customer vehicle-km scenarios",
      subtitle = "Respondent-level current footprint and without-CCNY counterfactual v2; not an emissions result.",
      x = NULL,
      y = "Vehicle-km per original order-equivalent",
      fill = NULL
    ) +
    ggplot2::theme_minimal(base_size = 11) +
    ggplot2::theme(legend.position = "bottom")
  ggplot2::ggsave(path, figure, width = 10, height = 7, dpi = 180)
  path
}

build_codezero_report_pickup_mode_figure <- function(customer_pickup_modes, path) {
  plot_data <- customer_pickup_modes |>
    dplyr::arrange(dplyr::desc(pct_of_orders)) |>
    dplyr::mutate(pickup_mode_label = factor(pickup_mode_label, levels = rev(pickup_mode_label)))
  figure <- ggplot2::ggplot(plot_data, ggplot2::aes(x = pickup_mode_label, y = pct_of_orders)) +
    ggplot2::geom_col(fill = "#5c7380", width = 0.65) +
    ggplot2::coord_flip() +
    ggplot2::labs(
      title = "Driver-observed pickup modes",
      subtitle = "Observed pickup/order behavior from the driver workbook.",
      x = NULL,
      y = "Percent of observed orders"
    ) +
    ggplot2::theme_minimal(base_size = 12)
  ggplot2::ggsave(path, figure, width = 7.5, height = 4.8, dpi = 180)
  path
}

codezero_report_figure_manifest_row <- function(figure_id, path, title, source_status) {
  data.frame(
    figure_id = figure_id,
    path = path,
    title = title,
    source_status = source_status,
    exists = file.exists(path),
    stringsAsFactors = FALSE
  )
}

build_codezero_report_input_notes <- function(figure_manifest) {
  figure_lines <- paste0(
    "- `",
    basename(figure_manifest$path),
    "`: ",
    figure_manifest$title,
    " (",
    figure_manifest$source_status,
    ")."
  )
  c(
    "# CodeZero Report Inputs",
    "",
    "This folder contains curated report-ready tables and figures for `reports/codezero_report.Rmd`.",
    "",
    "Existing exploratory and decision-output files are preserved in their original locations. Report figures are copied or regenerated here so the report has a stable asset folder without weakening the audit trail.",
    "",
    "## Figures",
    "",
    figure_lines,
    "",
    "## Guardrails",
    "",
    "- Report figures must not be treated as new source evidence; they summarize canonical CSV outputs.",
    "- The central 7 / 3 km map remains a straight-line circular catchment view, not a walking-network service area and not an official Oslo boundary clip.",
    "- Customer pickup and counterfactual vehicle-km figures are exploratory scenario summaries, not emissions or final net-impact claims."
  )
}

codezero_report_read_csv <- function(config, stage, ...) {
  path <- file.path(codezero_output_stage_dir(config, stage), ...)
  if (!file.exists(path)) {
    stop("Missing report input: ", path, call. = FALSE)
  }
  read.csv(path, stringsAsFactors = FALSE)
}
