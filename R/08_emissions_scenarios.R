emissions_scenarios <- function(analysis_tables,
                                config = codezero_config(),
                                operational_efficiency = NULL,
                                payload_comparability = NULL,
                                pickup_area_coverage = NULL) {
  ensure_codezero_output_stage(config, "decision_outputs", subdirs = c("tables", "figures", "briefs"))

  decision_tables_dir <- codezero_output_stage_dir(config, "decision_outputs", "tables")
  decision_briefs_dir <- codezero_output_stage_dir(config, "decision_outputs", "briefs")

  route_scopes <- build_electric_van_ghg_route_scopes(
    operational_efficiency = operational_efficiency,
    payload_comparability = payload_comparability,
    config = config
  )
  assumptions <- electric_van_ghg_assumptions()
  route_detail <- build_electric_van_ghg_route_detail(route_scopes, assumptions)
  ghg_by_mode <- build_electric_van_ghg_by_mode(route_detail)
  brief <- build_electric_van_ghg_brief(ghg_by_mode, assumptions)

  pm_scope_mode_inputs <- build_delivery_van_pm_scope_mode_inputs(
    route_scopes = route_scopes,
    pickup_area_coverage = pickup_area_coverage,
    config = config
  )
  pm_assumptions <- delivery_van_pm_assumptions()
  pm_by_scope_mode <- build_delivery_van_pm_by_scope_mode(pm_scope_mode_inputs, pm_assumptions)
  pm_brief <- build_delivery_van_pm_brief(pm_by_scope_mode, pm_assumptions)

  write.csv(
    ghg_by_mode,
    file.path(decision_tables_dir, "electric_van_ghg_by_mode.csv"),
    row.names = FALSE
  )
  write.csv(
    assumptions,
    file.path(decision_tables_dir, "electric_van_ghg_assumptions.csv"),
    row.names = FALSE
  )
  write.csv(
    route_detail,
    file.path(decision_tables_dir, "electric_van_ghg_route_detail.csv"),
    row.names = FALSE
  )
  writeLines(
    brief,
    file.path(decision_briefs_dir, "electric_van_ghg_first_pass.md")
  )
  write.csv(
    pm_assumptions,
    file.path(decision_tables_dir, "delivery_van_pm_assumptions.csv"),
    row.names = FALSE
  )
  write.csv(
    pm_by_scope_mode,
    file.path(decision_tables_dir, "delivery_van_pm_by_scope_mode.csv"),
    row.names = FALSE
  )
  writeLines(
    pm_brief,
    file.path(decision_briefs_dir, "delivery_van_pm_first_pass.md")
  )

  list(
    claim_family = "emissions_scenarios",
    purpose = "Estimate first-pass delivery-van GHG and PM under transparent route-distance and emission-factor assumptions.",
    electric_van_ghg_by_mode = ghg_by_mode,
    electric_van_ghg_assumptions = assumptions,
    electric_van_ghg_route_detail = route_detail,
    electric_van_ghg_brief = brief,
    delivery_van_pm_by_scope_mode = pm_by_scope_mode,
    delivery_van_pm_assumptions = pm_assumptions,
    delivery_van_pm_brief = pm_brief,
    output_dir = codezero_output_stage_dir(config, "decision_outputs")
  )
}

electric_van_ghg_assumptions <- function() {
  data.frame(
    emissions_scenario = c(
      "baseline_nve_2024",
      "winter_load_nve_2024",
      "baseline_nve_2023",
      "winter_load_nve_2023"
    ),
    scenario_role = c(
      "headline_baseline",
      "winter_load_sensitivity",
      "grid_factor_sensitivity",
      "winter_load_and_grid_factor_sensitivity"
    ),
    kwh_per_km = c(0.40, 0.50, 0.40, 0.50),
    electric_van_energy_basis = c(
      "Ford E-Transit first-pass baseline assumption; replace with charger or telematics kWh/km if obtained.",
      "Ford E-Transit winter/load sensitivity for pilot routes running through winter and carrying payload for part of the route.",
      "Ford E-Transit first-pass baseline assumption; replace with charger or telematics kWh/km if obtained.",
      "Ford E-Transit winter/load sensitivity for pilot routes running through winter and carrying payload for part of the route."
    ),
    grid_gco2e_per_kwh = c(11.85, 11.85, 15, 15),
    grid_factor_source = c(
      "NVE 2024 klimadeklarasjon for fysisk levert strøm",
      "NVE 2024 klimadeklarasjon for fysisk levert strøm",
      "NVE 2023 klimadeklarasjon for fysisk levert strøm",
      "NVE 2023 klimadeklarasjon for fysisk levert strøm"
    ),
    grid_factor_unit = rep("g CO2e/kWh", 4),
    grid_factor_accounting_boundary = rep("location_based_physical_electricity", 4),
    tailpipe_gco2e_per_km = rep(0, 4),
    fossil_comparator_gco2_per_km = rep(146, 4),
    fossil_comparator_role = rep("context_only_not_applied_to_electric_vans", 4),
    fuel_classification_basis = rep("analyst_override_all_pilot_vans_electric", 4),
    ready_for_final_net_impact_claim = rep(FALSE, 4),
    stringsAsFactors = FALSE
  )
}

build_electric_van_ghg_route_scopes <- function(operational_efficiency = NULL,
                                                payload_comparability = NULL,
                                                config = codezero_config()) {
  full_scope <- load_electric_van_full_scope_routes(operational_efficiency, config)
  payload_scope <- load_electric_van_payload_harmonized_routes(payload_comparability, config)

  full_scope <- normalize_electric_van_route_scope(
    full_scope,
    scenario = "full_oslo_pilot_scope",
    scope_role = "headline"
  )
  payload_scope <- normalize_electric_van_route_scope(
    payload_scope,
    scenario = "payload_harmonized_scope",
    scope_role = "payload_harmonized_sensitivity"
  )

  dplyr::bind_rows(full_scope, payload_scope)
}

load_electric_van_full_scope_routes <- function(operational_efficiency = NULL,
                                                config = codezero_config()) {
  if (!is.null(operational_efficiency$operational_efficiency_analysis_master)) {
    return(operational_efficiency$operational_efficiency_analysis_master)
  }

  path <- file.path(
    codezero_analysis_ready_topic_dir(config, "data", "operational_efficiency"),
    "operational_efficiency_routes.csv"
  )
  if (!file.exists(path)) {
    stop("Missing operational-efficiency route table for emissions scenarios: ", path, call. = FALSE)
  }
  read.csv(path, stringsAsFactors = FALSE)
}

load_electric_van_payload_harmonized_routes <- function(payload_comparability = NULL,
                                                        config = codezero_config()) {
  if (!is.null(payload_comparability$payload_harmonized_routes)) {
    return(payload_comparability$payload_harmonized_routes)
  }

  path <- file.path(
    codezero_output_stage_dir(config, "analysis_ready", "data"),
    "payload_harmonized",
    "operational_efficiency_routes_payload_harmonized_ccny_p95.csv"
  )
  if (!file.exists(path)) {
    stop("Missing payload-harmonized route table for emissions scenarios: ", path, call. = FALSE)
  }
  read.csv(path, stringsAsFactors = FALSE)
}

normalize_electric_van_route_scope <- function(routes, scenario, scope_role) {
  required <- c("delivery_mode", "route_key", "completed_delivery_rows", "route_distance_km")
  missing <- setdiff(required, names(routes))
  if (length(missing) > 0) {
    stop("Route table is missing required emissions columns: ", paste(missing, collapse = ", "), call. = FALSE)
  }

  routes |>
    dplyr::filter(delivery_mode %in% c("ccny", "home_delivery")) |>
    dplyr::mutate(
      scenario = scenario,
      scope_role = scope_role,
      route_key = as.character(route_key),
      completed_delivery_rows = as.numeric(completed_delivery_rows),
      route_distance_km = as.numeric(route_distance_km),
      emissions_vehicle_type = "electric_delivery_van"
    ) |>
    dplyr::filter(
      !is.na(route_distance_km),
      !is.na(completed_delivery_rows),
      completed_delivery_rows > 0
    )
}

build_electric_van_ghg_route_detail <- function(route_scopes, assumptions) {
  route_scopes$cross_join_key <- 1
  assumptions$cross_join_key <- 1

  route_detail <- dplyr::left_join(route_scopes, assumptions, by = "cross_join_key", relationship = "many-to-many") |>
    dplyr::select(-cross_join_key) |>
    dplyr::mutate(
      van_gco2e_per_km = kwh_per_km * grid_gco2e_per_kwh,
      route_van_gco2e = route_distance_km * van_gco2e_per_km,
      route_tailpipe_gco2e = route_distance_km * tailpipe_gco2e_per_km,
      route_van_gco2e_per_delivery = emissions_safe_divide(route_van_gco2e, completed_delivery_rows),
      route_tailpipe_gco2e_per_delivery = emissions_safe_divide(route_tailpipe_gco2e, completed_delivery_rows),
      route_fossil_comparator_gco2 = route_distance_km * fossil_comparator_gco2_per_km,
      route_fossil_comparator_gco2_per_delivery = emissions_safe_divide(
        route_fossil_comparator_gco2,
        completed_delivery_rows
      ),
      electric_share_of_146_per_km = emissions_safe_divide(van_gco2e_per_km, fossil_comparator_gco2_per_km),
      interpretation_status = "first_pass_delivery_van_ghg_not_final_net_impact"
    )

  route_detail |>
    dplyr::select(
      scenario,
      scope_role,
      delivery_mode,
      route_key,
      emissions_scenario,
      scenario_role,
      route_distance_km,
      completed_delivery_rows,
      emissions_vehicle_type,
      fuel_classification_basis,
      kwh_per_km,
      electric_van_energy_basis,
      grid_gco2e_per_kwh,
      grid_factor_source,
      grid_factor_unit,
      grid_factor_accounting_boundary,
      van_gco2e_per_km,
      route_van_gco2e,
      route_van_gco2e_per_delivery,
      tailpipe_gco2e_per_km,
      route_tailpipe_gco2e,
      route_tailpipe_gco2e_per_delivery,
      fossil_comparator_gco2_per_km,
      route_fossil_comparator_gco2,
      route_fossil_comparator_gco2_per_delivery,
      electric_share_of_146_per_km,
      fossil_comparator_role,
      ready_for_final_net_impact_claim,
      interpretation_status
    )
}

build_electric_van_ghg_by_mode <- function(route_detail) {
  route_detail |>
    dplyr::group_by(
      scenario,
      scope_role,
      delivery_mode,
      emissions_scenario,
      scenario_role,
      kwh_per_km,
      grid_gco2e_per_kwh,
      grid_factor_source,
      grid_factor_unit,
      grid_factor_accounting_boundary,
      van_gco2e_per_km,
      tailpipe_gco2e_per_km,
      fossil_comparator_gco2_per_km,
      electric_share_of_146_per_km,
      fuel_classification_basis,
      fossil_comparator_role,
      ready_for_final_net_impact_claim,
      interpretation_status
    ) |>
    dplyr::summarise(
      route_count = dplyr::n(),
      total_deliveries = sum(completed_delivery_rows, na.rm = TRUE),
      total_route_km = sum(route_distance_km, na.rm = TRUE),
      aggregate_km_per_delivery = emissions_safe_divide(total_route_km, total_deliveries),
      total_van_gco2e = sum(route_van_gco2e, na.rm = TRUE),
      total_tailpipe_gco2e = sum(route_tailpipe_gco2e, na.rm = TRUE),
      total_fossil_comparator_gco2 = sum(route_fossil_comparator_gco2, na.rm = TRUE),
      van_gco2e_per_delivery = emissions_safe_divide(total_van_gco2e, total_deliveries),
      tailpipe_gco2e_per_delivery = emissions_safe_divide(total_tailpipe_gco2e, total_deliveries),
      fossil_comparator_gco2_per_delivery = emissions_safe_divide(
        total_fossil_comparator_gco2,
        total_deliveries
      ),
      .groups = "drop"
    ) |>
    dplyr::arrange(
      factor(scenario, levels = c("full_oslo_pilot_scope", "payload_harmonized_scope")),
      delivery_mode,
      factor(
        emissions_scenario,
        levels = c(
          "baseline_nve_2024",
          "winter_load_nve_2024",
          "baseline_nve_2023",
          "winter_load_nve_2023"
        )
      )
    )
}

build_electric_van_ghg_brief <- function(ghg_by_mode, assumptions) {
  headline <- ghg_by_mode |>
    dplyr::filter(scenario == "full_oslo_pilot_scope", emissions_scenario == "baseline_nve_2024")
  winter <- ghg_by_mode |>
    dplyr::filter(scenario == "full_oslo_pilot_scope", emissions_scenario == "winter_load_nve_2024")
  payload <- ghg_by_mode |>
    dplyr::filter(scenario == "payload_harmonized_scope", emissions_scenario == "baseline_nve_2024")

  ccny_headline <- emissions_row_for(headline, "ccny")
  home_headline <- emissions_row_for(headline, "home_delivery")
  ccny_winter <- emissions_row_for(winter, "ccny")
  home_winter <- emissions_row_for(winter, "home_delivery")
  ccny_payload <- emissions_row_for(payload, "ccny")
  home_payload <- emissions_row_for(payload, "home_delivery")
  baseline <- assumptions[assumptions$emissions_scenario == "baseline_nve_2024", , drop = FALSE]
  winter_assumption <- assumptions[assumptions$emissions_scenario == "winter_load_nve_2024", , drop = FALSE]

  c(
    "# Electric Van GHG First Pass",
    "",
    "## Finding",
    "",
    paste0(
      "- Full Oslo/pilot scope baseline: CCNY is ",
      emissions_fmt(ccny_headline$van_gco2e_per_delivery, 1),
      " g CO2e per delivery; home delivery is ",
      emissions_fmt(home_headline$van_gco2e_per_delivery, 1),
      " g CO2e per delivery."
    ),
    paste0(
      "- The baseline electric-van intensity is ",
      emissions_fmt(ccny_headline$van_gco2e_per_km, 2),
      " g CO2e/km, which is ",
      emissions_fmt(100 * ccny_headline$electric_share_of_146_per_km, 1),
      "% of the retained 146 g/km fossil comparator."
    ),
    paste0(
      "- Winter/load sensitivity using the same NVE 2024 grid factor gives CCNY ",
      emissions_fmt(ccny_winter$van_gco2e_per_delivery, 1),
      " g CO2e per delivery and home delivery ",
      emissions_fmt(home_winter$van_gco2e_per_delivery, 1),
      " g CO2e per delivery."
    ),
    paste0(
      "- Payload-harmonized baseline sensitivity: CCNY is ",
      emissions_fmt(ccny_payload$van_gco2e_per_delivery, 1),
      " g CO2e per delivery; home delivery is ",
      emissions_fmt(home_payload$van_gco2e_per_delivery, 1),
      " g CO2e per delivery."
    ),
    "",
    "## Method",
    "",
    "- All pilot delivery vans are treated as electric using `analyst_override_all_pilot_vans_electric`, because project information says the pilot used electric vans even though source route tags are inconsistent.",
    paste0(
      "- Baseline electric van energy use is ",
      emissions_fmt(baseline$kwh_per_km, 2),
      " kWh/km. Winter/load sensitivity is ",
      emissions_fmt(winter_assumption$kwh_per_km, 2),
      " kWh/km."
    ),
    paste0(
      "- Baseline electricity factor is ",
      emissions_fmt(baseline$grid_gco2e_per_kwh, 2),
      " g CO2e/kWh from NVE's 2024 klimadeklarasjon for fysisk levert strøm."
    ),
    "- Formula: `van_gCO2e_per_km = kWh_per_km * grid_gCO2e_per_kWh`; `van_gCO2e_per_delivery = total_van_gCO2e / completed_deliveries`.",
    "- Electric van tailpipe emissions are reported as 0 g CO2e/km; electricity-related emissions are reported separately.",
    "",
    "## Comparator",
    "",
    "- The 146 g/km value is not applied to electric vans. It is retained only as a fossil vehicle comparator for context.",
    "- NVE's klimadeklarasjon is used for the headline because it represents location-based physical electricity. NVE's varedeklarasjon is not used as the headline because it is market/residual accounting and does not describe the physical electricity in the socket.",
    "",
    "## Guardrails",
    "",
    "- This is a first-pass delivery-van GHG estimate only.",
    "- It is not a final net-impact result because customer pickup travel and without-CCNY counterfactual emissions are not included here.",
    "- Replace the kWh/km assumptions with charger-meter or Ford telematics data if those become available.",
    "",
    "## Files",
    "",
    "- `outputs/12_decision_outputs/tables/electric_van_ghg_by_mode.csv`",
    "- `outputs/12_decision_outputs/tables/electric_van_ghg_assumptions.csv`",
    "- `outputs/12_decision_outputs/tables/electric_van_ghg_route_detail.csv`"
  )
}

delivery_van_pm_assumptions <- function() {
  data.frame(
    pm_scenario = c(
      "low_freely_driving_ssb_provisional",
      "baseline_midpoint_ssb_provisional",
      "high_50kmh_ssb_provisional"
    ),
    scenario_role = c(
      "low_freely_driving_sensitivity",
      "headline_midpoint_baseline",
      "high_50kmh_sensitivity"
    ),
    pm_g_per_km = c(0.02, 0.025, 0.03),
    pm_factor_basis = c(
      "User-provided SSB van PM factor for freely driving conditions.",
      "Midpoint between user-provided SSB van PM factors for freely driving and 50 km/h conditions because route-level speed/congestion is unavailable.",
      "User-provided SSB van PM factor for 50 km/h conditions."
    ),
    pm_factor_source_status = rep("provisional_user_provided_ssb_numbers_exact_source_pending", 3),
    pm_factor_definition_status = rep("not_confirmed_whether_exhaust_only_or_total_pm", 3),
    pm_factor_unit = rep("g PM/km", 3),
    ready_for_final_net_impact_claim = rep(FALSE, 3),
    stringsAsFactors = FALSE
  )
}

build_delivery_van_pm_scope_mode_inputs <- function(route_scopes,
                                                    pickup_area_coverage = NULL,
                                                    config = codezero_config()) {
  full_and_payload <- route_scopes |>
    dplyr::group_by(scenario, scope_role, delivery_mode) |>
    dplyr::summarise(
      route_count = dplyr::n(),
      total_deliveries = sum(completed_delivery_rows, na.rm = TRUE),
      total_route_km = sum(route_distance_km, na.rm = TRUE),
      aggregate_km_per_delivery = emissions_safe_divide(total_route_km, total_deliveries),
      .groups = "drop"
    ) |>
    dplyr::mutate(
      sample_scope = scenario,
      sample_scope_label = dplyr::case_when(
        scenario == "full_oslo_pilot_scope" ~ "Full Oslo/pilot scope",
        scenario == "payload_harmonized_scope" ~ "Payload-harmonized ccny_p95 scope",
        TRUE ~ scenario
      ),
      sample_filter_rule = dplyr::case_when(
        scenario == "full_oslo_pilot_scope" ~ "All scoped CCNY and home-delivery routes with valid route km and completed deliveries.",
        scenario == "payload_harmonized_scope" ~ "Routes retained by the ccny_p95 payload common-support rule.",
        TRUE ~ "Route table scope."
      ),
      geography_track = NA_character_,
      pickup_point_group = NA_character_,
      catchment_radius_m = NA_real_,
      route_inclusion_rule = NA_character_,
      route_classification = NA_character_,
      spatial_geography_status = NA_character_,
      privacy_status = NA_character_,
      interpretation_status = "first_pass_delivery_van_pm_not_final_net_impact"
    ) |>
    dplyr::select(
      sample_scope,
      scope_role,
      sample_scope_label,
      sample_filter_rule,
      delivery_mode,
      route_count,
      total_deliveries,
      total_route_km,
      aggregate_km_per_delivery,
      geography_track,
      pickup_point_group,
      catchment_radius_m,
      route_inclusion_rule,
      route_classification,
      spatial_geography_status,
      privacy_status,
      interpretation_status
    )

  central7_3km <- build_delivery_van_pm_central7_3km_scope(pickup_area_coverage, config)

  dplyr::bind_rows(full_and_payload, central7_3km) |>
    dplyr::arrange(
      factor(
        sample_scope,
        levels = c("full_oslo_pilot_scope", "payload_harmonized_scope", "central7_3km_catchment_scope")
      ),
      delivery_mode
    )
}

build_delivery_van_pm_central7_3km_scope <- function(pickup_area_coverage = NULL,
                                                     config = codezero_config()) {
  benchmark <- load_delivery_van_pm_area_benchmark(pickup_area_coverage, config)
  required <- c(
    "operational_scope",
    "delivery_mode",
    "geography_track",
    "pickup_point_group",
    "catchment_radius_m",
    "route_inclusion_rule",
    "route_classification",
    "route_count",
    "delivery_count",
    "total_route_km",
    "km_per_delivery",
    "spatial_geography_status",
    "privacy_status",
    "interpretation_status"
  )
  missing <- setdiff(required, names(benchmark))
  if (length(missing) > 0) {
    stop("Pickup-area benchmark is missing required PM columns: ", paste(missing, collapse = ", "), call. = FALSE)
  }

  rows <- benchmark |>
    dplyr::filter(
      operational_scope == "full_oslo_pilot_scope",
      pickup_point_group == "central_7_pickup_points",
      catchment_radius_m == 3000,
      (
        delivery_mode == "ccny" &
          route_inclusion_rule == "all_ccny_pickup_stops_in_central_7" &
          route_classification == "all_pickup_stops_in_central_7"
      ) |
        (
          delivery_mode == "home_delivery" &
            geography_track == "publishable_postcode_centroid_first_pass" &
            route_inclusion_rule == "all_stops_inside_selected_catchment" &
            route_classification == "all_stops_inside_selected_catchment"
        ),
      !is.na(route_count),
      !is.na(delivery_count),
      !is.na(total_route_km),
      route_count > 0,
      delivery_count > 0
    )

  if (nrow(rows) != 2) {
    stop(
      "Expected exactly two central-7 / 3 km PM benchmark rows, found ",
      nrow(rows),
      ".",
      call. = FALSE
    )
  }

  rows |>
    dplyr::transmute(
      sample_scope = "central7_3km_catchment_scope",
      scope_role = "central7_3km_primary_area_filter",
      sample_scope_label = "Central 7 pickup points, 3 km catchment",
      sample_filter_rule = dplyr::case_when(
        delivery_mode == "ccny" ~ "CCNY routes where all pickup stops are in the central 7 pickup-point group.",
        delivery_mode == "home_delivery" ~ "Home-delivery routes where all publishable postcode-centroid stop proxies are inside the central-7 / 3 km catchment.",
        TRUE ~ "Central-7 / 3 km primary area filter."
      ),
      delivery_mode,
      route_count,
      total_deliveries = delivery_count,
      total_route_km,
      aggregate_km_per_delivery = emissions_safe_divide(total_route_km, delivery_count),
      geography_track,
      pickup_point_group,
      catchment_radius_m,
      route_inclusion_rule,
      route_classification,
      spatial_geography_status,
      privacy_status,
      interpretation_status = "first_pass_delivery_van_pm_central7_3km_area_filter_not_final_net_impact"
    )
}

load_delivery_van_pm_area_benchmark <- function(pickup_area_coverage = NULL,
                                                config = codezero_config()) {
  if (!is.null(pickup_area_coverage$area_normalized_benchmark)) {
    return(pickup_area_coverage$area_normalized_benchmark)
  }

  path <- file.path(
    codezero_output_stage_dir(config, "exploratory_analysis"),
    "pickup_area_coverage",
    "tables",
    "ccny_home_delivery_area_normalized_benchmark.csv"
  )
  if (!file.exists(path)) {
    stop("Missing pickup-area benchmark table for PM scenarios: ", path, call. = FALSE)
  }
  read.csv(path, stringsAsFactors = FALSE)
}

build_delivery_van_pm_by_scope_mode <- function(scope_mode_inputs, assumptions) {
  scope_mode_inputs$cross_join_key <- 1
  assumptions$cross_join_key <- 1
  low_factor <- assumptions$pm_g_per_km[assumptions$pm_scenario == "low_freely_driving_ssb_provisional"][[1]]
  baseline_factor <- assumptions$pm_g_per_km[assumptions$pm_scenario == "baseline_midpoint_ssb_provisional"][[1]]
  high_factor <- assumptions$pm_g_per_km[assumptions$pm_scenario == "high_50kmh_ssb_provisional"][[1]]

  dplyr::left_join(scope_mode_inputs, assumptions, by = "cross_join_key", relationship = "many-to-many") |>
    dplyr::select(-cross_join_key) |>
    dplyr::mutate(
      total_pm_g = total_route_km * pm_g_per_km,
      pm_g_per_delivery = emissions_safe_divide(total_pm_g, total_deliveries),
      low_pm_g_per_delivery = aggregate_km_per_delivery * low_factor,
      baseline_pm_g_per_delivery = aggregate_km_per_delivery * baseline_factor,
      high_pm_g_per_delivery = aggregate_km_per_delivery * high_factor,
      low_total_pm_g = total_route_km * low_factor,
      baseline_total_pm_g = total_route_km * baseline_factor,
      high_total_pm_g = total_route_km * high_factor
    ) |>
    dplyr::arrange(
      factor(
        sample_scope,
        levels = c("full_oslo_pilot_scope", "payload_harmonized_scope", "central7_3km_catchment_scope")
      ),
      delivery_mode,
      factor(
        pm_scenario,
        levels = c(
          "low_freely_driving_ssb_provisional",
          "baseline_midpoint_ssb_provisional",
          "high_50kmh_ssb_provisional"
        )
      )
    )
}

build_delivery_van_pm_brief <- function(pm_by_scope_mode, assumptions) {
  baseline <- assumptions[assumptions$pm_scenario == "baseline_midpoint_ssb_provisional", , drop = FALSE]
  low <- assumptions[assumptions$pm_scenario == "low_freely_driving_ssb_provisional", , drop = FALSE]
  high <- assumptions[assumptions$pm_scenario == "high_50kmh_ssb_provisional", , drop = FALSE]

  full_ccny <- emissions_pm_row_for(pm_by_scope_mode, "full_oslo_pilot_scope", "ccny")
  full_home <- emissions_pm_row_for(pm_by_scope_mode, "full_oslo_pilot_scope", "home_delivery")
  payload_ccny <- emissions_pm_row_for(pm_by_scope_mode, "payload_harmonized_scope", "ccny")
  payload_home <- emissions_pm_row_for(pm_by_scope_mode, "payload_harmonized_scope", "home_delivery")
  central_ccny <- emissions_pm_row_for(pm_by_scope_mode, "central7_3km_catchment_scope", "ccny")
  central_home <- emissions_pm_row_for(pm_by_scope_mode, "central7_3km_catchment_scope", "home_delivery")

  c(
    "# Delivery Van PM First Pass",
    "",
    "## Finding",
    "",
    paste0(
      "- Full Oslo/pilot scope baseline: CCNY is ",
      emissions_fmt(full_ccny$pm_g_per_delivery, 4),
      " g PM per delivery; home delivery is ",
      emissions_fmt(full_home$pm_g_per_delivery, 4),
      " g PM per delivery."
    ),
    paste0(
      "- Payload-harmonized `ccny_p95` baseline: CCNY is ",
      emissions_fmt(payload_ccny$pm_g_per_delivery, 4),
      " g PM per delivery; home delivery is ",
      emissions_fmt(payload_home$pm_g_per_delivery, 4),
      " g PM per delivery."
    ),
    paste0(
      "- Central 7 / 3 km baseline: CCNY is ",
      emissions_fmt(central_ccny$pm_g_per_delivery, 4),
      " g PM per delivery; home delivery is ",
      emissions_fmt(central_home$pm_g_per_delivery, 4),
      " g PM per delivery."
    ),
    "",
    "## Method",
    "",
    paste0(
      "- Baseline PM factor is ",
      emissions_fmt(baseline$pm_g_per_km, 3),
      " g PM/km, the midpoint between provisional user-provided SSB van PM factors of ",
      emissions_fmt(low$pm_g_per_km, 3),
      " and ",
      emissions_fmt(high$pm_g_per_km, 3),
      " g PM/km."
    ),
    "- Formula: `pm_g_per_delivery = total_route_km * pm_g_per_km / completed_deliveries`.",
    "- Full and payload-harmonized scopes use the operational route tables. The central 7 / 3 km scope uses the pickup-area benchmark: CCNY routes with all pickup stops in the central 7, and home-delivery routes with all publishable postcode-centroid stop proxies inside the selected catchment.",
    "",
    "## Guardrails",
    "",
    "- This is first-pass delivery-van PM arithmetic, not a final net-impact result.",
    "- Customer pickup travel and without-CCNY counterfactual emissions are not included.",
    "- The exact SSB source table/link still needs to be attached. Until then, the factors are recorded as provisional user-provided SSB assumptions.",
    "- Do not describe the SSB factors as tailpipe-only or total PM until the source definition is confirmed.",
    "- The central 7 / 3 km sample is exploratory and tied to postcode-centroid catchment filtering, not exact home-address geography or walking-network service areas.",
    "",
    "## Files",
    "",
    "- `outputs/12_decision_outputs/tables/delivery_van_pm_assumptions.csv`",
    "- `outputs/12_decision_outputs/tables/delivery_van_pm_by_scope_mode.csv`"
  )
}

emissions_pm_row_for <- function(data, sample_scope, delivery_mode) {
  row <- data[
    data$sample_scope == sample_scope &
      data$delivery_mode == delivery_mode &
      data$pm_scenario == "baseline_midpoint_ssb_provisional",
    ,
    drop = FALSE
  ]
  if (nrow(row) == 0) {
    stop(
      "Missing PM row for sample scope ",
      sample_scope,
      " and delivery mode ",
      delivery_mode,
      ".",
      call. = FALSE
    )
  }
  row[1, , drop = FALSE]
}

emissions_row_for <- function(data, delivery_mode) {
  row <- data[data$delivery_mode == delivery_mode, , drop = FALSE]
  if (nrow(row) == 0) {
    stop("Missing emissions row for delivery mode: ", delivery_mode, call. = FALSE)
  }
  row[1, , drop = FALSE]
}

emissions_safe_divide <- function(numerator, denominator) {
  ifelse(is.na(denominator) | denominator == 0, NA_real_, numerator / denominator)
}

emissions_fmt <- function(x, digits = 2) {
  format(round(as.numeric(x), digits), big.mark = ",", nsmall = digits, trim = TRUE)
}
