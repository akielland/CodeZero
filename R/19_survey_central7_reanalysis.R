run_survey_central7_reanalysis <- function(raw_data,
                                           analysis_tables,
                                           customer_behavior,
                                           modeling_results,
                                           config = codezero_config()) {
  output_dir <- file.path(
    codezero_output_stage_dir(config, "decision_outputs"),
    "customer_behavior_central7_survey_reanalysis"
  )
  tables_dir <- file.path(output_dir, "tables")
  audit_dir <- file.path(output_dir, "audit")
  docs_dir <- file.path(output_dir, "docs")
  for (directory in c(output_dir, tables_dir, audit_dir, docs_dir)) {
    dir.create(directory, recursive = TRUE, showWarnings = FALSE)
  }

  clean_bundle <- analysis_tables$clean_survey
  full_survey <- clean_bundle$survey_clean
  central_survey <- clean_bundle$survey_analysis
  if (is.null(full_survey) || is.null(central_survey)) {
    stop("Central-seven reanalysis requires both the full and analysis survey tables.", call. = FALSE)
  }
  if (nrow(full_survey) != 141 || nrow(central_survey) != 122) {
    stop("Central-seven reanalysis expected 141 full and 122 eligible survey records.", call. = FALSE)
  }

  descriptive_long <- build_survey_central7_descriptive_statistics(
    full_survey,
    central_survey,
    raw_data$survey_order_linkage,
    clean_bundle$survey_central7_scope_audit
  )
  descriptive_comparison <- build_survey_central7_descriptive_comparison(descriptive_long)
  current_footprint_comparison <- build_survey_central7_current_footprint_comparison(
    full_survey,
    modeling_results
  )
  counterfactual_comparison <- build_survey_central7_counterfactual_comparison(
    full_survey,
    analysis_tables,
    modeling_results,
    config
  )
  regenerated_outputs <- survey_central7_regenerated_output_manifest()
  manuscript_update <- build_survey_central7_manuscript_update(
    clean_bundle$survey_central7_scope_counts,
    descriptive_long,
    current_footprint_comparison,
    counterfactual_comparison
  )
  readme <- c(
    "# Central-Seven Survey Reanalysis Package",
    "",
    "This folder contains the formal rerun of every survey-driven analysis after excluding the 19 respondents linked to Ullern Idrettspark, Rosenholm, and Hauketo stasjon parkering.",
    "",
    "- The full 141-response survey remains unchanged and auditable.",
    "- The analysis survey contains 122 respondents verified at the seven central pickup points.",
    "- See `docs/manuscript_update.md` for findings and manuscript-ready interpretation.",
    "- See `tables/` for full-versus-central descriptive and scenario comparisons.",
    "- See `audit/` for the respondent scope decision and linkage checks.",
    "",
    "The files under `outputs/08_exploratory_analysis/initial_exploration/` are retained as the original all-site 141-response historical snapshot and should not be cited as current results. All current survey-driven outputs listed in `tables/regenerated_survey_output_manifest.csv` use the 122-response central-seven analysis sample.",
    "",
    "The operational Level 3 route populations and P3 models are not refit or changed by this survey eligibility update."
  )

  write.csv(
    clean_bundle$survey_central7_scope_counts,
    file.path(tables_dir, "survey_scope_counts_by_pickup_point.csv"),
    row.names = FALSE
  )
  write.csv(
    descriptive_long,
    file.path(tables_dir, "descriptive_statistics_full141_and_central122.csv"),
    row.names = FALSE
  )
  write.csv(
    descriptive_comparison,
    file.path(tables_dir, "descriptive_statistics_change_after_exclusion.csv"),
    row.names = FALSE
  )
  write.csv(
    current_footprint_comparison,
    file.path(tables_dir, "current_footprint_full141_vs_central122.csv"),
    row.names = FALSE
  )
  write.csv(
    counterfactual_comparison,
    file.path(tables_dir, "counterfactual_v2_full141_vs_central122.csv"),
    row.names = FALSE
  )
  write.csv(
    regenerated_outputs,
    file.path(tables_dir, "regenerated_survey_output_manifest.csv"),
    row.names = FALSE
  )
  write.csv(
    clean_bundle$survey_central7_scope_audit,
    file.path(audit_dir, "respondent_scope_audit.csv"),
    row.names = FALSE
  )
  write.csv(
    clean_bundle$survey_central7_linkage_checks,
    file.path(audit_dir, "survey_linkage_checks.csv"),
    row.names = FALSE
  )
  writeLines(manuscript_update, file.path(docs_dir, "manuscript_update.md"))
  writeLines(readme, file.path(output_dir, "README.md"))

  list(
    claim_family = "customer_behavior_central7_survey_reanalysis",
    purpose = "Exclude 19 cancelled-edge-site respondents from every survey-driven analysis while preserving the full source and audit trail.",
    descriptive_statistics = descriptive_long,
    descriptive_comparison = descriptive_comparison,
    current_footprint_comparison = current_footprint_comparison,
    counterfactual_comparison = counterfactual_comparison,
    manuscript_update = manuscript_update,
    output_dir = output_dir
  )
}

build_survey_central7_descriptive_statistics <- function(full_survey,
                                                         central_survey,
                                                         survey_order_linkage,
                                                         scope_audit) {
  dplyr::bind_rows(
    survey_central7_descriptive_one(full_survey, "full_141_historical"),
    survey_central7_descriptive_one(central_survey, "central7_122_current"),
    survey_central7_linked_order_descriptive(
      survey_order_linkage,
      scope_audit,
      "full_141_historical"
    ),
    survey_central7_linked_order_descriptive(
      survey_order_linkage,
      scope_audit[scope_audit$included_in_central_7 %in% TRUE, , drop = FALSE],
      "central7_122_current"
    )
  ) |>
    dplyr::arrange(metric_group, metric_id, sample_scope)
}

survey_central7_descriptive_one <- function(survey, sample_scope) {
  themes <- build_customer_survey_respondent_themes(survey)
  n_total <- nrow(themes)
  satisfaction <- themes$satisfaction_score
  nps <- themes$nps_score
  nps_answered <- is.finite(nps)
  satisfaction_answered <- is.finite(satisfaction) & satisfaction >= 1 & satisfaction <= 5
  any_pickup_car <- themes$pickup_used_any_car == 1 | themes$return_used_any_car == 1
  trip_answered <- !is.na(themes$pickup_trip_type) & themes$pickup_trip_type != ""
  combined_trip <- grepl("kombinert", tolower(themes$pickup_trip_type))
  travel_time_code <- survey_numeric_value(survey$var109)

  rows <- list(
    survey_central7_metric(sample_scope, "sample", "respondents", "Respondents", n_total, n_total, n_total, "count"),
    survey_central7_metric(sample_scope, "experience", "satisfaction_mean", "Mean satisfaction (1-5)", sum(satisfaction_answered), sum(satisfaction_answered), mean(satisfaction[satisfaction_answered]), "score"),
    survey_central7_metric(sample_scope, "experience", "satisfied_share", "Satisfied or very satisfied", sum(satisfaction >= 4, na.rm = TRUE), sum(satisfaction_answered), 100 * mean(satisfaction[satisfaction_answered] >= 4), "percent"),
    survey_central7_metric(sample_scope, "experience", "nps_mean", "Mean recommendation score (0-10)", sum(nps_answered), sum(nps_answered), mean(nps[nps_answered]), "score"),
    survey_central7_metric(sample_scope, "experience", "nps", "Net promoter score", sum(nps >= 9, na.rm = TRUE) - sum(nps <= 6, na.rm = TRUE), sum(nps_answered), 100 * (sum(nps >= 9, na.rm = TRUE) - sum(nps <= 6, na.rm = TRUE)) / sum(nps_answered), "nps_points"),
    survey_central7_metric(sample_scope, "mobility", "car_access_share", "Household car access", sum(themes$has_car_access, na.rm = TRUE), n_total, 100 * mean(themes$has_car_access, na.rm = TRUE), "percent"),
    survey_central7_metric(sample_scope, "mobility", "any_pickup_car_share", "Car used on either pickup leg", sum(any_pickup_car, na.rm = TRUE), n_total, 100 * mean(any_pickup_car, na.rm = TRUE), "percent"),
    survey_central7_metric(sample_scope, "mobility", "walk_to_pickup_share", "Walked to pickup point", sum(themes$pickup_used_walk == 1, na.rm = TRUE), n_total, 100 * mean(themes$pickup_used_walk == 1, na.rm = TRUE), "percent"),
    survey_central7_metric(sample_scope, "mobility", "combined_trip_share", "Pickup combined with other errands", sum(combined_trip & trip_answered, na.rm = TRUE), n_total, 100 * sum(combined_trip & trip_answered, na.rm = TRUE) / n_total, "percent"),
    survey_central7_metric(sample_scope, "mobility", "travel_time_le_10_share", "Reported one-way pickup time at most 10 minutes", sum(travel_time_code %in% c(1, 2), na.rm = TRUE), n_total, 100 * sum(travel_time_code %in% c(1, 2), na.rm = TRUE) / n_total, "percent"),
    survey_central7_metric(sample_scope, "without_ccny", "store_alternative_share", "Would use an IKEA store without CCNY", sum(themes$counterfactual_ikea_store == 1, na.rm = TRUE), n_total, 100 * mean(themes$counterfactual_ikea_store == 1, na.rm = TRUE), "percent"),
    survey_central7_metric(sample_scope, "without_ccny", "home_delivery_alternative_share", "Would use home delivery without CCNY", sum(themes$counterfactual_home_delivery == 1, na.rm = TRUE), n_total, 100 * mean(themes$counterfactual_home_delivery == 1, na.rm = TRUE), "percent")
  )
  dplyr::bind_rows(rows)
}

survey_central7_linked_order_descriptive <- function(linkage,
                                                     scope_audit,
                                                     sample_scope) {
  linkage <- as.data.frame(linkage, stringsAsFactors = FALSE)
  ids <- scope_audit$response_id
  keep <- as.character(linkage[["Response ID"]]) %in% ids &
    as.character(linkage$Status) == "Complete"
  selected <- linkage[keep, , drop = FALSE]
  weight <- survey_central7_number(selected[["Vekt i kg"]])
  items <- survey_central7_number(selected[["Antall items"]])

  dplyr::bind_rows(
    survey_central7_metric(sample_scope, "linked_order", "order_weight_mean_kg", "Mean linked order weight", sum(is.finite(weight)), sum(is.finite(weight)), mean(weight, na.rm = TRUE), "kg"),
    survey_central7_metric(sample_scope, "linked_order", "order_weight_median_kg", "Median linked order weight", sum(is.finite(weight)), sum(is.finite(weight)), stats::median(weight, na.rm = TRUE), "kg"),
    survey_central7_metric(sample_scope, "linked_order", "order_items_mean", "Mean linked item count", sum(is.finite(items)), sum(is.finite(items)), mean(items, na.rm = TRUE), "items"),
    survey_central7_metric(sample_scope, "linked_order", "order_items_median", "Median linked item count", sum(is.finite(items)), sum(is.finite(items)), stats::median(items, na.rm = TRUE), "items")
  )
}

survey_central7_metric <- function(sample_scope,
                                   metric_group,
                                   metric_id,
                                   metric_label,
                                   numerator_n,
                                   denominator_n,
                                   value,
                                   unit) {
  data.frame(
    sample_scope = sample_scope,
    metric_group = metric_group,
    metric_id = metric_id,
    metric_label = metric_label,
    numerator_n = as.numeric(numerator_n),
    denominator_n = as.numeric(denominator_n),
    value = round(as.numeric(value), 6),
    unit = unit,
    stringsAsFactors = FALSE
  )
}

survey_central7_number <- function(x) {
  suppressWarnings(as.numeric(gsub(",", ".", trimws(as.character(x)), fixed = TRUE)))
}

build_survey_central7_descriptive_comparison <- function(descriptive_long) {
  full <- descriptive_long[
    descriptive_long$sample_scope == "full_141_historical",
    c("metric_group", "metric_id", "metric_label", "denominator_n", "value", "unit"),
    drop = FALSE
  ]
  central <- descriptive_long[
    descriptive_long$sample_scope == "central7_122_current",
    c("metric_id", "denominator_n", "value"),
    drop = FALSE
  ]
  names(full)[names(full) == "denominator_n"] <- "full_141_denominator_n"
  names(full)[names(full) == "value"] <- "full_141_value"
  names(central)[names(central) == "denominator_n"] <- "central7_122_denominator_n"
  names(central)[names(central) == "value"] <- "central7_122_value"
  out <- dplyr::left_join(full, central, by = "metric_id")
  out$central_minus_full <- round(out$central7_122_value - out$full_141_value, 6)
  out
}

build_survey_central7_current_footprint_comparison <- function(full_survey,
                                                               modeling_results) {
  level3 <- modeling_results$home_delivery_stop_number_sensitivity$level3_p3_reporting_summary
  historical <- build_customer_current_footprint_level3_comparison(
    build_customer_current_footprint_survey_scenarios(full_survey),
    level3
  )
  current <- modeling_results$customer_current_footprint$level3_comparison
  historical <- historical[
    historical$scenario_id == "primary",
    ,
    drop = FALSE
  ]
  current <- current[current$scenario_id == "primary", , drop = FALSE]
  historical$survey_sample <- "full_141_historical"
  current$survey_sample <- "central7_122_current"
  dplyr::bind_rows(historical, current) |>
    dplyr::select(
      survey_sample,
      model_scope_id,
      model_scope_label,
      n_survey_records,
      n_mode_eligible,
      n_analysis_eligible,
      n_any_car,
      survey_any_car_share_pct,
      total_marginal_customer_car_km_in_survey,
      marginal_customer_car_km_per_order,
      observed_ccny_km_per_delivery,
      current_ccny_footprint_km_per_delivery,
      observed_home_km_per_delivery,
      p3_ccny_home_ratio,
      operational_level3_baseline_modified,
      p3_modified_or_refit
    ) |>
    dplyr::arrange(model_scope_id, survey_sample)
}

build_survey_central7_counterfactual_comparison <- function(full_survey,
                                                            analysis_tables,
                                                            modeling_results,
                                                            config) {
  level3 <- modeling_results$home_delivery_stop_number_sensitivity$level3_p3_reporting_summary
  historical_current <- build_customer_current_footprint_level3_comparison(
    build_customer_current_footprint_survey_scenarios(full_survey),
    level3
  )
  historical_themes <- build_customer_survey_respondent_themes(full_survey)
  store_route_audit <- build_counterfactual_v2_store_route_audit(
    load_customer_pickup_context(analysis_tables, config),
    config
  )
  store_distance_summary <- build_counterfactual_v2_store_distance_summary(store_route_audit)
  historical_car_share <- build_counterfactual_v2_store_car_share_audit(historical_themes)
  historical_components <- build_counterfactual_v2_components(
    historical_themes,
    level3,
    store_distance_summary,
    counterfactual_v2_scenario_spec(historical_car_share)
  )
  historical <- build_counterfactual_v2_level3_comparison(
    historical_components,
    historical_current
  )
  current <- modeling_results$customer_counterfactual_v2$level3_comparison
  keep <- c("primary", "central7_nearest_store")
  historical <- historical[historical$scenario_id %in% keep, , drop = FALSE]
  current <- current[current$scenario_id %in% keep, , drop = FALSE]
  historical$survey_sample <- "full_141_historical"
  current$survey_sample <- "central7_122_current"
  dplyr::bind_rows(historical, current) |>
    dplyr::select(
      survey_sample,
      model_scope_id,
      model_scope_label,
      scenario_id,
      scenario_role,
      n_survey_records,
      n_counterfactual_answered,
      store_choice_scenario,
      store_car_use_share_pct,
      store_route_roundtrip_km,
      home_delivery_km_per_order,
      current_ccny_footprint_km_per_delivery,
      counterfactual_vehicle_km_per_original_ccny_order,
      exploratory_counterfactual_minus_current_km_per_order,
      exploratory_current_to_counterfactual_ratio,
      operational_level3_baseline_modified,
      p3_modified_or_refit,
      ready_for_emissions_claim,
      ready_for_causal_claim,
      ready_for_final_net_impact_claim
    ) |>
    dplyr::arrange(model_scope_id, scenario_id, survey_sample)
}

survey_central7_regenerated_output_manifest <- function() {
  data.frame(
    output_area = c(
      "cleaned survey source and scope audit",
      "analysis-ready respondent tables",
      "survey descriptives and figures",
      "customer current-footprint v2",
      "without-CCNY counterfactual v2",
      "pickup-area survey support",
      "decision brief",
      "central-seven manuscript package",
      "legacy initial-exploration snapshot"
    ),
    path = c(
      "outputs/03_cleaned_data/",
      "outputs/07_analysis_ready/*/customer_behavior/",
      "outputs/08_exploratory_analysis/customer_behavior/",
      "outputs/08_exploratory_analysis/customer_behavior/current_footprint_v2/",
      "outputs/08_exploratory_analysis/customer_behavior/counterfactual_v2/",
      "outputs/11_sensitivity_validation/pickup_area_coverage/",
      "outputs/12_decision_outputs/briefs/customer_behavior_counterfactual_vehicle_km_v2.md",
      "outputs/12_decision_outputs/customer_behavior_central7_survey_reanalysis/",
      "outputs/08_exploratory_analysis/initial_exploration/"
    ),
    survey_sample = c(
      "141-response source retained; scope audit identifies 122 eligible respondents",
      rep("122 verified central-seven respondents", 7),
      "141 all-site respondents"
    ),
    status = c(
      "current_source_and_scope_definition",
      rep("current_regenerated", 7),
      "historical_not_overwritten_do_not_cite_as_current"
    ),
    stringsAsFactors = FALSE
  )
}

survey_central7_stat_value <- function(descriptive, scope, metric_id) {
  value <- descriptive$value[
    descriptive$sample_scope == scope & descriptive$metric_id == metric_id
  ]
  if (length(value) != 1) NA_real_ else value[[1]]
}

build_survey_central7_manuscript_update <- function(scope_counts,
                                                    descriptive,
                                                    current_footprint,
                                                    counterfactual) {
  central_scope <- "central7_122_current"
  full_scope <- "full_141_historical"
  central_current <- current_footprint[
    current_footprint$survey_sample == central_scope &
      current_footprint$model_scope_id == "central7_3km_l3",
    ,
    drop = FALSE
  ]
  central_counterfactual <- counterfactual[
    counterfactual$survey_sample == central_scope &
      counterfactual$model_scope_id == "central7_3km_l3" &
      counterfactual$scenario_id == "central7_nearest_store",
    ,
    drop = FALSE
  ]
  full_current <- current_footprint[
    current_footprint$survey_sample == full_scope &
      current_footprint$model_scope_id == "central7_3km_l3",
    ,
    drop = FALSE
  ]
  full_counterfactual <- counterfactual[
    counterfactual$survey_sample == full_scope &
      counterfactual$model_scope_id == "central7_3km_l3" &
      counterfactual$scenario_id == "central7_nearest_store",
    ,
    drop = FALSE
  ]
  excluded <- scope_counts[scope_counts$included_in_central_7 %in% FALSE, , drop = FALSE]
  excluded_lines <- paste0(
    "- ", excluded$pickup_point_name, ": ", excluded$survey_respondents, " respondents."
  )

  c(
    "# Manuscript Update: Central-Seven Survey Reanalysis",
    "",
    "## What Changed",
    "",
    "The questionnaire analyses now use 122 respondents verified at the seven central pickup points. Nineteen complete responses remain preserved in the source and audit trail but are excluded from analysis: five from Ullern Idrettspark, seven from Rosenholm, and seven from Hauketo stasjon parkering.",
    "",
    excluded_lines,
    "",
    "Eligibility was determined by matching `survey.sav` field `Vrid` to Excel `Response ID`, requiring Excel `Status = Complete`, and classifying Excel `Leveringspunkt` with the same pickup-point mapping used by the operational central-seven analysis. Address spelling and punctuation variants were normalized to one named pickup-point category; no site categories were combined beyond those address variants.",
    "",
    "This is a scope correction, not deletion. The full 141-response file remains available for historical comparison. The suburban sites were cancelled and are outside the central-seven publication lens. The analysis does not infer that every excluded respondent lives outside Oslo; home addresses were not used in the analytical outputs.",
    "",
    "## Updated Descriptive Findings",
    "",
    sprintf("- Satisfaction remains high: mean %.2f/5, with %.1f%% satisfied or very satisfied (historical all-site values: %.2f and %.1f%%).", survey_central7_stat_value(descriptive, central_scope, "satisfaction_mean"), survey_central7_stat_value(descriptive, central_scope, "satisfied_share"), survey_central7_stat_value(descriptive, full_scope, "satisfaction_mean"), survey_central7_stat_value(descriptive, full_scope, "satisfied_share")),
    sprintf("- Mean recommendation is %.2f/10 and NPS is %.1f (historical all-site: %.2f and %.1f).", survey_central7_stat_value(descriptive, central_scope, "nps_mean"), survey_central7_stat_value(descriptive, central_scope, "nps"), survey_central7_stat_value(descriptive, full_scope, "nps_mean"), survey_central7_stat_value(descriptive, full_scope, "nps")),
    sprintf("- Household car access falls to %.1f%% from %.1f%%, and car use on either pickup leg falls to %.1f%% from %.1f%%. This confirms that the 19 excluded edge-site respondents were unusually car-oriented.", survey_central7_stat_value(descriptive, central_scope, "car_access_share"), survey_central7_stat_value(descriptive, full_scope, "car_access_share"), survey_central7_stat_value(descriptive, central_scope, "any_pickup_car_share"), survey_central7_stat_value(descriptive, full_scope, "any_pickup_car_share")),
    sprintf("- %.1f%% combined pickup with other errands and %.1f%% reported at most ten minutes one way (historical all-site: %.1f%% and %.1f%%).", survey_central7_stat_value(descriptive, central_scope, "combined_trip_share"), survey_central7_stat_value(descriptive, central_scope, "travel_time_le_10_share"), survey_central7_stat_value(descriptive, full_scope, "combined_trip_share"), survey_central7_stat_value(descriptive, full_scope, "travel_time_le_10_share")),
    sprintf("- Without CCNY, %.1f%% selected an IKEA store and %.1f%% selected home delivery; these were %.1f%% and %.1f%% in the historical all-site sample.", survey_central7_stat_value(descriptive, central_scope, "store_alternative_share"), survey_central7_stat_value(descriptive, central_scope, "home_delivery_alternative_share"), survey_central7_stat_value(descriptive, full_scope, "store_alternative_share"), survey_central7_stat_value(descriptive, full_scope, "home_delivery_alternative_share")),
    sprintf("- Linked central-seven orders had mean weight %.1f kg (median %.1f) and mean %.2f items (median %.0f). Historical all-site means were %.1f kg and %.2f items.", survey_central7_stat_value(descriptive, central_scope, "order_weight_mean_kg"), survey_central7_stat_value(descriptive, central_scope, "order_weight_median_kg"), survey_central7_stat_value(descriptive, central_scope, "order_items_mean"), survey_central7_stat_value(descriptive, central_scope, "order_items_median"), survey_central7_stat_value(descriptive, full_scope, "order_weight_mean_kg"), survey_central7_stat_value(descriptive, full_scope, "order_items_mean")),
    "",
    "## Updated Survey-Based Vehicle-Km Scenarios",
    "",
    sprintf("- The primary current-footprint calculation now has %d survey records, %d mode-eligible records, and %d analysis-eligible records. Marginal customer car travel is %.6f km per eligible order-equivalent, down from %.6f with all 141 respondents.", central_current$n_survey_records, central_current$n_mode_eligible, central_current$n_analysis_eligible, central_current$marginal_customer_car_km_per_order, full_current$marginal_customer_car_km_per_order),
    sprintf("- In the central 7 / 3 km publication scope, observed CCNY route km plus the revised customer component is %.6f km per order-equivalent (route-only %.6f plus customer %.6f).", central_current$current_ccny_footprint_km_per_delivery, central_current$observed_ccny_km_per_delivery, central_current$marginal_customer_car_km_per_order),
    sprintf("- The publication-facing central-seven nearest-store without-CCNY scenario is %.6f vehicle-km per order-equivalent, versus %.6f for current CCNY; the arithmetic difference is +%.6f. With all 141 respondents the corresponding values were %.6f, %.6f, and +%.6f.", central_counterfactual$counterfactual_vehicle_km_per_original_ccny_order, central_counterfactual$current_ccny_footprint_km_per_delivery, central_counterfactual$exploratory_counterfactual_minus_current_km_per_order, full_counterfactual$counterfactual_vehicle_km_per_original_ccny_order, full_counterfactual$current_ccny_footprint_km_per_delivery, full_counterfactual$exploratory_counterfactual_minus_current_km_per_order),
    sprintf("- The fractional car-access proxy among central-seven store selectors is %.1f%%, replacing the historical %.1f%%. The central-seven routed store roundtrip remains %.6f km because the requested change was respondent eligibility; the pre-specified unweighted seven-site distance rule was not changed to respondent weighting.", central_counterfactual$store_car_use_share_pct, full_counterfactual$store_car_use_share_pct, central_counterfactual$store_route_roundtrip_km),
    "",
    "## What Did Not Change",
    "",
    "- The Level 3 operational route populations, observed route-km KPIs, and P3 payload-adjusted associations are unchanged.",
    "- The seven central pickup points and three excluded edge sites use the same site mapping already used by the operational analysis.",
    "- Survey respondents are still not merged as if they were driver/register observations or operational route records.",
    "- The current-footprint and without-CCNY results remain exploratory vehicle-km scenarios. They are not causal effects, emissions results, or final net-impact estimates.",
    "- The original files in `outputs/08_exploratory_analysis/initial_exploration/` remain an all-site 141-response historical snapshot. They were not overwritten and should not be cited as current results.",
    "",
    "## Suggested Manuscript Wording",
    "",
    "Questionnaire analyses were restricted to 122 complete respondents whose response IDs were linked to one of the seven central CCNY pickup points. Nineteen respondents linked to Ullern, Rosenholm, or Hauketo were excluded because those edge sites were cancelled and fall outside the publication-facing central Oslo service configuration. The full 141-response source was retained for audit. In the restricted sample, satisfaction remained high, while household car access and reported car use were materially lower than in the all-site sample. Survey-based customer vehicle-km and without-CCNY scenarios were therefore recalculated using the 122 respondents; operational Level 3 route results were unchanged. These questionnaire-based calculations are descriptive or exploratory and should not be interpreted as causal effects or final emissions impacts.",
    "",
    "## Files For Manuscript Updating",
    "",
    "- `tables/descriptive_statistics_change_after_exclusion.csv`: direct historical-versus-current comparison.",
    "- `tables/current_footprint_full141_vs_central122.csv`: revised customer-travel arithmetic.",
    "- `tables/counterfactual_v2_full141_vs_central122.csv`: revised without-CCNY arithmetic.",
    "- `tables/survey_scope_counts_by_pickup_point.csv`: included and excluded sample counts.",
    "- `audit/respondent_scope_audit.csv` and `audit/survey_linkage_checks.csv`: reproducibility checks."
  )
}
