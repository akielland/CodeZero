delivery_vehicle_congestion_pressure <- function(delivery_time = NULL,
                                                 config = codezero_config()) {
  ensure_codezero_output_stage(config, "exploratory_analysis", subdirs = c("tables", "figures", "audit", "docs"))
  ensure_codezero_output_stage(config, "decision_outputs", subdirs = c("tables", "figures", "briefs"))

  traffic_dir <- file.path(codezero_output_stage_dir(config, "exploratory_analysis"), "traffic_congestion")
  tables_dir <- file.path(traffic_dir, "tables")
  audit_dir <- file.path(traffic_dir, "audit")
  docs_dir <- file.path(traffic_dir, "docs")
  dir.create(tables_dir, recursive = TRUE, showWarnings = FALSE)
  dir.create(audit_dir, recursive = TRUE, showWarnings = FALSE)
  dir.create(docs_dir, recursive = TRUE, showWarnings = FALSE)

  comparison <- load_congestion_delivery_time_comparison(delivery_time, config)
  vehicle_scope <- build_congestion_vehicle_scope(delivery_time, config)
  assumptions <- vehicle_occupancy_assumptions()
  unmapped_vehicle_types <- build_unmapped_vehicle_type_audit(vehicle_scope, assumptions)
  pressure <- build_delivery_vehicle_congestion_pressure(comparison, assumptions)
  pressure_comparison <- build_delivery_vehicle_congestion_pressure_comparison(pressure)
  notes <- build_delivery_vehicle_congestion_pressure_notes(pressure, pressure_comparison, assumptions)
  brief <- build_delivery_vehicle_congestion_pressure_brief(pressure_comparison, assumptions)

  write.csv(
    pressure,
    file.path(tables_dir, "delivery_vehicle_congestion_pressure_central7.csv"),
    row.names = FALSE
  )
  write.csv(
    assumptions,
    file.path(tables_dir, "vehicle_occupancy_assumptions.csv"),
    row.names = FALSE
  )
  write.csv(
    pressure_comparison,
    file.path(tables_dir, "delivery_vehicle_congestion_pressure_comparison.csv"),
    row.names = FALSE
  )
  write.csv(
    unmapped_vehicle_types,
    file.path(audit_dir, "unmapped_vehicle_type_audit.csv"),
    row.names = FALSE
  )
  writeLines(
    notes,
    file.path(docs_dir, "delivery_vehicle_congestion_pressure_notes.md")
  )
  writeLines(
    brief,
    file.path(codezero_output_stage_dir(config, "decision_outputs", "briefs"), "delivery_vehicle_congestion_pressure_first_pass.md")
  )

  list(
    claim_family = "traffic_congestion",
    purpose = "First-pass exploratory delivery-vehicle congestion-pressure index using vehicle footprint-minutes.",
    delivery_vehicle_congestion_pressure = pressure,
    vehicle_occupancy_assumptions = assumptions,
    delivery_vehicle_congestion_pressure_comparison = pressure_comparison,
    unmapped_vehicle_type_audit = unmapped_vehicle_types,
    notes = notes,
    brief = brief,
    output_dir = traffic_dir
  )
}

load_congestion_delivery_time_comparison <- function(delivery_time = NULL,
                                                     config = codezero_config()) {
  if (!is.null(delivery_time) && !is.null(delivery_time$delivery_company_time_comparison_central7)) {
    return(delivery_time$delivery_company_time_comparison_central7)
  }

  path <- file.path(
    codezero_output_stage_dir(config, "exploratory_analysis"),
    "delivery_time",
    "tables",
    "delivery_company_time_comparison_central7.csv"
  )
  if (!file.exists(path)) {
    stop(
      "Missing delivery-company time comparison for traffic congestion index: ",
      path,
      ". Run delivery_time_diagnostic() before delivery_vehicle_congestion_pressure().",
      call. = FALSE
    )
  }
  read.csv(path, check.names = FALSE, stringsAsFactors = FALSE)
}

vehicle_occupancy_assumptions <- function() {
  assumptions <- data.frame(
    occupancy_scenario = c("compact_van_sensitivity", "baseline_delivery_van", "large_van_sensitivity"),
    scenario_role = c("low_footprint_sensitivity", "headline_baseline", "high_footprint_sensitivity"),
    vehicle_type = c("Van", "Van", "Van"),
    traffic_vehicle_class = c("delivery_van", "delivery_van", "delivery_van"),
    length_m = c(5.5, 6.0, 6.7),
    width_m = c(2.0, 2.1, 2.1),
    occupancy_basis = rep("vehicle_footprint_length_times_width", 3),
    dimension_source_status = rep("first_pass_analyst_assumption_replace_with_operator_vehicle_specs_if_obtained", 3),
    delivery_traffic_scope = rep("delivery_vehicles_only_customer_pickup_cars_excluded", 3),
    ready_for_final_network_congestion_claim = rep(FALSE, 3),
    stringsAsFactors = FALSE
  )
  assumptions$occv_m2 <- round(assumptions$length_m * assumptions$width_m, 6)
  assumptions[, c(
    "occupancy_scenario",
    "scenario_role",
    "vehicle_type",
    "traffic_vehicle_class",
    "length_m",
    "width_m",
    "occv_m2",
    "occupancy_basis",
    "dimension_source_status",
    "delivery_traffic_scope",
    "ready_for_final_network_congestion_claim"
  )]
}

build_delivery_vehicle_congestion_pressure <- function(delivery_time_comparison,
                                                       occupancy_assumptions) {
  required <- c(
    "delivery_mode",
    "comparison_scope",
    "time_metric_source",
    "area_context_km2",
    "customer_time_included",
    "route_count_before_time_filter",
    "completed_deliveries_before_time_filter",
    "routes_with_delivery_company_time",
    "completed_deliveries_with_delivery_company_time",
    "time_route_coverage_share",
    "total_delivery_company_vehicle_minutes",
    "aggregate_minutes_per_completed_delivery",
    "interpretation_status"
  )
  missing <- setdiff(required, names(delivery_time_comparison))
  if (length(missing) > 0) {
    stop("Delivery-time comparison is missing required congestion columns: ", paste(missing, collapse = ", "), call. = FALSE)
  }

  comparison <- delivery_time_comparison[
    delivery_time_comparison$delivery_mode %in% c("home_delivery", "ccny"),
    ,
    drop = FALSE
  ]
  comparison$vehicle_type <- "Van"
  comparison$traffic_vehicle_class <- "delivery_van"

  pressure_rows <- lapply(seq_len(nrow(comparison)), function(i) {
    row <- comparison[i, , drop = FALSE]
    assumptions <- occupancy_assumptions[occupancy_assumptions$vehicle_type == row$vehicle_type[[1]], , drop = FALSE]
    if (nrow(assumptions) == 0) {
      return(data.frame())
    }
    data.frame(
      delivery_mode = row$delivery_mode,
      comparison_scope = row$comparison_scope,
      traffic_scope = "delivery_vehicles_only",
      vehicle_type = row$vehicle_type,
      traffic_vehicle_class = row$traffic_vehicle_class,
      occupancy_scenario = assumptions$occupancy_scenario,
      scenario_role = assumptions$scenario_role,
      length_m = assumptions$length_m,
      width_m = assumptions$width_m,
      occv_m2 = assumptions$occv_m2,
      occupancy_basis = assumptions$occupancy_basis,
      time_metric_source = row$time_metric_source,
      Ti_vehicle_minutes = as.numeric(row$total_delivery_company_vehicle_minutes),
      D_i_completed_deliveries = as.numeric(row$completed_deliveries_with_delivery_company_time),
      D_scope_completed_deliveries = as.numeric(row$completed_deliveries_before_time_filter),
      X_area_km2 = as.numeric(row$area_context_km2),
      aggregate_minutes_per_completed_delivery = as.numeric(row$aggregate_minutes_per_completed_delivery),
      route_count_before_time_filter = as.numeric(row$route_count_before_time_filter),
      routes_with_delivery_company_time = as.numeric(row$routes_with_delivery_company_time),
      time_route_coverage_share = as.numeric(row$time_route_coverage_share),
      customer_time_included = as.logical(row$customer_time_included),
      delivery_time_interpretation_status = row$interpretation_status,
      dimension_source_status = assumptions$dimension_source_status,
      ready_for_final_network_congestion_claim = assumptions$ready_for_final_network_congestion_claim,
      stringsAsFactors = FALSE
    )
  })

  pressure <- do.call(rbind, pressure_rows)
  pressure$congestion_pressure_m2_min <- round(pressure$Ti_vehicle_minutes * pressure$occv_m2, 6)
  pressure$congestion_pressure_m2_min_per_delivery <- round(
    congestion_safe_divide(pressure$congestion_pressure_m2_min, pressure$D_i_completed_deliveries),
    6
  )
  pressure$congestion_pressure_m2_min_per_km2 <- round(
    congestion_safe_divide(pressure$congestion_pressure_m2_min, pressure$X_area_km2),
    6
  )
  pressure$congestion_pressure_sqm_hour <- round(pressure$congestion_pressure_m2_min / 60, 6)
  pressure$congestion_pressure_sqm_hour_per_delivery <- round(
    congestion_safe_divide(pressure$congestion_pressure_sqm_hour, pressure$D_i_completed_deliveries),
    6
  )
  pressure$congestion_pressure_sqm_hour_per_km2 <- round(
    congestion_safe_divide(pressure$congestion_pressure_sqm_hour, pressure$X_area_km2),
    6
  )
  pressure$congestion_pressure_interpretation_status <- "first_pass_delivery_vehicle_footprint_minutes_not_network_congestion_model"

  pressure[, c(
    "delivery_mode",
    "comparison_scope",
    "traffic_scope",
    "vehicle_type",
    "traffic_vehicle_class",
    "occupancy_scenario",
    "scenario_role",
    "length_m",
    "width_m",
    "occv_m2",
    "occupancy_basis",
    "time_metric_source",
    "Ti_vehicle_minutes",
    "D_i_completed_deliveries",
    "D_scope_completed_deliveries",
    "X_area_km2",
    "aggregate_minutes_per_completed_delivery",
    "congestion_pressure_m2_min",
    "congestion_pressure_m2_min_per_delivery",
    "congestion_pressure_m2_min_per_km2",
    "congestion_pressure_sqm_hour",
    "congestion_pressure_sqm_hour_per_delivery",
    "congestion_pressure_sqm_hour_per_km2",
    "route_count_before_time_filter",
    "routes_with_delivery_company_time",
    "time_route_coverage_share",
    "customer_time_included",
    "dimension_source_status",
    "ready_for_final_network_congestion_claim",
    "delivery_time_interpretation_status",
    "congestion_pressure_interpretation_status"
  )]
}

build_delivery_vehicle_congestion_pressure_comparison <- function(pressure) {
  baseline <- pressure[
    pressure$occupancy_scenario == "baseline_delivery_van" &
      pressure$delivery_mode %in% c("home_delivery", "ccny"),
    ,
    drop = FALSE
  ]
  home <- baseline[baseline$delivery_mode == "home_delivery", , drop = FALSE][1, , drop = FALSE]
  ccny <- baseline[baseline$delivery_mode == "ccny", , drop = FALSE][1, , drop = FALSE]
  if (nrow(home) == 0 || nrow(ccny) == 0) {
    stop("Baseline congestion comparison requires both home_delivery and ccny rows.", call. = FALSE)
  }

  data.frame(
    comparison = "home_delivery_vs_ccny",
    traffic_scope = "delivery_vehicles_only",
    occupancy_scenario = "baseline_delivery_van",
    occupancy_basis = "vehicle_footprint_length_times_width",
    home_congestion_pressure_m2_min_per_delivery = home$congestion_pressure_m2_min_per_delivery,
    ccny_congestion_pressure_m2_min_per_delivery = ccny$congestion_pressure_m2_min_per_delivery,
    home_congestion_pressure_sqm_hour_per_delivery = home$congestion_pressure_sqm_hour_per_delivery,
    ccny_congestion_pressure_sqm_hour_per_delivery = ccny$congestion_pressure_sqm_hour_per_delivery,
    home_aggregate_minutes_per_completed_delivery = home$aggregate_minutes_per_completed_delivery,
    ccny_aggregate_minutes_per_completed_delivery = ccny$aggregate_minutes_per_completed_delivery,
    home_vs_ccny_congestion_pressure_ratio = round(
      congestion_safe_divide(
        home$congestion_pressure_m2_min_per_delivery,
        ccny$congestion_pressure_m2_min_per_delivery
      ),
      6
    ),
    home_vs_ccny_minutes_per_delivery_ratio = round(
      congestion_safe_divide(
        home$aggregate_minutes_per_completed_delivery,
        ccny$aggregate_minutes_per_completed_delivery
      ),
      6
    ),
    common_occv_m2 = home$occv_m2,
    ratio_note = "same_delivery_van_footprint_for_both_modes_so_ratio_matches_minutes_per_delivery_ratio",
    X_area_km2 = home$X_area_km2,
    ready_for_final_network_congestion_claim = FALSE,
    interpretation_status = "first_pass_delivery_vehicle_footprint_minutes_not_network_congestion_model",
    stringsAsFactors = FALSE
  )
}

build_congestion_vehicle_scope <- function(delivery_time = NULL,
                                           config = codezero_config()) {
  operational_routes <- load_congestion_operational_routes(config)
  home_detail <- load_congestion_home_area_route_detail(delivery_time, config)
  ccny_diagnostic <- load_congestion_ccny_route_diagnostic(delivery_time, config)

  home_scope <- operational_routes[
    operational_routes$delivery_mode == "home_delivery" &
      operational_routes$route_key %in% home_detail$route_key,
    ,
    drop = FALSE
  ]
  home_scope$traffic_scope_source <- "home_delivery_central7_3km_all_stops_inside"

  ccny_central7_keys <- ccny_diagnostic$route_key[
    ccny_diagnostic$ccny_pickup_point_group_classification == "all_pickup_stops_in_central_7"
  ]
  ccny_scope <- operational_routes[
    operational_routes$delivery_mode == "ccny" &
      operational_routes$route_key %in% ccny_central7_keys,
    ,
    drop = FALSE
  ]
  ccny_scope$traffic_scope_source <- "ccny_all_pickup_stops_in_central7"

  scope <- rbind(
    subset_congestion_vehicle_columns(home_scope),
    subset_congestion_vehicle_columns(ccny_scope)
  )
  scope
}

subset_congestion_vehicle_columns <- function(data) {
  keep <- intersect(
    c(
      "delivery_mode",
      "route_key",
      "vehicle_type",
      "vehicle_name",
      "vehicle_class",
      "fuel_type",
      "completed_delivery_rows",
      "traffic_scope_source"
    ),
    names(data)
  )
  data[, keep, drop = FALSE]
}

load_congestion_operational_routes <- function(config) {
  path <- file.path(
    codezero_analysis_ready_topic_dir(config, "data", "operational_efficiency"),
    "operational_efficiency_routes.csv"
  )
  if (!file.exists(path)) {
    stop("Missing operational-efficiency route table for traffic congestion audit: ", path, call. = FALSE)
  }
  read.csv(path, check.names = FALSE, stringsAsFactors = FALSE)
}

load_congestion_home_area_route_detail <- function(delivery_time = NULL,
                                                   config = codezero_config()) {
  if (!is.null(delivery_time) && !is.null(delivery_time$home_delivery_time_by_area_route_detail)) {
    return(delivery_time$home_delivery_time_by_area_route_detail)
  }

  path <- file.path(
    codezero_output_stage_dir(config, "exploratory_analysis"),
    "delivery_time",
    "tables",
    "home_delivery_time_by_area_route_detail.csv"
  )
  if (!file.exists(path)) {
    stop("Missing home-delivery time-by-area route detail for traffic congestion audit: ", path, call. = FALSE)
  }
  read.csv(path, check.names = FALSE, stringsAsFactors = FALSE)
}

load_congestion_ccny_route_diagnostic <- function(delivery_time = NULL,
                                                  config = codezero_config()) {
  if (!is.null(delivery_time) && !is.null(delivery_time$ccny_route_time_diagnostic)) {
    return(delivery_time$ccny_route_time_diagnostic)
  }

  path <- file.path(
    codezero_output_stage_dir(config, "exploratory_analysis"),
    "delivery_time",
    "tables",
    "ccny_route_time_diagnostic.csv"
  )
  if (!file.exists(path)) {
    stop("Missing CCNY route time diagnostic for traffic congestion audit: ", path, call. = FALSE)
  }
  read.csv(path, check.names = FALSE, stringsAsFactors = FALSE)
}

build_unmapped_vehicle_type_audit <- function(vehicle_scope, occupancy_assumptions) {
  if (nrow(vehicle_scope) == 0) {
    return(data.frame(
      delivery_mode = character(),
      traffic_scope_source = character(),
      vehicle_type = character(),
      route_count = integer(),
      completed_deliveries = numeric(),
      audit_status = character(),
      stringsAsFactors = FALSE
    ))
  }

  vehicle_scope$vehicle_type_clean <- ifelse(
    is.na(vehicle_scope$vehicle_type) | vehicle_scope$vehicle_type == "",
    "missing_vehicle_type",
    as.character(vehicle_scope$vehicle_type)
  )
  mapped_types <- unique(occupancy_assumptions$vehicle_type)
  missing_type <- vehicle_scope[vehicle_scope$vehicle_type_clean == "missing_vehicle_type", , drop = FALSE]
  unmapped_nonmissing <- vehicle_scope[
    vehicle_scope$vehicle_type_clean != "missing_vehicle_type" &
      !vehicle_scope$vehicle_type_clean %in% mapped_types,
    ,
    drop = FALSE
  ]
  if (nrow(missing_type) == 0 && nrow(unmapped_nonmissing) == 0) {
    return(data.frame(
      delivery_mode = "all_scoped_delivery_vehicle_rows",
      traffic_scope_source = "central7_delivery_vehicle_scope",
      vehicle_type = "none",
      route_count = 0,
      completed_deliveries = 0,
      audit_status = "all_scoped_vehicle_types_mapped_to_occupancy_assumptions",
      stringsAsFactors = FALSE
    ))
  }

  audit_rows <- rbind(
    summarize_congestion_vehicle_audit(
      missing_type,
      audit_status = "missing_vehicle_type_retained_under_delivery_van_scope_assumption"
    ),
    summarize_congestion_vehicle_audit(
      unmapped_nonmissing,
      audit_status = "unmapped_nonvan_vehicle_type_excluded_from_congestion_headline"
    )
  )
  audit_rows
}

summarize_congestion_vehicle_audit <- function(vehicle_scope, audit_status) {
  if (nrow(vehicle_scope) == 0) {
    return(data.frame(
      delivery_mode = character(),
      traffic_scope_source = character(),
      vehicle_type = character(),
      route_count = integer(),
      completed_deliveries = numeric(),
      audit_status = character(),
      stringsAsFactors = FALSE
    ))
  }

  deliveries <- stats::aggregate(
    completed_delivery_rows ~ delivery_mode + traffic_scope_source + vehicle_type_clean,
    data = vehicle_scope,
    FUN = function(x) sum(as.numeric(x), na.rm = TRUE)
  )
  routes <- stats::aggregate(
    route_key ~ delivery_mode + traffic_scope_source + vehicle_type_clean,
    data = vehicle_scope,
    FUN = function(x) length(unique(x[!is.na(x) & x != ""]))
  )
  names(deliveries)[names(deliveries) == "completed_delivery_rows"] <- "completed_deliveries"
  names(routes)[names(routes) == "route_key"] <- "route_count"

  audit <- merge(
    routes,
    deliveries,
    by = c("delivery_mode", "traffic_scope_source", "vehicle_type_clean"),
    all = TRUE
  )
  audit$vehicle_type <- audit$vehicle_type_clean
  audit$audit_status <- audit_status
  audit[, c(
    "delivery_mode",
    "traffic_scope_source",
    "vehicle_type",
    "route_count",
    "completed_deliveries",
    "audit_status"
  )]
}

build_delivery_vehicle_congestion_pressure_notes <- function(pressure,
                                                             comparison,
                                                             assumptions) {
  home <- pressure[
    pressure$delivery_mode == "home_delivery" &
      pressure$occupancy_scenario == "baseline_delivery_van",
    ,
    drop = FALSE
  ][1, , drop = FALSE]
  ccny <- pressure[
    pressure$delivery_mode == "ccny" &
      pressure$occupancy_scenario == "baseline_delivery_van",
    ,
    drop = FALSE
  ][1, , drop = FALSE]

  c(
    "# Delivery-Vehicle Congestion Pressure Index",
    "",
    "## Purpose",
    "",
    "This first-pass exploratory index estimates delivery-vehicle traffic pressure as vehicle footprint-minutes in the central-7 comparison scope.",
    "",
    "The calculation follows `I = sum_i(T_i * OccV_i)`, where `T_i` is delivery-company vehicle minutes for vehicle type `i` and `OccV_i` is road occupancy represented as vehicle footprint area.",
    "",
    "## Scope",
    "",
    "- Traffic included: delivery vehicles only.",
    "- Traffic excluded: customer pickup cars, without-CCNY counterfactual travel, queueing, speed delay, lane capacity, and intersection effects.",
    paste0("- Area context X: ", round(home$X_area_km2, 3), " km2 central-7 / 3 km postcode-centroid catchment."),
    "- Home delivery time uses the strict Pickup-to-Return estimator from the existing delivery-time diagnostic.",
    "- CCNY time uses `ccny_RouteStart` to `ccny_RouteEnd` for routes where all pickup stops are in the central 7.",
    "",
    "## Occupancy Assumption",
    "",
    paste0("- Baseline delivery van footprint: ", assumptions$length_m[assumptions$occupancy_scenario == "baseline_delivery_van"], " m * ", assumptions$width_m[assumptions$occupancy_scenario == "baseline_delivery_van"], " m = ", assumptions$occv_m2[assumptions$occupancy_scenario == "baseline_delivery_van"], " m2."),
    "- Compact and large van assumptions are retained as sensitivity rows.",
    "- Vehicle dimensions are first-pass analyst assumptions and should be replaced with operator vehicle-spec data if available.",
    "",
    "## Results",
    "",
    paste0("- Home delivery baseline: ", round(home$congestion_pressure_m2_min_per_delivery, 2), " m2-min per completed delivery."),
    paste0("- CCNY baseline: ", round(ccny$congestion_pressure_m2_min_per_delivery, 2), " m2-min per completed delivery."),
    paste0("- In square-metre-hours, home delivery is ", round(home$congestion_pressure_sqm_hour_per_delivery, 2), " sqm-hour per completed delivery and CCNY is ", round(ccny$congestion_pressure_sqm_hour_per_delivery, 2), " sqm-hour per completed delivery."),
    paste0("- Home delivery is ", round(comparison$home_vs_ccny_congestion_pressure_ratio, 2), " times higher than CCNY on the baseline delivery-vehicle pressure index."),
    "",
    "Because both modes currently use the same delivery-van footprint assumption, the home-vs-CCNY index ratio equals the delivery-company minutes-per-delivery ratio.",
    "",
    "## Guardrails",
    "",
    "- This is not a network congestion model.",
    "- It does not estimate queue formation, speed delay, lane saturation, intersection delay, or final traffic impact.",
    "- It should not be used as a final net-impact claim.",
    "- Customer travel is intentionally outside this first version.",
    "",
    "## Source Outputs",
    "",
    "- `outputs/08_exploratory_analysis/traffic_congestion/tables/delivery_vehicle_congestion_pressure_central7.csv`",
    "- `outputs/08_exploratory_analysis/traffic_congestion/tables/vehicle_occupancy_assumptions.csv`",
    "- `outputs/08_exploratory_analysis/traffic_congestion/tables/delivery_vehicle_congestion_pressure_comparison.csv`",
    "- `outputs/08_exploratory_analysis/traffic_congestion/audit/unmapped_vehicle_type_audit.csv`"
  )
}

build_delivery_vehicle_congestion_pressure_brief <- function(comparison,
                                                             assumptions) {
  baseline <- assumptions[assumptions$occupancy_scenario == "baseline_delivery_van", , drop = FALSE]
  c(
    "# Delivery-Vehicle Congestion Pressure First Pass",
    "",
    "## Finding",
    "",
    paste0("- Baseline delivery-van road occupancy is ", baseline$occv_m2, " m2, calculated as ", baseline$length_m, " m length * ", baseline$width_m, " m width."),
    paste0("- Home delivery: ", round(comparison$home_congestion_pressure_m2_min_per_delivery, 2), " m2-min per completed delivery."),
    paste0("- CCNY: ", round(comparison$ccny_congestion_pressure_m2_min_per_delivery, 2), " m2-min per completed delivery."),
    paste0("- Equivalent square-metre-hour values: home delivery ", round(comparison$home_congestion_pressure_sqm_hour_per_delivery, 2), " sqm-hour per completed delivery; CCNY ", round(comparison$ccny_congestion_pressure_sqm_hour_per_delivery, 2), " sqm-hour per completed delivery."),
    paste0("- Home delivery is ", round(comparison$home_vs_ccny_congestion_pressure_ratio, 2), " times higher than CCNY on this first-pass delivery-vehicle congestion-pressure index."),
    "",
    "## Method In Brief",
    "",
    "- Formula: `I = sum_i(T_i * OccV_i)`.",
    "- `T_i` is delivery-company vehicle minutes from the existing central-7 delivery-time comparison.",
    "- `OccV_i` is vehicle footprint area for delivery vans.",
    "- The first version includes delivery vehicles only; customer pickup cars and without-CCNY counterfactual traffic are excluded.",
    "",
    "## Guardrails",
    "",
    "- This is exploratory footprint-minute arithmetic, not a network congestion model.",
    "- It does not estimate queue formation, delay, traffic speed, lane capacity, or final net impact.",
    "- Vehicle dimensions are first-pass analyst assumptions pending operator vehicle-spec data.",
    "",
    "## Where To Find Details",
    "",
    "- `outputs/08_exploratory_analysis/traffic_congestion/tables/delivery_vehicle_congestion_pressure_central7.csv`",
    "- `outputs/08_exploratory_analysis/traffic_congestion/tables/delivery_vehicle_congestion_pressure_comparison.csv`",
    "- `outputs/08_exploratory_analysis/traffic_congestion/docs/delivery_vehicle_congestion_pressure_notes.md`"
  )
}

congestion_safe_divide <- function(numerator, denominator) {
  out <- rep(NA_real_, length(numerator))
  valid <- !is.na(numerator) & !is.na(denominator) & denominator != 0
  out[valid] <- numerator[valid] / denominator[valid]
  out
}
