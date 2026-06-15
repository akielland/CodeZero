customer_behavior_metrics <- function(analysis_tables,
                                      config = codezero_config(),
                                      operational_efficiency = NULL) {
  ensure_codezero_output_stage(config, "analysis_ready", subdirs = c("data", "audit", "docs"))
  ensure_codezero_output_stage(config, "exploratory_analysis", subdirs = c("tables", "figures", "audit", "docs"))

  analysis_ready_data_dir <- codezero_analysis_ready_topic_dir(config, "data", "customer_behavior")
  analysis_ready_audit_dir <- codezero_analysis_ready_topic_dir(config, "audit", "customer_behavior")
  analysis_ready_docs_dir <- codezero_analysis_ready_topic_dir(config, "docs", "customer_behavior")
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
    counterfactual_choice_summary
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
  ccny_home_delivery_vehicle_km_per_order_comparison_notes <- build_ccny_home_delivery_vehicle_km_per_order_comparison_notes(
    ccny_home_delivery_vehicle_km_per_order_comparison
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
    ccny_customer_pickup_vehicle_km_first_pass_notes,
    file.path(docs_dir, "ccny_customer_pickup_vehicle_km_first_pass_notes.md")
  )
  writeLines(
    ccny_home_delivery_vehicle_km_per_order_comparison_notes,
    file.path(docs_dir, "ccny_home_delivery_vehicle_km_per_order_comparison_notes.md")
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
    ccny_home_delivery_vehicle_km_per_order_comparison_notes = ccny_home_delivery_vehicle_km_per_order_comparison_notes,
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
  if (!is.null(analysis_tables) && !is.null(analysis_tables$clean_survey$survey_clean)) {
    return(analysis_tables$clean_survey$survey_clean)
  }
  path <- file.path(codezero_output_stage_dir(config, "cleaned_data", "data"), "survey_clean.csv")
  if (!file.exists(path)) {
    stop("Missing cleaned survey table: ", path, call. = FALSE)
  }
  read.csv(path, check.names = FALSE)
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
      "survey_clean_source"
    ),
    row_grain = c(
      "one row per survey response",
      "one row per checked respondent-checkbox option",
      "one row per raw survey response"
    ),
    rows = c(nrow(survey_respondent_themes), nrow(survey_checkbox_long), nrow(survey)),
    source = c("outputs/03_cleaned_data/data/survey_clean.csv", "outputs/03_cleaned_data/data/survey_clean.csv", "data/raw/survey.sav"),
    assumptions = c(
      "SPSS value labels are converted to readable fields while numeric scale values are retained for satisfaction and NPS.",
      "Unchecked checkbox options are omitted from the long table; use the question map and respondent table for denominators.",
      "Raw SPSS labels are the authority for question text, value labels, and checkbox identification."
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
    "- Open text remains in `survey_clean.csv` for manual qualitative review and is not summarized in the analysis-ready respondent table.",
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
        grepl("counterfactual", scenario_domain) ~ "Raw checkbox share is retained here; use the counterfactual allocation review before forcing shares to sum to 100.",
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

build_customer_travel_counterfactual_allocation_review <- function(counterfactual_choice_summary) {
  total_checked <- sum(counterfactual_choice_summary$n, na.rm = TRUE)
  counterfactual_choice_summary |>
    dplyr::mutate(
      raw_response_share_pct = pct,
      normalized_checked_allocation_pct = if (total_checked > 0) round(100 * n / total_checked, 1) else NA_real_,
      allocation_method = "normalize_checked_options_to_100_for_review",
      allocation_status = "candidate_not_approved",
      ready_for_emissions_claim = FALSE,
      allocation_caveat = "Respondents could select multiple counterfactual options; normalized checked-option shares are a modelling convenience, not observed behavior."
    ) |>
    dplyr::select(
      counterfactual_option,
      source_column,
      n,
      denominator,
      raw_response_share_pct,
      normalized_checked_allocation_pct,
      allocation_method,
      allocation_status,
      ready_for_emissions_claim,
      allocation_caveat
    ) |>
    dplyr::arrange(dplyr::desc(raw_response_share_pct), counterfactual_option)
}

build_customer_travel_assumption_decisions <- function(themes,
                                                       counterfactual_allocation_review) {
  fossil_count <- sum(themes$pickup_used_fossil_car == 1, na.rm = TRUE)
  electric_count <- sum(themes$pickup_used_electric_car == 1, na.rm = TRUE)
  car_selection_count <- fossil_count + electric_count
  fossil_share <- if (car_selection_count > 0) round(100 * fossil_count / car_selection_count, 1) else NA_real_
  electric_share <- if (car_selection_count > 0) round(100 * electric_count / car_selection_count, 1) else NA_real_
  normalized_counterfactual_sum <- round(
    sum(counterfactual_allocation_review$normalized_checked_allocation_pct, na.rm = TRUE),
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
      "Normalized checked-option counterfactual allocation review."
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
      "Use normalized checked-option allocation for first counterfactual vehicle-km scenario, while retaining raw response shares for audit."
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
      "Multiple-response survey answers forced to 100 only for scenario arithmetic; not observed behavior."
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
  normalized_sum <- round(sum(counterfactual_allocation_review$normalized_checked_allocation_pct, na.rm = TRUE), 1)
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
    "- For counterfactual choices, raw response shares are preserved and a separate normalized checked-option allocation is provided only as a modelling candidate.",
    "",
    "## Counterfactual Allocation Issue",
    "",
    paste0("- Largest raw counterfactual option: ", top_counterfactual$counterfactual_option, " at ", top_counterfactual$raw_response_share_pct, "% of respondents."),
    paste0("- Normalized checked-option allocation sums to approximately ", normalized_sum, "%."),
    "- This normalization is not a behavioral truth; it is a candidate rule for forcing multiple-response answers into a scenario allocation.",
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
    value <- counterfactual_allocation_review$normalized_checked_allocation_pct[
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
      "customer_travel_counterfactual_allocation_review.csv",
      "customer_travel_counterfactual_allocation_review.csv",
      "customer_travel_counterfactual_allocation_review.csv",
      "customer_travel_counterfactual_allocation_review.csv",
      "customer_travel_counterfactual_allocation_review.csv",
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
      "candidate_normalized_allocation",
      "candidate_normalized_allocation",
      "candidate_normalized_allocation",
      "candidate_normalized_allocation_zero_distance",
      "candidate_normalized_allocation",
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
  counterfactual_sum <- round(sum(counterfactual_allocation_review$normalized_checked_allocation_pct, na.rm = TRUE), 1)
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
    paste0("- Normalized counterfactual checked-option allocation sums to approximately ", counterfactual_sum, "%."),
    "- The normalized allocation is a candidate modelling allocation, not observed behavior.",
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

build_ccny_home_delivery_vehicle_km_per_order_comparison_notes <- function(comparison_table) {
  row_by_name <- function(name) {
    comparison_table[comparison_table$comparison_row == name, , drop = FALSE]
  }
  home <- row_by_name("home_delivery_route_only")
  ccny_route_only <- row_by_name("ccny_route_only")
  ccny_baseline <- row_by_name("ccny_with_customer_pickup_baseline")
  ccny_low <- row_by_name("ccny_with_customer_pickup_low")
  ccny_high <- row_by_name("ccny_with_customer_pickup_high")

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
    "## First-Pass Results",
    "",
    paste0("- Home delivery route-only vehicle-km per order: ", home$vehicle_km_per_order, "."),
    paste0("- CCNY route-only vehicle-km per order: ", ccny_route_only$vehicle_km_per_order, "."),
    paste0("- CCNY with customer pickup, low scenario: ", ccny_low$vehicle_km_per_order, " vehicle-km per order."),
    paste0("- CCNY with customer pickup, baseline scenario: ", ccny_baseline$vehicle_km_per_order, " vehicle-km per order."),
    paste0("- CCNY with customer pickup, high scenario: ", ccny_high$vehicle_km_per_order, " vehicle-km per order."),
    paste0("- Baseline CCNY with customer pickup is ", ccny_baseline$ratio_vs_home_delivery_km_per_order, " times the home-delivery route-only km per order."),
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
    paste0("- Pickup points are close to public transport in the context file: median closest PT distance is ", pt_median, " meters."),
    paste0("- Driver observations cover ", driver_orders, " observed orders and record ", driver_walked, "% walking, ", driver_cycled, "% cycling, and ", driver_car, "% car."),
    "",
    "## Output Tables",
    "",
    "- `survey_response_overview.csv`",
    "- `survey_single_choice_distributions.csv`",
    "- `survey_checkbox_distributions.csv`",
    "- `pickup_context_summary.csv`",
    "- `pickup_context_sites.csv`",
    "- `driver_observation_summary.csv`",
    "- `driver_observation_location_summary.csv`",
    "",
    "## Caveats",
    "",
    "- Survey percentages are descriptive and use all 141 survey rows as the denominator for checkbox questions.",
    "- Driver-observation percentages use the aggregated order count as denominator and should be treated as observed pickup behavior, not a complete survey substitute.",
    "- Pickup-point context is site-level context and is not yet joined to individual survey respondents."
  )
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
