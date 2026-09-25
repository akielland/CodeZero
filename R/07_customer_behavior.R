customer_behavior_metrics <- function(analysis_tables,
                                      config = codezero_config(),
                                      operational_efficiency = NULL) {
  ensure_codezero_output_stage(config, "analysis_ready", subdirs = c("data", "audit", "docs"))
  ensure_codezero_output_stage(config, "exploratory_analysis", subdirs = c("tables", "figures", "audit", "docs"))
  ensure_codezero_output_stage(config, "decision_outputs", subdirs = c("tables", "figures", "briefs"))

  analysis_ready_data_dir <- codezero_analysis_ready_topic_dir(config, "data", "customer_behavior")
  analysis_ready_audit_dir <- codezero_analysis_ready_topic_dir(config, "audit", "customer_behavior")
  analysis_ready_docs_dir <- codezero_analysis_ready_topic_dir(config, "docs", "customer_behavior")
  decision_briefs_dir <- codezero_output_stage_dir(config, "decision_outputs", "briefs")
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

  survey_respondent_themes <- build_customer_survey_respondent_themes(survey)
  survey_checkbox_long <- build_customer_survey_checkbox_long(survey)
  survey_analysis_audit <- build_customer_survey_analysis_table_audit(
    survey,
    survey_respondent_themes,
    survey_checkbox_long
  )
  survey_analysis_notes <- build_customer_survey_analysis_table_notes(survey_analysis_audit)
  survey_overview <- build_survey_response_overview(survey)
  survey_single_choice <- build_survey_single_choice_distributions(survey)
  survey_checkboxes <- build_survey_checkbox_distributions(survey)
  survey_label_review <- build_customer_survey_label_review(survey)
  survey_checkbox_denominator_audit <- build_customer_survey_checkbox_denominator_audit(survey)
  survey_theme_distributions <- build_customer_survey_theme_distributions(survey_respondent_themes)
  survey_car_access_pickup_mode <- build_survey_car_access_pickup_mode(survey_respondent_themes)
  survey_pickup_radius_support_data <- build_survey_pickup_time_mode_radius_support_data(survey_respondent_themes)
  survey_pickup_time_mode_radius_support <- build_survey_pickup_time_mode_radius_support(
    survey_pickup_radius_support_data
  )
  survey_pickup_radius_support_summary <- build_survey_pickup_radius_support_summary(
    survey_pickup_radius_support_data
  )
  survey_pickup_radius_support_notes <- build_survey_pickup_time_mode_radius_support_notes(
    survey_pickup_radius_support_summary
  )
  counterfactual_choice_summary <- build_counterfactual_choice_summary(survey_respondent_themes)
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
  survey_driver_transport_reconciliation <- build_survey_driver_transport_reconciliation(
    survey_respondent_themes,
    driver_summary
  )
  customer_travel_scenario_inputs <- build_customer_travel_scenario_inputs(
    survey_respondent_themes,
    driver_summary
  )
  customer_travel_assumption_review <- build_customer_travel_assumption_review(
    customer_travel_scenario_inputs,
    survey_driver_transport_reconciliation
  )
  customer_travel_counterfactual_allocation_review <- build_customer_travel_counterfactual_allocation_review(
    counterfactual_choice_summary,
    survey_respondent_themes
  )
  customer_travel_assumption_decisions <- build_customer_travel_assumption_decisions(
    survey_respondent_themes,
    customer_travel_counterfactual_allocation_review
  )
  customer_travel_arithmetic_spec <- build_customer_travel_arithmetic_spec(
    customer_travel_assumption_review,
    customer_travel_counterfactual_allocation_review,
    customer_travel_assumption_decisions
  )
  customer_travel_arithmetic_notes <- build_customer_travel_arithmetic_notes(
    customer_travel_arithmetic_spec,
    customer_travel_assumption_review,
    customer_travel_counterfactual_allocation_review
  )
  operational_routes <- load_customer_operational_efficiency_routes(operational_efficiency, config)
  ccny_customer_pickup_vehicle_km_first_pass <- build_ccny_customer_pickup_vehicle_km_first_pass(
    operational_routes,
    customer_travel_assumption_review,
    customer_travel_assumption_decisions
  )
  ccny_customer_pickup_vehicle_km_first_pass_notes <- build_ccny_customer_pickup_vehicle_km_first_pass_notes(
    ccny_customer_pickup_vehicle_km_first_pass,
    customer_travel_assumption_review,
    customer_travel_assumption_decisions
  )
  ccny_home_delivery_vehicle_km_per_order_comparison <- build_ccny_home_delivery_vehicle_km_per_order_comparison(
    operational_routes,
    ccny_customer_pickup_vehicle_km_first_pass
  )
  ccny_home_delivery_vehicle_km_per_order_sensitivity_span <- build_ccny_home_delivery_vehicle_km_per_order_sensitivity_span(
    ccny_customer_pickup_vehicle_km_first_pass,
    ccny_home_delivery_vehicle_km_per_order_comparison
  )
  ccny_home_delivery_vehicle_km_per_order_comparison_notes <- build_ccny_home_delivery_vehicle_km_per_order_comparison_notes(
    ccny_home_delivery_vehicle_km_per_order_comparison,
    ccny_home_delivery_vehicle_km_per_order_sensitivity_span
  )
  counterfactual_store_trip_distance_audit <- build_counterfactual_store_trip_distance_audit(
    pickup_context,
    config
  )
  counterfactual_vehicle_km_first_pass <- build_counterfactual_vehicle_km_first_pass(
    operational_routes,
    counterfactual_store_trip_distance_audit,
    customer_travel_counterfactual_allocation_review,
    config
  )
  ccny_vs_counterfactual_vehicle_km_comparison <- build_ccny_vs_counterfactual_vehicle_km_comparison(
    ccny_customer_pickup_vehicle_km_first_pass,
    counterfactual_vehicle_km_first_pass
  )
  counterfactual_vehicle_km_first_pass_notes <- build_counterfactual_vehicle_km_first_pass_notes(
    counterfactual_vehicle_km_first_pass,
    ccny_vs_counterfactual_vehicle_km_comparison,
    counterfactual_store_trip_distance_audit
  )
  counterfactual_vehicle_km_interpretation_brief <- build_counterfactual_vehicle_km_interpretation_brief(
    counterfactual_vehicle_km_first_pass,
    ccny_vs_counterfactual_vehicle_km_comparison,
    counterfactual_store_trip_distance_audit
  )
  customer_travel_assumption_review_notes <- build_customer_travel_assumption_review_notes(
    customer_travel_assumption_review,
    customer_travel_counterfactual_allocation_review,
    survey_driver_transport_reconciliation
  )
  customer_travel_assumption_decision_notes <- build_customer_travel_assumption_decision_notes(
    customer_travel_assumption_decisions
  )
  survey_source_quality_memo <- build_customer_survey_source_quality_memo(
    survey_overview,
    survey_label_review,
    survey_checkbox_denominator_audit
  )
  survey_theme_notes <- build_survey_theme_descriptive_notes(
    survey_theme_distributions,
    counterfactual_choice_summary,
    survey_driver_transport_reconciliation,
    customer_travel_scenario_inputs
  )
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
    survey_pickup_radius_support_summary,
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
  survey_pickup_radius_support_figure <- build_survey_pickup_time_mode_radius_support_figure(
    survey_pickup_time_mode_radius_support,
    figures_dir
  )
  survey_pickup_radius_support_unadjusted_figure <- build_survey_pickup_time_mode_radius_support_unadjusted_figure(
    survey_pickup_time_mode_radius_support,
    figures_dir
  )
  survey_pickup_radius_support_adjustment_figure <- build_survey_pickup_radius_support_adjustment_figure(
    survey_pickup_radius_support_data,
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
  write.csv(survey_theme_distributions, file.path(tables_dir, "survey_theme_distributions.csv"), row.names = FALSE)
  write.csv(survey_car_access_pickup_mode, file.path(tables_dir, "survey_car_access_pickup_mode_crosstab.csv"), row.names = FALSE)
  write.csv(
    survey_pickup_time_mode_radius_support,
    file.path(tables_dir, "survey_pickup_time_mode_radius_support.csv"),
    row.names = FALSE
  )
  write.csv(
    survey_pickup_radius_support_summary,
    file.path(tables_dir, "survey_pickup_radius_support_summary.csv"),
    row.names = FALSE
  )
  write.csv(counterfactual_choice_summary, file.path(tables_dir, "counterfactual_choice_summary.csv"), row.names = FALSE)
  write.csv(survey_driver_transport_reconciliation, file.path(tables_dir, "survey_driver_transport_reconciliation.csv"), row.names = FALSE)
  write.csv(pickup_summary, file.path(tables_dir, "pickup_context_summary.csv"), row.names = FALSE)
  write.csv(pickup_sites, file.path(tables_dir, "pickup_context_sites.csv"), row.names = FALSE)
  write.csv(driver_summary, file.path(tables_dir, "driver_observation_summary.csv"), row.names = FALSE)
  write.csv(driver_locations, file.path(tables_dir, "driver_observation_location_summary.csv"), row.names = FALSE)
  write.csv(
    ccny_customer_pickup_vehicle_km_first_pass,
    file.path(tables_dir, "ccny_customer_pickup_vehicle_km_first_pass.csv"),
    row.names = FALSE
  )
  write.csv(
    ccny_home_delivery_vehicle_km_per_order_comparison,
    file.path(tables_dir, "ccny_home_delivery_vehicle_km_per_order_comparison.csv"),
    row.names = FALSE
  )
  write.csv(
    ccny_home_delivery_vehicle_km_per_order_sensitivity_span,
    file.path(tables_dir, "ccny_home_delivery_vehicle_km_per_order_sensitivity_span.csv"),
    row.names = FALSE
  )
  write.csv(
    counterfactual_vehicle_km_first_pass,
    file.path(tables_dir, "counterfactual_vehicle_km_first_pass.csv"),
    row.names = FALSE
  )
  write.csv(
    counterfactual_store_trip_distance_audit,
    file.path(tables_dir, "counterfactual_store_trip_distance_audit.csv"),
    row.names = FALSE
  )
  write.csv(
    ccny_vs_counterfactual_vehicle_km_comparison,
    file.path(tables_dir, "ccny_vs_counterfactual_vehicle_km_comparison.csv"),
    row.names = FALSE
  )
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
    survey_respondent_themes,
    file.path(analysis_ready_data_dir, "customer_survey_respondent_themes.csv"),
    row.names = FALSE
  )
  write.csv(
    survey_checkbox_long,
    file.path(analysis_ready_data_dir, "customer_survey_checkbox_long.csv"),
    row.names = FALSE
  )
  write.csv(
    survey_analysis_audit,
    file.path(analysis_ready_audit_dir, "customer_survey_analysis_table_audit.csv"),
    row.names = FALSE
  )
  write.csv(
    survey_label_review,
    file.path(analysis_ready_audit_dir, "customer_survey_label_review.csv"),
    row.names = FALSE
  )
  write.csv(
    survey_checkbox_denominator_audit,
    file.path(analysis_ready_audit_dir, "customer_survey_checkbox_denominator_audit.csv"),
    row.names = FALSE
  )
  write.csv(
    customer_travel_scenario_inputs,
    file.path(analysis_ready_data_dir, "customer_travel_scenario_inputs.csv"),
    row.names = FALSE
  )
  write.csv(
    customer_travel_assumption_review,
    file.path(analysis_ready_data_dir, "customer_travel_assumption_review.csv"),
    row.names = FALSE
  )
  write.csv(
    customer_travel_counterfactual_allocation_review,
    file.path(analysis_ready_data_dir, "customer_travel_counterfactual_allocation_review.csv"),
    row.names = FALSE
  )
  write.csv(
    customer_travel_assumption_decisions,
    file.path(analysis_ready_data_dir, "customer_travel_assumption_decisions.csv"),
    row.names = FALSE
  )
  write.csv(
    customer_travel_arithmetic_spec,
    file.path(analysis_ready_data_dir, "customer_travel_arithmetic_spec.csv"),
    row.names = FALSE
  )
  writeLines(
    survey_analysis_notes,
    file.path(analysis_ready_docs_dir, "customer_survey_analysis_table_notes.md")
  )
  writeLines(
    customer_travel_assumption_review_notes,
    file.path(analysis_ready_docs_dir, "customer_travel_assumption_review_notes.md")
  )
  writeLines(
    customer_travel_arithmetic_notes,
    file.path(analysis_ready_docs_dir, "customer_travel_arithmetic_notes.md")
  )
  writeLines(
    customer_travel_assumption_decision_notes,
    file.path(analysis_ready_docs_dir, "customer_travel_assumption_decisions.md")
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
  writeLines(survey_source_quality_memo, file.path(docs_dir, "survey_source_quality_memo.md"))
  writeLines(survey_theme_notes, file.path(docs_dir, "survey_theme_descriptive_notes.md"))
  writeLines(
    survey_pickup_radius_support_notes,
    file.path(docs_dir, "survey_pickup_time_mode_radius_support_notes.md")
  )
  writeLines(
    ccny_customer_pickup_vehicle_km_first_pass_notes,
    file.path(docs_dir, "ccny_customer_pickup_vehicle_km_first_pass_notes.md")
  )
  writeLines(
    ccny_home_delivery_vehicle_km_per_order_comparison_notes,
    file.path(docs_dir, "ccny_home_delivery_vehicle_km_per_order_comparison_notes.md")
  )
  writeLines(
    counterfactual_vehicle_km_first_pass_notes,
    file.path(docs_dir, "counterfactual_vehicle_km_first_pass_notes.md")
  )
  writeLines(
    counterfactual_vehicle_km_interpretation_brief,
    file.path(decision_briefs_dir, "customer_behavior_counterfactual_vehicle_km_first_pass.md")
  )
  writeLines(pickup_point_notes, file.path(pickup_point_docs_dir, "pickup_point_comparison_notes.md"))

  list(
    claim_family = "customer_behavior",
    purpose = "Descriptive analysis of survey, pickup-point context, and driver-observation data.",
    survey_respondent_themes = survey_respondent_themes,
    survey_checkbox_long = survey_checkbox_long,
    survey_analysis_table_audit = survey_analysis_audit,
    survey_analysis_table_notes = survey_analysis_notes,
    survey_label_review = survey_label_review,
    survey_checkbox_denominator_audit = survey_checkbox_denominator_audit,
    survey_theme_distributions = survey_theme_distributions,
    survey_car_access_pickup_mode = survey_car_access_pickup_mode,
    survey_pickup_time_mode_radius_support = survey_pickup_time_mode_radius_support,
    survey_pickup_radius_support_summary = survey_pickup_radius_support_summary,
    survey_pickup_radius_support_data = survey_pickup_radius_support_data,
    survey_pickup_radius_support_figure = survey_pickup_radius_support_figure,
    survey_pickup_radius_support_unadjusted_figure = survey_pickup_radius_support_unadjusted_figure,
    survey_pickup_radius_support_adjustment_figure = survey_pickup_radius_support_adjustment_figure,
    survey_pickup_radius_support_notes = survey_pickup_radius_support_notes,
    counterfactual_choice_summary = counterfactual_choice_summary,
    survey_driver_transport_reconciliation = survey_driver_transport_reconciliation,
    customer_travel_scenario_inputs = customer_travel_scenario_inputs,
    customer_travel_assumption_review = customer_travel_assumption_review,
    customer_travel_counterfactual_allocation_review = customer_travel_counterfactual_allocation_review,
    customer_travel_assumption_decisions = customer_travel_assumption_decisions,
    customer_travel_arithmetic_spec = customer_travel_arithmetic_spec,
    customer_travel_arithmetic_notes = customer_travel_arithmetic_notes,
    ccny_customer_pickup_vehicle_km_first_pass = ccny_customer_pickup_vehicle_km_first_pass,
    ccny_customer_pickup_vehicle_km_first_pass_notes = ccny_customer_pickup_vehicle_km_first_pass_notes,
    ccny_home_delivery_vehicle_km_per_order_comparison = ccny_home_delivery_vehicle_km_per_order_comparison,
    ccny_home_delivery_vehicle_km_per_order_sensitivity_span = ccny_home_delivery_vehicle_km_per_order_sensitivity_span,
    ccny_home_delivery_vehicle_km_per_order_comparison_notes = ccny_home_delivery_vehicle_km_per_order_comparison_notes,
    counterfactual_vehicle_km_first_pass = counterfactual_vehicle_km_first_pass,
    counterfactual_store_trip_distance_audit = counterfactual_store_trip_distance_audit,
    ccny_vs_counterfactual_vehicle_km_comparison = ccny_vs_counterfactual_vehicle_km_comparison,
    counterfactual_vehicle_km_first_pass_notes = counterfactual_vehicle_km_first_pass_notes,
    counterfactual_vehicle_km_interpretation_brief = counterfactual_vehicle_km_interpretation_brief,
    customer_travel_assumption_decision_notes = customer_travel_assumption_decision_notes,
    customer_travel_assumption_review_notes = customer_travel_assumption_review_notes,
    survey_source_quality_memo = survey_source_quality_memo,
    survey_theme_notes = survey_theme_notes,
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
  if (!is.null(analysis_tables) && !is.null(analysis_tables$clean_survey$survey_analysis)) {
    return(analysis_tables$clean_survey$survey_analysis)
  }
  survey_path <- file.path(
    codezero_output_stage_dir(config, "cleaned_data", "data"),
    "survey_clean.csv"
  )
  scope_path <- file.path(
    codezero_output_stage_dir(config, "cleaned_data", "audit"),
    "survey_central7_scope_audit.csv"
  )
  if (!file.exists(survey_path) || !file.exists(scope_path)) {
    stop("Missing cleaned survey or central-seven scope audit.", call. = FALSE)
  }
  survey <- read.csv(survey_path, check.names = FALSE)
  scope <- read.csv(scope_path, check.names = FALSE)
  included_ids <- as.character(scope$response_id[scope$included_in_central_7 %in% TRUE])
  survey[as.character(survey$Vrid) %in% included_ids, , drop = FALSE]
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

build_customer_survey_respondent_themes <- function(survey) {
  data.frame(
    respondent_id = as.character(survey$Vrid),
    submitted_date = as.Date(survey$Vdatesub),
    response_status = as.character(survey$Vstatus),
    complete_response = as.character(survey$Vstatus) == "Complete",
    pickup_person = survey_label_value(survey$var108),
    satisfaction_score = survey_numeric_value(survey$var106),
    satisfaction_label = survey_label_value(survey$var106),
    nps_score = survey_numeric_value(survey$var90),
    nps_category = classify_nps_score(survey_numeric_value(survey$var90)),
    car_access = survey_label_value(survey$var78),
    has_car_access = survey_numeric_value(survey$var78) %in% c(1, 2, 3, 4),
    age_group = survey_label_value(survey$var4),
    gender = survey_label_value(survey$var5),
    pickup_travel_time = survey_label_value(survey$var109),
    pickup_trip_type = survey_label_value(survey$var86),
    combined_trip_extra_time = survey_label_value(survey$var88),
    pickup_used_fossil_car = survey_checkbox_flag(survey$var101O322),
    pickup_used_electric_car = survey_checkbox_flag(survey$var101O323),
    pickup_used_public_transport = any_survey_checkbox(
      survey,
      c("var101O324", "var101O325", "var101O326", "var101O327")
    ),
    pickup_used_bicycle = any_survey_checkbox(survey, c("var101O328", "var101O329", "var101O330")),
    pickup_used_walk = survey_checkbox_flag(survey$var101O333),
    pickup_used_other_or_not_relevant = any_survey_checkbox(survey, c("var101O334", "var101O335")),
    pickup_used_any_car = any_survey_checkbox(survey, c("var101O322", "var101O323")),
    pickup_used_low_car_mode = any_survey_checkbox(
      survey,
      c("var101O324", "var101O325", "var101O326", "var101O327", "var101O328",
        "var101O329", "var101O330", "var101O333")
    ),
    return_used_fossil_car = survey_checkbox_flag(survey$var100O306),
    return_used_electric_car = survey_checkbox_flag(survey$var100O307),
    return_used_public_transport = any_survey_checkbox(
      survey,
      c("var100O308", "var100O309", "var100O310", "var100O311")
    ),
    return_used_bicycle = any_survey_checkbox(survey, c("var100O312", "var100O313", "var100O314")),
    return_used_walk = survey_checkbox_flag(survey$var100O317),
    return_used_any_car = any_survey_checkbox(survey, c("var100O306", "var100O307")),
    counterfactual_ikea_store = survey_checkbox_flag(survey$var103O341),
    counterfactual_home_delivery = survey_checkbox_flag(survey$var103O342),
    counterfactual_post_or_parcel = survey_checkbox_flag(survey$var103O343),
    counterfactual_no_ikea_purchase = survey_checkbox_flag(survey$var103O344),
    counterfactual_other = survey_checkbox_flag(survey$var103O377),
    general_ccny_info_recall_any_yes = any_survey_checkbox(
      survey,
      c("var97O280", "var97O376", "var97O281", "var97O282", "var97O283", "var97O336",
        "var97O350", "var97O284", "var97O285")
    ),
    general_ccny_info_recall_no = survey_checkbox_flag(survey$var97O286),
    neighborhood_message_recall = survey_label_value(survey$var18),
    order_confirmation_message_recall = survey_label_value(survey$var112),
    belief_emissions_effect = survey_label_value(survey$var71),
    belief_traffic_effect = survey_label_value(survey$var72),
    message_environmental_clarity = survey_label_value(survey$var61),
    message_environmental_trust = survey_label_value(survey$var60),
    motive_practical_pickup_place = survey_label_value(survey$var64),
    motive_pickup_time = survey_label_value(survey$var65),
    motive_environmental_delivery = survey_label_value(survey$var66),
    motive_price = survey_label_value(survey$var67),
    motive_delivery_speed = survey_label_value(survey$var104),
    stringsAsFactors = FALSE
  )
}

build_customer_survey_checkbox_long <- function(survey) {
  checkbox_columns <- names(survey)[vapply(survey, is_survey_checkbox, logical(1))]
  if (length(checkbox_columns) == 0) {
    return(data.frame())
  }

  rows <- lapply(checkbox_columns, function(column) {
    checked <- survey_checkbox_flag(survey[[column]]) == 1
    if (!any(checked, na.rm = TRUE)) {
      return(NULL)
    }
    label <- normalize_survey_text(survey_variable_label(survey[[column]]))
    data.frame(
      respondent_id = as.character(survey$Vrid[checked]),
      column = column,
      question_group = survey_question_group_id(column),
      theme = classify_survey_theme(column),
      question_text = survey_checkbox_question_text(label),
      option_text = survey_checkbox_option_text(label),
      checked = 1L,
      stringsAsFactors = FALSE
    )
  })

  dplyr::bind_rows(rows) |>
    dplyr::arrange(respondent_id, theme, question_group, column)
}

build_customer_survey_analysis_table_audit <- function(survey,
                                                       survey_respondent_themes,
                                                       survey_checkbox_long) {
  data.frame(
    table = c(
      "customer_survey_respondent_themes",
      "customer_survey_checkbox_long",
      "survey_central7_analysis_source"
    ),
    row_grain = c(
      "one row per survey response",
      "one row per checked respondent-checkbox option",
      "one row per central-seven survey response"
    ),
    rows = c(nrow(survey_respondent_themes), nrow(survey_checkbox_long), nrow(survey)),
    source = c(
      "outputs/03_cleaned_data/data/survey_clean.csv + central-seven scope audit",
      "outputs/03_cleaned_data/data/survey_clean.csv + central-seven scope audit",
      "outputs/03_cleaned_data/data/survey_clean.csv + central-seven scope audit"
    ),
    assumptions = c(
      "SPSS value labels are converted to readable fields while numeric scale values are retained for satisfaction and NPS.",
      "Unchecked checkbox options are omitted from the long table; use the question map and respondent table for denominators.",
      "Raw SPSS labels are the authority for question text, value labels, and checkbox identification; the linkage workbook supplies pickup-point eligibility."
    ),
    stringsAsFactors = FALSE
  )
}

build_customer_survey_analysis_table_notes <- function(audit) {
  c(
    "# Customer Survey Analysis-Ready Tables",
    "",
    "## Purpose",
    "",
    "These tables make the SPSS-labelled customer survey readable before interpretation. They are designed for descriptive and hypothesis-generating analysis of CCNY customer behavior.",
    "",
    "## Tables",
    "",
    paste0("- `outputs/07_analysis_ready/data/customer_behavior/customer_survey_respondent_themes.csv`: ", audit$rows[audit$table == "customer_survey_respondent_themes"], " rows; one row per response with key labelled survey themes and derived flags."),
    paste0("- `outputs/07_analysis_ready/data/customer_behavior/customer_survey_checkbox_long.csv`: ", audit$rows[audit$table == "customer_survey_checkbox_long"], " rows; one row per checked checkbox option."),
    "- `outputs/03_cleaned_data/audit/survey_question_map.csv`: source variable map with SPSS labels, value labels, checkbox grouping, themes, and analysis notes.",
    "- `outputs/03_cleaned_data/audit/survey_checkbox_group_profile.csv`: checkbox group profile for multiple-response questions.",
    "",
    "## Use Before Interpretation",
    "",
    "- Start with respondent counts, missingness, checkbox denominators, and response status.",
    "- Treat transport, counterfactual choice, communication recall, environmental belief, satisfaction/NPS, and demographics/car access as separate descriptive themes.",
    "- Keep customer travel estimates separate from IKEA route efficiency until survey transport assumptions and driver observations are explicitly reconciled.",
    "",
    "## Caveats",
    "",
    "- The checkbox-long table contains checked options only; denominators come from the respondent table.",
    "- Open text remains in the full `survey_clean.csv` for manual qualitative review and is not summarized in the analysis-ready respondent table.",
    "- The analysis-ready tables use 122 verified central-seven respondents; the 19 Ullern, Rosenholm, and Hauketo responses remain in the full cleaned source and scope audit.",
    "- These outputs do not support causal interpretation by themselves."
  )
}

build_customer_survey_label_review <- function(survey) {
  rows <- lapply(names(survey), function(column) {
    label <- normalize_survey_text(survey_variable_label(survey[[column]]))
    value_labels <- survey_value_label_lookup(survey[[column]])
    issue_flags <- c()
    if (label == "") issue_flags <- c(issue_flags, "missing_variable_label")
    if (grepl("jha|hvlilken|IKEA no|bensin eller diesel:", label, ignore.case = TRUE)) {
      issue_flags <- c(issue_flags, "label_typo_or_formatting_review")
    }
    if (grepl(":", label, fixed = TRUE) && is_survey_checkbox(survey[[column]])) {
      issue_flags <- c(issue_flags, "checkbox_label_combines_option_and_question")
    }
    if (length(value_labels) == 0 && !is_survey_open_text(survey[[column]])) {
      issue_flags <- c(issue_flags, "no_value_labels")
    }

    data.frame(
      column = column,
      theme = classify_survey_theme(column),
      variable_role = classify_survey_variable_role(column),
      variable_label = label,
      review_flag = if (length(issue_flags) == 0) "ok" else paste(issue_flags, collapse = "|"),
      action = if (length(issue_flags) == 0) {
        "No action needed for descriptive analysis."
      } else {
        "Retain source wording for provenance; use cleaned question/option fields in analysis tables."
      },
      stringsAsFactors = FALSE
    )
  })

  dplyr::bind_rows(rows) |>
    dplyr::arrange(review_flag == "ok", theme, column)
}

build_customer_survey_checkbox_denominator_audit <- function(survey) {
  checkbox_columns <- names(survey)[vapply(survey, is_survey_checkbox, logical(1))]
  if (length(checkbox_columns) == 0) {
    return(data.frame())
  }
  question_groups <- split(checkbox_columns, vapply(checkbox_columns, survey_question_group_id, character(1)))

  dplyr::bind_rows(lapply(question_groups, function(columns) {
    checked <- as.data.frame(lapply(columns, function(column) survey_checkbox_flag(survey[[column]])))
    names(checked) <- columns
    checked_count <- rowSums(checked, na.rm = TRUE)
    first_label <- normalize_survey_text(survey_variable_label(survey[[columns[[1]]]]))
    data.frame(
      question_group = survey_question_group_id(columns[[1]]),
      theme = classify_survey_theme(columns[[1]]),
      question_text = survey_checkbox_question_text(first_label),
      denominator_responses = nrow(survey),
      checkbox_columns = length(columns),
      respondents_with_any_checked = sum(checked_count > 0, na.rm = TRUE),
      respondents_with_no_checked = sum(checked_count == 0, na.rm = TRUE),
      respondents_with_multiple_checked = sum(checked_count > 1, na.rm = TRUE),
      max_checked_by_respondent = max(checked_count, na.rm = TRUE),
      denominator_rule = "Use all survey responses unless a theme-specific note states otherwise; multiple checked options can make option percentages sum above 100.",
      stringsAsFactors = FALSE
    )
  })) |>
    dplyr::arrange(theme, question_group)
}

build_customer_survey_theme_distributions <- function(themes) {
  rows <- list()
  row_index <- 1L

  add_flag_distribution <- function(theme, measure, columns, denominator_basis, scenario_ready) {
    for (column in columns) {
      n <- sum(themes[[column]] == 1, na.rm = TRUE)
      rows[[row_index]] <<- data.frame(
        theme = theme,
        measure = measure,
        response = survey_readable_measure_name(column),
        source_column = column,
        n = n,
        denominator = nrow(themes),
        pct = round(100 * n / nrow(themes), 1),
        denominator_basis = denominator_basis,
        scenario_ready = scenario_ready,
        stringsAsFactors = FALSE
      )
      row_index <<- row_index + 1L
    }
  }

  add_label_distribution <- function(theme, measure, column, denominator_basis, scenario_ready) {
    values <- themes[[column]]
    values[is.na(values) | values == ""] <- "Missing"
    counts <- as.data.frame(table(values, useNA = "no"), stringsAsFactors = FALSE)
    names(counts) <- c("response", "n")
    counts <- counts |>
      dplyr::mutate(
        theme = theme,
        measure = measure,
        source_column = column,
        denominator = nrow(themes),
        pct = round(100 * n / denominator, 1),
        denominator_basis = denominator_basis,
        scenario_ready = scenario_ready
      ) |>
      dplyr::select(theme, measure, response, source_column, n, denominator, pct, denominator_basis, scenario_ready)
    rows[[row_index]] <<- counts
    row_index <<- row_index + 1L
  }

  add_label_distribution("satisfaction_nps_experience", "overall_satisfaction", "satisfaction_label", "all survey responses", "descriptive_only")
  add_label_distribution("satisfaction_nps_experience", "nps_category", "nps_category", "all survey responses", "descriptive_only")
  add_label_distribution("satisfaction_nps_experience", "pickup_point_information_satisfaction", "motive_practical_pickup_place", "all survey responses", "descriptive_only")
  add_flag_distribution(
    "transport_to_pickup",
    "pickup_transport_mode",
    c("pickup_used_fossil_car", "pickup_used_electric_car", "pickup_used_public_transport", "pickup_used_bicycle", "pickup_used_walk", "pickup_used_any_car", "pickup_used_low_car_mode"),
    "all survey responses; checkbox multiple-response",
    "candidate_scenario_input"
  )
  add_flag_distribution(
    "transport_to_pickup",
    "return_transport_mode",
    c("return_used_fossil_car", "return_used_electric_car", "return_used_public_transport", "return_used_bicycle", "return_used_walk", "return_used_any_car"),
    "all survey responses; checkbox multiple-response",
    "candidate_scenario_input"
  )
  add_label_distribution("transport_to_pickup", "pickup_travel_time", "pickup_travel_time", "all survey responses", "candidate_scenario_input")
  add_label_distribution("transport_to_pickup", "pickup_trip_type", "pickup_trip_type", "all survey responses", "candidate_scenario_input")
  add_label_distribution("transport_to_pickup", "combined_trip_extra_time", "combined_trip_extra_time", "all survey responses; applies most directly to combined-trip respondents", "candidate_scenario_input")
  add_flag_distribution(
    "counterfactual_choice",
    "counterfactual_if_ccny_unavailable",
    c("counterfactual_ikea_store", "counterfactual_home_delivery", "counterfactual_post_or_parcel", "counterfactual_no_ikea_purchase", "counterfactual_other"),
    "all survey responses; checkbox multiple-response",
    "candidate_scenario_input"
  )
  add_flag_distribution(
    "communication_message_recall",
    "general_ccny_information_recall",
    c("general_ccny_info_recall_any_yes", "general_ccny_info_recall_no"),
    "all survey responses; checkbox multiple-response",
    "descriptive_only"
  )
  add_label_distribution("communication_message_recall", "neighborhood_message_recall", "neighborhood_message_recall", "all survey responses", "descriptive_only")
  add_label_distribution("communication_message_recall", "order_confirmation_message_recall", "order_confirmation_message_recall", "all survey responses", "descriptive_only")
  add_label_distribution("environmental_belief_choice_motives", "belief_emissions_effect", "belief_emissions_effect", "all survey responses", "descriptive_only")
  add_label_distribution("environmental_belief_choice_motives", "belief_traffic_effect", "belief_traffic_effect", "all survey responses", "descriptive_only")
  add_label_distribution("environmental_belief_choice_motives", "message_environmental_clarity", "message_environmental_clarity", "all survey responses", "descriptive_only")
  add_label_distribution("environmental_belief_choice_motives", "message_environmental_trust", "message_environmental_trust", "all survey responses", "descriptive_only")
  for (column in c("motive_practical_pickup_place", "motive_pickup_time", "motive_environmental_delivery", "motive_price", "motive_delivery_speed")) {
    add_label_distribution("environmental_belief_choice_motives", survey_readable_measure_name(column), column, "all survey responses", "descriptive_only")
  }
  add_label_distribution("demographics_car_access", "age_group", "age_group", "all survey responses", "descriptive_context")
  add_label_distribution("demographics_car_access", "gender", "gender", "all survey responses", "descriptive_context")
  add_label_distribution("demographics_car_access", "car_access", "car_access", "all survey responses", "descriptive_context")
  add_flag_distribution("demographics_car_access", "has_car_access", c("has_car_access"), "all survey responses", "descriptive_context")

  dplyr::bind_rows(rows) |>
    dplyr::arrange(theme, measure, dplyr::desc(n), response)
}

build_survey_car_access_pickup_mode <- function(themes) {
  mode_columns <- c("pickup_used_walk", "pickup_used_bicycle", "pickup_used_public_transport", "pickup_used_any_car")
  dplyr::bind_rows(lapply(mode_columns, function(column) {
    data <- themes |>
      dplyr::mutate(
        car_access_group = dplyr::if_else(has_car_access, "has_car_access", "no_car_access_or_no_license"),
        mode_used = .data[[column]] == 1
      ) |>
      dplyr::group_by(car_access_group) |>
      dplyr::summarise(
        pickup_mode = survey_readable_measure_name(column),
        n_mode_used = sum(mode_used, na.rm = TRUE),
        denominator = dplyr::n(),
        pct = round(100 * n_mode_used / denominator, 1),
        .groups = "drop"
      )
    data
  })) |>
    dplyr::select(pickup_mode, car_access_group, n_mode_used, denominator, pct) |>
    dplyr::arrange(pickup_mode, car_access_group)
}

build_survey_pickup_time_mode_radius_support_data <- function(themes) {
  time_bins <- survey_pickup_travel_time_bins()
  answered_travel_time <- !is.na(themes$pickup_travel_time) & themes$pickup_travel_time != ""

  data <- themes |>
    dplyr::mutate(
      mode_group = classify_survey_pickup_mode_group(
        pickup_used_any_car,
        pickup_used_public_transport,
        pickup_used_bicycle,
        pickup_used_walk,
        pickup_used_other_or_not_relevant
      ),
      travel_time_bin = dplyr::if_else(answered_travel_time, pickup_travel_time, "missing_or_ambiguous")
    ) |>
    dplyr::left_join(time_bins, by = "travel_time_bin") |>
    dplyr::mutate(
      mode_speed_kmh = survey_pickup_mode_speed_kmh(mode_group),
      circuity_factor = survey_pickup_mode_circuity_factor(mode_group),
      estimated_path_distance_midpoint_km = round(mode_speed_kmh * time_midpoint_min / 60, 6),
      estimated_path_distance_lower_km = round(mode_speed_kmh * time_lower_min / 60, 6),
      estimated_path_distance_upper_km = round(mode_speed_kmh * time_upper_min / 60, 6),
      straight_line_equivalent_midpoint_km = round(estimated_path_distance_midpoint_km / circuity_factor, 6),
      straight_line_equivalent_lower_km = round(estimated_path_distance_lower_km / circuity_factor, 6),
      straight_line_equivalent_upper_km = round(estimated_path_distance_upper_km / circuity_factor, 6),
      unadjusted_path_radius_category = classify_survey_pickup_radius_support(estimated_path_distance_midpoint_km),
      straight_line_equivalent_radius_category = classify_survey_pickup_radius_support(straight_line_equivalent_midpoint_km),
      lower_straight_line_equivalent_radius_category = classify_survey_pickup_radius_support(straight_line_equivalent_lower_km),
      upper_straight_line_equivalent_radius_category = classify_survey_pickup_radius_support(straight_line_equivalent_upper_km),
      open_ended_time_bin = !is.na(open_ended_time_bin) & open_ended_time_bin,
      stable_category = !open_ended_time_bin &
        !is.na(straight_line_equivalent_radius_category) &
        straight_line_equivalent_radius_category == lower_straight_line_equivalent_radius_category &
        straight_line_equivalent_radius_category == upper_straight_line_equivalent_radius_category,
      boundary_sensitive = !stable_category & !is.na(straight_line_equivalent_radius_category),
      answered_travel_time = answered_travel_time,
      unadjusted_path_radius_category = dplyr::if_else(
        answered_travel_time & !is.na(unadjusted_path_radius_category),
        unadjusted_path_radius_category,
        "missing_or_ambiguous"
      ),
      straight_line_equivalent_radius_category = dplyr::if_else(
        answered_travel_time & !is.na(straight_line_equivalent_radius_category),
        straight_line_equivalent_radius_category,
        "missing_or_ambiguous"
      ),
      radius_support_category = straight_line_equivalent_radius_category
    )

  data$open_ended_time_bin[is.na(data$open_ended_time_bin)] <- FALSE
  data$stable_category[is.na(data$stable_category)] <- FALSE
  data$boundary_sensitive[is.na(data$boundary_sensitive)] <- FALSE
  data
}

build_survey_pickup_time_mode_radius_support <- function(radius_support_data) {
  answered <- radius_support_data |>
    dplyr::filter(answered_travel_time)
  denominator <- nrow(answered)
  if (denominator == 0) {
    return(data.frame(
      mode_group = character(),
      travel_time_bin = character(),
      radius_support_category = character(),
      circuity_factor = numeric(),
      estimated_path_distance_midpoint_km = numeric(),
      straight_line_equivalent_midpoint_km = numeric(),
      unadjusted_path_radius_category = character(),
      straight_line_equivalent_radius_category = character(),
      n = integer(),
      pct_of_answered = numeric(),
      boundary_sensitive_n = integer(),
      stringsAsFactors = FALSE
    ))
  }

  answered |>
    dplyr::group_by(
      mode_group,
      travel_time_bin,
      radius_support_category,
      circuity_factor,
      estimated_path_distance_midpoint_km,
      straight_line_equivalent_midpoint_km,
      unadjusted_path_radius_category,
      straight_line_equivalent_radius_category
    ) |>
    dplyr::summarise(
      n = dplyr::n(),
      pct_of_answered = round(100 * n / denominator, 1),
      boundary_sensitive_n = sum(boundary_sensitive, na.rm = TRUE),
      .groups = "drop"
    ) |>
    dplyr::arrange(
      match(mode_group, c("car", "public_transport", "bicycle_or_micromobility", "walk", "missing_or_ambiguous")),
      match(travel_time_bin, survey_pickup_travel_time_bins()$travel_time_bin),
      match(radius_support_category, survey_pickup_radius_support_levels())
    )
}

build_survey_pickup_radius_support_summary <- function(radius_support_data) {
  answered <- radius_support_data |>
    dplyr::filter(answered_travel_time)
  denominator <- nrow(answered)
  if (denominator == 0) {
    return(data.frame(
      radius_support_category = character(),
      n = integer(),
      pct_of_answered = numeric(),
      boundary_sensitive_n = integer(),
      stable_category_n = integer(),
      interpretation = character(),
      stringsAsFactors = FALSE
    ))
  }

  answered |>
    dplyr::group_by(radius_support_category) |>
    dplyr::summarise(
      n = dplyr::n(),
      pct_of_answered = round(100 * n / denominator, 1),
      boundary_sensitive_n = sum(boundary_sensitive, na.rm = TRUE),
      stable_category_n = sum(stable_category, na.rm = TRUE),
      .groups = "drop"
    ) |>
    dplyr::mutate(
      interpretation = dplyr::case_when(
        radius_support_category == "within_1km" ~ "Supports the conservative local 1 km catchment.",
        radius_support_category == "between_1_and_3km" ~ "Supports retaining 3 km as an extended-access sensitivity.",
        radius_support_category == "above_3km" ~ "Suggests some reported trips exceed the 3 km straight-line sensitivity.",
        TRUE ~ "Travel time or mode is missing or ambiguous."
      )
    ) |>
    dplyr::arrange(match(radius_support_category, survey_pickup_radius_support_levels()))
}

build_survey_pickup_time_mode_radius_support_notes <- function(radius_support_summary) {
  pct <- function(category) {
    value <- radius_support_summary$pct_of_answered[radius_support_summary$radius_support_category == category]
    if (length(value) == 0 || is.na(value[[1]])) {
      return(0)
    }
    value[[1]]
  }
  n <- function(category) {
    value <- radius_support_summary$n[radius_support_summary$radius_support_category == category]
    if (length(value) == 0 || is.na(value[[1]])) {
      return(0)
    }
    value[[1]]
  }

  c(
    "# Survey Pickup Time-Plus-Mode Radius Support Notes",
    "",
    "## Purpose",
    "",
    "This note documents how the survey travel-time and transport-mode answers are converted into broad support categories for the 1 km and 3 km pickup catchment discussion.",
    "",
    "The output is interpretive evidence for choosing and explaining catchment radii. It is not an observed customer-address distance, not an emissions estimate, and not a claim-ready access measure.",
    "",
    "## Source Inputs",
    "",
    "- Respondent-level survey table: `outputs/07_analysis_ready/data/customer_behavior/customer_survey_respondent_themes.csv`.",
    "- Travel-time field: `pickup_travel_time`, from the survey question asking respondents to estimate travel time to the pickup point.",
    "- Pickup-mode fields: car, public transport, bicycle/e-bike/micromobility, walk, and other/not relevant flags.",
    "",
    "The survey asks for time, not kilometers. The distance categories are therefore estimated from time plus mode assumptions.",
    "",
    "## Mode Precedence",
    "",
    "Some respondents selected more than one mode. The analysis assigns one dominant mode using this precedence:",
    "",
    "1. any car",
    "2. public transport",
    "3. bicycle/e-bike/micromobility",
    "4. walk",
    "5. missing or ambiguous",
    "",
    "This precedence is intentionally conservative for distance because motorized modes generally imply a wider feasible catchment than walking.",
    "",
    "## Time, Speed, And Circuity Assumptions",
    "",
    "Each travel-time bin is converted to a midpoint. The midpoint is multiplied by a mode-specific effective path speed:",
    "",
    "- walk: 4.8 km/h",
    "- bicycle/e-bike/micromobility: 12 km/h",
    "- public transport: 12 km/h effective speed, including waiting and transfer friction",
    "- car: 20 km/h urban effective speed",
    "",
    "The resulting value is an estimated one-way travel-path distance proxy. This is the distance a person might move through streets, paths, or transit, not the direct straight-line distance used by the circular catchment maps.",
    "",
    "To compare the survey proxy with straight-line catchment circles, the method then applies a first-pass city-circuity correction:",
    "",
    "`straight_line_equivalent_km = estimated_path_distance_km / circuity_factor`",
    "",
    "The first-pass circuity factors are:",
    "",
    "- walk: 1.2",
    "- bicycle/e-bike/micromobility: 1.2",
    "- public transport: 1.35",
    "- car: 1.35",
    "",
    "For example, a 1 km straight-line walking catchment can correspond to about 1.2 km of actual walking path when the walking circuity factor is 1.2. A respondent with an estimated walking path of 1.2 km is therefore still consistent with being inside a 1 km straight-line pickup circle.",
    "",
    "## Radius Categories",
    "",
    "The headline radius category uses the straight-line-equivalent midpoint distance:",
    "",
    "- `within_1km` when the straight-line-equivalent midpoint estimate is <= 1 km",
    "- `between_1_and_3km` when the straight-line-equivalent midpoint estimate is > 1 km and <= 3 km",
    "- `above_3km` when the straight-line-equivalent midpoint estimate is > 3 km",
    "- `missing_or_ambiguous` when travel time or mode is not usable",
    "",
    "The unadjusted path-distance category is kept in `survey_pickup_time_mode_radius_support.csv` as an audit field named `unadjusted_path_radius_category`.",
    "",
    "The current summary among respondents with answered travel-time bins is:",
    "",
    paste0("- within 1 km: ", n("within_1km"), " respondents, ", pct("within_1km"), "%."),
    paste0("- 1-3 km: ", n("between_1_and_3km"), " respondents, ", pct("between_1_and_3km"), "%."),
    paste0("- above 3 km: ", n("above_3km"), " respondents, ", pct("above_3km"), "%."),
    paste0("- missing or ambiguous: ", n("missing_or_ambiguous"), " respondents, ", pct("missing_or_ambiguous"), "%."),
    "",
    "## Straight-Line Versus City Movement",
    "",
    "The first calculation is not a straight-line distance. It is an effective travel-path distance proxy inferred from time and mode. The headline category then converts that proxy to a straight-line-equivalent estimate using the circuity factor.",
    "",
    "The pickup-area maps and area tables use straight-line circular radii around pickup points. Those circles are simple geographic catchments, not walking, cycling, public-transport, or driving service areas.",
    "",
    "The circuity correction is a simple first-pass adjustment. It does not model the actual street network, intersections, barriers, gradients, public-transport routes, waiting time, parking/search time, or route choice.",
    "",
    "Because city travel paths are usually longer than straight-line distance, the straight-line-equivalent category is more comparable to the 1 km and 3 km circles than the raw path-distance proxy. It is still approximate and should not be treated as a routed-network result.",
    "",
    "## Boundary Sensitivity",
    "",
    "The analysis also checks whether the lower, midpoint, and upper ends of each time bin would fall in the same straight-line-equivalent radius category. If they do not, the row is marked as boundary sensitive.",
    "",
    "Boundary-sensitive rows should not be over-interpreted. They are useful for showing that the broad time bins create uncertainty near the 1 km and 3 km thresholds.",
    "",
    "## Interpretation For 1 km Versus 3 km",
    "",
    "- Use 1 km as the conservative/local catchment in headline reporting.",
    "- Keep 3 km as an extended-access sensitivity because a meaningful share of respondents report mode-plus-time combinations consistent with distances beyond 1 km.",
    "- Do not choose 3 km as the only headline radius without stronger address-level or network-distance evidence.",
    "",
    "## Future Upgrade",
    "",
    "A stronger version would replace this time-plus-mode proxy and simple circuity correction with network-distance or isochrone analysis. For example, walking-network, cycling-network, public-transport, and driving travel-time surfaces could be estimated from official network data or OpenStreetMap-derived routing. That would make the access estimate more comparable to actual movement in Oslo than straight-line circles.",
    "",
    "## Outputs",
    "",
    "- `outputs/08_exploratory_analysis/customer_behavior/tables/survey_pickup_radius_support_summary.csv`",
    "- `outputs/08_exploratory_analysis/customer_behavior/tables/survey_pickup_time_mode_radius_support.csv`",
    "- `outputs/08_exploratory_analysis/customer_behavior/figures/survey_pickup_time_mode_radius_support_unadjusted.png`",
    "- `outputs/08_exploratory_analysis/customer_behavior/figures/survey_pickup_time_mode_radius_support.png`: adjusted straight-line-equivalent mode-by-radius chart.",
    "- `outputs/08_exploratory_analysis/customer_behavior/figures/survey_pickup_radius_support_adjustment_comparison.png`"
  )
}

classify_survey_pickup_mode_group <- function(any_car,
                                              public_transport,
                                              bicycle,
                                              walk,
                                              other_or_not_relevant) {
  dplyr::case_when(
    any_car == 1 ~ "car",
    public_transport == 1 ~ "public_transport",
    bicycle == 1 ~ "bicycle_or_micromobility",
    walk == 1 ~ "walk",
    other_or_not_relevant == 1 ~ "missing_or_ambiguous",
    TRUE ~ "missing_or_ambiguous"
  )
}

survey_pickup_mode_speed_kmh <- function(mode_group) {
  dplyr::case_when(
    mode_group == "walk" ~ 4.8,
    mode_group == "bicycle_or_micromobility" ~ 12,
    mode_group == "public_transport" ~ 12,
    mode_group == "car" ~ 20,
    TRUE ~ NA_real_
  )
}

survey_pickup_mode_circuity_factor <- function(mode_group) {
  dplyr::case_when(
    mode_group == "walk" ~ 1.2,
    mode_group == "bicycle_or_micromobility" ~ 1.2,
    mode_group == "public_transport" ~ 1.35,
    mode_group == "car" ~ 1.35,
    TRUE ~ NA_real_
  )
}

survey_pickup_travel_time_bins <- function() {
  data.frame(
    travel_time_bin = c(
      "Under 5 minutter",
      "6 - 10 minutter",
      "11-20 minutter",
      "21 - 30 minutter",
      "41 - 60 minutter",
      "Mer enn 60 minutter"
    ),
    time_lower_min = c(0, 6, 11, 21, 41, 60),
    time_midpoint_min = c(2.5, 8, 15.5, 25.5, 50.5, 75),
    time_upper_min = c(5, 10, 20, 30, 60, NA_real_),
    open_ended_time_bin = c(FALSE, FALSE, FALSE, FALSE, FALSE, TRUE),
    stringsAsFactors = FALSE
  )
}

classify_survey_pickup_radius_support <- function(distance_km) {
  dplyr::case_when(
    is.na(distance_km) ~ NA_character_,
    distance_km <= 1 ~ "within_1km",
    distance_km <= 3 ~ "between_1_and_3km",
    TRUE ~ "above_3km"
  )
}

survey_pickup_radius_support_levels <- function() {
  c("within_1km", "between_1_and_3km", "above_3km", "missing_or_ambiguous")
}

build_counterfactual_choice_summary <- function(themes) {
  columns <- c(
    counterfactual_ikea_store = "IKEA store trip",
    counterfactual_home_delivery = "Home delivery",
    counterfactual_post_or_parcel = "Post/parcel pickup",
    counterfactual_no_ikea_purchase = "No IKEA purchase",
    counterfactual_other = "Other"
  )

  dplyr::bind_rows(lapply(names(columns), function(column) {
    n <- sum(themes[[column]] == 1, na.rm = TRUE)
    data.frame(
      counterfactual_option = unname(columns[[column]]),
      source_column = column,
      n = n,
      denominator = nrow(themes),
      pct = round(100 * n / nrow(themes), 1),
      multiple_response_caveat = "Options are checkboxes; percentages can sum above 100.",
      scenario_role = "Candidate counterfactual demand-allocation input; not a causal estimate of what would have happened.",
      stringsAsFactors = FALSE
    )
  })) |>
    dplyr::arrange(dplyr::desc(n), counterfactual_option)
}

build_survey_driver_transport_reconciliation <- function(themes, driver_summary) {
  survey_walk <- survey_flag_pct(themes, "pickup_used_walk")
  survey_bike <- survey_flag_pct(themes, "pickup_used_bicycle")
  survey_car <- survey_flag_pct(themes, "pickup_used_any_car")
  survey_walk_bike <- survey_any_flag_pct(themes, c("pickup_used_walk", "pickup_used_bicycle"))
  driver_walk <- driver_metric_pct(driver_summary, "walked")
  driver_bike <- driver_metric_pct(driver_summary, "cycled")
  driver_car <- driver_metric_pct(driver_summary, "drove_car")
  driver_unknown <- driver_metric_pct(driver_summary, "unknown")
  driver_not_picked_up <- driver_metric_pct(driver_summary, "not_picked_up")

  rows <- data.frame(
    transport_comparison = c("walk", "bicycle", "walk_or_bicycle", "car_any_fuel", "unknown", "not_picked_up"),
    survey_n = c(
      survey_walk$n,
      survey_bike$n,
      survey_walk_bike$n,
      survey_car$n,
      NA_integer_,
      NA_integer_
    ),
    survey_denominator = c(
      nrow(themes),
      nrow(themes),
      nrow(themes),
      nrow(themes),
      NA_integer_,
      NA_integer_
    ),
    survey_pct = c(
      survey_walk$pct,
      survey_bike$pct,
      survey_walk_bike$pct,
      survey_car$pct,
      NA_real_,
      NA_real_
    ),
    driver_observed_count = c(
      driver_metric_count(driver_summary, "walked"),
      driver_metric_count(driver_summary, "cycled"),
      driver_metric_count(driver_summary, "walked") + driver_metric_count(driver_summary, "cycled"),
      driver_metric_count(driver_summary, "drove_car"),
      driver_metric_count(driver_summary, "unknown"),
      driver_metric_count(driver_summary, "not_picked_up")
    ),
    driver_denominator_orders = driver_total_orders(driver_summary),
    driver_pct = c(
      driver_walk,
      driver_bike,
      round(driver_walk + driver_bike, 1),
      driver_car,
      driver_unknown,
      driver_not_picked_up
    ),
    denominator_note = c(
      "Survey respondent checkbox share versus driver observed order share.",
      "Survey respondent checkbox share versus driver observed order share.",
      "Survey walk-or-bicycle share versus driver walked-plus-cycled order share.",
      "Survey any-car share includes fossil and electric car; driver car is not fuel-specific.",
      "Driver-only observation category; no direct survey equivalent.",
      "Driver-only observation category; no direct survey equivalent."
    ),
    stringsAsFactors = FALSE
  )
  rows$difference_survey_minus_driver_pct_points <- round(rows$survey_pct - rows$driver_pct, 1)
  rows$reconciliation_status <- dplyr::case_when(
    is.na(rows$survey_pct) ~ "driver_only_context",
    abs(rows$difference_survey_minus_driver_pct_points) <= 10 ~ "broadly_aligned",
    TRUE ~ "review_before_scenario_use"
  )
  rows
}

build_customer_travel_scenario_inputs <- function(themes, driver_summary) {
  own_trip <- label_share(themes$pickup_trip_type, "Egen tur")
  combined_trip_filter <- grepl("^Kombinert tur", themes$pickup_trip_type)
  combined_trip <- label_pattern_share(themes$pickup_trip_type, "^Kombinert tur")
  no_extra <- label_share(themes$combined_trip_extra_time, "Reisen ble ikke lengre (ingen ekstra reisetid)", denominator_filter = combined_trip_filter)
  little_extra <- label_share(themes$combined_trip_extra_time, "Reisen ble litt lengre (mindre enn 10 minutters ekstra reisetid)", denominator_filter = combined_trip_filter)
  significant_extra <- label_share(themes$combined_trip_extra_time, "Reisen ble betydelig lengre (mer enn 10 minutters ekstra reisetid)", denominator_filter = combined_trip_filter)

  mode_rows <- scenario_mode_rows(themes, driver_summary)
  trip_rows <- data.frame(
    scenario_domain = "actual_ccny_customer_trip",
    input_name = c("own_trip_share", "combined_trip_share", "combined_trip_no_extra_time_share", "combined_trip_less_than_10_min_extra_share", "combined_trip_more_than_10_min_extra_share"),
    base_source = c("survey", "survey", "survey_combined_trip_subset", "survey_combined_trip_subset", "survey_combined_trip_subset"),
    base_value_pct = c(own_trip$pct, combined_trip$pct, no_extra$pct, little_extra$pct, significant_extra$pct),
    lower_sensitivity_pct = c(own_trip$pct, combined_trip$pct, no_extra$pct, little_extra$pct, significant_extra$pct),
    upper_sensitivity_pct = c(own_trip$pct, combined_trip$pct, no_extra$pct, little_extra$pct, significant_extra$pct),
    denominator = c(own_trip$denominator, combined_trip$denominator, no_extra$denominator, little_extra$denominator, significant_extra$denominator),
    assumption_status = "candidate_input_needs_assumption_review",
    caveat = "Trip-purpose and extra-time questions are self-reported and should be used for scenario assumptions, not causal claims.",
    stringsAsFactors = FALSE
  )
  counterfactual_inputs <- c(
    counterfactual_ikea_store = "counterfactual_ikea_store_share",
    counterfactual_home_delivery = "counterfactual_home_delivery_share",
    counterfactual_post_or_parcel = "counterfactual_post_or_parcel_share",
    counterfactual_no_ikea_purchase = "counterfactual_no_ikea_purchase_share",
    counterfactual_other = "counterfactual_other_share"
  )
  counterfactual_rows <- dplyr::bind_rows(lapply(names(counterfactual_inputs), function(column) {
    input_name <- counterfactual_inputs[[column]]
    share <- survey_flag_pct(themes, column)
    data.frame(
      scenario_domain = "counterfactual_without_ccny",
      input_name = input_name,
      base_source = "survey",
      base_value_pct = share$pct,
      lower_sensitivity_pct = share$pct,
      upper_sensitivity_pct = share$pct,
      denominator = nrow(themes),
      assumption_status = "candidate_input_needs_assumption_review",
      caveat = "Counterfactual options are multiple-response self-reports; shares do not sum to 100.",
      stringsAsFactors = FALSE
    )
  }))

  dplyr::bind_rows(mode_rows, trip_rows, counterfactual_rows) |>
    dplyr::mutate(
      ready_for_emissions_claim = FALSE,
      next_step = "Reconcile assumptions and sensitivity ranges before using in emissions or route-efficiency interpretation."
    )
}

build_customer_travel_assumption_review <- function(scenario_inputs,
                                                    survey_driver_transport_reconciliation) {
  review <- scenario_inputs |>
    dplyr::mutate(
      proposed_baseline_pct = dplyr::case_when(
        base_source == "survey_with_driver_observation_sensitivity" ~ round((lower_sensitivity_pct + upper_sensitivity_pct) / 2, 1),
        TRUE ~ base_value_pct
      ),
      proposed_low_pct = lower_sensitivity_pct,
      proposed_high_pct = upper_sensitivity_pct,
      proposed_baseline_rule = dplyr::case_when(
        base_source == "survey_with_driver_observation_sensitivity" ~ "midpoint_between_survey_and_driver_for_review",
        base_source == "survey_combined_trip_subset" ~ "survey_combined_trip_subset_share",
        base_source == "survey_only" ~ "survey_only_share_pending_review",
        base_source == "survey" ~ "survey_share_pending_review",
        TRUE ~ "source_share_pending_review"
      ),
      review_priority = dplyr::case_when(
        grepl("counterfactual", scenario_domain) ~ "high",
        base_source == "survey_with_driver_observation_sensitivity" ~ "high",
        grepl("combined_trip", input_name) ~ "medium",
        TRUE ~ "medium"
      ),
      human_decision_status = "proposed_not_approved",
      ready_for_emissions_claim = FALSE,
      first_pass_customer_emissions_role = dplyr::case_when(
        input_name == "pickup_public_transport_share" ~ "excluded_from_first_pass_customer_emissions",
        input_name == "pickup_active_mode_share" ~ "non_car_mode_context",
        input_name == "pickup_any_car_share" ~ "customer_pickup_driving_input",
        grepl("^counterfactual", input_name) ~ "counterfactual_allocation_input",
        grepl("combined_trip|own_trip", input_name) ~ "marginal_trip_factor_input",
        TRUE ~ "context_or_pending_review"
      ),
      review_question = dplyr::case_when(
        base_source == "survey_with_driver_observation_sensitivity" ~ "Should the baseline use survey, driver observation, midpoint, or another weighted rule?",
        grepl("counterfactual", scenario_domain) ~ "How should multiple-response counterfactual choices be allocated before modelling avoided trips?",
        grepl("combined_trip", input_name) ~ "How should combined-trip extra travel be converted from time categories to marginal distance?",
        TRUE ~ "Is this survey-only assumption acceptable for first scenario modelling?"
      ),
      decision_note = dplyr::case_when(
        base_source == "survey_with_driver_observation_sensitivity" ~ "Sensitivity bounds span survey self-report and driver observation; midpoint is only a review placeholder.",
        grepl("counterfactual", scenario_domain) ~ "Raw checkbox share is retained here; use respondent-level fractional allocation before vehicle-km arithmetic.",
        TRUE ~ "Candidate input prepared for review; not yet a modelling assumption."
      )
    ) |>
    dplyr::select(
      scenario_domain,
      input_name,
      base_source,
      base_value_pct,
      proposed_baseline_pct,
      proposed_low_pct,
      proposed_high_pct,
      proposed_baseline_rule,
      denominator,
      review_priority,
      human_decision_status,
      ready_for_emissions_claim,
      first_pass_customer_emissions_role,
      review_question,
      decision_note,
      caveat
    )

  transport_map <- data.frame(
    input_name = c("pickup_active_mode_share", "pickup_any_car_share"),
    transport_comparison = c("walk_or_bicycle", "car_any_fuel"),
    stringsAsFactors = FALSE
  )

  review |>
    dplyr::left_join(
      transport_map |>
        dplyr::left_join(survey_driver_transport_reconciliation, by = "transport_comparison") |>
        dplyr::select(
          input_name,
          survey_pct,
          driver_pct,
          difference_survey_minus_driver_pct_points,
          reconciliation_status
        ),
      by = "input_name"
    ) |>
    dplyr::arrange(review_priority, scenario_domain, input_name)
}

build_customer_travel_counterfactual_allocation_review <- function(counterfactual_choice_summary,
                                                                   themes = NULL) {
  total_checked <- sum(counterfactual_choice_summary$n, na.rm = TRUE)
  fractional <- build_counterfactual_fractional_allocation(themes)
  counterfactual_choice_summary |>
    dplyr::left_join(fractional, by = c("counterfactual_option", "source_column")) |>
    dplyr::mutate(
      raw_response_share_pct = pct,
      normalized_checked_allocation_pct = if (total_checked > 0) round(100 * n / total_checked, 1) else NA_real_,
      fractional_allocation_pct = round(fractional_allocation_pct, 6),
      fractional_allocation_weight = round(fractional_allocation_weight, 6),
      allocation_method = "respondent_fractional_multiresponse_allocation",
      allocation_status = "candidate_not_approved",
      ready_for_emissions_claim = FALSE,
      allocation_caveat = "Respondents could select multiple counterfactual options; each respondent contributes total weight 1 split equally across selected options. Raw checkbox shares are retained for audit."
    ) |>
    dplyr::select(
      counterfactual_option,
      source_column,
      n,
      denominator,
      respondents_with_counterfactual_answer,
      respondent_fractional_denominator,
      raw_response_share_pct,
      normalized_checked_allocation_pct,
      fractional_allocation_weight,
      fractional_allocation_pct,
      allocation_method,
      allocation_status,
      ready_for_emissions_claim,
      allocation_caveat
    ) |>
    dplyr::arrange(dplyr::desc(raw_response_share_pct), counterfactual_option)
}

build_counterfactual_fractional_allocation <- function(themes) {
  columns <- c(
    counterfactual_ikea_store = "IKEA store trip",
    counterfactual_home_delivery = "Home delivery",
    counterfactual_post_or_parcel = "Post/parcel pickup",
    counterfactual_no_ikea_purchase = "No IKEA purchase",
    counterfactual_other = "Other"
  )

  if (is.null(themes)) {
    return(data.frame(
      counterfactual_option = unname(columns),
      source_column = names(columns),
      respondents_with_counterfactual_answer = NA_integer_,
      respondent_fractional_denominator = NA_integer_,
      fractional_allocation_weight = NA_real_,
      fractional_allocation_pct = NA_real_,
      stringsAsFactors = FALSE
    ))
  }

  checked_counts <- rowSums(themes[names(columns)] == 1, na.rm = TRUE)
  answered <- checked_counts > 0
  answered_n <- sum(answered, na.rm = TRUE)

  dplyr::bind_rows(lapply(names(columns), function(column) {
    weights <- ifelse(themes[[column]] == 1 & answered, 1 / checked_counts, 0)
    weight_sum <- sum(weights, na.rm = TRUE)
    data.frame(
      counterfactual_option = unname(columns[[column]]),
      source_column = column,
      respondents_with_counterfactual_answer = answered_n,
      respondent_fractional_denominator = answered_n,
      fractional_allocation_weight = weight_sum,
      fractional_allocation_pct = if (answered_n > 0) 100 * weight_sum / answered_n else NA_real_,
      stringsAsFactors = FALSE
    )
  }))
}

build_customer_travel_assumption_decisions <- function(themes,
                                                       counterfactual_allocation_review) {
  fossil_count <- sum(themes$pickup_used_fossil_car == 1, na.rm = TRUE)
  electric_count <- sum(themes$pickup_used_electric_car == 1, na.rm = TRUE)
  car_selection_count <- fossil_count + electric_count
  fossil_share <- if (car_selection_count > 0) round(100 * fossil_count / car_selection_count, 1) else NA_real_
  electric_share <- if (car_selection_count > 0) round(100 * electric_count / car_selection_count, 1) else NA_real_
  normalized_counterfactual_sum <- round(
    sum(counterfactual_allocation_review$fractional_allocation_pct, na.rm = TRUE),
    1
  )

  data.frame(
    assumption_id = c(
      "d_pickup_car_roundtrip",
      "marginal_trip_factor_own_trip",
      "marginal_trip_factor_combined_no_extra",
      "marginal_trip_factor_combined_extra_time",
      "q_other_treatment",
      "d_store_trip_car",
      "d_home_delivery_equivalent",
      "d_post_parcel_equivalent",
      "pickup_car_fuel_split",
      "counterfactual_allocation_rule"
    ),
    assumption_group = c(
      "ccny_customer_pickup_distance",
      "ccny_customer_pickup_marginal_trip_factor",
      "ccny_customer_pickup_marginal_trip_factor",
      "ccny_customer_pickup_marginal_trip_factor",
      "counterfactual_without_ccny",
      "counterfactual_without_ccny",
      "counterfactual_without_ccny",
      "counterfactual_without_ccny",
      "emissions_prep",
      "counterfactual_without_ccny"
    ),
    low_value = c(1, 1, 0, 0.5, 0, NA, NA, 0, fossil_share, NA),
    baseline_value = c(3, 1, 0, 0.5, 0, NA, NA, 0, electric_share, normalized_counterfactual_sum),
    high_value = c(6, 1, 0, 0.5, 0, NA, NA, 0, NA, NA),
    unit = c(
      "km_roundtrip_per_pickup_car_order",
      "factor",
      "factor",
      "factor",
      "km_per_other_counterfactual_order",
      "km_per_store_trip_counterfactual_order",
      "km_per_home_delivery_counterfactual_order",
      "km_per_post_parcel_counterfactual_order",
      "percent_of_pickup_car_mode_selections",
      "percent"
    ),
    value_type = c(
      "numeric_range",
      "numeric_fixed",
      "numeric_fixed",
      "numeric_fixed",
      "numeric_fixed",
      "derivation_rule",
      "derivation_rule",
      "numeric_fixed",
      "two_part_split_low_is_fossil_baseline_is_electric",
      "allocation_rule"
    ),
    decision_status = c(
      "approved_for_first_vehicle_km_scenario",
      "approved_for_first_vehicle_km_scenario",
      "approved_for_first_vehicle_km_scenario",
      "approved_for_first_vehicle_km_scenario",
      "approved_for_first_vehicle_km_scenario",
      "approved_rule_pending_distance_derivation",
      "approved_rule_pending_distance_derivation",
      "approved_for_first_vehicle_km_scenario",
      "approved_for_emissions_prep_not_emissions_claim",
      "approved_for_first_vehicle_km_scenario"
    ),
    evidence_source = c(
      "Analyst decision from survey travel-time context and central Oslo pickup-point catchments.",
      "Survey trip-type question.",
      "Survey combined-trip extra-time question.",
      "Survey combined-trip extra-time question.",
      "Counterfactual other share is small and not interpretable without text coding.",
      "CCNY pickup point locations and IKEA Billingstad as scenario store alternative.",
      "Existing home-delivery route data.",
      "Norwegian parcel pickup assumed mostly combined with ordinary errands; freight-to-post-point not modelled first pass.",
      paste0("Survey pickup car mode selections: fossil=", fossil_count, ", electric=", electric_count, "."),
      "Respondent-level fractional counterfactual allocation review."
    ),
    decision_rule = c(
      "Use low=1 km, baseline=3 km, high=6 km roundtrip for customer car travel to/from pickup point.",
      "Own pickup trip counts as full marginal customer trip.",
      "Combined trip with no extra time counts as zero marginal customer car travel.",
      "Any combined trip with extra time counts as 0.5 marginal trip factor.",
      "Treat Other counterfactual as 0 km in first vehicle-km scenario.",
      "Use shortest CCNY pickup point inside Oslo to IKEA Billingstad as low, longest as high, and representative midpoint/mean as baseline after deriving distances.",
      "Use home-delivery km per delivery from existing home-delivery operational data, aligned to the same delivery/order grain used for CCNY.",
      "Set post/parcel customer marginal travel to 0 km in first pass; do not model freight-to-post-point yet.",
      "Split later customer pickup car km by fossil/electric relative shares among car mode selections.",
      "Use respondent-level fractional allocation for first counterfactual vehicle-km scenario, while retaining raw and global checked-option shares for audit."
    ),
    caveat = c(
      "Simple range; not distributed by pickup point/date.",
      "Applies before any distance or emissions calculation.",
      "Applies only where respondent reported combined trip and no extra time.",
      "Collapses less-than-10-minute and more-than-10-minute extra-time categories to the same 0.5 factor.",
      "Sensitivity can revisit after text review.",
      "Requires distance derivation before calculation.",
      "Requires home-delivery route table calculation before use.",
      "Excludes freight-to-post-point emissions in first pass.",
      "Checkbox responses overlap slightly; split is based on car mode selections, not unique respondents.",
      "Multiple-response survey answers split each respondent's weight equally across selected options for scenario arithmetic; not observed single-choice behavior."
    ),
    ready_for_vehicle_km_calculation = c(TRUE, TRUE, TRUE, TRUE, TRUE, FALSE, FALSE, TRUE, FALSE, TRUE),
    ready_for_emissions_claim = FALSE,
    stringsAsFactors = FALSE
  )
}

build_customer_travel_assumption_decision_notes <- function(decisions) {
  approved <- sum(decisions$decision_status == "approved_for_first_vehicle_km_scenario", na.rm = TRUE)
  pending <- sum(grepl("pending", decisions$decision_status), na.rm = TRUE)
  pickup <- decisions[decisions$assumption_id == "d_pickup_car_roundtrip", , drop = FALSE]
  fuel <- decisions[decisions$assumption_id == "pickup_car_fuel_split", , drop = FALSE]

  c(
    "# Customer Travel Assumption Decisions",
    "",
    "## Purpose",
    "",
    "This memo records the current human decisions for the first vehicle-km scenario. It is an audit layer between descriptive survey analysis and later calculation.",
    "",
    "## Decision Status",
    "",
    paste0("- Assumptions approved for first vehicle-km scenario: ", approved, "."),
    paste0("- Assumptions with approved rule but pending derivation: ", pending, "."),
    "- No assumption is approved for final emissions claims.",
    "",
    "## Key Decisions",
    "",
    paste0("- Pickup car roundtrip distance: low ", pickup$low_value, " km, baseline ", pickup$baseline_value, " km, high ", pickup$high_value, " km."),
    "- Marginal trip factors: own trip = 1, combined no-extra-time = 0, combined extra-time = 0.5.",
    "- `Other` counterfactual is set to 0 km in the first vehicle-km scenario.",
    "- Store-trip distance will be derived from CCNY pickup points inside Oslo to IKEA Billingstad: shortest pickup point as low, longest as high, representative midpoint/mean as baseline.",
    "- Home-delivery equivalent will use existing home-delivery km per delivery.",
    "- Post/parcel customer marginal travel is set to 0 km in the first pass; freight-to-post-point is not modelled yet.",
    paste0("- Pickup car fuel split for later emissions prep: fossil ", fuel$low_value, "%, electric ", fuel$baseline_value, "% of pickup car mode selections."),
    "",
    "## Guardrail",
    "",
    "These decisions make the next vehicle-km scenario auditable, but they do not by themselves estimate emissions or support net-impact claims."
  )
}

build_customer_travel_assumption_review_notes <- function(assumption_review,
                                                          counterfactual_allocation_review,
                                                          survey_driver_transport_reconciliation) {
  high_priority <- sum(assumption_review$review_priority == "high", na.rm = TRUE)
  not_approved <- sum(assumption_review$human_decision_status != "approved", na.rm = TRUE)
  driver_review <- survey_driver_transport_reconciliation |>
    dplyr::filter(reconciliation_status == "review_before_scenario_use")
  fractional_sum <- round(sum(counterfactual_allocation_review$fractional_allocation_pct, na.rm = TRUE), 1)
  raw_checked_sum <- round(sum(counterfactual_allocation_review$raw_response_share_pct, na.rm = TRUE), 1)
  top_counterfactual <- counterfactual_allocation_review |>
    dplyr::arrange(dplyr::desc(raw_response_share_pct)) |>
    dplyr::slice(1)

  c(
    "# Customer Travel Assumption Review",
    "",
    "## Purpose",
    "",
    "This review converts descriptive survey and driver-observation evidence into proposed scenario assumptions for discussion. It is not an emissions model and does not approve any assumption for claims.",
    "",
    "## Current Status",
    "",
    paste0("- Candidate assumption rows: ", nrow(assumption_review), "."),
    paste0("- High-priority rows needing review: ", high_priority, "."),
    paste0("- Rows not approved for emissions claims: ", not_approved, "."),
    paste0("- Survey-driver reconciliation rows needing review: ", nrow(driver_review), "."),
    "",
    "## Proposed Baseline Rules",
    "",
    "- For pickup modes with both survey and driver-observation evidence, the review baseline is the midpoint between the two sources and sensitivity bounds span both values.",
    "- For survey-only trip-purpose and public-transport inputs, the review baseline is the survey share.",
    "- For combined-trip extra-time inputs, the denominator is combined-trip respondents only.",
    "- For counterfactual choices, raw response shares are preserved for descriptive audit. Vehicle-km arithmetic uses respondent-level fractional allocation.",
    "",
    "## Counterfactual Allocation Issue",
    "",
    paste0("- Largest raw counterfactual option: ", top_counterfactual$counterfactual_option, " at ", top_counterfactual$raw_response_share_pct, "% of respondents."),
    paste0("- Raw checked response shares sum to approximately ", raw_checked_sum, "% because respondents could select multiple options."),
    paste0("- Respondent-level fractional allocation sums to approximately ", fractional_sum, "% because each respondent contributes total weight 1 across selected options."),
    "- Fractional allocation is not a behavioral truth; it is a candidate rule for preserving multiple-response answers in a one-unit-per-respondent scenario allocation.",
    "",
    "## Guardrail",
    "",
    "- Every row is `ready_for_emissions_claim = FALSE` until the baseline rule, sensitivity bounds, and counterfactual allocation rule are reviewed.",
    "- The next VDS step is a human decision on scenario rules, not customer-travel emissions calculation."
  )
}

build_customer_travel_arithmetic_spec <- function(assumption_review,
                                                  counterfactual_allocation_review,
                                                  customer_travel_assumption_decisions) {
  input_value <- function(input_name, column = "proposed_baseline_pct") {
    value <- assumption_review[[column]][assumption_review$input_name == input_name]
    if (length(value) == 0) {
      return(NA_real_)
    }
    value[[1]]
  }
  allocation_value <- function(option) {
    value <- counterfactual_allocation_review$fractional_allocation_pct[
      counterfactual_allocation_review$counterfactual_option == option
    ]
    if (length(value) == 0) {
      return(NA_real_)
    }
    value[[1]]
  }
  decision_value <- function(assumption_id, column = "baseline_value") {
    value <- customer_travel_assumption_decisions[[column]][
      customer_travel_assumption_decisions$assumption_id == assumption_id
    ]
    if (length(value) == 0) {
      return(NA_real_)
    }
    value[[1]]
  }
  decision_ready <- function(assumption_id) {
    value <- customer_travel_assumption_decisions$ready_for_vehicle_km_calculation[
      customer_travel_assumption_decisions$assumption_id == assumption_id
    ]
    if (length(value) == 0) {
      return(FALSE)
    }
    value[[1]]
  }

  rows <- data.frame(
    formula_stage = c(
      "ccny_customer_pickup_driving",
      "ccny_customer_pickup_driving",
      "ccny_customer_pickup_driving",
      "ccny_customer_pickup_driving",
      "ccny_customer_pickup_driving",
      "ccny_customer_pickup_driving",
      "ccny_customer_pickup_context",
      "ccny_customer_pickup_context",
      "ccny_customer_pickup_driving",
      "ccny_customer_pickup_driving",
      "counterfactual_without_ccny",
      "counterfactual_without_ccny",
      "counterfactual_without_ccny",
      "counterfactual_without_ccny",
      "counterfactual_without_ccny",
      "counterfactual_without_ccny",
      "counterfactual_without_ccny",
      "counterfactual_without_ccny",
      "counterfactual_without_ccny",
      "later_comparison",
      "later_comparison",
      "later_comparison",
      "later_comparison"
    ),
    variable_name = c(
      "N_ccny_orders",
      "p_pickup_car",
      "d_pickup_car_roundtrip",
      "marginal_trip_factor_own_trip",
      "marginal_trip_factor_combined_no_extra",
      "marginal_trip_factor_combined_extra_time",
      "p_pickup_active_mode",
      "p_pickup_public_transport",
      "customer_pickup_car_trips",
      "customer_pickup_car_km",
      "q_store_trip",
      "q_home_delivery",
      "q_post_parcel",
      "q_no_purchase",
      "q_other",
      "d_store_trip_car",
      "d_home_delivery_equivalent",
      "d_post_parcel_equivalent",
      "counterfactual_vehicle_km",
      "ikea_ccny_route_km",
      "ccny_total_vehicle_km",
      "delta_vehicle_km_vs_counterfactual",
      "public_transport_emissions"
    ),
    arithmetic_role = c(
      "order_count_multiplier",
      "customer_pickup_car_share",
      "distance_assumption",
      "trip_allocation_assumption",
      "trip_allocation_assumption",
      "trip_allocation_assumption",
      "non_car_mode_context",
      "excluded_from_first_pass_customer_emissions",
      "formula_output",
      "formula_output",
      "counterfactual_allocation_share",
      "counterfactual_allocation_share",
      "counterfactual_allocation_share",
      "counterfactual_allocation_share",
      "counterfactual_allocation_share",
      "missing_distance_assumption",
      "missing_equivalent_distance_assumption",
      "missing_equivalent_distance_assumption",
      "formula_output",
      "existing_ikea_route_distance_component",
      "formula_output",
      "formula_output",
      "explicitly_excluded_first_pass"
    ),
    current_value = c(
      NA_real_,
      input_value("pickup_any_car_share"),
      decision_value("d_pickup_car_roundtrip"),
      decision_value("marginal_trip_factor_own_trip"),
      decision_value("marginal_trip_factor_combined_no_extra"),
      decision_value("marginal_trip_factor_combined_extra_time"),
      input_value("pickup_active_mode_share"),
      input_value("pickup_public_transport_share"),
      NA_real_,
      NA_real_,
      allocation_value("IKEA store trip"),
      allocation_value("Home delivery"),
      allocation_value("Post/parcel pickup"),
      allocation_value("No IKEA purchase"),
      allocation_value("Other"),
      NA_real_,
      NA_real_,
      decision_value("d_post_parcel_equivalent"),
      NA_real_,
      NA_real_,
      NA_real_,
      NA_real_,
      0
    ),
    value_unit = c(
      "orders_or_shipments",
      "percent",
      "km_per_car_pickup_order_roundtrip",
      "0_to_1_factor",
      "0_to_1_factor",
      "0_to_1_factor",
      "percent",
      "percent",
      "car_trips",
      "vehicle_km",
      "percent_allocation",
      "percent_allocation",
      "percent_allocation",
      "percent_allocation",
      "percent_allocation",
      "km_per_counterfactual_order",
      "km_per_counterfactual_order",
      "km_per_counterfactual_order",
      "vehicle_km",
      "route_vehicle_km",
      "vehicle_km",
      "vehicle_km",
      "excluded"
    ),
    source = c(
      "operational_efficiency_scope_not_bound_in_this_spec",
      "customer_travel_assumption_review.csv",
      "customer_travel_assumption_decisions.csv",
      "customer_travel_assumption_decisions.csv",
      "customer_travel_assumption_decisions.csv",
      "customer_travel_assumption_decisions.csv",
      "customer_travel_assumption_review.csv",
      "customer_travel_assumption_review.csv",
      "formula: N_ccny_orders * p_pickup_car",
      "formula: customer_pickup_car_trips * d_pickup_car_roundtrip * marginal_trip_factor",
      "customer_travel_counterfactual_allocation_review.csv fractional_allocation_pct",
      "customer_travel_counterfactual_allocation_review.csv fractional_allocation_pct",
      "customer_travel_counterfactual_allocation_review.csv fractional_allocation_pct",
      "customer_travel_counterfactual_allocation_review.csv fractional_allocation_pct",
      "customer_travel_counterfactual_allocation_review.csv fractional_allocation_pct",
      "customer_travel_assumption_decisions.csv",
      "customer_travel_assumption_decisions.csv",
      "customer_travel_assumption_decisions.csv",
      "formula: N_ccny_orders * weighted counterfactual distances",
      "operational_efficiency_routes.csv later input",
      "formula: ikea_ccny_route_km + customer_pickup_car_km",
      "formula: ccny_total_vehicle_km - counterfactual_vehicle_km",
      "first_pass_exclusion_rule"
    ),
    missing_assumption = c(
      "Bind to completed CCNY orders/shipments in the chosen operational analysis scope.",
      "",
      "",
      "",
      "",
      "",
      "",
      "",
      "Requires N_ccny_orders.",
      "Requires N_ccny_orders, pickup car distance, and marginal trip factor.",
      "",
      "",
      "",
      "",
      "",
      "Derive shortest/baseline/longest CCNY pickup-point distance to IKEA Billingstad.",
      "Compute home-delivery km per delivery from existing home-delivery operational data.",
      "",
      "Requires counterfactual distances and allocation rule approval.",
      "Bind to IKEA CCNY route km in operational-efficiency scope.",
      "Requires customer_pickup_car_km.",
      "Requires counterfactual_vehicle_km.",
      "Public transport marginal emissions excluded in first pass."
    ),
    approved_for_calculation = c(
      FALSE,
      FALSE,
      decision_ready("d_pickup_car_roundtrip"),
      decision_ready("marginal_trip_factor_own_trip"),
      decision_ready("marginal_trip_factor_combined_no_extra"),
      decision_ready("marginal_trip_factor_combined_extra_time"),
      FALSE,
      FALSE,
      FALSE,
      FALSE,
      FALSE,
      FALSE,
      FALSE,
      FALSE,
      FALSE,
      FALSE,
      FALSE,
      decision_ready("d_post_parcel_equivalent"),
      FALSE,
      FALSE,
      FALSE,
      FALSE,
      FALSE
    ),
    ready_for_emissions_claim = FALSE,
    first_pass_treatment = c(
      "required_later_input",
      "candidate_midpoint_input",
      "approved_assumption_not_final_claim",
      "approved_assumption_not_final_claim",
      "approved_assumption_not_final_claim",
      "approved_assumption_not_final_claim",
      "context_only_non_car",
      "excluded_from_first_pass_customer_emissions",
      "formula_defined_not_calculated",
      "formula_defined_not_calculated",
      "candidate_fractional_allocation",
      "candidate_fractional_allocation",
      "candidate_fractional_allocation",
      "candidate_fractional_allocation_zero_distance",
      "candidate_fractional_allocation",
      "missing_do_not_calculate",
      "missing_do_not_calculate",
      "approved_zero_first_pass",
      "formula_defined_not_calculated",
      "required_later_input",
      "formula_defined_not_calculated",
      "formula_defined_not_calculated",
      "excluded_from_first_pass_customer_emissions"
    ),
    stringsAsFactors = FALSE
  )

  rows
}

build_customer_travel_arithmetic_notes <- function(arithmetic_spec,
                                                   assumption_review,
                                                   counterfactual_allocation_review) {
  active <- assumption_review[assumption_review$input_name == "pickup_active_mode_share", , drop = FALSE]
  car <- assumption_review[assumption_review$input_name == "pickup_any_car_share", , drop = FALSE]
  public_transport <- assumption_review[assumption_review$input_name == "pickup_public_transport_share", , drop = FALSE]
  counterfactual_sum <- round(sum(counterfactual_allocation_review$fractional_allocation_pct, na.rm = TRUE), 1)
  missing_rows <- arithmetic_spec[arithmetic_spec$first_pass_treatment == "missing_do_not_calculate", , drop = FALSE]

  c(
    "# Customer Travel Arithmetic Specification",
    "",
    "## Purpose",
    "",
    "This specification defines the arithmetic bridge from survey/driver assumptions to later customer-travel calculations. It does not calculate final vehicle kilometres or emissions.",
    "",
    "## First-Pass Mode Rules",
    "",
    paste0("- Active mode combines walking and cycling: baseline ", active$proposed_baseline_pct, "%, range ", active$proposed_low_pct, "-", active$proposed_high_pct, "%."),
    paste0("- Pickup car share remains the customer-driving input: baseline ", car$proposed_baseline_pct, "%, range ", car$proposed_low_pct, "-", car$proposed_high_pct, "%."),
    paste0("- Public transport is retained as context at ", public_transport$proposed_baseline_pct, "% but is excluded from first-pass customer-emissions arithmetic."),
    "- Survey assumptions are not distributed across pickup points or dates in this first specification because the survey lacks a reliable pickup-point/date link.",
    "",
    "## Formula Guardrails",
    "",
    "- `customer_pickup_car_trips = N_ccny_orders * p_pickup_car`.",
    "- `customer_pickup_car_km = customer_pickup_car_trips * d_pickup_car_roundtrip * marginal_trip_factor`.",
    "- `counterfactual_vehicle_km = N_ccny_orders * weighted counterfactual distances`.",
    "- Later comparison is `ccny_total_vehicle_km - counterfactual_vehicle_km`, but this remains undefined until missing distance assumptions are supplied.",
    "",
    "## Counterfactual Allocation",
    "",
    paste0("- Respondent-level fractional counterfactual allocation sums to approximately ", counterfactual_sum, "%."),
    "- The fractional allocation is a candidate modelling allocation, not observed single-choice behavior.",
    "",
    "## Not Ready Yet",
    "",
    paste0("- Formula variables missing required assumptions: ", nrow(missing_rows), "."),
    "- No arithmetic-spec row is approved for calculation or emissions claims."
  )
}

load_customer_operational_efficiency_routes <- function(operational_efficiency, config) {
  if (!is.null(operational_efficiency) &&
      !is.null(operational_efficiency$operational_efficiency_analysis_master)) {
    return(operational_efficiency$operational_efficiency_analysis_master)
  }

  path <- file.path(
    codezero_analysis_ready_topic_dir(config, "data", "operational_efficiency"),
    "operational_efficiency_routes.csv"
  )
  if (!file.exists(path)) {
    stop("Missing operational-efficiency route table for customer pickup vehicle-km test: ", path, call. = FALSE)
  }

  read.csv(path, check.names = FALSE)
}

build_ccny_customer_pickup_vehicle_km_first_pass <- function(operational_routes,
                                                             assumption_review,
                                                             assumption_decisions) {
  ccny_routes <- operational_routes |>
    dplyr::filter(delivery_mode == "ccny")
  if (nrow(ccny_routes) == 0) {
    stop("No CCNY routes available for customer pickup vehicle-km test.", call. = FALSE)
  }

  pickup_car <- assumption_review[assumption_review$input_name == "pickup_any_car_share", , drop = FALSE]
  pickup_distance <- assumption_decisions[assumption_decisions$assumption_id == "d_pickup_car_roundtrip", , drop = FALSE]
  if (nrow(pickup_car) != 1 || nrow(pickup_distance) != 1) {
    stop("Missing pickup car share or pickup distance assumption for first-pass vehicle-km test.", call. = FALSE)
  }

  marginal_factor <- build_customer_pickup_effective_marginal_trip_factor(
    assumption_review,
    assumption_decisions
  )
  n_ccny_orders <- sum(ccny_routes$unique_orders, na.rm = TRUE)
  ikea_ccny_route_km <- sum(ccny_routes$route_distance_km, na.rm = TRUE)

  scenarios <- data.frame(
    scenario = c("low", "baseline", "high"),
    pickup_car_share_pct = c(
      pickup_car$proposed_low_pct,
      pickup_car$proposed_baseline_pct,
      pickup_car$proposed_high_pct
    ),
    pickup_car_roundtrip_km = c(
      pickup_distance$low_value,
      pickup_distance$baseline_value,
      pickup_distance$high_value
    ),
    scenario_rule = c(
      "low car-share sensitivity and low pickup-distance assumption",
      "midpoint car-share baseline and baseline pickup-distance assumption",
      "high car-share sensitivity and high pickup-distance assumption"
    ),
    stringsAsFactors = FALSE
  )

  scenarios |>
    dplyr::mutate(
      route_scope = "oslo_pilot_scope_ccny_routes",
      route_count = nrow(ccny_routes),
      n_ccny_orders = n_ccny_orders,
      ikea_ccny_route_km = round(ikea_ccny_route_km, 3),
      effective_marginal_trip_factor = marginal_factor$effective_marginal_trip_factor,
      own_trip_share_pct = marginal_factor$own_trip_share_pct,
      combined_trip_share_pct = marginal_factor$combined_trip_share_pct,
      combined_no_extra_time_share_answered_pct = marginal_factor$combined_no_extra_time_share_answered_pct,
      combined_extra_time_share_answered_pct = marginal_factor$combined_extra_time_share_answered_pct,
      combined_extra_time_answered_pct_total = marginal_factor$combined_extra_time_answered_pct_total,
      customer_pickup_car_trips = round(n_ccny_orders * pickup_car_share_pct / 100, 3),
      customer_pickup_car_km = round(
        customer_pickup_car_trips * pickup_car_roundtrip_km * effective_marginal_trip_factor,
        3
      ),
      ccny_total_vehicle_km = round(ikea_ccny_route_km + customer_pickup_car_km, 3),
      ikea_ccny_route_km_per_order = round(ikea_ccny_route_km / n_ccny_orders, 6),
      customer_pickup_car_km_per_order = round(customer_pickup_car_km / n_ccny_orders, 6),
      ccny_total_vehicle_km_per_order = round(ccny_total_vehicle_km / n_ccny_orders, 6),
      customer_pickup_share_of_total_vehicle_km_pct = round(
        100 * customer_pickup_car_km / ccny_total_vehicle_km,
        3
      ),
      public_transport_treatment = "excluded_from_first_pass_customer_vehicle_km",
      counterfactual_treatment = "not_included_in_this_ccny_total_test",
      ready_for_emissions_claim = FALSE,
      interpretation_status = "first_pass_descriptive_vehicle_km_scenario_not_final_claim"
    )
}

build_customer_pickup_effective_marginal_trip_factor <- function(assumption_review,
                                                                 assumption_decisions) {
  pct_input <- function(input_name) {
    value <- assumption_review$proposed_baseline_pct[assumption_review$input_name == input_name]
    if (length(value) == 0) {
      return(NA_real_)
    }
    value[[1]]
  }
  decision_value <- function(assumption_id) {
    value <- assumption_decisions$baseline_value[assumption_decisions$assumption_id == assumption_id]
    if (length(value) == 0) {
      return(NA_real_)
    }
    value[[1]]
  }

  own_trip_share <- pct_input("own_trip_share")
  combined_trip_share <- pct_input("combined_trip_share")
  combined_no_extra <- pct_input("combined_trip_no_extra_time_share")
  combined_less_extra <- pct_input("combined_trip_less_than_10_min_extra_share")
  combined_more_extra <- pct_input("combined_trip_more_than_10_min_extra_share")
  combined_answered_total <- sum(c(combined_no_extra, combined_less_extra, combined_more_extra), na.rm = TRUE)

  combined_no_extra_answered <- if (!is.na(combined_answered_total) && combined_answered_total > 0) {
    combined_no_extra / combined_answered_total
  } else {
    NA_real_
  }
  combined_extra_answered <- if (!is.na(combined_answered_total) && combined_answered_total > 0) {
    (combined_less_extra + combined_more_extra) / combined_answered_total
  } else {
    NA_real_
  }
  own_factor <- decision_value("marginal_trip_factor_own_trip")
  no_extra_factor <- decision_value("marginal_trip_factor_combined_no_extra")
  extra_factor <- decision_value("marginal_trip_factor_combined_extra_time")
  combined_factor <- (combined_no_extra_answered * no_extra_factor) + (combined_extra_answered * extra_factor)
  effective_factor <- (own_trip_share / 100 * own_factor) + (combined_trip_share / 100 * combined_factor)

  data.frame(
    effective_marginal_trip_factor = round(effective_factor, 6),
    own_trip_share_pct = own_trip_share,
    combined_trip_share_pct = combined_trip_share,
    combined_no_extra_time_share_answered_pct = round(100 * combined_no_extra_answered, 1),
    combined_extra_time_share_answered_pct = round(100 * combined_extra_answered, 1),
    combined_extra_time_answered_pct_total = round(combined_answered_total, 1),
    own_trip_factor = own_factor,
    combined_no_extra_time_factor = no_extra_factor,
    combined_extra_time_factor = extra_factor,
    marginal_factor_rule = "own trips count as 1; combined no-extra-time trips count as 0; combined extra-time trips count as 0.5; known combined extra-time answers are normalized within answered categories",
    stringsAsFactors = FALSE
  )
}

build_ccny_customer_pickup_vehicle_km_first_pass_notes <- function(first_pass_table,
                                                                   assumption_review,
                                                                   assumption_decisions) {
  baseline <- first_pass_table[first_pass_table$scenario == "baseline", , drop = FALSE]
  low <- first_pass_table[first_pass_table$scenario == "low", , drop = FALSE]
  high <- first_pass_table[first_pass_table$scenario == "high", , drop = FALSE]
  pickup_car <- assumption_review[assumption_review$input_name == "pickup_any_car_share", , drop = FALSE]
  pickup_distance <- assumption_decisions[assumption_decisions$assumption_id == "d_pickup_car_roundtrip", , drop = FALSE]

  c(
    "# CCNY Customer Pickup Vehicle-Km First-Pass Test",
    "",
    "## Purpose",
    "",
    "This is the first test calculation of CCNY driving length after adding customer car travel to pickup points. It is an exploratory vehicle-km scenario, not an emissions estimate and not a net-impact claim.",
    "",
    "## Scope",
    "",
    paste0("- IKEA CCNY route distance comes from `outputs/07_analysis_ready/data/operational_efficiency/operational_efficiency_routes.csv`, filtered to `delivery_mode == \"ccny\"`."),
    paste0("- CCNY route count: ", baseline$route_count, "."),
    paste0("- CCNY order multiplier: ", baseline$n_ccny_orders, " unique orders in the operational route table."),
    paste0("- IKEA CCNY route distance before customer travel: ", baseline$ikea_ccny_route_km, " vehicle-km."),
    "",
    "## Formula",
    "",
    "- `customer_pickup_car_trips = N_ccny_orders * pickup_car_share`.",
    "- `customer_pickup_car_km = customer_pickup_car_trips * pickup_car_roundtrip_km * effective_marginal_trip_factor`.",
    "- `ccny_total_vehicle_km = ikea_ccny_route_km + customer_pickup_car_km`.",
    "",
    "## Assumptions Used",
    "",
    paste0("- Pickup car share uses the survey/driver midpoint baseline: ", baseline$pickup_car_share_pct, "%, with low/high ", low$pickup_car_share_pct, "-", high$pickup_car_share_pct, "%."),
    paste0("- Pickup car roundtrip distance uses the approved first-pass range ", pickup_distance$low_value, "/", pickup_distance$baseline_value, "/", pickup_distance$high_value, " km."),
    paste0("- Effective marginal-trip factor: ", baseline$effective_marginal_trip_factor, "."),
    "- The marginal factor counts own pickup trips as 1, combined trips with no extra time as 0, and combined trips with extra time as 0.5.",
    "- Known combined-trip extra-time answers are normalized within answered combined-trip categories before applying the combined-trip factor.",
    "- Public transport is excluded from first-pass customer vehicle-km.",
    "- The survey assumptions are not distributed across pickup points or dates.",
    "",
    "## First-Pass Result",
    "",
    paste0("- Low scenario customer pickup car travel: ", low$customer_pickup_car_km, " vehicle-km; total CCNY vehicle-km: ", low$ccny_total_vehicle_km, "."),
    paste0("- Baseline scenario customer pickup car travel: ", baseline$customer_pickup_car_km, " vehicle-km; total CCNY vehicle-km: ", baseline$ccny_total_vehicle_km, "."),
    paste0("- High scenario customer pickup car travel: ", high$customer_pickup_car_km, " vehicle-km; total CCNY vehicle-km: ", high$ccny_total_vehicle_km, "."),
    paste0("- Baseline customer pickup travel adds ", baseline$customer_pickup_share_of_total_vehicle_km_pct, "% of the first-pass total CCNY vehicle-km."),
    "",
    "## Guardrails",
    "",
    "- This table answers only: how much larger does CCNY vehicle-km become when first-pass customer pickup car travel is added?",
    "- It does not compare against what customers would have done without CCNY.",
    "- It does not estimate emissions, fuel-specific emissions, public transport emissions, or final net impact.",
    "- The next comparison step should add the counterfactual vehicle-km scenario separately, then compare it with this CCNY total."
  )
}

build_ccny_home_delivery_vehicle_km_per_order_comparison <- function(operational_routes,
                                                                     first_pass_table) {
  summary_by_mode <- operational_routes |>
    dplyr::filter(delivery_mode %in% c("ccny", "home_delivery")) |>
    dplyr::group_by(delivery_mode) |>
    dplyr::summarise(
      route_count = dplyr::n(),
      n_orders = sum(unique_orders, na.rm = TRUE),
      route_vehicle_km = sum(route_distance_km, na.rm = TRUE),
      .groups = "drop"
    )
  ccny <- summary_by_mode[summary_by_mode$delivery_mode == "ccny", , drop = FALSE]
  home <- summary_by_mode[summary_by_mode$delivery_mode == "home_delivery", , drop = FALSE]
  if (nrow(ccny) != 1 || nrow(home) != 1) {
    stop("Expected one CCNY and one home-delivery route summary for vehicle-km per order comparison.", call. = FALSE)
  }

  home_row <- data.frame(
    comparison_row = "home_delivery_route_only",
    delivery_mode = "home_delivery",
    scenario = "observed_home_delivery",
    route_count = home$route_count,
    n_orders = home$n_orders,
    route_vehicle_km = round(home$route_vehicle_km, 3),
    customer_pickup_vehicle_km = 0,
    total_vehicle_km = round(home$route_vehicle_km, 3),
    vehicle_km_per_order = round(home$route_vehicle_km / home$n_orders, 6),
    route_vehicle_km_per_order = round(home$route_vehicle_km / home$n_orders, 6),
    customer_pickup_vehicle_km_per_order = 0,
    customer_pickup_treatment = "not_applicable_home_delivery",
    comparison_scope = "oslo_pilot_scope_operational_routes",
    ready_for_emissions_claim = FALSE,
    interpretation_status = "descriptive_vehicle_km_per_order_comparison_not_final_claim",
    stringsAsFactors = FALSE
  )

  ccny_route_only <- data.frame(
    comparison_row = "ccny_route_only",
    delivery_mode = "ccny",
    scenario = "route_only_no_customer_pickup",
    route_count = ccny$route_count,
    n_orders = ccny$n_orders,
    route_vehicle_km = round(ccny$route_vehicle_km, 3),
    customer_pickup_vehicle_km = 0,
    total_vehicle_km = round(ccny$route_vehicle_km, 3),
    vehicle_km_per_order = round(ccny$route_vehicle_km / ccny$n_orders, 6),
    route_vehicle_km_per_order = round(ccny$route_vehicle_km / ccny$n_orders, 6),
    customer_pickup_vehicle_km_per_order = 0,
    customer_pickup_treatment = "excluded_route_only_reference",
    comparison_scope = "oslo_pilot_scope_operational_routes",
    ready_for_emissions_claim = FALSE,
    interpretation_status = "descriptive_vehicle_km_per_order_comparison_not_final_claim",
    stringsAsFactors = FALSE
  )

  ccny_with_pickup <- first_pass_table |>
    dplyr::transmute(
      comparison_row = paste0("ccny_with_customer_pickup_", scenario),
      delivery_mode = "ccny",
      scenario = paste0("customer_pickup_", scenario),
      route_count = route_count,
      n_orders = n_ccny_orders,
      route_vehicle_km = ikea_ccny_route_km,
      customer_pickup_vehicle_km = customer_pickup_car_km,
      total_vehicle_km = ccny_total_vehicle_km,
      vehicle_km_per_order = ccny_total_vehicle_km_per_order,
      route_vehicle_km_per_order = ikea_ccny_route_km_per_order,
      customer_pickup_vehicle_km_per_order = customer_pickup_car_km_per_order,
      customer_pickup_treatment = scenario_rule,
      comparison_scope = route_scope,
      ready_for_emissions_claim = ready_for_emissions_claim,
      interpretation_status = "descriptive_vehicle_km_per_order_comparison_not_final_claim"
    )

  rows <- dplyr::bind_rows(home_row, ccny_route_only, ccny_with_pickup)
  home_km_per_order <- home_row$vehicle_km_per_order
  rows |>
    dplyr::mutate(
      difference_vs_home_delivery_km_per_order = round(vehicle_km_per_order - home_km_per_order, 6),
      ratio_vs_home_delivery_km_per_order = round(vehicle_km_per_order / home_km_per_order, 6),
      percent_difference_vs_home_delivery = round(
        100 * (vehicle_km_per_order - home_km_per_order) / home_km_per_order,
        3
      ),
      comparison_caveat = dplyr::case_when(
        delivery_mode == "home_delivery" ~ "Home delivery includes IKEA route driving only; customer travel is not applicable.",
        comparison_row == "ccny_route_only" ~ "CCNY route-only reference excludes customer pickup travel.",
        TRUE ~ "CCNY customer pickup travel is added using first-pass survey/driver assumptions; counterfactual behavior is not included."
      )
    )
}

build_ccny_home_delivery_vehicle_km_per_order_sensitivity_span <- function(first_pass_table,
                                                                           comparison_table) {
  first_pass_row <- function(scenario_name) {
    first_pass_table[first_pass_table$scenario == scenario_name, , drop = FALSE]
  }
  comparison_row <- function(row_name) {
    comparison_table[comparison_table$comparison_row == row_name, , drop = FALSE]
  }

  low_first <- first_pass_row("low")
  baseline_first <- first_pass_row("baseline")
  high_first <- first_pass_row("high")
  low_comparison <- comparison_row("ccny_with_customer_pickup_low")
  baseline_comparison <- comparison_row("ccny_with_customer_pickup_baseline")
  high_comparison <- comparison_row("ccny_with_customer_pickup_high")

  data.frame(
    metric = c(
      "pickup_car_share_pct",
      "pickup_car_roundtrip_km",
      "customer_pickup_vehicle_km",
      "total_ccny_vehicle_km",
      "vehicle_km_per_order",
      "customer_pickup_vehicle_km_per_order",
      "ratio_vs_home_delivery_km_per_order"
    ),
    low_value = c(
      low_first$pickup_car_share_pct,
      low_first$pickup_car_roundtrip_km,
      low_first$customer_pickup_car_km,
      low_first$ccny_total_vehicle_km,
      low_comparison$vehicle_km_per_order,
      low_comparison$customer_pickup_vehicle_km_per_order,
      low_comparison$ratio_vs_home_delivery_km_per_order
    ),
    baseline_value = c(
      baseline_first$pickup_car_share_pct,
      baseline_first$pickup_car_roundtrip_km,
      baseline_first$customer_pickup_car_km,
      baseline_first$ccny_total_vehicle_km,
      baseline_comparison$vehicle_km_per_order,
      baseline_comparison$customer_pickup_vehicle_km_per_order,
      baseline_comparison$ratio_vs_home_delivery_km_per_order
    ),
    high_value = c(
      high_first$pickup_car_share_pct,
      high_first$pickup_car_roundtrip_km,
      high_first$customer_pickup_car_km,
      high_first$ccny_total_vehicle_km,
      high_comparison$vehicle_km_per_order,
      high_comparison$customer_pickup_vehicle_km_per_order,
      high_comparison$ratio_vs_home_delivery_km_per_order
    ),
    high_minus_low = c(
      high_first$pickup_car_share_pct - low_first$pickup_car_share_pct,
      high_first$pickup_car_roundtrip_km - low_first$pickup_car_roundtrip_km,
      high_first$customer_pickup_car_km - low_first$customer_pickup_car_km,
      high_first$ccny_total_vehicle_km - low_first$ccny_total_vehicle_km,
      high_comparison$vehicle_km_per_order - low_comparison$vehicle_km_per_order,
      high_comparison$customer_pickup_vehicle_km_per_order - low_comparison$customer_pickup_vehicle_km_per_order,
      high_comparison$ratio_vs_home_delivery_km_per_order - low_comparison$ratio_vs_home_delivery_km_per_order
    ),
    unit = c(
      "percent",
      "km_roundtrip",
      "vehicle_km",
      "vehicle_km",
      "vehicle_km_per_order",
      "vehicle_km_per_order",
      "ratio"
    ),
    low_assumption = c(
      "Driver-observed car share lower bound from customer_travel_assumption_review.csv.",
      "Short customer pickup roundtrip assumption inside central Oslo from customer_travel_assumption_decisions.csv.",
      "Derived from low car share, 1 km roundtrip, and same marginal-trip factor.",
      "IKEA CCNY route km plus low customer pickup vehicle-km.",
      "Low total CCNY vehicle-km divided by CCNY orders.",
      "Low customer pickup vehicle-km divided by CCNY orders.",
      "Low CCNY km/order divided by home-delivery km/order."
    ),
    high_assumption = c(
      "Survey any-car share upper bound from customer_travel_assumption_review.csv.",
      "Long customer pickup roundtrip assumption inside Oslo from customer_travel_assumption_decisions.csv.",
      "Derived from high car share, 6 km roundtrip, and same marginal-trip factor.",
      "IKEA CCNY route km plus high customer pickup vehicle-km.",
      "High total CCNY vehicle-km divided by CCNY orders.",
      "High customer pickup vehicle-km divided by CCNY orders.",
      "High CCNY km/order divided by home-delivery km/order."
    ),
    evidence_or_decision_source = c(
      "Survey respondent self-report and driver observation reconciliation: outputs/07_analysis_ready/data/customer_behavior/customer_travel_assumption_review.csv.",
      "Analyst first-pass distance decision: outputs/07_analysis_ready/data/customer_behavior/customer_travel_assumption_decisions.csv and vds/assumptions.yml.",
      "Formula using pickup car share, pickup roundtrip distance, and survey-derived marginal-trip factor.",
      "Formula using operational CCNY route km plus customer pickup vehicle-km.",
      "Formula using total CCNY vehicle-km divided by operational CCNY order count.",
      "Formula using customer pickup vehicle-km divided by operational CCNY order count.",
      "Formula using CCNY km/order divided by home-delivery route-only km/order."
    ),
    stringsAsFactors = FALSE
  ) |>
    dplyr::mutate(
      low_value = round(low_value, 6),
      baseline_value = round(baseline_value, 6),
      high_value = round(high_value, 6),
      high_minus_low = round(high_minus_low, 6),
      ready_for_emissions_claim = FALSE
    )
}

build_ccny_home_delivery_vehicle_km_per_order_comparison_notes <- function(comparison_table,
                                                                           sensitivity_span) {
  row_by_name <- function(name) {
    comparison_table[comparison_table$comparison_row == name, , drop = FALSE]
  }
  span_by_metric <- function(metric_name) {
    sensitivity_span[sensitivity_span$metric == metric_name, , drop = FALSE]
  }
  home <- row_by_name("home_delivery_route_only")
  ccny_route_only <- row_by_name("ccny_route_only")
  ccny_baseline <- row_by_name("ccny_with_customer_pickup_baseline")
  ccny_low <- row_by_name("ccny_with_customer_pickup_low")
  ccny_high <- row_by_name("ccny_with_customer_pickup_high")
  pickup_car_share <- span_by_metric("pickup_car_share_pct")
  pickup_distance <- span_by_metric("pickup_car_roundtrip_km")
  vehicle_km_per_order <- span_by_metric("vehicle_km_per_order")
  total_vehicle_km <- span_by_metric("total_ccny_vehicle_km")

  c(
    "# CCNY Versus Home Delivery Vehicle-Km Per Order Comparison",
    "",
    "## Purpose",
    "",
    "This table puts the first-pass CCNY customer-pickup vehicle-km scenario onto the same denominator as the existing home-delivery route analysis: vehicle-km per order.",
    "",
    "## What Is Compared",
    "",
    "- Home delivery: observed IKEA route vehicle-km divided by home-delivery orders in the Oslo/pilot operational route scope.",
    "- CCNY route-only: observed/modelled IKEA CCNY route vehicle-km divided by CCNY orders in the same operational route scope.",
    "- CCNY with customer pickup: CCNY route vehicle-km plus first-pass customer pickup car vehicle-km, divided by CCNY orders.",
    "",
    "## Evidence And Decision Sources",
    "",
    "- Pickup car share comes from `outputs/07_analysis_ready/data/customer_behavior/customer_travel_assumption_review.csv`, row `pickup_any_car_share`.",
    paste0("- The low pickup-car share is the driver-observed car share: ", pickup_car_share$low_value, "%. The high pickup-car share is the survey any-car self-report share: ", pickup_car_share$high_value, "%."),
    "- The baseline pickup-car share is the midpoint between those two sources. This is a review baseline, not a claim that the true value is exactly halfway between survey and driver observations.",
    "- The survey and driver sources have different grains: survey is respondent-level self-report; driver observation is observed pickup/order behavior. The low/high range is used because those sources are broadly aligned but not identical.",
    "- Pickup car roundtrip distance comes from `outputs/07_analysis_ready/data/customer_behavior/customer_travel_assumption_decisions.csv`, row `d_pickup_car_roundtrip`, and is also recorded in `vds/assumptions.yml`.",
    paste0("- The pickup-distance low/baseline/high values are ", pickup_distance$low_value, "/", pickup_distance$baseline_value, "/", pickup_distance$high_value, " km roundtrip per pickup car order."),
    "- That distance range is an analyst scenario assumption based on survey travel-time context and central Oslo pickup-point catchments. It is not measured from respondent home addresses and is not yet linked to pickup point/date.",
    "- The effective marginal-trip factor comes from survey trip-type and combined-trip extra-time answers, with own trips counted as 1, combined trips with no extra time as 0, and combined trips with extra time as 0.5.",
    "",
    "## Low, Baseline, And High Assumptions",
    "",
    paste0("- Low CCNY with customer pickup combines the lower pickup-car share, ", pickup_car_share$low_value, "%, with the short pickup-distance assumption, ", pickup_distance$low_value, " km roundtrip."),
    paste0("- Baseline CCNY with customer pickup uses the survey/driver midpoint pickup-car share, ", pickup_car_share$baseline_value, "%, and the baseline pickup-distance assumption, ", pickup_distance$baseline_value, " km roundtrip."),
    paste0("- High CCNY with customer pickup combines the higher pickup-car share, ", pickup_car_share$high_value, "%, with the long pickup-distance assumption, ", pickup_distance$high_value, " km roundtrip."),
    "- The lower pickup-car share comes from driver observations; the higher pickup-car share comes from survey any-car self-report. The midpoint remains a review baseline.",
    "- The distance range is the approved first-pass assumption for customer car roundtrip distance to/from CCNY pickup points; it is not yet distributed by pickup point or date.",
    "- All three scenarios use the same effective marginal-trip factor from the survey own-trip and combined-trip answers.",
    "",
    "## First-Pass Results",
    "",
    paste0("- Home delivery route-only vehicle-km per order: ", home$vehicle_km_per_order, "."),
    paste0("- CCNY route-only vehicle-km per order: ", ccny_route_only$vehicle_km_per_order, "."),
    paste0("- CCNY with customer pickup, low scenario: ", ccny_low$vehicle_km_per_order, " vehicle-km per order."),
    paste0("- CCNY with customer pickup, baseline scenario: ", ccny_baseline$vehicle_km_per_order, " vehicle-km per order."),
    paste0("- CCNY with customer pickup, high scenario: ", ccny_high$vehicle_km_per_order, " vehicle-km per order."),
    paste0("- Baseline CCNY with customer pickup is ", ccny_baseline$ratio_vs_home_delivery_km_per_order, " times the home-delivery route-only km per order."),
    paste0("- High minus low CCNY with customer pickup span: ", vehicle_km_per_order$high_minus_low, " vehicle-km per order and ", total_vehicle_km$high_minus_low, " total vehicle-km."),
    "- The direct high-minus-low values are written to `outputs/08_exploratory_analysis/customer_behavior/tables/ccny_home_delivery_vehicle_km_per_order_sensitivity_span.csv`.",
    "",
    "## Guardrails",
    "",
    "- This is a vehicle-km comparison, not an emissions comparison.",
    "- Home delivery is not adjusted for customer counterfactual behavior because customers do not travel to receive home delivery.",
    "- CCNY is adjusted for actual pickup customer travel, but only with first-pass aggregate assumptions.",
    "- This still does not answer the full counterfactual question: what would CCNY customers have done without CCNY?",
    "- The next step for net impact is to build a separate counterfactual table for store trip, home delivery, post/parcel, no purchase, and other."
  )
}

build_counterfactual_vehicle_km_first_pass <- function(operational_routes,
                                                       store_trip_distance_audit,
                                                       counterfactual_allocation_review,
                                                       config = codezero_config()) {
  ccny_routes <- operational_routes |>
    dplyr::filter(delivery_mode == "ccny")
  home_routes <- operational_routes |>
    dplyr::filter(delivery_mode == "home_delivery")
  if (nrow(ccny_routes) == 0 || nrow(home_routes) == 0) {
    stop("Expected CCNY and home-delivery routes for counterfactual vehicle-km first pass.", call. = FALSE)
  }

  n_ccny_orders <- sum(ccny_routes$unique_orders, na.rm = TRUE)
  home_route_vehicle_km <- sum(home_routes$route_distance_km, na.rm = TRUE)
  home_orders <- sum(home_routes$unique_orders, na.rm = TRUE)
  home_delivery_km_per_order <- home_route_vehicle_km / home_orders
  store_distance <- build_store_trip_distance_sensitivity(store_trip_distance_audit)

  scenario_rows <- dplyr::bind_rows(lapply(c("low", "baseline", "high"), function(scenario_name) {
    store_km <- store_distance$store_trip_roundtrip_km[
      store_distance$scenario == scenario_name
    ]

    component_rows <- build_counterfactual_vehicle_km_component_rows(
      scenario_name,
      n_ccny_orders,
      counterfactual_allocation_review,
      store_km,
      home_delivery_km_per_order,
      store_distance
    )
    total_row <- data.frame(
      scenario = scenario_name,
      counterfactual_option = "Total counterfactual",
      source_column = NA_character_,
      normalized_checked_allocation_pct = round(sum(component_rows$normalized_checked_allocation_pct, na.rm = TRUE), 1),
      fractional_allocation_weight = round(sum(component_rows$fractional_allocation_weight, na.rm = TRUE), 6),
      fractional_allocation_pct = round(sum(component_rows$fractional_allocation_pct, na.rm = TRUE), 6),
      raw_response_share_pct = NA_real_,
      n_ccny_orders = n_ccny_orders,
      n_original_ccny_deliveries = n_ccny_orders,
      allocated_orders = round(sum(component_rows$allocated_orders, na.rm = TRUE), 3),
      distance_km_per_counterfactual_order = round(
        sum(component_rows$weighted_distance_km_per_ccny_order, na.rm = TRUE),
        6
      ),
      weighted_distance_km_per_ccny_order = round(
        sum(component_rows$weighted_distance_km_per_ccny_order, na.rm = TRUE),
        6
      ),
      counterfactual_vehicle_km = round(sum(component_rows$counterfactual_vehicle_km, na.rm = TRUE), 3),
      vehicle_km_per_original_ccny_delivery = round(
        sum(component_rows$counterfactual_vehicle_km, na.rm = TRUE) / n_ccny_orders,
        6
      ),
      distance_basis = "sum_of_component_weighted_distances",
      distance_source = "component_rows",
      delivery_equivalent_denominator_rule = "Each original CCNY order/respondent is treated as one delivery-equivalent unit for counterfactual comparison, even when the counterfactual option is not literally a delivery.",
      allocation_method = "respondent_fractional_multiresponse_allocation",
      first_pass_treatment = "total_counterfactual_vehicle_km_first_pass",
      pickup_point_count = unique(component_rows$pickup_point_count),
      store_trip_low_roundtrip_km = unique(component_rows$store_trip_low_roundtrip_km),
      store_trip_baseline_roundtrip_km = unique(component_rows$store_trip_baseline_roundtrip_km),
      store_trip_high_roundtrip_km = unique(component_rows$store_trip_high_roundtrip_km),
      home_delivery_km_per_order = round(home_delivery_km_per_order, 6),
      ready_for_emissions_claim = FALSE,
      interpretation_status = "exploratory_counterfactual_vehicle_km_first_pass_not_final_claim",
      stringsAsFactors = FALSE
    )
    dplyr::bind_rows(component_rows, total_row)
  }))

  scenario_rows |>
    dplyr::mutate(
      counterfactual_vehicle_km = round(counterfactual_vehicle_km, 3),
      allocated_orders = round(allocated_orders, 3),
      distance_km_per_counterfactual_order = round(distance_km_per_counterfactual_order, 6),
      weighted_distance_km_per_ccny_order = round(weighted_distance_km_per_ccny_order, 6),
      vehicle_km_per_original_ccny_delivery = round(vehicle_km_per_original_ccny_delivery, 6),
      ready_for_emissions_claim = FALSE
    )
}

build_counterfactual_vehicle_km_component_rows <- function(scenario_name,
                                                           n_ccny_orders,
                                                           allocation_review,
                                                           store_trip_km_per_order,
                                                           home_delivery_km_per_order,
                                                           store_distance) {
  distance_by_option <- c(
    "IKEA store trip" = store_trip_km_per_order,
    "Home delivery" = home_delivery_km_per_order,
    "Post/parcel pickup" = 0,
    "No IKEA purchase" = 0,
    "Other" = 0
  )
  basis_by_option <- c(
    "IKEA store trip" = "ccny_pickup_point_to_ikea_billingstad_ors_routed_roundtrip_proxy",
    "Home delivery" = "existing_home_delivery_route_km_per_order",
    "Post/parcel pickup" = "set_to_zero_first_pass",
    "No IKEA purchase" = "set_to_zero_first_pass",
    "Other" = "set_to_zero_first_pass"
  )
  source_by_option <- c(
    "IKEA store trip" = "counterfactual_store_trip_distance_audit.csv openrouteservice driving-car routed roundtrip",
    "Home delivery" = "outputs/07_analysis_ready/data/operational_efficiency/operational_efficiency_routes.csv",
    "Post/parcel pickup" = "vds/assumptions.yml post_parcel_first_pass_rule",
    "No IKEA purchase" = "vds/assumptions.yml no_purchase_first_pass_rule",
    "Other" = "vds/assumptions.yml other_counterfactual_first_pass_rule"
  )
  treatment_by_option <- c(
    "IKEA store trip" = "fractional_allocation_times_store_trip_distance",
    "Home delivery" = "fractional_allocation_times_existing_home_delivery_km_per_order",
    "Post/parcel pickup" = "zero_km_first_pass_no_customer_or_freight_to_post_point_modelled",
    "No IKEA purchase" = "zero_km_first_pass_no_vehicle_trip_allocated",
    "Other" = "zero_km_first_pass_pending_text_review"
  )

  allocation_review |>
    dplyr::mutate(
      scenario = scenario_name,
      n_ccny_orders = n_ccny_orders,
      n_original_ccny_deliveries = n_ccny_orders,
      allocated_orders = n_ccny_orders * fractional_allocation_pct / 100,
      distance_km_per_counterfactual_order = unname(distance_by_option[counterfactual_option]),
      weighted_distance_km_per_ccny_order = fractional_allocation_pct / 100 * distance_km_per_counterfactual_order,
      counterfactual_vehicle_km = allocated_orders * distance_km_per_counterfactual_order,
      vehicle_km_per_original_ccny_delivery = weighted_distance_km_per_ccny_order,
      distance_basis = unname(basis_by_option[counterfactual_option]),
      distance_source = unname(source_by_option[counterfactual_option]),
      delivery_equivalent_denominator_rule = "Each original CCNY order/respondent is treated as one delivery-equivalent unit for counterfactual comparison, even when the counterfactual option is not literally a delivery.",
      first_pass_treatment = unname(treatment_by_option[counterfactual_option]),
      pickup_point_count = store_distance$pickup_point_count[store_distance$scenario == scenario_name],
      store_trip_low_roundtrip_km = store_distance$store_trip_roundtrip_km[store_distance$scenario == "low"],
      store_trip_baseline_roundtrip_km = store_distance$store_trip_roundtrip_km[store_distance$scenario == "baseline"],
      store_trip_high_roundtrip_km = store_distance$store_trip_roundtrip_km[store_distance$scenario == "high"],
      home_delivery_km_per_order = round(home_delivery_km_per_order, 6),
      interpretation_status = "exploratory_counterfactual_vehicle_km_first_pass_not_final_claim"
    ) |>
    dplyr::select(
      scenario,
      counterfactual_option,
      source_column,
      normalized_checked_allocation_pct,
      fractional_allocation_weight,
      fractional_allocation_pct,
      raw_response_share_pct,
      n_ccny_orders,
      n_original_ccny_deliveries,
      allocated_orders,
      distance_km_per_counterfactual_order,
      weighted_distance_km_per_ccny_order,
      counterfactual_vehicle_km,
      vehicle_km_per_original_ccny_delivery,
      distance_basis,
      distance_source,
      delivery_equivalent_denominator_rule,
      allocation_method,
      first_pass_treatment,
      pickup_point_count,
      store_trip_low_roundtrip_km,
      store_trip_baseline_roundtrip_km,
      store_trip_high_roundtrip_km,
      home_delivery_km_per_order,
      ready_for_emissions_claim,
      interpretation_status
    )
}

build_counterfactual_store_trip_distance_audit <- function(pickup_context,
                                                           config = codezero_config()) {
  billingstad <- read_billingstad_coordinate(config)
  routed_lookup <- pickup_point_ikea_billingstad_routed_distance_lookup()
  audit <- pickup_context |>
    dplyr::mutate(
      latitude = vapply(coordinates, parse_pickup_latitude, numeric(1)),
      longitude = vapply(coordinates, parse_pickup_longitude, numeric(1))
    ) |>
    dplyr::left_join(routed_lookup, by = "site_id") |>
    dplyr::mutate(
      pickup_point_name = trimws(name),
      ikea_billingstad_address = billingstad$address,
      ikea_billingstad_latitude = billingstad$latitude,
      ikea_billingstad_longitude = billingstad$longitude,
      store_trip_one_way_km = routed_roundtrip_km / 2,
      store_trip_roundtrip_km = routed_roundtrip_km,
      distance_method = "openrouteservice_driving_car_routed_roundtrip",
      distance_provider = "openrouteservice",
      route_profile = "driving-car",
      route_retrieved_at = "2026-06-15",
      origin_proxy_rule = "CCNY pickup point used as customer-origin proxy because exact home origins are unavailable and CCNY assumes nearby pickup catchments.",
      postcode_not_used_reason = "Customer postcode centroids are coarser, require additional geocoding assumptions, and can imply false precision for this first-pass store-trip proxy.",
      ready_for_emissions_claim = FALSE
    )

  if (any(is.na(audit$store_trip_roundtrip_km))) {
    stop("Missing routed pickup-point to IKEA Billingstad distance for one or more pickup points.", call. = FALSE)
  }

  low_index <- which.min(audit$store_trip_roundtrip_km)
  high_index <- which.max(audit$store_trip_roundtrip_km)
  audit$scenario_role <- "included_in_baseline_mean"
  audit$scenario_role[low_index] <- "low_shortest_routed_roundtrip"
  audit$scenario_role[high_index] <- "high_longest_routed_roundtrip"
  audit |>
    dplyr::select(
      site_id,
      pickup_point_name,
      coordinates,
      latitude,
      longitude,
      ikea_billingstad_address,
      ikea_billingstad_latitude,
      ikea_billingstad_longitude,
      store_trip_one_way_km,
      store_trip_roundtrip_km,
      routed_duration_min,
      scenario_role,
      distance_method,
      distance_provider,
      route_profile,
      route_status,
      route_retrieved_at,
      origin_proxy_rule,
      postcode_not_used_reason,
      ready_for_emissions_claim
    )
}

pickup_point_ikea_billingstad_routed_distance_lookup <- function() {
  data.frame(
    site_id = 1:10,
    routed_roundtrip_km = c(
      25.195,
      40.661,
      27.557,
      50.679,
      56.510,
      37.427,
      38.909,
      42.685,
      32.116,
      34.542
    ),
    routed_duration_min = c(
      38.84167,
      57.84,
      42.98,
      79.64667,
      90.425,
      59.58333,
      63.03167,
      60.92833,
      50.175,
      54.25667
    ),
    route_status = "ok",
    stringsAsFactors = FALSE
  )
}

build_store_trip_distance_sensitivity <- function(store_trip_distance_audit) {
  site_distances <- store_trip_distance_audit |>
    dplyr::filter(route_status == "ok")

  if (nrow(site_distances) == 0) {
    stop("No routed pickup-point distances for store-trip distance derivation.", call. = FALSE)
  }

  low_index <- which.min(site_distances$store_trip_roundtrip_km)
  high_index <- which.max(site_distances$store_trip_roundtrip_km)
  baseline_roundtrip <- mean(site_distances$store_trip_roundtrip_km, na.rm = TRUE)
  baseline_one_way <- mean(site_distances$store_trip_one_way_km, na.rm = TRUE)

  data.frame(
    scenario = c("low", "baseline", "high"),
    pickup_point_name = c(
      trimws(site_distances$pickup_point_name[low_index]),
      "mean_across_ccny_oslo_pickup_points",
      trimws(site_distances$pickup_point_name[high_index])
    ),
    pickup_point_count = nrow(site_distances),
    ikea_billingstad_address = site_distances$ikea_billingstad_address[low_index],
    ikea_billingstad_latitude = site_distances$ikea_billingstad_latitude[low_index],
    ikea_billingstad_longitude = site_distances$ikea_billingstad_longitude[low_index],
    store_trip_one_way_km = round(c(
      site_distances$store_trip_one_way_km[low_index],
      baseline_one_way,
      site_distances$store_trip_one_way_km[high_index]
    ), 6),
    store_trip_roundtrip_km = round(c(
      site_distances$store_trip_roundtrip_km[low_index],
      baseline_roundtrip,
      site_distances$store_trip_roundtrip_km[high_index]
    ), 6),
    derivation_rule = c(
      "shortest_pickup_point_to_ikea_billingstad_roundtrip",
      "mean_pickup_point_to_ikea_billingstad_roundtrip",
      "longest_pickup_point_to_ikea_billingstad_roundtrip"
    ),
    distance_method = "openrouteservice_driving_car_routed_roundtrip",
    distance_provider = "openrouteservice",
    route_profile = "driving-car",
    ready_for_emissions_claim = FALSE,
    stringsAsFactors = FALSE
  )
}

read_billingstad_coordinate <- function(config = codezero_config()) {
  path <- file.path(config$root, "data", "metadata", "ccny_geocoding_manual_overrides.csv")
  overrides <- read.csv(path, check.names = FALSE)
  row <- overrides[overrides$address == "Nesbruveien 40 1396 Billingstad, Norway", , drop = FALSE]
  if (nrow(row) != 1) {
    stop("Expected one Billingstad coordinate override in ", path, call. = FALSE)
  }
  data.frame(
    address = row$address,
    latitude = row$manual_latitude,
    longitude = row$manual_longitude,
    stringsAsFactors = FALSE
  )
}

parse_pickup_latitude <- function(coordinates) {
  parse_pickup_coordinate_pair(coordinates)$latitude
}

parse_pickup_longitude <- function(coordinates) {
  parse_pickup_coordinate_pair(coordinates)$longitude
}

parse_pickup_coordinate_pair <- function(coordinates) {
  text <- trimws(as.character(coordinates))
  decimal_match <- regexec("^(-?[0-9.]+)\\s*,\\s*(-?[0-9.]+)$", text)
  decimal_parts <- regmatches(text, decimal_match)[[1]]
  if (length(decimal_parts) == 3) {
    return(list(
      latitude = as.numeric(decimal_parts[[2]]),
      longitude = as.numeric(decimal_parts[[3]])
    ))
  }

  dms_match <- regexec(
    "([0-9]+)\u00B0([0-9]+)'([0-9.]+)\"([NS])\\s+([0-9]+)\u00B0([0-9]+)'([0-9.]+)\"([EW])",
    text
  )
  dms_parts <- regmatches(text, dms_match)[[1]]
  if (length(dms_parts) == 9) {
    latitude <- dms_to_decimal(dms_parts[[2]], dms_parts[[3]], dms_parts[[4]], dms_parts[[5]])
    longitude <- dms_to_decimal(dms_parts[[6]], dms_parts[[7]], dms_parts[[8]], dms_parts[[9]])
    return(list(latitude = latitude, longitude = longitude))
  }

  list(latitude = NA_real_, longitude = NA_real_)
}

dms_to_decimal <- function(degrees, minutes, seconds, hemisphere) {
  value <- as.numeric(degrees) + as.numeric(minutes) / 60 + as.numeric(seconds) / 3600
  if (hemisphere %in% c("S", "W")) {
    value <- -value
  }
  value
}

build_ccny_vs_counterfactual_vehicle_km_comparison <- function(ccny_first_pass_table,
                                                               counterfactual_vehicle_km_table) {
  counterfactual_totals <- counterfactual_vehicle_km_table |>
    dplyr::filter(counterfactual_option == "Total counterfactual") |>
    dplyr::select(
      scenario,
      n_ccny_orders,
      counterfactual_vehicle_km,
      counterfactual_vehicle_km_per_order = weighted_distance_km_per_ccny_order,
      counterfactual_vehicle_km_per_original_ccny_delivery = vehicle_km_per_original_ccny_delivery,
      store_trip_low_roundtrip_km,
      store_trip_baseline_roundtrip_km,
      store_trip_high_roundtrip_km,
      home_delivery_km_per_order
    )

  ccny_first_pass_table |>
    dplyr::select(
      scenario,
      n_ccny_orders,
      ikea_ccny_route_km,
      customer_pickup_vehicle_km = customer_pickup_car_km,
      ccny_total_vehicle_km,
      ccny_total_vehicle_km_per_order,
      pickup_car_share_pct,
      pickup_car_roundtrip_km,
      ready_for_emissions_claim
    ) |>
    dplyr::left_join(counterfactual_totals, by = c("scenario", "n_ccny_orders")) |>
    dplyr::mutate(
      n_original_ccny_deliveries = n_ccny_orders,
      ccny_vehicle_km_per_original_ccny_delivery = ccny_total_vehicle_km_per_order,
      delivery_equivalent_denominator_rule = "Each original CCNY order/respondent is treated as one delivery-equivalent unit for counterfactual comparison.",
      exploratory_delta_vehicle_km_ccny_minus_counterfactual = round(
        ccny_total_vehicle_km - counterfactual_vehicle_km,
        3
      ),
      exploratory_delta_vehicle_km_per_original_ccny_delivery = round(
        ccny_vehicle_km_per_original_ccny_delivery -
          counterfactual_vehicle_km_per_original_ccny_delivery,
        6
      ),
      exploratory_delta_vehicle_km_per_order_ccny_minus_counterfactual = round(
        ccny_total_vehicle_km_per_order - counterfactual_vehicle_km_per_order,
        6
      ),
      ratio_ccny_to_counterfactual_vehicle_km = round(
        ccny_total_vehicle_km / counterfactual_vehicle_km,
        6
      ),
      comparison_scope = "oslo_pilot_scope_ccny_orders_with_fractional_survey_counterfactual_allocation",
      comparison_status = "exploratory_vehicle_km_comparison_not_emissions_or_final_net_impact_claim",
      ready_for_emissions_claim = FALSE
    )
}

build_counterfactual_vehicle_km_first_pass_notes <- function(counterfactual_table,
                                                            comparison_table,
                                                            store_trip_distance_audit) {
  totals <- counterfactual_table[counterfactual_table$counterfactual_option == "Total counterfactual", , drop = FALSE]
  baseline <- totals[totals$scenario == "baseline", , drop = FALSE]
  low <- totals[totals$scenario == "low", , drop = FALSE]
  high <- totals[totals$scenario == "high", , drop = FALSE]
  store_baseline <- counterfactual_table[
    counterfactual_table$scenario == "baseline" &
      counterfactual_table$counterfactual_option == "IKEA store trip",
    ,
    drop = FALSE
  ]
  home_baseline <- counterfactual_table[
    counterfactual_table$scenario == "baseline" &
      counterfactual_table$counterfactual_option == "Home delivery",
    ,
    drop = FALSE
  ]
  comparison_baseline <- comparison_table[comparison_table$scenario == "baseline", , drop = FALSE]
  comparison_low <- comparison_table[comparison_table$scenario == "low", , drop = FALSE]
  comparison_high <- comparison_table[comparison_table$scenario == "high", , drop = FALSE]
  raw_checked_sum <- round(
    sum(unique(counterfactual_table$raw_response_share_pct[!is.na(counterfactual_table$raw_response_share_pct)])),
    1
  )
  fractional_sum <- round(
    sum(counterfactual_table$fractional_allocation_pct[
      counterfactual_table$scenario == "baseline" &
        counterfactual_table$counterfactual_option != "Total counterfactual"
    ], na.rm = TRUE),
    6
  )
  shortest_site <- store_trip_distance_audit$pickup_point_name[
    store_trip_distance_audit$scenario_role == "low_shortest_routed_roundtrip"
  ]
  longest_site <- store_trip_distance_audit$pickup_point_name[
    store_trip_distance_audit$scenario_role == "high_longest_routed_roundtrip"
  ]

  c(
    "# Counterfactual Vehicle-Km First Pass",
    "",
    "## Purpose",
    "",
    "This output estimates exploratory vehicle-km for what surveyed CCNY customers said they would have done without CCNY. It is not an emissions estimate and not a final net-impact claim.",
    "",
    "## Allocation Rule",
    "",
    "- Survey counterfactual choices are multiple-response checkboxes.",
    "- This first pass uses respondent-level fractional allocation from `customer_travel_counterfactual_allocation_review.csv`.",
    "- Each respondent contributes total weight 1 across selected options: one selected option gets 1, two selected options get 0.5 each, three selected options get 0.333 each, and so on.",
    "- Raw checked response shares are retained for descriptive audit, but they are not used as the model allocation because they give more total influence to respondents who selected more options.",
    paste0("- Raw checked response shares sum to ", raw_checked_sum, "%; fractional model allocation sums to ", fractional_sum, "%."),
    "- The fractional allocation is a modelling convenience for exploratory arithmetic, not observed single-choice behavior.",
    "",
    "## Delivery-Equivalent Denominator",
    "",
    "- To compare CCNY with the without-CCNY situation, each survey respondent/original CCNY order is treated as one original CCNY delivery-equivalent unit.",
    "- This does not mean every counterfactual option is literally a delivery. It means total vehicle-km is normalized to the same original CCNY demand unit so the result can be read like km per original CCNY delivery.",
    "- The denominator is `n_original_ccny_deliveries = n_ccny_orders` from the operational CCNY route scope.",
    "- The main comparison metric is `vehicle_km_per_original_ccny_delivery`.",
    "",
    "## Distance Rules",
    "",
    paste0("- Store-trip distance uses ", baseline$pickup_point_count, " CCNY Oslo pickup-point coordinates as customer-origin proxies and the manual Billingstad coordinate in `data/metadata/ccny_geocoding_manual_overrides.csv`."),
    "- Pickup points are used as customer-origin proxies because the CCNY service assumes nearby pickup catchments and exact customer home origins are unavailable for this survey allocation.",
    "- Customer postcodes are not used in this first pass because postcode centroids are coarser, require additional geocoding assumptions, and can imply false precision.",
    paste0("- Store-trip low/baseline/high roundtrip distances are ", baseline$store_trip_low_roundtrip_km, "/", baseline$store_trip_baseline_roundtrip_km, "/", baseline$store_trip_high_roundtrip_km, " km."),
    paste0("- Low is the shortest ORS routed roundtrip, from ", shortest_site, "; high is the longest ORS routed roundtrip, from ", longest_site, "; baseline is the mean routed roundtrip across all pickup points."),
    "- Store-trip distances are OpenRouteService/OpenStreetMap `driving-car` routed roundtrip distances. They are ready for first-pass vehicle-km arithmetic, not for emissions claims.",
    paste0("- Home-delivery equivalent is the existing home-delivery route km per order: ", home_baseline$home_delivery_km_per_order, " km/order."),
    "- Post/parcel pickup, no IKEA purchase, and other are set to 0 km in this first pass.",
    "",
    "## Formula",
    "",
    "- `option_allocated_orders = N_ccny_orders * fractional_allocation_pct / 100`.",
    "- `option_counterfactual_vehicle_km = option_allocated_orders * distance_km_per_counterfactual_order`.",
    "- `total_counterfactual_vehicle_km = sum(option_counterfactual_vehicle_km)`.",
    "- `vehicle_km_per_original_ccny_delivery = total_counterfactual_vehicle_km / n_original_ccny_deliveries`.",
    "- `exploratory_delta_vehicle_km = ccny_total_vehicle_km - total_counterfactual_vehicle_km`.",
    "- `exploratory_delta_vehicle_km_per_original_ccny_delivery = ccny_vehicle_km_per_original_ccny_delivery - counterfactual_vehicle_km_per_original_ccny_delivery`.",
    "",
    "## First-Pass Results",
    "",
    paste0("- Low counterfactual vehicle-km: ", low$counterfactual_vehicle_km, "."),
    paste0("- Baseline counterfactual vehicle-km: ", baseline$counterfactual_vehicle_km, "."),
    paste0("- High counterfactual vehicle-km: ", high$counterfactual_vehicle_km, "."),
    paste0("- Low/baseline/high counterfactual vehicle-km per original CCNY delivery: ", low$vehicle_km_per_original_ccny_delivery, "/", baseline$vehicle_km_per_original_ccny_delivery, "/", high$vehicle_km_per_original_ccny_delivery, "."),
    paste0("- CCNY low/baseline/high vehicle-km per original CCNY delivery: ", comparison_low$ccny_vehicle_km_per_original_ccny_delivery, "/", comparison_baseline$ccny_vehicle_km_per_original_ccny_delivery, "/", comparison_high$ccny_vehicle_km_per_original_ccny_delivery, "."),
    paste0("- Low/baseline/high CCNY minus counterfactual vehicle-km per original CCNY delivery: ", comparison_low$exploratory_delta_vehicle_km_per_original_ccny_delivery, "/", comparison_baseline$exploratory_delta_vehicle_km_per_original_ccny_delivery, "/", comparison_high$exploratory_delta_vehicle_km_per_original_ccny_delivery, "."),
    paste0("- Baseline store-trip component: ", store_baseline$counterfactual_vehicle_km, " vehicle-km."),
    paste0("- Baseline home-delivery component: ", home_baseline$counterfactual_vehicle_km, " vehicle-km."),
    paste0("- Baseline exploratory CCNY minus counterfactual vehicle-km difference: ", comparison_baseline$exploratory_delta_vehicle_km_ccny_minus_counterfactual, "."),
    "",
    "## Where Results Are",
    "",
    "- Decision-facing interpretation brief: `outputs/12_decision_outputs/briefs/customer_behavior_counterfactual_vehicle_km_first_pass.md`.",
    "- Counterfactual vehicle-km table: `outputs/08_exploratory_analysis/customer_behavior/tables/counterfactual_vehicle_km_first_pass.csv`.",
    "- CCNY versus counterfactual vehicle-km comparison: `outputs/08_exploratory_analysis/customer_behavior/tables/ccny_vs_counterfactual_vehicle_km_comparison.csv`.",
    "- Pickup-point-to-IKEA routed distance audit: `outputs/08_exploratory_analysis/customer_behavior/tables/counterfactual_store_trip_distance_audit.csv`.",
    "",
    "## Guardrails",
    "",
    "- All rows are `ready_for_emissions_claim = FALSE`.",
    "- The comparison file is a vehicle-km diagnostic only.",
    "- Do not use these outputs as emissions estimates or final net-impact claims.",
    "- The next step before claims is to review the routed pickup-point proxy against stronger customer-origin evidence and revisit zero-km treatment for post/parcel and other."
  )
}

build_counterfactual_vehicle_km_interpretation_brief <- function(counterfactual_table,
                                                                comparison_table,
                                                                store_trip_distance_audit) {
  total_rows <- counterfactual_table[
    counterfactual_table$counterfactual_option == "Total counterfactual",
    ,
    drop = FALSE
  ]
  baseline_total <- total_rows[total_rows$scenario == "baseline", , drop = FALSE]
  low_total <- total_rows[total_rows$scenario == "low", , drop = FALSE]
  high_total <- total_rows[total_rows$scenario == "high", , drop = FALSE]
  baseline_store <- counterfactual_table[
    counterfactual_table$scenario == "baseline" &
      counterfactual_table$counterfactual_option == "IKEA store trip",
    ,
    drop = FALSE
  ]
  baseline_home <- counterfactual_table[
    counterfactual_table$scenario == "baseline" &
      counterfactual_table$counterfactual_option == "Home delivery",
    ,
    drop = FALSE
  ]
  comparison_baseline <- comparison_table[comparison_table$scenario == "baseline", , drop = FALSE]
  comparison_low <- comparison_table[comparison_table$scenario == "low", , drop = FALSE]
  comparison_high <- comparison_table[comparison_table$scenario == "high", , drop = FALSE]
  shortest_site <- store_trip_distance_audit$pickup_point_name[
    store_trip_distance_audit$scenario_role == "low_shortest_routed_roundtrip"
  ]
  longest_site <- store_trip_distance_audit$pickup_point_name[
    store_trip_distance_audit$scenario_role == "high_longest_routed_roundtrip"
  ]

  c(
    "# Customer Behavior Counterfactual Vehicle-Km First Pass",
    "",
    "## Finding",
    "",
    paste0("- Baseline counterfactual vehicle-km per original CCNY delivery: ", baseline_total$vehicle_km_per_original_ccny_delivery, "."),
    paste0("- Baseline CCNY vehicle-km per original CCNY delivery: ", comparison_baseline$ccny_vehicle_km_per_original_ccny_delivery, "."),
    "- The counterfactual is higher than home delivery alone because the without-CCNY mix includes IKEA store trips as well as home delivery.",
    paste0("- Baseline store-trip component: ", baseline_store$fractional_allocation_pct, "% fractional allocation * ", baseline_store$distance_km_per_counterfactual_order, " km routed roundtrip = ", baseline_store$vehicle_km_per_original_ccny_delivery, " vehicle-km per original CCNY delivery."),
    paste0("- Baseline home-delivery component: ", baseline_home$fractional_allocation_pct, "% fractional allocation * ", baseline_home$distance_km_per_counterfactual_order, " km/order = ", baseline_home$vehicle_km_per_original_ccny_delivery, " vehicle-km per original CCNY delivery."),
    paste0("- Baseline arithmetic: ", baseline_store$vehicle_km_per_original_ccny_delivery, " store-trip component + ", baseline_home$vehicle_km_per_original_ccny_delivery, " home-delivery component = ", baseline_total$vehicle_km_per_original_ccny_delivery, " vehicle-km per original CCNY delivery."),
    "",
    "## Method In Brief",
    "",
    "- Each original CCNY order/respondent is treated as one original CCNY delivery-equivalent unit, so the denominator matches the observed CCNY demand being compared.",
    "- Survey counterfactual choices use respondent-level fractional allocation: each respondent contributes total weight 1 across the options they selected.",
    "- Pickup points proxy customer origins because exact home origins are unavailable; IKEA store-trip distance uses OpenRouteService/OpenStreetMap routed driving roundtrips to IKEA Billingstad.",
    paste0("- Low store-trip distance is the shortest routed roundtrip from ", shortest_site, "; baseline is the mean routed roundtrip across pickup points; high is the longest routed roundtrip from ", longest_site, "."),
    "- Home delivery uses the existing home-delivery route km/order. Post/parcel pickup, no purchase, and other are set to 0 km in this first pass.",
    "",
    "## First-Pass Numbers",
    "",
    paste0("- Low/baseline/high counterfactual vehicle-km per original CCNY delivery: ", low_total$vehicle_km_per_original_ccny_delivery, "/", baseline_total$vehicle_km_per_original_ccny_delivery, "/", high_total$vehicle_km_per_original_ccny_delivery, "."),
    paste0("- Low/baseline/high CCNY vehicle-km per original CCNY delivery: ", comparison_low$ccny_vehicle_km_per_original_ccny_delivery, "/", comparison_baseline$ccny_vehicle_km_per_original_ccny_delivery, "/", comparison_high$ccny_vehicle_km_per_original_ccny_delivery, "."),
    paste0("- Baseline total counterfactual vehicle-km: ", baseline_total$counterfactual_vehicle_km, "."),
    paste0("- Baseline total CCNY vehicle-km: ", comparison_baseline$ccny_total_vehicle_km, "."),
    paste0("- Baseline CCNY minus counterfactual vehicle-km per original CCNY delivery: ", comparison_baseline$exploratory_delta_vehicle_km_per_original_ccny_delivery, "."),
    "",
    "## Guardrails",
    "",
    "- This brief interprets vehicle-km only. It does not estimate emissions and does not make a final net-impact claim.",
    "- All related outputs remain `ready_for_emissions_claim = FALSE`.",
    "- The store-trip result is sensitive to the pickup-point-as-origin proxy and routed roundtrip distance. The zero-km treatment for post/parcel, no purchase, and other also needs review before claims.",
    "",
    "## Where To Find Details",
    "",
    "- Counterfactual vehicle-km table: `outputs/08_exploratory_analysis/customer_behavior/tables/counterfactual_vehicle_km_first_pass.csv`.",
    "- CCNY-vs-counterfactual comparison table: `outputs/08_exploratory_analysis/customer_behavior/tables/ccny_vs_counterfactual_vehicle_km_comparison.csv`.",
    "- Routed pickup-point distance audit: `outputs/08_exploratory_analysis/customer_behavior/tables/counterfactual_store_trip_distance_audit.csv`.",
    "- Detailed exploratory notes: `outputs/08_exploratory_analysis/customer_behavior/docs/counterfactual_vehicle_km_first_pass_notes.md`."
  )
}

scenario_mode_rows <- function(themes, driver_summary) {
  survey_driver_pairs <- data.frame(
    input_name = c("pickup_active_mode_share", "pickup_any_car_share"),
    survey_columns = c("pickup_used_walk|pickup_used_bicycle", "pickup_used_any_car"),
    driver_metrics = c("walked|cycled", "drove_car"),
    stringsAsFactors = FALSE
  )

  paired <- dplyr::bind_rows(lapply(seq_len(nrow(survey_driver_pairs)), function(i) {
    survey_columns <- strsplit(survey_driver_pairs$survey_columns[i], "|", fixed = TRUE)[[1]]
    driver_metrics <- strsplit(survey_driver_pairs$driver_metrics[i], "|", fixed = TRUE)[[1]]
    survey_share <- if (length(survey_columns) > 1) {
      survey_any_flag_pct(themes, survey_columns)
    } else {
      survey_flag_pct(themes, survey_columns[[1]])
    }
    driver_share <- round(sum(vapply(driver_metrics, function(metric) {
      driver_metric_pct(driver_summary, metric)
    }, numeric(1)), na.rm = TRUE), 1)
    data.frame(
      scenario_domain = "actual_ccny_customer_trip",
      input_name = survey_driver_pairs$input_name[i],
      base_source = "survey_with_driver_observation_sensitivity",
      base_value_pct = survey_share$pct,
      lower_sensitivity_pct = min(survey_share$pct, driver_share, na.rm = TRUE),
      upper_sensitivity_pct = max(survey_share$pct, driver_share, na.rm = TRUE),
      denominator = nrow(themes),
      assumption_status = "candidate_input_needs_survey_driver_reconciliation",
      caveat = "Survey and driver observations have different grains; sensitivity range spans both descriptive sources.",
      stringsAsFactors = FALSE
    )
  }))

  survey_only_inputs <- c(
    pickup_public_transport_share = "pickup_used_public_transport",
    pickup_low_car_mode_share = "pickup_used_low_car_mode"
  )
  survey_only <- dplyr::bind_rows(lapply(names(survey_only_inputs), function(input_name) {
    column <- survey_only_inputs[[input_name]]
    share <- survey_flag_pct(themes, column)
    data.frame(
      scenario_domain = "actual_ccny_customer_trip",
      input_name = input_name,
      base_source = "survey_only",
      base_value_pct = share$pct,
      lower_sensitivity_pct = share$pct,
      upper_sensitivity_pct = share$pct,
      denominator = nrow(themes),
      assumption_status = "candidate_input_needs_assumption_review",
      caveat = "Driver observations do not separately identify this survey category.",
      stringsAsFactors = FALSE
    )
  }))

  dplyr::bind_rows(paired, survey_only)
}

build_customer_survey_source_quality_memo <- function(survey_overview,
                                                      survey_label_review,
                                                      survey_checkbox_denominator_audit) {
  flagged_labels <- survey_label_review |>
    dplyr::filter(review_flag != "ok")
  multi_checkbox_groups <- survey_checkbox_denominator_audit |>
    dplyr::filter(respondents_with_multiple_checked > 0)

  c(
    "# Survey Source And Raw-Quality Memo",
    "",
    "## Source Status",
    "",
    paste0("- Survey responses: ", survey_overview$value[survey_overview$metric == "responses"], "."),
    paste0("- Complete responses: ", survey_overview$value[survey_overview$metric == "complete_responses"], "."),
    paste0("- Survey columns: ", survey_overview$value[survey_overview$metric == "survey_columns"], "."),
    paste0("- Checkbox columns: ", survey_overview$value[survey_overview$metric == "checkbox_columns"], "."),
    "",
    "## Label And Checkbox Review",
    "",
    paste0("- Label review rows flagged for typo/format/provenance review: ", nrow(flagged_labels), "."),
    paste0("- Checkbox groups with at least one multi-select respondent: ", nrow(multi_checkbox_groups), "."),
    "- SPSS labels are preserved as source provenance; descriptive tables use cleaned question and option text where needed.",
    "- Checkbox denominators use all survey responses unless a theme note says otherwise.",
    "",
    "## Guardrail",
    "",
    "This memo supports source understanding only. It does not interpret behavior or estimate emissions."
  )
}

build_survey_theme_descriptive_notes <- function(survey_theme_distributions,
                                                 counterfactual_choice_summary,
                                                 survey_driver_transport_reconciliation,
                                                 customer_travel_scenario_inputs) {
  satisfaction_positive <- sum_distribution_pct(
    survey_theme_distributions,
    "overall_satisfaction",
    c("Ganske fornøyd", "Svært fornøyd")
  )
  nps_promoter <- distribution_pct(survey_theme_distributions, "nps_category", "promoter")
  walk <- measure_pct(survey_theme_distributions, "pickup_transport_mode", "pickup used walk")
  any_car <- measure_pct(survey_theme_distributions, "pickup_transport_mode", "pickup used any car")
  combined_trip <- sum(survey_theme_distributions$pct[
    survey_theme_distributions$measure == "pickup_trip_type" &
      grepl("^Kombinert tur", survey_theme_distributions$response)
  ], na.rm = TRUE)
  top_counterfactual <- counterfactual_choice_summary |>
    dplyr::arrange(dplyr::desc(n)) |>
    dplyr::slice(1)
  driver_review <- survey_driver_transport_reconciliation |>
    dplyr::filter(reconciliation_status == "review_before_scenario_use")

  c(
    "# Survey Theme Descriptive Notes",
    "",
    "## Scope",
    "",
    "These notes follow the VDS order: source quality, analysis-ready tables, descriptive theme summaries, reconciliation, and scenario preparation. They are not emissions results.",
    "",
    "## Satisfaction And NPS",
    "",
    "- Counted: satisfaction labels and NPS categories from the respondent-level survey table.",
    "- Denominator: all survey responses.",
    paste0("- Key descriptive pattern: ", satisfaction_positive, "% are quite or very satisfied; ", nps_promoter, "% are NPS promoters."),
    "- Caveat: satisfaction is useful for experience context, not for route-efficiency or emissions claims.",
    "- Scenario readiness: descriptive only.",
    "",
    "## Transport To Pickup Point",
    "",
    "- Counted: self-reported checkbox modes for travel to and from the pickup point, plus travel time and trip type.",
    "- Denominator: all survey responses for mode shares; checkbox percentages can sum above 100.",
    paste0("- Key descriptive pattern: ", walk, "% report walking to pickup and ", any_car, "% report any car use to pickup."),
    paste0("- Combined-trip share is ", combined_trip, "%, which matters before assigning customer travel to CCNY."),
    "- Caveat: survey mode is respondent self-report; driver observations are aggregated order observations.",
    "- Scenario readiness: candidate input after survey-driver reconciliation.",
    "",
    "## Counterfactual Choice",
    "",
    "- Counted: checked responses to what customers say they would have done if CCNY was unavailable.",
    "- Denominator: all survey responses; multiple options were allowed.",
    paste0("- Key descriptive pattern: largest checked option is ", top_counterfactual$counterfactual_option, " at ", top_counterfactual$pct, "%."),
    "- Caveat: stated counterfactual choices are not observed behavior and do not sum to 100.",
    "- Scenario readiness: candidate input requiring explicit allocation assumptions.",
    "",
    "## Communication And Environmental Belief",
    "",
    "- Counted: recall of CCNY/environmental messages, belief about emissions/traffic, and trust/clarity of environmental message.",
    "- Denominator: all survey responses.",
    "- Key descriptive pattern: use the theme distribution table for the detailed distribution before interpreting message effects.",
    "- Caveat: recall and belief are descriptive; they do not establish that messaging caused behavior.",
    "- Scenario readiness: descriptive context only.",
    "",
    "## Demographics And Car Access",
    "",
    "- Counted: age group, gender, car access, and car-access-by-pickup-mode cross-tab.",
    "- Denominator: all survey responses or subgroup denominator in the cross-tab.",
    "- Key descriptive pattern: car access should be used as context for mode choice, not as a causal explanation.",
    "- Caveat: subgroup sizes can be small.",
    "- Scenario readiness: sensitivity/context input only.",
    "",
    "## Survey And Driver Reconciliation",
    "",
    "- Counted: survey pickup-mode shares against driver-observed pickup-mode order shares.",
    "- Denominator: survey respondents versus observed orders.",
    paste0("- Rows needing review before scenario use: ", nrow(driver_review), "."),
    "- Caveat: do not force these sources into one estimate without documenting denominator and grain differences.",
    "- Scenario readiness: use the scenario input table as a candidate assumption table, not an emissions result.",
    "",
    "## Customer-Travel Scenario Inputs",
    "",
    paste0("- Candidate scenario rows prepared: ", nrow(customer_travel_scenario_inputs), "."),
    "- These rows define base values and simple sensitivity ranges where survey and driver observations overlap.",
    "- All rows are marked `ready_for_emissions_claim = FALSE` until assumptions are reviewed."
  )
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
                                                      survey_pickup_radius_support_summary,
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
  radius_within_1km <- radius_support_pct(survey_pickup_radius_support_summary, "within_1km")
  radius_between_1_and_3km <- radius_support_pct(survey_pickup_radius_support_summary, "between_1_and_3km")
  radius_above_3km <- radius_support_pct(survey_pickup_radius_support_summary, "above_3km")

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
    paste0("- Survey time-plus-mode support estimates, after city-circuity adjustment to straight-line equivalent distance, ", radius_within_1km, "% within 1 km, ", radius_between_1_and_3km, "% between 1 and 3 km, and ", radius_above_3km, "% above 3 km among respondents with an answered travel-time bin."),
    paste0("- Pickup points are close to public transport in the context file: median closest PT distance is ", pt_median, " meters."),
    paste0("- Driver observations cover ", driver_orders, " observed orders and record ", driver_walked, "% walking, ", driver_cycled, "% cycling, and ", driver_car, "% car."),
    "",
    "## Output Tables",
    "",
    "- `survey_response_overview.csv`",
    "- `survey_single_choice_distributions.csv`",
    "- `survey_checkbox_distributions.csv`",
    "- `survey_pickup_time_mode_radius_support.csv`",
    "- `survey_pickup_radius_support_summary.csv`",
    "- `survey_pickup_time_mode_radius_support_unadjusted.png`",
    "- `survey_pickup_radius_support_adjustment_comparison.png`",
    "- `pickup_context_summary.csv`",
    "- `pickup_context_sites.csv`",
    "- `driver_observation_summary.csv`",
    "- `driver_observation_location_summary.csv`",
    "",
    "## Caveats",
    "",
    paste0("- Survey percentages are descriptive and use the ", responses, " central-seven survey rows as the denominator for checkbox questions."),
    "- The survey contains reported travel time to the pickup point, not direct distance in kilometers; mode-plus-time radius support uses assumed effective speeds and first-pass city-circuity factors to classify broad 1 km and 3 km straight-line-equivalent support categories.",
    "- The radius-support categories are exploratory evidence for treating 1 km as conservative/local and 3 km as extended-access sensitivity; they are not exact customer distances, not observed address distances, and not walking-network catchments.",
    "- Broad travel-time bins can cross the 1 km or 3 km threshold, so boundary-sensitive classifications should be interpreted cautiously.",
    "- Driver-observation percentages use the aggregated order count as denominator and should be treated as observed pickup behavior, not a complete survey substitute.",
    "- The linkage workbook identifies each respondent's pickup point for central-seven eligibility, but home coordinates and driver-observation records remain unlinked."
  )
}

radius_support_pct <- function(summary, category) {
  value <- summary$pct_of_answered[summary$radius_support_category == category]
  if (length(value) == 0 || is.na(value[[1]])) {
    return(0)
  }
  value[[1]]
}

build_survey_pickup_time_mode_radius_support_figure <- function(radius_support, figures_dir) {
  path <- file.path(figures_dir, "survey_pickup_time_mode_radius_support.png")
  plot_data <- radius_support |>
    dplyr::filter(radius_support_category != "missing_or_ambiguous") |>
    dplyr::group_by(mode_group, radius_support_category) |>
    dplyr::summarise(n = sum(n), .groups = "drop") |>
    dplyr::mutate(
      mode_group = factor(
        mode_group,
        levels = c("walk", "bicycle_or_micromobility", "public_transport", "car", "missing_or_ambiguous"),
        labels = c("Walk", "Bicycle/micromobility", "Public transport", "Car", "Missing/ambiguous")
      ),
      radius_support_category = factor(
        radius_support_category,
        levels = c("within_1km", "between_1_and_3km", "above_3km"),
        labels = c("Within 1 km", "1-3 km", "Above 3 km")
      )
    )

  ggplot2::ggplot(plot_data, ggplot2::aes(x = mode_group, y = n, fill = radius_support_category)) +
    ggplot2::geom_col(width = 0.72) +
    ggplot2::coord_flip() +
    ggplot2::scale_fill_manual(values = c("Within 1 km" = "#4f7f54", "1-3 km" = "#d08b35", "Above 3 km" = "#8f4f2f")) +
    ggplot2::labs(
      x = NULL,
      y = "Survey respondents",
      fill = "Catchment radius category",
      title = "Survey time-plus-mode radius support, straight-line equivalent",
      subtitle = "Same mode-by-radius chart; time-plus-mode path estimates are divided by mode-specific city-circuity factors."
    ) +
    ggplot2::theme_minimal(base_size = 11) +
    ggplot2::theme(legend.position = "bottom")
  ggplot2::ggsave(path, width = 8, height = 4.8, dpi = 160)

  path
}

build_survey_pickup_time_mode_radius_support_unadjusted_figure <- function(radius_support, figures_dir) {
  path <- file.path(figures_dir, "survey_pickup_time_mode_radius_support_unadjusted.png")
  plot_data <- radius_support |>
    dplyr::filter(unadjusted_path_radius_category != "missing_or_ambiguous") |>
    dplyr::group_by(mode_group, unadjusted_path_radius_category) |>
    dplyr::summarise(n = sum(n), .groups = "drop") |>
    dplyr::mutate(
      mode_group = factor(
        mode_group,
        levels = c("walk", "bicycle_or_micromobility", "public_transport", "car", "missing_or_ambiguous"),
        labels = c("Walk", "Bicycle/micromobility", "Public transport", "Car", "Missing/ambiguous")
      ),
      radius_support_category = factor(
        unadjusted_path_radius_category,
        levels = c("within_1km", "between_1_and_3km", "above_3km"),
        labels = c("Within 1 km", "1-3 km", "Above 3 km")
      )
    )

  ggplot2::ggplot(plot_data, ggplot2::aes(x = mode_group, y = n, fill = radius_support_category)) +
    ggplot2::geom_col(width = 0.72) +
    ggplot2::coord_flip() +
    ggplot2::scale_fill_manual(values = c("Within 1 km" = "#4f7f54", "1-3 km" = "#d08b35", "Above 3 km" = "#8f4f2f")) +
    ggplot2::labs(
      x = NULL,
      y = "Survey respondents",
      fill = "Catchment radius category",
      title = "Survey time-plus-mode radius support, path distance proxy",
      subtitle = "Same mode-by-radius chart before city-circuity adjustment; categories use time midpoint times mode speed."
    ) +
    ggplot2::theme_minimal(base_size = 11) +
    ggplot2::theme(legend.position = "bottom")
  ggplot2::ggsave(path, width = 8, height = 4.8, dpi = 160)

  path
}

build_survey_pickup_radius_support_adjustment_figure <- function(radius_support_data, figures_dir) {
  path <- file.path(figures_dir, "survey_pickup_radius_support_adjustment_comparison.png")
  answered <- radius_support_data |>
    dplyr::filter(answered_travel_time)
  denominator <- nrow(answered)

  category_levels <- survey_pickup_radius_support_levels()
  category_labels <- c("Within 1 km", "1-3 km", "Above 3 km", "Missing/ambiguous")

  build_counts <- function(column, distance_basis) {
    counts <- as.data.frame(table(factor(answered[[column]], levels = category_levels)), stringsAsFactors = FALSE)
    names(counts) <- c("radius_support_category", "n")
    counts$distance_basis <- distance_basis
    counts$pct_of_answered <- if (denominator > 0) round(100 * counts$n / denominator, 1) else NA_real_
    counts
  }

  plot_data <- dplyr::bind_rows(
    build_counts("unadjusted_path_radius_category", "Path distance proxy"),
    build_counts("straight_line_equivalent_radius_category", "Straight-line equivalent")
  ) |>
    dplyr::mutate(
      radius_support_category = factor(radius_support_category, levels = category_levels, labels = category_labels),
      distance_basis = factor(distance_basis, levels = c("Path distance proxy", "Straight-line equivalent"))
    )

  dodge <- ggplot2::position_dodge(width = 0.72)
  ggplot2::ggplot(plot_data, ggplot2::aes(x = radius_support_category, y = pct_of_answered, fill = distance_basis)) +
    ggplot2::geom_col(position = dodge, width = 0.64) +
    ggplot2::geom_text(
      ggplot2::aes(label = paste0(pct_of_answered, "%")),
      position = dodge,
      vjust = -0.35,
      size = 3.1
    ) +
    ggplot2::scale_fill_manual(values = c("Path distance proxy" = "#8f4f2f", "Straight-line equivalent" = "#4f7f54")) +
    ggplot2::scale_y_continuous(expand = ggplot2::expansion(mult = c(0, 0.12))) +
    ggplot2::labs(
      x = NULL,
      y = "Percent of answered travel-time respondents",
      fill = NULL,
      title = "City-circuity adjustment shifts survey radius support",
      subtitle = "Straight-line-equivalent categories are more comparable to 1 km and 3 km circular catchments."
    ) +
    ggplot2::theme_minimal(base_size = 11) +
    ggplot2::theme(legend.position = "bottom")
  ggplot2::ggsave(path, width = 8.5, height = 4.8, dpi = 160)

  path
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
    "---",
    "output:",
    "  pdf_document: default",
    "  html_document: default",
    "---",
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

survey_numeric_value <- function(x) {
  suppressWarnings(as.numeric(x))
}

survey_label_value <- function(x) {
  labels <- attr(x, "labels")
  values <- survey_numeric_value(x)
  if (is.null(labels)) {
    out <- as.character(x)
    out[out == ""] <- NA_character_
    return(out)
  }

  lookup <- names(labels)
  names(lookup) <- as.character(as.numeric(labels))
  out <- unname(lookup[as.character(values)])
  out[is.na(out) & !is.na(values)] <- as.character(values[is.na(out) & !is.na(values)])
  out
}

survey_checkbox_flag <- function(x) {
  out <- as.integer(survey_numeric_value(x) == 1)
  out[is.na(out)] <- 0L
  out
}

any_survey_checkbox <- function(survey, columns) {
  existing <- columns[columns %in% names(survey)]
  if (length(existing) == 0) {
    return(rep(0L, nrow(survey)))
  }
  flags <- as.data.frame(lapply(existing, function(column) survey_checkbox_flag(survey[[column]])))
  as.integer(rowSums(flags, na.rm = TRUE) > 0)
}

classify_nps_score <- function(score) {
  dplyr::case_when(
    is.na(score) ~ NA_character_,
    score >= 9 ~ "promoter",
    score >= 7 ~ "passive",
    score >= 0 ~ "detractor",
    TRUE ~ NA_character_
  )
}

survey_readable_measure_name <- function(x) {
  out <- gsub("_", " ", x)
  out <- gsub("^pickup ", "pickup ", out)
  out <- gsub("^return ", "return ", out)
  out
}

survey_flag_pct <- function(themes, column) {
  n <- sum(themes[[column]] == 1, na.rm = TRUE)
  list(n = n, pct = round(100 * n / nrow(themes), 1))
}

survey_any_flag_pct <- function(themes, columns) {
  flags <- as.data.frame(lapply(columns, function(column) themes[[column]] == 1))
  n <- sum(rowSums(flags, na.rm = TRUE) > 0, na.rm = TRUE)
  list(n = n, pct = round(100 * n / nrow(themes), 1))
}

label_share <- function(values, target, denominator_filter = rep(TRUE, length(values))) {
  denominator_filter[is.na(denominator_filter)] <- FALSE
  values <- values[denominator_filter]
  denominator <- length(values)
  n <- sum(values == target, na.rm = TRUE)
  list(
    n = n,
    denominator = denominator,
    pct = if (denominator > 0) round(100 * n / denominator, 1) else NA_real_
  )
}

label_pattern_share <- function(values, pattern, denominator_filter = rep(TRUE, length(values))) {
  denominator_filter[is.na(denominator_filter)] <- FALSE
  values <- values[denominator_filter]
  denominator <- length(values)
  n <- sum(grepl(pattern, values), na.rm = TRUE)
  list(
    n = n,
    denominator = denominator,
    pct = if (denominator > 0) round(100 * n / denominator, 1) else NA_real_
  )
}

driver_metric_count <- function(driver_summary, metric) {
  value <- driver_summary$observed_count[driver_summary$metric == metric]
  if (length(value) == 0) {
    return(NA_real_)
  }
  value[[1]]
}

driver_metric_pct <- function(driver_summary, metric) {
  value <- driver_summary$pct_of_orders[driver_summary$metric == metric]
  if (length(value) == 0) {
    return(NA_real_)
  }
  value[[1]]
}

driver_total_orders <- function(driver_summary) {
  value <- driver_summary$total_orders[driver_summary$metric == "orders"]
  if (length(value) == 0) {
    return(NA_real_)
  }
  value[[1]]
}

distribution_pct <- function(distribution, measure, response) {
  value <- distribution$pct[distribution$measure == measure & distribution$response == response]
  if (length(value) == 0) {
    return(NA_real_)
  }
  value[[1]]
}

measure_pct <- function(distribution, measure, response) {
  distribution_pct(distribution, measure, response)
}

sum_distribution_pct <- function(distribution, measure, responses) {
  values <- distribution$pct[distribution$measure == measure & distribution$response %in% responses]
  round(sum(values, na.rm = TRUE), 1)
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

customer_current_footprint_scenario_spec <- function() {
  data.frame(
    scenario_id = c(
      "primary",
      "speed_15_kmh",
      "speed_25_kmh",
      "literal_21_30_label",
      "extra_over_10_as_10_min",
      "extra_over_10_as_30_min",
      "mixed_mode_car_share_0pct",
      "mixed_mode_car_share_100pct",
      "unknown_trip_as_combined_zero",
      "unknown_trip_as_dedicated"
    ),
    scenario_role = c("primary", rep("one_factor_sensitivity", 9)),
    car_speed_kmh = c(20, 15, 25, 20, 20, 20, 20, 20, 20, 20),
    time_code4_analytic_label = c(
      rep("21-40 minutes (source-owner-approved analytic correction)", 3),
      "21-30 minutes (literal SPSS-label sensitivity)",
      rep("21-40 minutes (source-owner-approved analytic correction)", 6)
    ),
    time_code4_midpoint_min = c(30.5, 30.5, 30.5, 25.5, 30.5, 30.5, 30.5, 30.5, 30.5, 30.5),
    combined_less_than_10_midpoint_min = rep(5, 10),
    combined_more_than_10_assumed_min = c(15, 15, 15, 15, 10, 30, 15, 15, 15, 15),
    mixed_mode_car_time_share = c(0.5, 0.5, 0.5, 0.5, 0.5, 0.5, 0, 1, 0.5, 0.5),
    unknown_trip_treatment = c(rep("exclude", 8), "combined_zero", "dedicated"),
    stringsAsFactors = FALSE
  )
}

customer_current_footprint_checkbox_count <- function(survey, columns) {
  existing <- columns[columns %in% names(survey)]
  if (length(existing) == 0) {
    return(rep(0L, nrow(survey)))
  }
  flags <- as.data.frame(lapply(existing, function(column) survey_checkbox_flag(survey[[column]])))
  rowSums(flags, na.rm = TRUE)
}

customer_current_footprint_time_midpoint <- function(travel_time_code,
                                                       code4_midpoint_min) {
  out <- rep(NA_real_, length(travel_time_code))
  out[travel_time_code == 1] <- 2.5
  out[travel_time_code == 2] <- 8
  out[travel_time_code == 3] <- 15.5
  out[travel_time_code == 4] <- code4_midpoint_min
  out[travel_time_code == 5] <- 50.5
  out[travel_time_code == 7] <- 75
  out
}

build_customer_current_footprint_components <- function(survey,
                                                         scenario) {
  required_columns <- c(
    paste0("var101O", 322:335),
    paste0("var100O", 306:319),
    "var86",
    "var88",
    "var109"
  )
  missing_columns <- setdiff(required_columns, names(survey))
  if (length(missing_columns) > 0) {
    stop(
      paste("Current-footprint survey inputs are missing:", paste(missing_columns, collapse = ", ")),
      call. = FALSE
    )
  }
  if (nrow(scenario) != 1) {
    stop("Current-footprint component calculation requires one scenario row.", call. = FALSE)
  }

  outward_mode_columns <- paste0("var101O", 322:335)
  return_mode_columns <- paste0("var100O", 306:319)
  outward_car_columns <- c("var101O322", "var101O323")
  return_car_columns <- c("var100O306", "var100O307")
  outward_noncar_columns <- paste0("var101O", 324:335)
  return_noncar_columns <- paste0("var100O", 308:319)

  outward_mode_answered <- customer_current_footprint_checkbox_count(
    survey,
    outward_mode_columns
  ) > 0
  return_mode_answered <- customer_current_footprint_checkbox_count(
    survey,
    return_mode_columns
  ) > 0
  mode_eligible <- outward_mode_answered & return_mode_answered
  outward_car <- customer_current_footprint_checkbox_count(survey, outward_car_columns) > 0
  return_car <- customer_current_footprint_checkbox_count(survey, return_car_columns) > 0
  car_legs <- as.integer(outward_car) + as.integer(return_car)
  any_car <- car_legs > 0
  any_noncar <- customer_current_footprint_checkbox_count(
    survey,
    c(outward_noncar_columns, return_noncar_columns)
  ) > 0
  mixed_car_noncar <- any_car & any_noncar

  trip_type_code <- survey_numeric_value(survey$var86)
  extra_time_code <- survey_numeric_value(survey$var88)
  travel_time_code <- survey_numeric_value(survey$var109)
  one_way_time_midpoint_min <- customer_current_footprint_time_midpoint(
    travel_time_code,
    scenario$time_code4_midpoint_min[[1]]
  )

  dedicated_trip <- any_car & trip_type_code == 1
  combined_trip <- any_car & trip_type_code == 2
  unknown_trip <- any_car & (is.na(trip_type_code) | trip_type_code == 0)
  marginal_car_km <- rep(NA_real_, nrow(survey))
  marginal_car_km[mode_eligible & !any_car] <- 0

  dedicated_distance <- one_way_time_midpoint_min *
    scenario$car_speed_kmh[[1]] / 60 * car_legs
  marginal_car_km[mode_eligible & dedicated_trip] <- dedicated_distance[
    mode_eligible & dedicated_trip
  ]

  combined_extra_min <- rep(NA_real_, nrow(survey))
  combined_extra_min[extra_time_code == 1] <- 0
  combined_extra_min[extra_time_code == 2] <- scenario$combined_less_than_10_midpoint_min[[1]]
  combined_extra_min[extra_time_code == 3] <- scenario$combined_more_than_10_assumed_min[[1]]
  combined_car_share <- ifelse(
    mixed_car_noncar,
    scenario$mixed_mode_car_time_share[[1]],
    1
  )
  combined_distance <- combined_extra_min *
    scenario$car_speed_kmh[[1]] / 60 * combined_car_share
  marginal_car_km[mode_eligible & combined_trip] <- combined_distance[
    mode_eligible & combined_trip
  ]

  if (scenario$unknown_trip_treatment[[1]] == "dedicated") {
    marginal_car_km[mode_eligible & unknown_trip] <- dedicated_distance[
      mode_eligible & unknown_trip
    ]
  } else if (scenario$unknown_trip_treatment[[1]] == "combined_zero") {
    marginal_car_km[mode_eligible & unknown_trip] <- 0
  } else if (scenario$unknown_trip_treatment[[1]] != "exclude") {
    stop("Unknown current-footprint missing-trip treatment.", call. = FALSE)
  }

  data.frame(
    mode_eligible = mode_eligible,
    outward_car = outward_car,
    return_car = return_car,
    car_legs = car_legs,
    any_car = any_car,
    mixed_car_noncar = mixed_car_noncar,
    dedicated_trip = dedicated_trip,
    combined_trip = combined_trip,
    unknown_trip = unknown_trip,
    travel_time_code = travel_time_code,
    one_way_time_midpoint_min = one_way_time_midpoint_min,
    combined_extra_time_code = extra_time_code,
    marginal_customer_car_km = marginal_car_km,
    analysis_eligible = mode_eligible & !is.na(marginal_car_km),
    stringsAsFactors = FALSE
  )
}

build_customer_current_footprint_survey_scenarios <- function(
    survey,
    scenario_spec = customer_current_footprint_scenario_spec()) {
  rows <- lapply(seq_len(nrow(scenario_spec)), function(index) {
    scenario <- scenario_spec[index, , drop = FALSE]
    components <- build_customer_current_footprint_components(survey, scenario)
    eligible <- components$analysis_eligible
    mode_eligible <- components$mode_eligible
    any_car <- components$any_car & mode_eligible
    total_km <- sum(components$marginal_customer_car_km[eligible], na.rm = TRUE)
    denominator <- sum(eligible)
    car_distance_eligible <- eligible & components$any_car

    data.frame(
      scenario,
      n_survey_records = nrow(survey),
      n_mode_eligible = sum(mode_eligible),
      n_analysis_eligible = denominator,
      n_any_car = sum(any_car),
      n_car_both_legs = sum(any_car & components$car_legs == 2),
      n_car_one_leg = sum(any_car & components$car_legs == 1),
      n_dedicated_car = sum(any_car & components$dedicated_trip),
      n_combined_car = sum(any_car & components$combined_trip),
      n_unknown_trip_car = sum(any_car & components$unknown_trip),
      n_combined_car_no_extra_time = sum(
        any_car & components$combined_trip & components$combined_extra_time_code == 1,
        na.rm = TRUE
      ),
      n_combined_car_less_than_10_extra_min = sum(
        any_car & components$combined_trip & components$combined_extra_time_code == 2,
        na.rm = TRUE
      ),
      n_combined_car_more_than_10_extra_min = sum(
        any_car & components$combined_trip & components$combined_extra_time_code == 3,
        na.rm = TRUE
      ),
      n_mixed_mode_combined_car = sum(
        any_car & components$combined_trip & components$mixed_car_noncar
      ),
      n_car_with_corrected_21_40_time_code = sum(any_car & components$travel_time_code == 4),
      survey_any_car_share_pct = round(100 * sum(any_car) / sum(mode_eligible), 3),
      total_marginal_customer_car_km_in_survey = round(total_km, 6),
      marginal_customer_car_km_per_order = round(total_km / denominator, 6),
      mean_marginal_car_km_among_included_car_users = round(
        mean(components$marginal_customer_car_km[car_distance_eligible]),
        6
      ),
      survey_order_unit_rule = "one eligible survey pickup response represents one CCNY order-equivalent",
      source_population = "Central-seven CCNY customer survey respondents; pickup-point-linked for eligibility only and not linked to driver/register rows",
      interpretation_status = "exploratory_current_footprint_scenario_not_causal_or_claim_ready",
      stringsAsFactors = FALSE
    )
  })

  dplyr::bind_rows(rows)
}

build_customer_current_footprint_assumption_audit <- function() {
  data.frame(
    assumption_id = c(
      "survey_population",
      "order_equivalent_unit",
      "travel_time_direction",
      "travel_time_code4_correction",
      "dedicated_trip_distance",
      "combined_no_extra_time",
      "combined_less_than_10",
      "combined_more_than_10",
      "mixed_mode_combined_trip",
      "unknown_trip_type",
      "urban_car_speed",
      "survey_driver_source_separation",
      "level3_integration"
    ),
    primary_rule = c(
      "Use only the 122 verified central-seven survey records, then require answered outward and return mode groups and report the eligible denominator.",
      "Treat one eligible survey pickup response as one CCNY order-equivalent for scaling.",
      "Interpret var109 as one-way travel time to the pickup point; use it for dedicated trips only.",
      "Interpret SPSS code 4 as 21-40 minutes with midpoint 30.5 minutes, preserving the raw code and source label.",
      "Multiply one-way midpoint time by 20 km/h and by the observed number of car legs.",
      "Assign zero marginal car km when var88 reports no additional travel time.",
      "Use a 5-minute midpoint for less than 10 minutes of additional combined-trip time.",
      "Use 15 minutes for the open-ended more-than-10-minute combined-trip response.",
      "Allocate 50% of combined-trip additional time to car when car was used on one leg with another mode.",
      "Exclude car users who cannot classify the trip as dedicated or combined from the primary denominator.",
      "Use 20 km/h effective urban car speed.",
      "Use the respondent-level survey estimate as primary; do not average survey and driver/register observations.",
      "Add survey-derived marginal customer car km/order to observed CCNY Level 3 route km/delivery only; leave P3 unchanged."
    ),
    sensitivity_rule = c(
      "No denominator sensitivity beyond the documented mode eligibility audit.",
      "Retain as an explicit scaling assumption; the verified workbook link is used for site eligibility, not to match survey responses to operational route rows.",
      "One-direction car cases count one leg; two-direction car cases count two legs.",
      "Repeat using the literal 21-30-minute label midpoint of 25.5 minutes.",
      "Speed sensitivities at 15 and 25 km/h.",
      "No positive-distance sensitivity is promoted to the primary result.",
      "Held fixed at 5 minutes.",
      "Repeat using 10 and 30 minutes.",
      "Repeat with 0% and 100% car attribution.",
      "Repeat treating the unknown trip as combined/no-extra and as dedicated.",
      "15 and 25 km/h one-factor sensitivities.",
      "Driver observations remain a separate future triangulation source after source-protocol review.",
      "Run separately for full Oslo/pilot and central 7 / 3 km; the central subset is site-verified, but it is not linked to individual operational routes or home origins."
    ),
    evidence_status = rep("approved_exploratory_assumption_not_claim_ready", 13),
    stringsAsFactors = FALSE
  )
}

build_customer_current_footprint_level3_comparison <- function(
    survey_scenarios,
    level3_reporting_summary) {
  expected_scopes <- c("full_oslo_pilot_l3", "central7_3km_l3")
  level3 <- level3_reporting_summary[
    level3_reporting_summary$model_scope_id %in% expected_scopes,
    ,
    drop = FALSE
  ]
  if (nrow(level3) != length(expected_scopes) ||
      !setequal(level3$model_scope_id, expected_scopes)) {
    stop("Current-footprint integration requires both canonical Level 3 reporting scopes.", call. = FALSE)
  }

  level3_keep <- level3[, c(
    "model_scope_id",
    "model_scope_label",
    "ccny_deliveries",
    "home_deliveries",
    "observed_ccny_km_per_delivery",
    "observed_home_km_per_delivery",
    "observed_ccny_home_ratio",
    "p3_adjusted_ccny_km_per_delivery",
    "p3_adjusted_home_km_per_delivery",
    "p3_ccny_home_ratio",
    "p3_robust_conf_low",
    "p3_robust_conf_high",
    "p3_robust_p_value"
  ), drop = FALSE]
  combined <- merge(level3_keep, survey_scenarios, by = NULL)
  combined$current_ccny_footprint_km_per_delivery <- round(
    combined$observed_ccny_km_per_delivery + combined$marginal_customer_car_km_per_order,
    6
  )
  combined$current_footprint_home_route_km_ratio <- round(
    combined$current_ccny_footprint_km_per_delivery /
      combined$observed_home_km_per_delivery,
    6
  )
  combined$customer_car_addition_pct_of_current_ccny_footprint <- round(
    100 * combined$marginal_customer_car_km_per_order /
      combined$current_ccny_footprint_km_per_delivery,
    3
  )
  combined$survey_to_operational_scope_rule <- ifelse(
    combined$model_scope_id == "central7_3km_l3",
    "central-seven survey average transferred to central 7 / 3 km; site eligibility verified but no individual route or home-origin match",
    "central-seven survey average transferred to full Oslo/pilot CCNY orders as a destination-geography-mismatched supporting scenario"
  )
  combined$operational_level3_baseline_modified <- FALSE
  combined$p3_modified_or_refit <- FALSE
  combined$comparison_status <- "exploratory_customer_add_on_to_observed_kpi_not_causal_or_claim_ready"

  combined |>
    dplyr::arrange(
      factor(model_scope_id, levels = expected_scopes),
      factor(scenario_role, levels = c("primary", "one_factor_sensitivity")),
      scenario_id
    )
}

build_customer_current_footprint_notes <- function(survey_scenarios,
                                                    level3_comparison) {
  primary_survey <- survey_scenarios[
    survey_scenarios$scenario_id == "primary",
    ,
    drop = FALSE
  ]
  primary_level3 <- level3_comparison[
    level3_comparison$scenario_id == "primary",
    ,
    drop = FALSE
  ]
  full <- primary_level3[primary_level3$model_scope_id == "full_oslo_pilot_l3", , drop = FALSE]
  central <- primary_level3[primary_level3$model_scope_id == "central7_3km_l3", , drop = FALSE]

  c(
    "# Customer Current-Footprint Vehicle-Km, Respondent-Level Survey Scenario",
    "",
    "## Purpose And Status",
    "",
    "This exploratory analysis estimates marginal customer car vehicle-km per CCNY order from respondent-level survey answers, then adds that amount to the observed Level 3 CCNY route-km KPI. It is not an emissions estimate, a causal effect, or a final net-impact claim.",
    "",
    "## Survey Denominators",
    "",
    paste0("- Survey records: ", primary_survey$n_survey_records, "."),
    paste0("- Records with both outward and return mode groups answered: ", primary_survey$n_mode_eligible, "."),
    paste0("- Primary analysis denominator after applying the unknown-trip-type rule: ", primary_survey$n_analysis_eligible, "; excluded mode-eligible car users with unknown trip type: ", primary_survey$n_unknown_trip_car, "."),
    paste0("- Any car on either leg: ", primary_survey$n_any_car, "; both car legs: ", primary_survey$n_car_both_legs, "; one car leg: ", primary_survey$n_car_one_leg, "."),
    paste0("- Dedicated car trips: ", primary_survey$n_dedicated_car, "; combined car trips: ", primary_survey$n_combined_car, "; unknown trip type: ", primary_survey$n_unknown_trip_car, "."),
    "",
    "## Primary Rules",
    "",
    "- One eligible survey pickup response is treated as one CCNY order-equivalent. The linkage workbook verifies pickup-point eligibility and OrderId, but the scaling calculation is not an individual-level merge to operational route records.",
    "- SPSS travel-time code 4 is analytically interpreted as 21-40 minutes with a 30.5-minute midpoint. The original raw code and source label remain unchanged; the literal 21-30 interpretation is retained as a sensitivity.",
    "- The travel-time question is treated as one-way time to the pickup point. Dedicated trips count the observed number of car legs.",
    "- Effective urban car speed is 20 km/h, with 15 and 25 km/h sensitivities.",
    "- Combined trips use reported additional time: no extra = 0; less than 10 minutes = 5-minute midpoint; more than 10 minutes = 15 minutes with 10/30-minute sensitivities.",
    "- Mixed car/non-car combined trips allocate 50% of additional time to car, with 0%/100% sensitivities.",
    "- The survey is the primary respondent-level source. Driver/register rows remain separate and are not averaged into this estimate.",
    "",
    "## Formula",
    "",
    "- Dedicated trip: `one_way_time_midpoint_hours * car_speed_kmh * observed_car_legs`.",
    "- Combined trip: `additional_time_hours * car_speed_kmh * car_time_share`.",
    "- Survey marginal customer car km/order: `sum(respondent_marginal_car_km) / eligible_survey_order_equivalents`.",
    "- Current CCNY footprint: `observed_level3_ccny_route_km_per_delivery + survey_marginal_customer_car_km_per_order`.",
    "",
    "## Primary Current-Footprint Scenario",
    "",
    paste0("- Survey-derived marginal customer car travel: ", primary_survey$marginal_customer_car_km_per_order, " km per CCNY order-equivalent."),
    paste0("- Full Oslo/pilot Level 3: route-only ", round(full$observed_ccny_km_per_delivery, 3), " plus customer ", round(full$marginal_customer_car_km_per_order, 3), " = ", round(full$current_ccny_footprint_km_per_delivery, 3), " km per delivery; home route-only reference ", round(full$observed_home_km_per_delivery, 3), "."),
    paste0("- Central 7 / 3 km Level 3: route-only ", round(central$observed_ccny_km_per_delivery, 3), " plus customer ", round(central$marginal_customer_car_km_per_order, 3), " = ", round(central$current_ccny_footprint_km_per_delivery, 3), " km per delivery; home route-only reference ", round(central$observed_home_km_per_delivery, 3), "."),
    "- The central result uses only respondents verified at the seven central pickup points. It remains a scenario because customer home origins and individual operational routes are not matched.",
    "",
    "## Level 3 Guardrail",
    "",
    "The canonical observed Level 3 route-only KPIs and P3 results are copied unchanged for context. The customer add-on is applied only to the observed CCNY KPI. P3 is not refit, modified, or reinterpreted.",
    "",
    "## Scope Boundary",
    "",
    "This output addresses the current CCNY footprint only. The without-CCNY counterfactual remains a separate exploratory analysis and is not recalculated here. The older 1/3/6 km first-pass customer-distance scenario remains historical sensitivity context."
  )
}

run_customer_current_footprint_level3 <- function(
    survey,
    level3_reporting_summary,
    config = codezero_config()) {
  exploratory_dir <- file.path(
    codezero_output_stage_dir(config, "exploratory_analysis"),
    "customer_behavior",
    "current_footprint_v2"
  )
  sensitivity_dir <- file.path(
    codezero_output_stage_dir(config, "sensitivity_validation"),
    "customer_behavior",
    "current_footprint_v2"
  )
  tables_dir <- file.path(exploratory_dir, "tables")
  audit_dir <- file.path(exploratory_dir, "audit")
  docs_dir <- file.path(exploratory_dir, "docs")
  sensitivity_tables_dir <- file.path(sensitivity_dir, "tables")
  for (directory in c(tables_dir, audit_dir, docs_dir, sensitivity_tables_dir)) {
    dir.create(directory, recursive = TRUE, showWarnings = FALSE)
  }

  scenarios <- build_customer_current_footprint_survey_scenarios(survey)
  assumptions <- build_customer_current_footprint_assumption_audit()
  comparison <- build_customer_current_footprint_level3_comparison(
    scenarios,
    level3_reporting_summary
  )
  notes <- build_customer_current_footprint_notes(scenarios, comparison)

  write.csv(
    scenarios,
    file.path(tables_dir, "customer_current_footprint_survey_scenarios.csv"),
    row.names = FALSE
  )
  write.csv(
    comparison,
    file.path(tables_dir, "customer_current_footprint_level3_comparison.csv"),
    row.names = FALSE
  )
  write.csv(
    assumptions,
    file.path(audit_dir, "customer_current_footprint_assumption_audit.csv"),
    row.names = FALSE
  )
  write.csv(
    comparison[comparison$scenario_role == "one_factor_sensitivity", , drop = FALSE],
    file.path(sensitivity_tables_dir, "customer_current_footprint_level3_sensitivity.csv"),
    row.names = FALSE
  )
  writeLines(
    notes,
    file.path(docs_dir, "customer_current_footprint_level3_notes.md")
  )

  list(
    claim_family = "customer_behavior_current_footprint",
    hypothesis_id = "H-B3_trip_chaining_marginal_customer_travel",
    survey_scenarios = scenarios,
    assumption_audit = assumptions,
    level3_comparison = comparison,
    notes = notes,
    output_dir = exploratory_dir,
    sensitivity_output_dir = sensitivity_dir
  )
}

counterfactual_v2_store_route_lookup <- function() {
  billingstad <- pickup_point_ikea_billingstad_routed_distance_lookup()
  billingstad$store_id <- "billingstad"
  billingstad$route_retrieved_at <- "2026-06-15"

  furuset <- data.frame(
    site_id = 1:10,
    routed_roundtrip_km = c(
      36.790,
      17.165,
      30.106,
      28.099,
      33.931,
      17.643,
      18.511,
      16.814,
      22.494,
      21.395
    ),
    routed_duration_min = c(
      57.446667,
      33.080000,
      47.676667,
      52.180000,
      62.958333,
      33.421667,
      34.566667,
      30.598333,
      43.711667,
      40.948333
    ),
    route_status = "ok",
    store_id = "furuset",
    route_retrieved_at = "2026-08-27",
    stringsAsFactors = FALSE
  )

  dplyr::bind_rows(billingstad, furuset) |>
    dplyr::arrange(site_id, store_id)
}

read_counterfactual_v2_store_coordinates <- function(config = codezero_config()) {
  path <- file.path(config$root, "data", "metadata", "ccny_geocoding_manual_overrides.csv")
  overrides <- read.csv(path, check.names = FALSE)
  store_addresses <- data.frame(
    store_id = c("billingstad", "furuset"),
    store_name = c("IKEA Billingstad", "IKEA Furuset"),
    store_address = c(
      "Nesbruveien 40 1396 Billingstad, Norway",
      "Strømsveien 303 Box 100 1081 Oslo, Norway"
    ),
    stringsAsFactors = FALSE
  )
  stores <- store_addresses |>
    dplyr::left_join(
      overrides |>
        dplyr::select(
          store_address = address,
          store_longitude = manual_longitude,
          store_latitude = manual_latitude,
          coordinate_source = manual_coordinate_source,
          coordinate_note = manual_override_reason
        ),
      by = "store_address"
    )
  if (nrow(stores) != 2 ||
      any(!is.finite(stores$store_longitude)) ||
      any(!is.finite(stores$store_latitude))) {
    stop("Counterfactual v2 requires verified Billingstad and Furuset coordinates.", call. = FALSE)
  }
  stores
}

build_counterfactual_v2_store_route_audit <- function(pickup_context,
                                                       config = codezero_config()) {
  origins <- pickup_context |>
    dplyr::mutate(
      pickup_point_name = trimws(name),
      pickup_latitude = vapply(coordinates, parse_pickup_latitude, numeric(1)),
      pickup_longitude = vapply(coordinates, parse_pickup_longitude, numeric(1))
    ) |>
    dplyr::select(
      site_id,
      pickup_point_name,
      pickup_coordinates_source_value = coordinates,
      pickup_latitude,
      pickup_longitude
    )
  if (nrow(origins) != 10 || anyDuplicated(origins$site_id)) {
    stop("Counterfactual v2 requires the ten unique Oslo CCNY pickup-point proxies.", call. = FALSE)
  }

  audit <- origins |>
    dplyr::left_join(counterfactual_v2_store_route_lookup(), by = "site_id") |>
    dplyr::left_join(read_counterfactual_v2_store_coordinates(config), by = "store_id") |>
    dplyr::mutate(
      route_one_way_arithmetic_km = routed_roundtrip_km / 2,
      distance_method = "openrouteservice_driving_car_routed_roundtrip",
      distance_provider = "openrouteservice",
      route_profile = "driving-car",
      origin_proxy_rule = "CCNY pickup point used as customer-origin proxy; respondents are linked to pickup points for eligibility, but the approved store-distance scenario remains an unweighted site proxy and no home coordinates are used.",
      store_scope_rule = "Source owner confirmed Billingstad and Furuset as plausible store alternatives for Oslo respondents.",
      personal_location_data_used = FALSE,
      ready_for_emissions_claim = FALSE,
      interpretation_status = "exploratory_public_location_routing_audit_not_observed_customer_travel"
    ) |>
    dplyr::arrange(site_id, store_id)

  if (nrow(audit) != 20 ||
      any(audit$route_status != "ok") ||
      any(!is.finite(audit$routed_roundtrip_km))) {
    stop("Counterfactual v2 store routing audit is incomplete.", call. = FALSE)
  }
  audit
}

counterfactual_v2_store_choice_spec <- function() {
  data.frame(
    store_choice_scenario = c("primary_50_50", "all_billingstad", "all_furuset"),
    billingstad_choice_share_pct = c(50, 100, 0),
    furuset_choice_share_pct = c(50, 0, 100),
    scenario_role = c("primary", "one_factor_sensitivity", "one_factor_sensitivity"),
    assumption_source = c(
      "source_owner_approved_provisional_equal_store_split",
      "store_choice_sensitivity_bound",
      "store_choice_sensitivity_bound"
    ),
    stringsAsFactors = FALSE
  )
}

counterfactual_v2_central_pickup_point_names <- function() {
  c(
    "Bjølsen",
    "Frognerbadet parkering",
    "Grønland",
    "Grûnerløkka",
    "Torshov",
    "Majorstuen",
    "Stortorvet"
  )
}

build_counterfactual_v2_store_distance_summary <- function(store_route_audit) {
  store_spec <- counterfactual_v2_store_choice_spec()
  rows <- lapply(seq_len(nrow(store_spec)), function(index) {
    scenario <- store_spec[index, , drop = FALSE]
    site_values <- store_route_audit |>
      dplyr::mutate(
        store_choice_weight = dplyr::if_else(
          store_id == "billingstad",
          scenario$billingstad_choice_share_pct[[1]] / 100,
          scenario$furuset_choice_share_pct[[1]] / 100
        )
      ) |>
      dplyr::group_by(site_id, pickup_point_name) |>
      dplyr::summarise(
        store_choice_weighted_roundtrip_km = sum(routed_roundtrip_km * store_choice_weight),
        store_choice_weighted_duration_min = sum(routed_duration_min * store_choice_weight),
        .groups = "drop"
      )
    data.frame(
      scenario,
      pickup_point_count = nrow(site_values),
      mean_store_roundtrip_km = round(mean(site_values$store_choice_weighted_roundtrip_km), 6),
      minimum_site_store_roundtrip_km = round(min(site_values$store_choice_weighted_roundtrip_km), 6),
      maximum_site_store_roundtrip_km = round(max(site_values$store_choice_weighted_roundtrip_km), 6),
      mean_store_roundtrip_duration_min = round(mean(site_values$store_choice_weighted_duration_min), 6),
      pickup_point_aggregation_rule = "unweighted_mean_across_ten_pickup_point_origin_proxies",
      ready_for_emissions_claim = FALSE,
      stringsAsFactors = FALSE
    )
  })
  central_names <- counterfactual_v2_central_pickup_point_names()
  central_nearest <- store_route_audit |>
    dplyr::filter(pickup_point_name %in% central_names) |>
    dplyr::arrange(site_id, routed_roundtrip_km, store_id) |>
    dplyr::group_by(site_id, pickup_point_name) |>
    dplyr::slice_head(n = 1) |>
    dplyr::ungroup()
  if (nrow(central_nearest) != 7 ||
      !setequal(central_nearest$pickup_point_name, central_names)) {
    stop("Counterfactual v2 central-seven nearest-store routing is incomplete.", call. = FALSE)
  }
  central_row <- data.frame(
    store_choice_scenario = "central7_nearest_store",
    billingstad_choice_share_pct = NA_real_,
    furuset_choice_share_pct = NA_real_,
    scenario_role = "one_factor_sensitivity",
    assumption_source = "source_owner_approved_central7_each_site_nearest_store_lower_bound",
    pickup_point_count = nrow(central_nearest),
    mean_store_roundtrip_km = round(mean(central_nearest$routed_roundtrip_km), 6),
    minimum_site_store_roundtrip_km = round(min(central_nearest$routed_roundtrip_km), 6),
    maximum_site_store_roundtrip_km = round(max(central_nearest$routed_roundtrip_km), 6),
    mean_store_roundtrip_duration_min = round(mean(central_nearest$routed_duration_min), 6),
    pickup_point_aggregation_rule = "unweighted_mean_across_central_seven_after_assigning_each_site_to_nearest_approved_store",
    ready_for_emissions_claim = FALSE,
    stringsAsFactors = FALSE
  )
  dplyr::bind_rows(dplyr::bind_rows(rows), central_row)
}

build_counterfactual_v2_store_car_share_audit <- function(themes) {
  counterfactual_columns <- c(
    "counterfactual_ikea_store",
    "counterfactual_home_delivery",
    "counterfactual_post_or_parcel",
    "counterfactual_no_ikea_purchase",
    "counterfactual_other"
  )
  missing_columns <- setdiff(
    c(counterfactual_columns, "has_car_access", "pickup_used_any_car", "return_used_any_car"),
    names(themes)
  )
  if (length(missing_columns) > 0) {
    stop(
      paste("Counterfactual v2 store-car inputs are missing:", paste(missing_columns, collapse = ", ")),
      call. = FALSE
    )
  }
  checked_count <- rowSums(themes[counterfactual_columns] == 1, na.rm = TRUE)
  store_weight <- ifelse(
    themes$counterfactual_ikea_store == 1 & checked_count > 0,
    1 / checked_count,
    0
  )
  current_any_car <- themes$pickup_used_any_car == 1 | themes$return_used_any_car == 1
  store_weight_total <- sum(store_weight, na.rm = TRUE)
  if (store_weight_total <= 0) {
    stop("Counterfactual v2 has no fractionally allocated store alternatives.", call. = FALSE)
  }

  data.frame(
    car_share_scenario = c("current_pickup_car_proxy", "car_access_proxy", "all_store_trips_by_car"),
    scenario_role = c("one_factor_sensitivity", "primary", "one_factor_sensitivity"),
    numerator_fractional_weight = c(
      sum(store_weight[current_any_car], na.rm = TRUE),
      sum(store_weight[themes$has_car_access], na.rm = TRUE),
      store_weight_total
    ),
    denominator_fractional_store_weight = store_weight_total,
    store_car_use_share_pct = round(c(
      100 * sum(store_weight[current_any_car], na.rm = TRUE) / store_weight_total,
      100 * sum(store_weight[themes$has_car_access], na.rm = TRUE) / store_weight_total,
      100
    ), 1),
    raw_store_selector_n = sum(themes$counterfactual_ikea_store == 1, na.rm = TRUE),
    raw_n_with_characteristic = c(
      sum(themes$counterfactual_ikea_store == 1 & current_any_car, na.rm = TRUE),
      sum(themes$counterfactual_ikea_store == 1 & themes$has_car_access, na.rm = TRUE),
      sum(themes$counterfactual_ikea_store == 1, na.rm = TRUE)
    ),
    evidence_basis = c(
      "fractional store weight among respondents reporting car on either current CCNY pickup leg",
      "fractional store weight among respondents reporting household car access",
      "upper scenario in which every allocated store alternative uses a car"
    ),
    interpretation_status = "exploratory_proxy_not_observed_counterfactual_store_mode",
    stringsAsFactors = FALSE
  )
}

counterfactual_v2_scenario_spec <- function(store_car_share_audit) {
  share <- function(id) {
    value <- store_car_share_audit$store_car_use_share_pct[
      store_car_share_audit$car_share_scenario == id
    ]
    if (length(value) != 1 || !is.finite(value)) {
      stop("Counterfactual v2 store-car scenario is incomplete: ", id, call. = FALSE)
    }
    value
  }
  data.frame(
    scenario_id = c(
      "primary",
      "store_car_share_current_pickup_proxy",
      "store_car_share_all_car",
      "store_choice_all_billingstad",
      "store_choice_all_furuset",
      "central7_nearest_store"
    ),
    scenario_role = c("primary", rep("one_factor_sensitivity", 5)),
    store_choice_scenario = c(
      "primary_50_50",
      "primary_50_50",
      "primary_50_50",
      "all_billingstad",
      "all_furuset",
      "central7_nearest_store"
    ),
    store_car_share_scenario = c(
      "car_access_proxy",
      "current_pickup_car_proxy",
      "all_store_trips_by_car",
      "car_access_proxy",
      "car_access_proxy",
      "car_access_proxy"
    ),
    store_car_use_share_pct = c(
      share("car_access_proxy"),
      share("current_pickup_car_proxy"),
      share("all_store_trips_by_car"),
      share("car_access_proxy"),
      share("car_access_proxy"),
      share("car_access_proxy")
    ),
    applicable_model_scope_id = c(
      rep(NA_character_, 5),
      "central7_3km_l3"
    ),
    stringsAsFactors = FALSE
  ) |>
    dplyr::left_join(
      counterfactual_v2_store_choice_spec() |>
        dplyr::select(
          store_choice_scenario,
          billingstad_choice_share_pct,
          furuset_choice_share_pct
        ),
      by = "store_choice_scenario"
    )
}

build_counterfactual_v2_components <- function(themes,
                                                level3_reporting_summary,
                                                store_distance_summary,
                                                scenario_spec) {
  expected_scopes <- c("full_oslo_pilot_l3", "central7_3km_l3")
  level3 <- level3_reporting_summary[
    level3_reporting_summary$model_scope_id %in% expected_scopes,
    ,
    drop = FALSE
  ]
  if (nrow(level3) != 2 || !setequal(level3$model_scope_id, expected_scopes)) {
    stop("Counterfactual v2 requires both canonical Level 3 reporting scopes.", call. = FALSE)
  }

  allocation <- build_customer_travel_counterfactual_allocation_review(
    build_counterfactual_choice_summary(themes),
    themes
  ) |>
    dplyr::mutate(allocation_status = "approved_exploratory_for_counterfactual_v2")
  if (any(!is.finite(allocation$fractional_allocation_pct)) ||
      abs(sum(allocation$fractional_allocation_pct) - 100) > 1e-4) {
    stop("Counterfactual v2 respondent-level fractional allocation must sum to 100%.", call. = FALSE)
  }
  other_selector_n <- allocation$n[allocation$counterfactual_option == "Other"]

  rows <- list()
  row_index <- 1L
  for (scope_id in expected_scopes) {
    scope <- level3[level3$model_scope_id == scope_id, , drop = FALSE]
    scope_scenarios <- scenario_spec[
      is.na(scenario_spec$applicable_model_scope_id) |
        scenario_spec$applicable_model_scope_id == scope_id,
      ,
      drop = FALSE
    ]
    for (scenario_index in seq_len(nrow(scope_scenarios))) {
      scenario <- scope_scenarios[scenario_index, , drop = FALSE]
      store_distance <- store_distance_summary[
        store_distance_summary$store_choice_scenario == scenario$store_choice_scenario,
        ,
        drop = FALSE
      ]
      if (nrow(store_distance) != 1) {
        stop("Counterfactual v2 store-distance scenario is not unique.", call. = FALSE)
      }

      physical_distance <- c(
        "IKEA store trip" = store_distance$mean_store_roundtrip_km,
        "Home delivery" = scope$observed_home_km_per_delivery,
        "Post/parcel pickup" = 0,
        "No IKEA purchase" = 0,
        "Other" = 0
      )
      vehicle_factor <- c(
        "IKEA store trip" = scenario$store_car_use_share_pct / 100,
        "Home delivery" = 1,
        "Post/parcel pickup" = 0,
        "No IKEA purchase" = 0,
        "Other" = 0
      )
      store_distance_basis <- if (
        scenario$store_choice_scenario == "central7_nearest_store"
      ) {
        "central_seven_each_site_assigned_to_nearest_approved_store_then_unweighted_mean_times_store_car_share"
      } else {
        "equal_site_mean_of_source_owner_approved_store_choice_routed_roundtrips_times_store_car_share"
      }
      store_origin_rule <- if (
        scenario$store_choice_scenario == "central7_nearest_store"
      ) {
        "unweighted mean across the central seven after assigning each pickup-point proxy to its nearer approved store; respondent sites verify eligibility but are not used as weights, and home origins are unavailable"
      } else {
        "unweighted mean across ten pickup-point proxies retained as historical/full-scope context; current survey respondents are central-seven only and home origins are unavailable"
      }
      distance_basis <- c(
        "IKEA store trip" = store_distance_basis,
        "Home delivery" = "canonical_scope_specific_observed_level3_home_route_km_per_delivery",
        "Post/parcel pickup" = "unquantified_conservative_zero_not_no_transport",
        "No IKEA purchase" = "zero_ikea_related_vehicle_km_substitution_elsewhere_unquantified",
        "Other" = "unquantified_conservative_zero_pending_formal_text_coding"
      )
      omission_note <- c(
        "IKEA store trip" = "Non-car store travel is outside this vehicle-km scenario.",
        "Home delivery" = "Customer travel to receive home delivery is set to zero; delivery-company route km is included.",
        "Post/parcel pickup" = "Parcel-carrier vehicle km and possible customer collection travel are omitted, biasing against a positive CCNY comparison.",
        "No IKEA purchase" = "A purchase from another retailer is possible but not measured; zero means no quantified IKEA-related vehicle km.",
        "Other" = paste0(other_selector_n, " central-seven respondents checked other; no formal qualitative coding supports a distance estimate.")
      )

      component <- allocation |>
        dplyr::mutate(
          model_scope_id = scope$model_scope_id,
          model_scope_label = scope$model_scope_label,
          scenario_id = scenario$scenario_id,
          scenario_role = scenario$scenario_role,
          n_survey_records = nrow(themes),
          n_counterfactual_answered = respondents_with_counterfactual_answer,
          allocated_survey_order_equivalents = nrow(themes) * fractional_allocation_pct / 100,
          store_choice_scenario = scenario$store_choice_scenario,
          billingstad_choice_share_pct = scenario$billingstad_choice_share_pct,
          furuset_choice_share_pct = scenario$furuset_choice_share_pct,
          store_car_share_scenario = scenario$store_car_share_scenario,
          store_car_use_share_pct = scenario$store_car_use_share_pct,
          store_route_roundtrip_km = store_distance$mean_store_roundtrip_km,
          physical_distance_km_per_allocated_option = unname(physical_distance[counterfactual_option]),
          vehicle_activity_factor = unname(vehicle_factor[counterfactual_option]),
          vehicle_km_per_allocated_option = physical_distance_km_per_allocated_option * vehicle_activity_factor,
          weighted_vehicle_km_per_original_ccny_order = fractional_allocation_pct / 100 * vehicle_km_per_allocated_option,
          vehicle_km_for_survey_order_equivalents = allocated_survey_order_equivalents * vehicle_km_per_allocated_option,
          home_delivery_km_per_order = scope$observed_home_km_per_delivery,
          distance_basis = unname(distance_basis[counterfactual_option]),
          omitted_footprint_note = unname(omission_note[counterfactual_option]),
          survey_order_unit_rule = paste0("one of ", nrow(themes), " central-seven counterfactual respondents represents one original CCNY order-equivalent"),
          store_origin_rule = store_origin_rule,
          ready_for_emissions_claim = FALSE,
          ready_for_causal_claim = FALSE,
          ready_for_final_net_impact_claim = FALSE,
          interpretation_status = "exploratory_without_ccny_vehicle_km_scenario_not_claim_ready"
        ) |>
        dplyr::select(
          model_scope_id,
          model_scope_label,
          scenario_id,
          scenario_role,
          counterfactual_option,
          source_column,
          n_survey_records,
          n_counterfactual_answered,
          fractional_allocation_weight,
          fractional_allocation_pct,
          allocated_survey_order_equivalents,
          allocation_method,
          allocation_status,
          store_choice_scenario,
          billingstad_choice_share_pct,
          furuset_choice_share_pct,
          store_car_share_scenario,
          store_car_use_share_pct,
          store_route_roundtrip_km,
          physical_distance_km_per_allocated_option,
          vehicle_activity_factor,
          vehicle_km_per_allocated_option,
          weighted_vehicle_km_per_original_ccny_order,
          vehicle_km_for_survey_order_equivalents,
          home_delivery_km_per_order,
          distance_basis,
          omitted_footprint_note,
          survey_order_unit_rule,
          store_origin_rule,
          ready_for_emissions_claim,
          ready_for_causal_claim,
          ready_for_final_net_impact_claim,
          interpretation_status
        )

      total <- component[1, , drop = FALSE]
      total$counterfactual_option <- "Total counterfactual"
      total$source_column <- NA_character_
      total$fractional_allocation_weight <- sum(component$fractional_allocation_weight)
      total$fractional_allocation_pct <- sum(component$fractional_allocation_pct)
      total$allocated_survey_order_equivalents <- sum(component$allocated_survey_order_equivalents)
      total$physical_distance_km_per_allocated_option <- NA_real_
      total$vehicle_activity_factor <- NA_real_
      total$vehicle_km_per_allocated_option <- NA_real_
      total$weighted_vehicle_km_per_original_ccny_order <- sum(
        component$weighted_vehicle_km_per_original_ccny_order
      )
      total$vehicle_km_for_survey_order_equivalents <- sum(
        component$vehicle_km_for_survey_order_equivalents
      )
      total$distance_basis <- "sum_of_fractionally_weighted_quantified_components"
      total$omitted_footprint_note <- "Post/parcel, other, non-car store travel, and possible non-IKEA substitution remain unquantified; zeros are conservative omissions rather than evidence of no transport."
      rows[[row_index]] <- dplyr::bind_rows(component, total)
      row_index <- row_index + 1L
    }
  }

  dplyr::bind_rows(rows) |>
    dplyr::mutate(
      fractional_allocation_weight = round(fractional_allocation_weight, 6),
      fractional_allocation_pct = round(fractional_allocation_pct, 6),
      allocated_survey_order_equivalents = round(allocated_survey_order_equivalents, 6),
      store_route_roundtrip_km = round(store_route_roundtrip_km, 6),
      physical_distance_km_per_allocated_option = round(physical_distance_km_per_allocated_option, 6),
      vehicle_activity_factor = round(vehicle_activity_factor, 6),
      vehicle_km_per_allocated_option = round(vehicle_km_per_allocated_option, 6),
      weighted_vehicle_km_per_original_ccny_order = round(weighted_vehicle_km_per_original_ccny_order, 6),
      vehicle_km_for_survey_order_equivalents = round(vehicle_km_for_survey_order_equivalents, 6),
      home_delivery_km_per_order = round(home_delivery_km_per_order, 6)
    ) |>
    dplyr::arrange(
      factor(model_scope_id, levels = expected_scopes),
      factor(scenario_role, levels = c("primary", "one_factor_sensitivity")),
      scenario_id,
      factor(
        counterfactual_option,
        levels = c(
          "IKEA store trip",
          "Home delivery",
          "Post/parcel pickup",
          "No IKEA purchase",
          "Other",
          "Total counterfactual"
        )
      )
    )
}

build_counterfactual_v2_level3_comparison <- function(components,
                                                       current_footprint_level3_comparison) {
  totals <- components |>
    dplyr::filter(counterfactual_option == "Total counterfactual") |>
    dplyr::select(
      model_scope_id,
      model_scope_label,
      scenario_id,
      scenario_role,
      n_survey_records,
      n_counterfactual_answered,
      store_choice_scenario,
      billingstad_choice_share_pct,
      furuset_choice_share_pct,
      store_car_share_scenario,
      store_car_use_share_pct,
      store_route_roundtrip_km,
      home_delivery_km_per_order,
      counterfactual_vehicle_km_per_original_ccny_order = weighted_vehicle_km_per_original_ccny_order,
      counterfactual_vehicle_km_for_survey_order_equivalents = vehicle_km_for_survey_order_equivalents,
      omitted_footprint_note,
      ready_for_emissions_claim,
      ready_for_causal_claim,
      ready_for_final_net_impact_claim,
      interpretation_status
    )

  current <- current_footprint_level3_comparison |>
    dplyr::filter(scenario_id == "primary") |>
    dplyr::select(
      model_scope_id,
      current_footprint_survey_eligible_n = n_analysis_eligible,
      marginal_customer_car_km_per_current_ccny_order = marginal_customer_car_km_per_order,
      observed_ccny_km_per_delivery,
      observed_home_km_per_delivery,
      current_ccny_footprint_km_per_delivery,
      observed_ccny_home_ratio,
      p3_adjusted_ccny_km_per_delivery,
      p3_adjusted_home_km_per_delivery,
      p3_ccny_home_ratio,
      p3_robust_conf_low,
      p3_robust_conf_high,
      p3_robust_p_value
    )
  if (nrow(current) != 2 || anyDuplicated(current$model_scope_id)) {
    stop("Counterfactual v2 requires one primary current-footprint row for each Level 3 scope.", call. = FALSE)
  }

  totals |>
    dplyr::left_join(current, by = "model_scope_id") |>
    dplyr::mutate(
      exploratory_current_minus_counterfactual_km_per_order = round(
        current_ccny_footprint_km_per_delivery -
          counterfactual_vehicle_km_per_original_ccny_order,
        6
      ),
      exploratory_counterfactual_minus_current_km_per_order = round(
        counterfactual_vehicle_km_per_original_ccny_order -
          current_ccny_footprint_km_per_delivery,
        6
      ),
      exploratory_current_to_counterfactual_ratio = round(
        current_ccny_footprint_km_per_delivery /
          counterfactual_vehicle_km_per_original_ccny_order,
        6
      ),
      survey_scope_rule = dplyr::if_else(
        model_scope_id == "central7_3km_l3",
        "central-seven survey allocation transferred to central operational scope; site eligibility is verified but home origins and route rows are not individually matched",
        "central-seven survey allocation transferred to full Oslo/pilot scope as a destination-geography-mismatched supporting scenario"
      ),
      operational_level3_baseline_modified = FALSE,
      p3_modified_or_refit = FALSE,
      comparison_status = "exploratory_current_vs_without_ccny_scenario_not_causal_or_claim_ready"
    ) |>
    dplyr::arrange(
      factor(model_scope_id, levels = c("full_oslo_pilot_l3", "central7_3km_l3")),
      factor(scenario_role, levels = c("primary", "one_factor_sensitivity")),
      scenario_id
    )
}

build_counterfactual_v2_assumption_audit <- function() {
  data.frame(
    assumption_id = c(
      "survey_population",
      "order_equivalent_unit",
      "multiresponse_allocation",
      "store_options",
      "primary_store_split",
      "store_origin_proxy",
      "central7_nearest_store_distance",
      "primary_store_car_share",
      "store_trip_attribution",
      "home_delivery_component",
      "post_parcel_component",
      "no_ikea_purchase_component",
      "other_component",
      "level3_integration"
    ),
    primary_rule = c(
      "Use the 122 verified central-seven CCNY survey respondents only; exclude Ullern, Rosenholm, and Hauketo and do not pool with 374 driver/register rows.",
      "Treat one counterfactual respondent as one original CCNY order-equivalent.",
      "Split each respondent's total weight equally across all checked without-CCNY options.",
      "Treat IKEA Billingstad and IKEA Furuset as the two plausible store alternatives confirmed by the source owner.",
      "Allocate the store alternative 50% to Billingstad and 50% to Furuset.",
      "Retain the unweighted mean routed roundtrip across ten pickup-point origin proxies only as historical/full-scope context; respondents are site-linked for eligibility but not home-linked.",
      "For the conservative central-seven sensitivity, assign each central pickup-point proxy to the nearer of Billingstad and Furuset and average the seven routed roundtrips.",
      "Use the rounded fractional-weighted car-access share among central-seven store selectors as store-car participation.",
      "Count the full routed roundtrip for allocated car store trips; counterfactual trip chaining was not measured.",
      "Use the canonical observed home Level 3 km/delivery separately for full Oslo/pilot and central 7 / 3 km.",
      "Assign zero quantified km while explicitly omitting parcel-carrier and possible customer collection travel.",
      "Assign zero IKEA-related km; possible substitution to another retailer is unquantified.",
      "Assign zero quantified km because no formal privacy-safe text coding supports a distance estimate.",
      "Compare with the primary respondent-level current CCNY footprint in both Level 3 scopes; do not modify route-only Level 3 or P3."
    ),
    sensitivity_rule = c(
      "No driver/register pooling sensitivity is promoted.",
      "Retain as an explicit scaling assumption because the verified linkage is used for eligibility, not individual operational-route matching.",
      "Raw checked shares remain descriptive audit context.",
      "No additional stores are included without source-owner evidence.",
      "Repeat as Billingstad-only and Furuset-only one-factor sensitivities.",
      "Retain equal-site weighting as the pre-specified distance rule; respondent-site weighting would be a separate methodological change and customer origins remain unavailable.",
      "Treat this as a central-geography lower-bound sensitivity, not as an observed respondent route or a matched estimate.",
      "Repeat at the central-seven current-pickup car proxy and 100% all-car upper scenario.",
      "No combined-trip attenuation is applied because the survey did not measure hypothetical store-trip chaining.",
      "Report both scopes rather than selecting one as a universal survey match.",
      "Zero is a conservative omission with respect to a positive CCNY comparison, not evidence of no footprint.",
      "Zero is limited to quantified IKEA-related vehicle km.",
      "Revisit only after privacy-safe qualitative coding.",
      "Current and counterfactual survey denominators are shown separately; P3 remains copied context only."
    ),
    evidence_status = rep("approved_exploratory_assumption_not_claim_ready", 14),
    stringsAsFactors = FALSE
  )
}

build_counterfactual_v2_notes <- function(components,
                                          comparison,
                                          store_car_share_audit,
                                          store_distance_summary) {
  primary <- comparison[comparison$scenario_id == "primary", , drop = FALSE]
  full <- primary[primary$model_scope_id == "full_oslo_pilot_l3", , drop = FALSE]
  central <- primary[primary$model_scope_id == "central7_3km_l3", , drop = FALSE]
  store_allocation <- components[
    components$model_scope_id == "full_oslo_pilot_l3" &
      components$scenario_id == "primary" &
      components$counterfactual_option == "IKEA store trip",
    ,
    drop = FALSE
  ]
  home_allocation <- components[
    components$model_scope_id == "full_oslo_pilot_l3" &
      components$scenario_id == "primary" &
      components$counterfactual_option == "Home delivery",
    ,
    drop = FALSE
  ]
  primary_store_distance <- store_distance_summary[
    store_distance_summary$store_choice_scenario == "primary_50_50",
    ,
    drop = FALSE
  ]
  central_nearest_distance <- store_distance_summary[
    store_distance_summary$store_choice_scenario == "central7_nearest_store",
    ,
    drop = FALSE
  ]
  low_car <- store_car_share_audit$store_car_use_share_pct[
    store_car_share_audit$car_share_scenario == "current_pickup_car_proxy"
  ]
  primary_car <- store_car_share_audit$store_car_use_share_pct[
    store_car_share_audit$car_share_scenario == "car_access_proxy"
  ]

  c(
    "# Without-CCNY Counterfactual Vehicle-Km V2",
    "",
    "## Purpose And Status",
    "",
    paste0("This versioned exploratory scenario compares the implemented respondent-level current CCNY footprint with what the ", full$n_survey_records, " verified central-seven survey respondents said they might have done without CCNY. It is vehicle-km arithmetic, not a causal effect, emissions result, or final net-impact claim."),
    "",
    "## Survey Allocation",
    "",
    "- The survey population remains separate from the 374 driver/register observation rows.",
    "- One respondent is treated as one original CCNY order-equivalent.",
    "- Multiple checked answers use respondent-level fractional allocation, so each respondent contributes total weight 1.",
    paste0("- Store alternative: ", store_allocation$fractional_allocation_pct, "% of the fractional allocation."),
    paste0("- Home delivery: ", home_allocation$fractional_allocation_pct, "% of the fractional allocation."),
    "",
    "## Approved Store Scenario",
    "",
    "- The primary store allocation is 50% IKEA Billingstad and 50% IKEA Furuset.",
    paste0("- The equal-site mean 50/50 routed roundtrip is ", primary_store_distance$mean_store_roundtrip_km, " km across ten pickup-point origin proxies."),
    paste0("- Primary store car participation is ", primary_car, "% from the fractional-weighted car-access share among store selectors."),
    paste0("- Car-share sensitivities are ", low_car, "% from current pickup-car use and 100% as an upper scenario."),
    "- Billingstad-only and Furuset-only are store-choice sensitivities. The 50/50 split can be replaced if stronger Oslo store-choice evidence becomes available.",
    paste0("- A conservative central-seven sensitivity assigns each central pickup-point proxy to its nearer approved store and averages the seven routes (", central_nearest_distance$mean_store_roundtrip_km, " km roundtrip)."),
    "- Respondents are linked to pickup points for central-seven eligibility, but not to home origins; the questionnaire did not measure whether a hypothetical store trip would be combined with another purpose.",
    "",
    "## Other Alternatives",
    "",
    paste0("- Home delivery uses ", round(full$home_delivery_km_per_order, 3), " km/order in full Oslo/pilot and ", round(central$home_delivery_km_per_order, 3), " km/order in central 7 / 3 km."),
    "- Post/parcel is set to zero quantified km while parcel-vehicle and possible collection travel are explicitly omitted.",
    "- No IKEA purchase is set to zero IKEA-related km; possible purchase elsewhere is unquantified.",
    "- Other is set to zero quantified km because no formal text coding supports a distance estimate.",
    "- These zero treatments bias against finding a positive CCNY comparison when omitted activity would have non-negative vehicle-km.",
    "",
    "## Primary Scenario Results",
    "",
    paste0("- Full Oslo/pilot current CCNY footprint: ", round(full$current_ccny_footprint_km_per_delivery, 3), " km/order-equivalent; without-CCNY counterfactual: ", round(full$counterfactual_vehicle_km_per_original_ccny_order, 3), "."),
    paste0("- Full Oslo/pilot counterfactual minus current: ", round(full$exploratory_counterfactual_minus_current_km_per_order, 3), " km/order-equivalent."),
    paste0("- Central 7 / 3 km current CCNY footprint: ", round(central$current_ccny_footprint_km_per_delivery, 3), " km/order-equivalent; without-CCNY counterfactual: ", round(central$counterfactual_vehicle_km_per_original_ccny_order, 3), "."),
    paste0("- Central 7 / 3 km counterfactual minus current: ", round(central$exploratory_counterfactual_minus_current_km_per_order, 3), " km/order-equivalent."),
    "- The central-seven survey allocation is the publication-facing survey estimate. Applying it to the full Oslo/pilot operational scope is retained only as a supporting destination-geography-mismatched scenario.",
    "",
    "## Level 3 Guardrail",
    "",
    "The canonical observed Level 3 route-only KPIs and P3 results are copied unchanged for context. No operational route value is edited, and P3 is not refit, modified, or reinterpreted.",
    "",
    "## Output Status",
    "",
    "All rows remain not ready for emissions, causal, or final net-impact claims. The earlier Billingstad-only first-pass files remain historical and are not overwritten."
  )
}

build_counterfactual_v2_brief <- function(comparison,
                                          components,
                                          allocation,
                                          store_car_share_audit,
                                          store_distance_summary,
                                          store_route_audit,
                                          current_footprint_level3_comparison,
                                          current_footprint_components,
                                          current_footprint_scenario) {
  primary <- comparison[comparison$scenario_id == "primary", , drop = FALSE]
  full <- primary[primary$model_scope_id == "full_oslo_pilot_l3", , drop = FALSE]
  central <- primary[primary$model_scope_id == "central7_3km_l3", , drop = FALSE]
  primary_components <- components[
    components$scenario_id == "primary" &
      components$counterfactual_option != "Total counterfactual",
    ,
    drop = FALSE
  ]
  full_components <- primary_components[
    primary_components$model_scope_id == "full_oslo_pilot_l3",
    ,
    drop = FALSE
  ]
  central_components <- primary_components[
    primary_components$model_scope_id == "central7_3km_l3",
    ,
    drop = FALSE
  ]
  full_store <- full_components[
    full_components$counterfactual_option == "IKEA store trip",
    ,
    drop = FALSE
  ]
  full_home <- full_components[
    full_components$counterfactual_option == "Home delivery",
    ,
    drop = FALSE
  ]
  central_home <- central_components[
    central_components$counterfactual_option == "Home delivery",
    ,
    drop = FALSE
  ]

  option_order <- c(
    "IKEA store trip",
    "Home delivery",
    "Post/parcel pickup",
    "No IKEA purchase",
    "Other"
  )
  allocation <- allocation[
    match(option_order, allocation$counterfactual_option),
    ,
    drop = FALSE
  ]
  allocation_lines <- sprintf(
    "| %s | `%s` | %d | %.1f%% | %.6f | %.6f%% |",
    allocation$counterfactual_option,
    allocation$source_column,
    allocation$n,
    allocation$raw_response_share_pct,
    allocation$fractional_allocation_weight,
    allocation$fractional_allocation_pct
  )

  billingstad <- store_distance_summary[
    store_distance_summary$store_choice_scenario == "all_billingstad",
    ,
    drop = FALSE
  ]
  furuset <- store_distance_summary[
    store_distance_summary$store_choice_scenario == "all_furuset",
    ,
    drop = FALSE
  ]
  primary_store <- store_distance_summary[
    store_distance_summary$store_choice_scenario == "primary_50_50",
    ,
    drop = FALSE
  ]
  central_nearest_store <- store_distance_summary[
    store_distance_summary$store_choice_scenario == "central7_nearest_store",
    ,
    drop = FALSE
  ]

  billingstad_routes <- store_route_audit[
    store_route_audit$store_id == "billingstad",
    c("site_id", "pickup_point_name", "routed_roundtrip_km"),
    drop = FALSE
  ]
  furuset_routes <- store_route_audit[
    store_route_audit$store_id == "furuset",
    c("site_id", "routed_roundtrip_km"),
    drop = FALSE
  ]
  route_pairs <- merge(
    billingstad_routes,
    furuset_routes,
    by = "site_id",
    suffixes = c("_billingstad", "_furuset"),
    sort = TRUE
  )
  route_pairs$equal_store_mean_km <- (
    route_pairs$routed_roundtrip_km_billingstad +
      route_pairs$routed_roundtrip_km_furuset
  ) / 2
  route_lines <- sprintf(
    "| %s | %.3f | %.3f | %.4f |",
    route_pairs$pickup_point_name,
    route_pairs$routed_roundtrip_km_billingstad,
    route_pairs$routed_roundtrip_km_furuset,
    route_pairs$equal_store_mean_km
  )

  primary_car <- store_car_share_audit[
    store_car_share_audit$car_share_scenario == "car_access_proxy",
    ,
    drop = FALSE
  ]
  current_pickup_car <- store_car_share_audit[
    store_car_share_audit$car_share_scenario == "current_pickup_car_proxy",
    ,
    drop = FALSE
  ]

  component_lines <- function(component_rows) {
    component_rows <- component_rows[
      match(option_order, component_rows$counterfactual_option),
      ,
      drop = FALSE
    ]
    sprintf(
      "| %s | %.6f%% | %.6f km | %.3f | %.6f km | %.6f km/order-equivalent | %.6f vehicle-km |",
      component_rows$counterfactual_option,
      component_rows$fractional_allocation_pct,
      component_rows$physical_distance_km_per_allocated_option,
      component_rows$vehicle_activity_factor,
      component_rows$vehicle_km_per_allocated_option,
      component_rows$weighted_vehicle_km_per_original_ccny_order,
      component_rows$vehicle_km_for_survey_order_equivalents
    )
  }

  current_primary <- current_footprint_level3_comparison[
    current_footprint_level3_comparison$scenario_id == "primary",
    ,
    drop = FALSE
  ]
  current_full <- current_primary[
    current_primary$model_scope_id == "full_oslo_pilot_l3",
    ,
    drop = FALSE
  ]
  current_central <- current_primary[
    current_primary$model_scope_id == "central7_3km_l3",
    ,
    drop = FALSE
  ]
  current_survey <- current_primary[1, , drop = FALSE]
  survey_n <- unique(primary_components$n_survey_records)
  counterfactual_answered_n <- unique(primary_components$n_counterfactual_answered)
  if (length(survey_n) != 1 || length(counterfactual_answered_n) != 1) {
    stop("Counterfactual v2 brief requires one survey denominator.", call. = FALSE)
  }
  allocation_total_weight <- sum(allocation$fractional_allocation_weight, na.rm = TRUE)
  other_selector_n <- allocation$n[allocation$counterfactual_option == "Other"]
  current_eligible <- current_footprint_components$analysis_eligible
  current_any_car <- current_footprint_components$any_car
  current_dedicated <- current_footprint_components$dedicated_trip
  current_combined <- current_footprint_components$combined_trip
  current_extra_code <- current_footprint_components$combined_extra_time_code
  current_mixed <- current_footprint_components$mixed_car_noncar
  current_km <- current_footprint_components$marginal_customer_car_km
  current_breakdown_n <- c(
    sum(current_eligible & !current_any_car),
    sum(current_eligible & current_dedicated & current_any_car),
    sum(current_eligible & current_combined & current_extra_code == 1, na.rm = TRUE),
    sum(
      current_eligible & current_combined & current_extra_code == 2 & !current_mixed,
      na.rm = TRUE
    ),
    sum(
      current_eligible & current_combined & current_extra_code == 2 & current_mixed,
      na.rm = TRUE
    ),
    sum(current_eligible & current_combined & current_extra_code == 3, na.rm = TRUE)
  )
  current_breakdown_km <- c(
    sum(current_km[current_eligible & !current_any_car], na.rm = TRUE),
    sum(current_km[current_eligible & current_dedicated & current_any_car], na.rm = TRUE),
    sum(
      current_km[current_eligible & current_combined & current_extra_code == 1],
      na.rm = TRUE
    ),
    sum(
      current_km[
        current_eligible & current_combined & current_extra_code == 2 & !current_mixed
      ],
      na.rm = TRUE
    ),
    sum(
      current_km[
        current_eligible & current_combined & current_extra_code == 2 & current_mixed
      ],
      na.rm = TRUE
    ),
    sum(
      current_km[current_eligible & current_combined & current_extra_code == 3],
      na.rm = TRUE
    )
  )
  current_breakdown_labels <- c(
    "No car on either pickup leg",
    "Dedicated CCNY car trip",
    "Combined car trip: no extra time",
    "Combined car trip: <10 extra minutes, all-car",
    "Combined car trip: <10 extra minutes, mixed car/non-car",
    "Combined car trip: >10 extra minutes"
  )
  current_breakdown_rules <- c(
    "0 customer car-km",
    "one-way time midpoint × 20 km/h × observed car legs",
    "0 additional minutes",
    "5 minutes × 20 km/h",
    "5 minutes × 20 km/h × 50% car attribution",
    "15 minutes × 20 km/h"
  )
  current_breakdown_lines <- sprintf(
    "| %s | %d | %s | %.6f |",
    current_breakdown_labels,
    current_breakdown_n,
    current_breakdown_rules,
    current_breakdown_km
  )
  current_unknown_car_n <- sum(
    current_footprint_components$mode_eligible &
      current_footprint_components$any_car &
      current_footprint_components$unknown_trip
  )
  current_unknown_note <- if (current_unknown_car_n == 1) {
    "One additional mode-eligible car user had unknown dedicated/combined trip status and is excluded from the primary denominator."
  } else {
    sprintf(
      "%d additional mode-eligible car users had unknown dedicated/combined trip status and are excluded from the primary denominator.",
      current_unknown_car_n
    )
  }

  sensitivity_order <- c(
    "primary",
    "store_car_share_current_pickup_proxy",
    "store_car_share_all_car",
    "store_choice_all_billingstad",
    "store_choice_all_furuset"
  )
  sensitivity_labels <- c(
    sprintf("Primary: 50/50 stores, %.1f%% car", primary_car$store_car_use_share_pct),
    sprintf("%.1f%% store-car participation", current_pickup_car$store_car_use_share_pct),
    "100% store-car participation",
    "All store allocation to Billingstad",
    "All store allocation to Furuset"
  )
  full_sensitivity <- comparison[
    comparison$model_scope_id == "full_oslo_pilot_l3",
    ,
    drop = FALSE
  ]
  central_sensitivity <- comparison[
    comparison$model_scope_id == "central7_3km_l3",
    ,
    drop = FALSE
  ]
  full_sensitivity <- full_sensitivity[
    match(sensitivity_order, full_sensitivity$scenario_id),
    ,
    drop = FALSE
  ]
  central_sensitivity <- central_sensitivity[
    match(sensitivity_order, central_sensitivity$scenario_id),
    ,
    drop = FALSE
  ]
  central_nearest_comparison <- comparison[
    comparison$model_scope_id == "central7_3km_l3" &
      comparison$scenario_id == "central7_nearest_store",
    ,
    drop = FALSE
  ]
  sensitivity_lines <- sprintf(
    "| %s | %.6f | %+.6f | %.6f | %+.6f |",
    sensitivity_labels,
    full_sensitivity$counterfactual_vehicle_km_per_original_ccny_order,
    full_sensitivity$exploratory_counterfactual_minus_current_km_per_order,
    central_sensitivity$counterfactual_vehicle_km_per_original_ccny_order,
    central_sensitivity$exploratory_counterfactual_minus_current_km_per_order
  )

  c(
    "# Customer Behavior Without-CCNY Counterfactual V2",
    "",
    "## Purpose And Interpretation",
    "",
    "This brief documents the complete arithmetic for the exploratory comparison between (a) the quantified current CCNY vehicle-km footprint and (b) the quantified vehicle-km associated with respondents' stated alternatives if CCNY had not been available. All reported distances are vehicle-km per original CCNY survey order-equivalent unless another unit is shown.",
    "",
    paste0("- Full Oslo/pilot: current CCNY footprint **", round(full$current_ccny_footprint_km_per_delivery, 3), "** versus without-CCNY counterfactual **", round(full$counterfactual_vehicle_km_per_original_ccny_order, 3), "**; arithmetic difference **+", round(full$exploratory_counterfactual_minus_current_km_per_order, 3), "**."),
    paste0("- Central 7 / 3 km: current CCNY footprint **", round(central$current_ccny_footprint_km_per_delivery, 3), "** versus without-CCNY counterfactual **", round(central$counterfactual_vehicle_km_per_original_ccny_order, 3), "**; arithmetic difference **+", round(central$exploratory_counterfactual_minus_current_km_per_order, 3), "**."),
    "- A positive counterfactual-minus-current value means that the quantified without-CCNY scenario is higher. It is not an estimated causal effect, avoided-emissions estimate, or final net-impact result.",
    "",
    "## Populations, Units, And Denominators",
    "",
    "| Input | Population and denominator | Unit used here |",
    "|---|---:|---|",
    paste0("| Without-CCNY choices | ", survey_n, " verified central-seven survey respondents; ", counterfactual_answered_n, " checked at least one option | One respondent = one original CCNY order-equivalent |"),
    paste0("| Current CCNY customer travel | ", survey_n, " verified central-seven survey records; ", current_survey$n_mode_eligible, " mode-eligible; ", current_survey$n_analysis_eligible, " in the primary calculation | Marginal customer car-km per eligible order-equivalent |"),
    paste0("| Full Oslo/pilot Level 3 operations | ", current_full$ccny_deliveries, " CCNY deliveries and ", current_full$home_deliveries, " home deliveries | Observed route-km per completed delivery |"),
    paste0("| Central 7 / 3 km Level 3 operations | ", current_central$ccny_deliveries, " CCNY deliveries and ", current_central$home_deliveries, " home deliveries | Observed route-km per completed delivery |"),
    "| Driver/register observations | 374 rows | Kept separate and not used in this calculation |",
    "",
    "The linkage workbook is used to verify respondent pickup-point eligibility and provides an OrderId, but the survey, operational route, and driver/register tables remain different analytical grains. Treating one survey respondent as one original CCNY order-equivalent is an explicit scaling assumption, not an individual route-level merge.",
    "",
    "## Step 1: Questionnaire Answers And Fractional Allocation",
    "",
    "> Original question: *Dersom Klikk og hent nær deg ikke var en mulighet, hvordan ville du ellers ha fått tak i produktet/disse produktene?*",
    "",
    "Working translation: If Click and Collect Near You had not been an option, how would you otherwise have obtained the product(s)? The five alternatives were checkboxes, so respondents could select more than one.",
    "",
    paste0("For respondent `i`, let `k_i` be the number of checked alternatives. Each checked alternative receives weight `1 / k_i`. Therefore every respondent contributes total weight 1, whether they selected one option or several. The option weights sum to ", sprintf("%.6f", allocation_total_weight), " order-equivalents and 100%."),
    "",
    "| Alternative | Clean analysis column | Raw selectors | Raw checkbox share | Fractional order-equivalents | Fractional allocation |",
    "|---|---|---:|---:|---:|---:|",
    allocation_lines,
    paste0("| **Total fractional allocation** |  |  |  | **", sprintf("%.6f", allocation_total_weight), "** | **100.000000%** |"),
    "",
    "Example: a respondent selecting two alternatives contributes 0.5 to each. Raw selector counts are shown for audit, but the vehicle-km calculation uses the fractional allocation.",
    "",
    "## Step 2: Store-Trip Distance",
    "",
    "IKEA Billingstad and IKEA Furuset are the two source-owner-approved provisional store alternatives. Respondent pickup points are verified for eligibility, but home locations are unavailable. The publication-facing central scenario therefore keeps the pre-specified unweighted seven-site nearest-store proxy; the ten-site 50/50 proxy is retained only as historical/full-scope context.",
    "",
    "| Pickup-point origin proxy | Billingstad roundtrip | Furuset roundtrip | 50/50 store average |",
    "|---|---:|---:|---:|",
    route_lines,
    sprintf("| **Unweighted mean** | **%.4f** | **%.4f** | **%.5f** |", billingstad$mean_store_roundtrip_km, furuset$mean_store_roundtrip_km, primary_store$mean_store_roundtrip_km),
    "",
    sprintf("Primary distance = `0.50 × %.4f + 0.50 × %.4f = %.5f km` per allocated store trip.", billingstad$mean_store_roundtrip_km, furuset$mean_store_roundtrip_km, primary_store$mean_store_roundtrip_km),
    "",
    sprintf("For the conservative central-seven sensitivity, each of the seven central pickup-point proxies is assigned to the nearer of Billingstad and Furuset; the resulting unweighted mean roundtrip is %.6f km.", central_nearest_store$mean_store_roundtrip_km),
    "",
    "These are routed proxy distances, not observed respondent trips. The primary calculation attributes the complete roundtrip to the store alternative because hypothetical counterfactual trip chaining was not measured.",
    "",
    "## Step 3: Store Car-Participation Factor",
    "",
    "The primary proxy uses the answer to *Har du tilgang til bil?* (Do you have access to a car?). Access includes own car, shared car, borrowing, or car share. Fractional option weights are retained when restricting to store selectors.",
    "",
    sprintf("- Primary car-access proxy: `%.6f / %.6f = %.3f%%`, reported as **%.1f%%**. In raw respondent counts this is %d of %d store selectors.", primary_car$numerator_fractional_weight, primary_car$denominator_fractional_store_weight, 100 * primary_car$numerator_fractional_weight / primary_car$denominator_fractional_store_weight, primary_car$store_car_use_share_pct, primary_car$raw_n_with_characteristic, primary_car$raw_store_selector_n),
    sprintf("- Lower current-pickup-car proxy: `%.6f / %.6f = %.3f%%`, reported as **%.1f%%**. This identifies car use on either observed CCNY pickup leg, not observed future store mode.", current_pickup_car$numerator_fractional_weight, current_pickup_car$denominator_fractional_store_weight, 100 * current_pickup_car$numerator_fractional_weight / current_pickup_car$denominator_fractional_store_weight, current_pickup_car$store_car_use_share_pct),
    "- Upper sensitivity: **100%** of allocated store alternatives use a car.",
    "",
    sprintf("Primary vehicle-km per allocated store alternative = `%.5f km × %.3f = %.6f km`.", primary_store$mean_store_roundtrip_km, primary_car$store_car_use_share_pct / 100, full_store$vehicle_km_per_allocated_option),
    "",
    "## Step 4: Primary Without-CCNY Component Calculation",
    "",
    "For each alternative:",
    "",
    "`weighted vehicle-km per original order-equivalent = fractional allocation share × physical distance × vehicle-activity factor`",
    "",
    paste0("The vehicle-activity factor is ", sprintf("%.3f", primary_car$store_car_use_share_pct / 100), " for the primary store component, 1 for home delivery, and 0 for alternatives whose vehicle activity is not quantified."),
    "Calculations use the underlying unrounded values; tables display six decimals, so recomputing exclusively from displayed rounded inputs can differ in the final decimal place.",
    "",
    "### Full Oslo/pilot Level 3",
    "",
    paste0("| Alternative | Allocation | Physical distance | Activity factor | Km per allocated alternative | Weighted contribution | Contribution across ", survey_n, " order-equivalents |"),
    "|---|---:|---:|---:|---:|---:|---:|",
    component_lines(full_components),
    "",
    sprintf("- Store contribution: `%.6f × %.6f = %.6f`.", full_store$fractional_allocation_pct / 100, full_store$vehicle_km_per_allocated_option, full_store$weighted_vehicle_km_per_original_ccny_order),
    sprintf("- Home-delivery contribution: `%.6f × %.6f = %.6f`.", full_home$fractional_allocation_pct / 100, full_home$physical_distance_km_per_allocated_option, full_home$weighted_vehicle_km_per_original_ccny_order),
    sprintf("- Total without CCNY: `%.6f + %.6f + 0 + 0 + 0 = %.6f`.", full_store$weighted_vehicle_km_per_original_ccny_order, full_home$weighted_vehicle_km_per_original_ccny_order, full$counterfactual_vehicle_km_per_original_ccny_order),
    sprintf("- Survey-total check: `(%.6f store + %.6f home) / %d = %.6f vehicle-km per order-equivalent`.", full_store$vehicle_km_for_survey_order_equivalents, full_home$vehicle_km_for_survey_order_equivalents, survey_n, full$counterfactual_vehicle_km_per_original_ccny_order),
    "",
    "### Central 7 / 3 km Level 3",
    "",
    "The survey and store terms are unchanged; only the scope-specific observed home-delivery route value changes.",
    "",
    paste0("| Alternative | Allocation | Physical distance | Activity factor | Km per allocated alternative | Weighted contribution | Contribution across ", survey_n, " order-equivalents |"),
    "|---|---:|---:|---:|---:|---:|---:|",
    component_lines(central_components),
    "",
    sprintf("- Store contribution: `%.6f`.", full_store$weighted_vehicle_km_per_original_ccny_order),
    sprintf("- Home-delivery contribution: `%.6f × %.6f = %.6f`.", central_home$fractional_allocation_pct / 100, central_home$physical_distance_km_per_allocated_option, central_home$weighted_vehicle_km_per_original_ccny_order),
    sprintf("- Total without CCNY: `%.6f + %.6f + 0 + 0 + 0 = %.6f`.", full_store$weighted_vehicle_km_per_original_ccny_order, central_home$weighted_vehicle_km_per_original_ccny_order, central$counterfactual_vehicle_km_per_original_ccny_order),
    sprintf("- Survey-total check: `(%.6f store + %.6f home) / %d = %.6f vehicle-km per order-equivalent`.", full_store$vehicle_km_for_survey_order_equivalents, central_home$vehicle_km_for_survey_order_equivalents, survey_n, central$counterfactual_vehicle_km_per_original_ccny_order),
    "",
    "## Step 5: Current CCNY Comparator",
    "",
    "The current-footprint calculation is separate from the without-CCNY allocation. It adds survey-estimated marginal customer car travel to the unchanged observed CCNY Level 3 route KPI.",
    "",
    "### How customer travel to the CCNY pickup point is calculated",
    "",
    paste0("- **Dedicated car trips:** reported one-way travel-time band midpoint × ", current_footprint_scenario$car_speed_kmh, " km/h × the observed number of car legs. A respondent using a car in both directions contributes two legs; a respondent using a car in only one direction contributes one leg."),
    paste0("- **Travel-time bands:** categorical times are converted to midpoints. The source-owner-approved primary interpretation treats SPSS code 4 as 21-40 minutes with a ", current_footprint_scenario$time_code4_midpoint_min, "-minute midpoint."),
    paste0("- **Combined trips:** only the reported additional time attributable to collecting the CCNY order is counted: no extra time = 0, less than 10 minutes = ", current_footprint_scenario$combined_less_than_10_midpoint_min, " minutes, and more than 10 minutes = ", current_footprint_scenario$combined_more_than_10_assumed_min, " minutes."),
    paste0("- **Mixed car/non-car combined trips:** ", 100 * current_footprint_scenario$mixed_mode_car_time_share, "% of additional time is assigned to car."),
    "",
    "| Respondent contribution | Included respondents | Primary calculation rule | Total customer vehicle-km |",
    "|---|---:|---|---:|",
    current_breakdown_lines,
    sprintf("| **Total included** | **%d** | Sum of respondent-level contributions | **%.6f** |", sum(current_breakdown_n), sum(current_breakdown_km)),
    "",
    paste0(current_unknown_note, " Thus, ", current_breakdown_n[[1]], " non-car respondents plus ", sum(current_breakdown_n[-1]), " included car users give ", sum(current_breakdown_n), " eligible order-equivalents."),
    "",
    sprintf("- Survey marginal customer travel: `%.6f total vehicle-km / %d eligible order-equivalents = %.6f km/order-equivalent`.", current_survey$total_marginal_customer_car_km_in_survey, current_survey$n_analysis_eligible, current_survey$marginal_customer_car_km_per_order),
    sprintf("- Full Oslo/pilot current CCNY: `%.6f observed route-km/delivery + %.6f customer km = %.6f`.", full$observed_ccny_km_per_delivery, full$marginal_customer_car_km_per_current_ccny_order, full$current_ccny_footprint_km_per_delivery),
    sprintf("- Central 7 / 3 km current CCNY: `%.6f observed route-km/delivery + %.6f customer km = %.6f`.", central$observed_ccny_km_per_delivery, central$marginal_customer_car_km_per_current_ccny_order, central$current_ccny_footprint_km_per_delivery),
    "",
    paste0("The current calculation uses ", current_survey$n_analysis_eligible, " eligible responses, whereas the without-CCNY allocation uses ", counterfactual_answered_n, " counterfactual respondents. The denominators are deliberately reported separately and are not pooled."),
    "",
    "## Step 6: Primary Comparison",
    "",
    "| Scope | Current CCNY | Without CCNY | Without minus current | Current/without ratio |",
    "|---|---:|---:|---:|---:|",
    sprintf("| Full Oslo/pilot | %.6f | %.6f | **+%.6f** | %.6f |", full$current_ccny_footprint_km_per_delivery, full$counterfactual_vehicle_km_per_original_ccny_order, full$exploratory_counterfactual_minus_current_km_per_order, full$exploratory_current_to_counterfactual_ratio),
    sprintf("| Central 7 / 3 km | %.6f | %.6f | **+%.6f** | %.6f |", central$current_ccny_footprint_km_per_delivery, central$counterfactual_vehicle_km_per_original_ccny_order, central$exploratory_counterfactual_minus_current_km_per_order, central$exploratory_current_to_counterfactual_ratio),
    "",
    "## One-Factor Sensitivities",
    "",
    "Only one store assumption changes at a time; the fractional questionnaire allocation and scope-specific home-delivery value remain fixed.",
    "",
    "| Scenario | Full without CCNY | Full minus current | Central without CCNY | Central minus current |",
    "|---|---:|---:|---:|---:|",
    sensitivity_lines,
    "",
    sprintf("- Central-seven nearest-store lower-bound sensitivity: %.6f without-CCNY vehicle-km per order-equivalent; counterfactual minus current = %+.6f.", central_nearest_comparison$counterfactual_vehicle_km_per_original_ccny_order, central_nearest_comparison$exploratory_counterfactual_minus_current_km_per_order),
    "",
    "All approved sensitivities retain a positive without-minus-current arithmetic difference. This demonstrates direction within the tested scenario set, not statistical or causal robustness.",
    "",
    "## Zero-Coded Components And Omitted Activity",
    "",
    "- **Post/parcel pickup:** 0 quantified km. Parcel-carrier vehicle-km and possible customer collection travel are omitted; zero does not mean no transport.",
    "- **No IKEA purchase:** 0 quantified IKEA-related km. A substitute purchase or trip to another retailer is possible but unmeasured.",
    paste0("- **Other:** 0 quantified km. ", other_selector_n, " central-seven respondents checked other, and no formal privacy-safe qualitative coding supports a distance estimate."),
    "- **Non-car store trips:** outside this vehicle-km calculation.",
    "",
    "When omitted activity would be non-negative, these zeros lower the quantified without-CCNY total. Other assumptions, including the full store roundtrip and origin proxies, should not be described as inherently conservative.",
    "",
    "## Where Every Input Can Be Audited",
    "",
    "- Questionnaire wording and source labels: `outputs/03_cleaned_data/audit/survey_question_map.csv`.",
    "- Clean respondent-level analysis variables: `outputs/07_analysis_ready/data/customer_behavior/customer_survey_respondent_themes.csv`.",
    "- Raw checkbox counts: `outputs/08_exploratory_analysis/customer_behavior/tables/counterfactual_choice_summary.csv`.",
    "- Current-footprint respondent calculation: `outputs/08_exploratory_analysis/customer_behavior/current_footprint_v2/tables/customer_current_footprint_survey_scenarios.csv`.",
    "- Billingstad/Furuset public routing values: `outputs/08_exploratory_analysis/customer_behavior/counterfactual_v2/audit/counterfactual_v2_store_route_audit.csv`.",
    "- Store-distance summaries: `outputs/08_exploratory_analysis/customer_behavior/counterfactual_v2/tables/counterfactual_v2_store_distance_summary.csv`.",
    "- Store car-share numerators and denominators: `outputs/08_exploratory_analysis/customer_behavior/counterfactual_v2/audit/counterfactual_v2_store_car_share_audit.csv`.",
    "- Complete component arithmetic: `outputs/08_exploratory_analysis/customer_behavior/counterfactual_v2/tables/counterfactual_v2_components.csv`.",
    "- Current/counterfactual comparison: `outputs/08_exploratory_analysis/customer_behavior/counterfactual_v2/tables/counterfactual_v2_level3_comparison.csv`.",
    "- Canonical Level 3 inputs: `outputs/09_statistical_analysis/home_delivery_stop_number_sensitivity/tables/level3_p3_reporting_summary.csv`.",
    "",
    "## Report-Writing Boundary",
    "",
    "A defensible chapter description is that, under the approved exploratory assumptions, quantified current CCNY vehicle-km are lower than quantified without-CCNY vehicle-km in the central-seven publication scenario and the listed one-factor sensitivities. The chapter must also state the survey/order scaling, proxy origins, car-participation proxy, and zero-coded omissions.",
    "",
    "- Survey respondents are linked to pickup point and OrderId for eligibility, but not merged to operational route rows, home origins, or driver/register observations.",
    "- The central-seven survey allocation is publication-facing; its application to the full Oslo/pilot operational scope is supporting destination-geography-mismatched context.",
    "- The Level 3 operational baseline and P3 are unchanged.",
    "- This remains exploratory and is not ready for an emissions, causal, or final net-impact claim.",
    "- The earlier Billingstad-only first-pass files remain historical and are not overwritten."
  )
}

run_customer_counterfactual_v2 <- function(
    survey,
    pickup_context,
    level3_reporting_summary,
    current_footprint_level3_comparison,
    config = codezero_config()) {
  exploratory_dir <- file.path(
    codezero_output_stage_dir(config, "exploratory_analysis"),
    "customer_behavior",
    "counterfactual_v2"
  )
  sensitivity_dir <- file.path(
    codezero_output_stage_dir(config, "sensitivity_validation"),
    "customer_behavior",
    "counterfactual_v2"
  )
  decision_briefs_dir <- file.path(
    codezero_output_stage_dir(config, "decision_outputs"),
    "briefs"
  )
  tables_dir <- file.path(exploratory_dir, "tables")
  audit_dir <- file.path(exploratory_dir, "audit")
  docs_dir <- file.path(exploratory_dir, "docs")
  sensitivity_tables_dir <- file.path(sensitivity_dir, "tables")
  for (directory in c(
    tables_dir,
    audit_dir,
    docs_dir,
    sensitivity_tables_dir,
    decision_briefs_dir
  )) {
    dir.create(directory, recursive = TRUE, showWarnings = FALSE)
  }

  themes <- build_customer_survey_respondent_themes(survey)
  store_route_audit <- build_counterfactual_v2_store_route_audit(pickup_context, config)
  store_distance_summary <- build_counterfactual_v2_store_distance_summary(store_route_audit)
  store_car_share_audit <- build_counterfactual_v2_store_car_share_audit(themes)
  scenario_spec <- counterfactual_v2_scenario_spec(store_car_share_audit)
  current_footprint_scenario <- customer_current_footprint_scenario_spec()
  current_footprint_scenario <- current_footprint_scenario[
    current_footprint_scenario$scenario_id == "primary",
    ,
    drop = FALSE
  ]
  current_footprint_components <- build_customer_current_footprint_components(
    survey,
    current_footprint_scenario
  )
  allocation <- build_customer_travel_counterfactual_allocation_review(
    build_counterfactual_choice_summary(themes),
    themes
  )
  components <- build_counterfactual_v2_components(
    themes,
    level3_reporting_summary,
    store_distance_summary,
    scenario_spec
  )
  comparison <- build_counterfactual_v2_level3_comparison(
    components,
    current_footprint_level3_comparison
  )
  assumptions <- build_counterfactual_v2_assumption_audit()
  notes <- build_counterfactual_v2_notes(
    components,
    comparison,
    store_car_share_audit,
    store_distance_summary
  )
  brief <- build_counterfactual_v2_brief(
    comparison,
    components,
    allocation,
    store_car_share_audit,
    store_distance_summary,
    store_route_audit,
    current_footprint_level3_comparison,
    current_footprint_components,
    current_footprint_scenario
  )

  write.csv(
    components,
    file.path(tables_dir, "counterfactual_v2_components.csv"),
    row.names = FALSE
  )
  write.csv(
    comparison,
    file.path(tables_dir, "counterfactual_v2_level3_comparison.csv"),
    row.names = FALSE
  )
  write.csv(
    store_distance_summary,
    file.path(tables_dir, "counterfactual_v2_store_distance_summary.csv"),
    row.names = FALSE
  )
  write.csv(
    store_route_audit,
    file.path(audit_dir, "counterfactual_v2_store_route_audit.csv"),
    row.names = FALSE
  )
  write.csv(
    store_car_share_audit,
    file.path(audit_dir, "counterfactual_v2_store_car_share_audit.csv"),
    row.names = FALSE
  )
  write.csv(
    scenario_spec,
    file.path(audit_dir, "counterfactual_v2_scenario_spec.csv"),
    row.names = FALSE
  )
  write.csv(
    assumptions,
    file.path(audit_dir, "counterfactual_v2_assumption_audit.csv"),
    row.names = FALSE
  )
  write.csv(
    comparison[comparison$scenario_role == "one_factor_sensitivity", , drop = FALSE],
    file.path(sensitivity_tables_dir, "counterfactual_v2_level3_sensitivity.csv"),
    row.names = FALSE
  )
  writeLines(notes, file.path(docs_dir, "counterfactual_v2_notes.md"))
  writeLines(
    brief,
    file.path(decision_briefs_dir, "customer_behavior_counterfactual_vehicle_km_v2.md")
  )

  list(
    claim_family = "customer_behavior_without_ccny_counterfactual",
    hypothesis_id = "H-B4_counterfactual_choice",
    components = components,
    level3_comparison = comparison,
    store_route_audit = store_route_audit,
    store_distance_summary = store_distance_summary,
    store_car_share_audit = store_car_share_audit,
    scenario_spec = scenario_spec,
    assumption_audit = assumptions,
    notes = notes,
    brief = brief,
    output_dir = exploratory_dir,
    sensitivity_output_dir = sensitivity_dir
  )
}
