clean_survey <- function(raw_data, config = codezero_config()) {
  ensure_codezero_output_stage(config, "cleaned_data")
  data_dir <- codezero_output_stage_dir(config, "cleaned_data", "data")
  audit_dir <- codezero_output_stage_dir(config, "cleaned_data", "audit")

  survey_clean <- raw_data$survey
  survey_scope <- build_survey_central7_scope(
    survey_clean,
    raw_data$survey_order_linkage
  )
  survey_analysis <- survey_scope$survey_analysis
  pickup_context_clean <- clean_pickup_context(raw_data$pickup_context)
  driver_observations_cleaning <- clean_driver_observations(raw_data$driver_observations)
  driver_observations_clean <- driver_observations_cleaning$clean
  driver_observations_excluded <- driver_observations_cleaning$excluded

  variable_profile <- build_survey_variable_profile(survey_clean)
  checkbox_checks <- build_survey_checkbox_checks(survey_clean)
  question_map <- build_survey_question_map(survey_clean)
  checkbox_group_profile <- build_survey_checkbox_group_profile(question_map, survey_clean)
  survey_readiness_note <- build_survey_cleaning_readiness_note(
    survey_clean,
    question_map,
    checkbox_group_profile,
    survey_scope
  )

  write.csv(
    survey_clean,
    file.path(data_dir, "survey_clean.csv"),
    row.names = FALSE
  )
  write.csv(
    pickup_context_clean,
    file.path(data_dir, "pickup_context_clean.csv"),
    row.names = FALSE
  )
  write.csv(
    driver_observations_clean,
    file.path(data_dir, "driver_observations_clean.csv"),
    row.names = FALSE
  )
  write.csv(
    variable_profile,
    file.path(audit_dir, "survey_variable_profile.csv"),
    row.names = FALSE
  )
  write.csv(
    checkbox_checks,
    file.path(audit_dir, "survey_checkbox_checks.csv"),
    row.names = FALSE
  )
  write.csv(
    question_map,
    file.path(audit_dir, "survey_question_map.csv"),
    row.names = FALSE
  )
  write.csv(
    checkbox_group_profile,
    file.path(audit_dir, "survey_checkbox_group_profile.csv"),
    row.names = FALSE
  )
  write.csv(
    survey_scope$scope_audit,
    file.path(audit_dir, "survey_central7_scope_audit.csv"),
    row.names = FALSE
  )
  write.csv(
    survey_scope$scope_counts,
    file.path(audit_dir, "survey_central7_scope_counts.csv"),
    row.names = FALSE
  )
  write.csv(
    survey_scope$linkage_checks,
    file.path(audit_dir, "survey_central7_linkage_checks.csv"),
    row.names = FALSE
  )
  write.csv(
    driver_observations_excluded,
    file.path(audit_dir, "driver_observations_excluded_rows.csv"),
    row.names = FALSE
  )
  writeLines(
    survey_readiness_note,
    file.path(codezero_output_stage_dir(config, "cleaned_data", "docs"), "survey_cleaning_readiness.md")
  )

  list(
    purpose = "Clean labelled survey and customer-observation data for descriptive analysis.",
    survey_clean = survey_clean,
    survey_analysis = survey_analysis,
    survey_central7_scope_audit = survey_scope$scope_audit,
    survey_central7_scope_counts = survey_scope$scope_counts,
    survey_central7_linkage_checks = survey_scope$linkage_checks,
    pickup_context_clean = pickup_context_clean,
    driver_observations_clean = driver_observations_clean,
    driver_observations_excluded_rows = driver_observations_excluded,
    survey_variable_profile = variable_profile,
    survey_checkbox_checks = checkbox_checks,
    survey_question_map = question_map,
    survey_checkbox_group_profile = checkbox_group_profile,
    survey_cleaning_readiness = survey_readiness_note
  )
}

build_survey_central7_scope <- function(survey, survey_order_linkage) {
  required_survey <- c("Vrid", "Vstatus")
  required_linkage <- c("Response ID", "Status", "Leveringspunkt")
  if (!all(required_survey %in% names(survey))) {
    stop("Survey central-seven scoping requires Vrid and Vstatus.", call. = FALSE)
  }
  if (is.null(survey_order_linkage) || !all(required_linkage %in% names(survey_order_linkage))) {
    stop(
      "Survey central-seven scoping requires Response ID, Status, and Leveringspunkt from Rådatafil_270326_TME.xlsx.",
      call. = FALSE
    )
  }

  linkage <- as.data.frame(survey_order_linkage, stringsAsFactors = FALSE)
  linkage$response_id <- trimws(as.character(linkage[["Response ID"]]))
  linkage$response_status <- trimws(as.character(linkage[["Status"]]))
  complete_linkage <- linkage[linkage$response_status == "Complete", , drop = FALSE]
  duplicate_complete_ids <- unique(
    complete_linkage$response_id[duplicated(complete_linkage$response_id)]
  )
  if (length(duplicate_complete_ids) > 0) {
    stop("Complete survey linkage contains duplicate Response IDs.", call. = FALSE)
  }

  survey_ids <- trimws(as.character(survey$Vrid))
  matched_index <- match(survey_ids, complete_linkage$response_id)
  classified <- dplyr::bind_rows(lapply(
    complete_linkage[["Leveringspunkt"]][matched_index],
    classify_pickup_area_ccny_collection_address
  ))

  scope_audit <- data.frame(
    response_id = survey_ids,
    survey_status = as.character(survey$Vstatus),
    linkage_status = complete_linkage$response_status[matched_index],
    pickup_point_name = classified$pickup_point_name,
    pickup_point_match_status = classified$match_status,
    included_in_central_7 = classified$included_in_central_7,
    stringsAsFactors = FALSE
  )
  scope_audit$analysis_scope_status <- dplyr::case_when(
    is.na(matched_index) ~ "not_matched_to_complete_linkage_row",
    is.na(scope_audit$included_in_central_7) ~ "unclassified_pickup_point",
    scope_audit$included_in_central_7 ~ "included_central_7",
    TRUE ~ "excluded_cancelled_edge_site"
  )
  scope_audit$exclusion_reason <- ifelse(
    scope_audit$included_in_central_7 %in% TRUE,
    NA_character_,
    ifelse(
      scope_audit$included_in_central_7 %in% FALSE,
      "pickup point outside current central-seven publication scope",
      "missing or unclassified pickup-point linkage"
    )
  )

  observed_complete <- sum(complete_linkage$response_status == "Complete")
  observed_matched <- sum(!is.na(matched_index))
  observed_unknown <- sum(is.na(scope_audit$included_in_central_7))
  observed_included <- sum(scope_audit$included_in_central_7 %in% TRUE)
  observed_excluded <- sum(scope_audit$included_in_central_7 %in% FALSE)
  linkage_checks <- data.frame(
    check_id = c(
      "complete_linkage_rows",
      "survey_rows",
      "survey_rows_matched_once",
      "unclassified_survey_pickup_points",
      "central7_included_rows",
      "cancelled_edge_site_excluded_rows"
    ),
    expected_value = c(141L, 141L, 141L, 0L, 122L, 19L),
    observed_value = c(
      observed_complete,
      nrow(survey),
      observed_matched,
      observed_unknown,
      observed_included,
      observed_excluded
    ),
    stringsAsFactors = FALSE
  )
  linkage_checks$passed <- linkage_checks$expected_value == linkage_checks$observed_value
  if (!all(linkage_checks$passed)) {
    failed <- linkage_checks$check_id[!linkage_checks$passed]
    stop(
      "Survey central-seven linkage validation failed: ",
      paste(failed, collapse = ", "),
      call. = FALSE
    )
  }

  scope_counts <- scope_audit |>
    dplyr::count(
      pickup_point_name,
      included_in_central_7,
      analysis_scope_status,
      name = "survey_respondents"
    ) |>
    dplyr::arrange(dplyr::desc(included_in_central_7), pickup_point_name)

  list(
    survey_analysis = survey[scope_audit$included_in_central_7 %in% TRUE, , drop = FALSE],
    scope_audit = scope_audit,
    scope_counts = scope_counts,
    linkage_checks = linkage_checks
  )
}

clean_pickup_context <- function(pickup_context) {
  pickup_context |>
    dplyr::mutate(
      population_within_250m = as.numeric(population_within_250m),
      population_within_1km = as.numeric(population_within_1km),
      dist_to_bus_m = as.numeric(dist_to_bus_m),
      dist_to_closest_PT = as.numeric(dist_to_closest_PT)
    )
}

clean_driver_observations <- function(driver_observations) {
  data <- as.data.frame(driver_observations, stringsAsFactors = FALSE)
  parsed_dates <- parse_clean_driver_observation_date(data$Dato)
  source_week_num <- clean_driver_source_week(data$source_sheet)
  expected_year <- ifelse(source_week_num >= 42, 2025L, 2026L)
  parsed_year <- as.integer(format(parsed_dates$date, "%Y"))
  year_outside_expected <- !is.na(parsed_year) &
    parsed_year != expected_year &
    !(source_week_num == 1 & parsed_year == 2025L)
  date_quality <- dplyr::case_when(
    is.na(data$Dato) | trimws(as.character(data$Dato)) == "" ~ "missing_raw_date",
    is.na(parsed_dates$date) ~ "unparsed_raw_date",
    year_outside_expected ~ "parsed_date_outside_expected_year",
    source_week_num == 1 & parsed_year == 2025L ~ "valid_week_1_december_2025_date",
    TRUE ~ "parsed_date_ok"
  )

  clean <- data.frame(
    source_sheet = data$source_sheet,
    source_row_number = as.integer(data$source_row_number),
    source_week_num = source_week_num,
    expected_year = expected_year,
    location = trimws(as.character(driver_column(data, "Loaksjon"))),
    raw_observation_date = as.character(driver_column(data, "Dato")),
    observation_date = parsed_dates$date,
    date_parse_status = parsed_dates$status,
    date_quality = date_quality,
    orders = clean_driver_number(driver_column(data, "Antall ordrer")),
    walked = clean_driver_number(driver_column(data, "Gikk")),
    cycled = clean_driver_number(driver_column(data, "Syklet")),
    could_not_carry_order = clean_driver_number(driver_column(data, "Fikk ikke ordren med seg")),
    drove_car = clean_driver_number(driver_column(data, "Kjørte Bil")),
    unknown = clean_driver_number(driver_column(data, "Vet ikke")),
    not_picked_up = clean_driver_number(driver_column(data, "Hentet ikke")),
    cancelled = clean_driver_number(driver_column(data, c("Kansellert", "Kanselert", "Kanssellert"))),
    stringsAsFactors = FALSE
  )

  clean$raw_location <- clean$location
  clean$location <- standardize_driver_location(clean$location)
  clean$location[clean$location == ""] <- NA_character_
  valid_date <- clean$date_quality %in% c("parsed_date_ok", "valid_week_1_december_2025_date")
  clean$observation_date[!valid_date] <- as.Date(NA)
  count_columns <- c("walked", "cycled", "could_not_carry_order", "drove_car", "unknown", "not_picked_up", "cancelled")
  for (column in count_columns) {
    clean[[column]][is.na(clean[[column]])] <- 0
  }

  clean$exclusion_reason <- dplyr::case_when(
    is.na(clean$location) ~ "excluded_missing_location_total_or_blank_row",
    is.na(clean$orders) | clean$orders <= 0 ~ "excluded_missing_or_zero_order_count",
    TRUE ~ NA_character_
  )

  list(
    clean = clean |>
      dplyr::filter(is.na(exclusion_reason)) |>
      dplyr::select(-exclusion_reason),
    excluded = clean |>
      dplyr::filter(!is.na(exclusion_reason))
  )
}

standardize_driver_location <- function(location) {
  normalized <- trimws(as.character(location))
  normalized <- dplyr::recode(
    normalized,
    "Grønland, Holendergata" = "Grønland, Hollendergata",
    "Grûnerløkka, Sofienberggata" = "Grünerløkka, Sofienberggata",
    "Hauketo, Nedre Prinsdalsvei" = "Hauketo, Nedre prinsdalsvei",
    .default = normalized
  )
  normalized
}

driver_column <- function(data, choices) {
  existing <- choices[choices %in% names(data)]
  if (length(existing) == 0) {
    return(rep(NA_character_, nrow(data)))
  }
  values <- data[[existing[[1]]]]
  if (length(existing) == 1) {
    return(values)
  }
  for (column in existing[-1]) {
    values <- dplyr::coalesce(values, data[[column]])
  }
  values
}

clean_driver_number <- function(x) {
  out <- suppressWarnings(as.numeric(as.character(x)))
  out
}

clean_driver_source_week <- function(source_sheet) {
  as.integer(sub(".*?(\\d+).*", "\\1", source_sheet))
}

parse_clean_driver_observation_date <- function(x) {
  status <- rep(NA_character_, length(x))
  out <- rep(as.Date(NA), length(x))
  x_chr <- trimws(as.character(x))
  x_chr[x_chr == ""] <- NA_character_

  numeric_like <- !is.na(x_chr) & grepl("^[0-9]+(\\.[0-9]+)?$", x_chr)
  out[numeric_like] <- as.Date(suppressWarnings(as.numeric(x_chr[numeric_like])), origin = "1899-12-30")
  status[numeric_like & !is.na(out)] <- "parsed_excel_serial_text"

  remaining <- !is.na(x_chr) & is.na(out)
  for (format in c("%Y-%m-%d", "%d.%m.%Y", "%m/%d/%Y", "%d/%m/%Y")) {
    if (!any(remaining)) break
    idx <- which(remaining)
    candidate <- suppressWarnings(as.Date(x_chr[idx], format = format))
    parsed <- !is.na(candidate)
    out[idx[parsed]] <- candidate[parsed]
    status[idx[parsed]] <- paste0("parsed_text_", format)
    remaining <- !is.na(x_chr) & is.na(out)
  }

  status[is.na(status) & !is.na(x_chr)] <- "unparsed_text"
  list(date = out, status = status)
}

build_survey_variable_profile <- function(survey) {
  data.frame(
    column = names(survey),
    label = vapply(survey, survey_variable_label, character(1)),
    class = vapply(survey, function(x) paste(class(x), collapse = "/"), character(1)),
    missing = vapply(survey, function(x) sum(is_survey_missing_value(x)), integer(1)),
    missing_pct = round(vapply(survey, function(x) mean(is_survey_missing_value(x)), numeric(1)) * 100, 1),
    distinct_values = vapply(
      survey,
      function(x) dplyr::n_distinct(x[!is_survey_missing_value(x)]),
      integer(1)
    ),
    has_value_labels = vapply(survey, function(x) !is.null(attr(x, "labels")), logical(1)),
    is_checkbox = vapply(survey, is_survey_checkbox, logical(1)),
    stringsAsFactors = FALSE
  )
}

build_survey_checkbox_checks <- function(survey) {
  checkbox_columns <- names(survey)[vapply(survey, is_survey_checkbox, logical(1))]
  if (length(checkbox_columns) == 0) {
    return(data.frame())
  }

  dplyr::bind_rows(lapply(checkbox_columns, function(column) {
    values <- as.numeric(survey[[column]])
    invalid <- !is.na(values) & !values %in% c(0, 1)
    data.frame(
      column = column,
      label = survey_variable_label(survey[[column]]),
      checked = sum(values == 1, na.rm = TRUE),
      unchecked = sum(values == 0, na.rm = TRUE),
      missing = sum(is.na(values)),
      invalid_values = sum(invalid),
      stringsAsFactors = FALSE
    )
  }))
}

build_survey_question_map <- function(survey) {
  rows <- lapply(seq_along(names(survey)), function(i) {
    column <- names(survey)[[i]]
    values <- survey[[column]]
    label <- normalize_survey_text(survey_variable_label(values))
    checkbox <- is_survey_checkbox(values)
    value_labels <- survey_value_label_string(values)
    question_text <- if (checkbox) survey_checkbox_question_text(label) else label
    option_text <- if (checkbox) survey_checkbox_option_text(label) else NA_character_

    data.frame(
      source_position = i,
      column = column,
      theme = classify_survey_theme(column),
      variable_role = classify_survey_variable_role(column),
      question_group = survey_question_group_id(column),
      question_text = question_text,
      option_text = option_text,
      variable_label = label,
      value_labels = value_labels,
      is_checkbox = checkbox,
      is_open_text = is_survey_open_text(values),
      missing = sum(is_survey_missing_value(values)),
      missing_pct = round(mean(is_survey_missing_value(values)) * 100, 1),
      distinct_values = dplyr::n_distinct(values[!is_survey_missing_value(values)]),
      analysis_note = survey_variable_analysis_note(column),
      stringsAsFactors = FALSE
    )
  })

  dplyr::bind_rows(rows) |>
    dplyr::arrange(theme, question_group, column)
}

build_survey_checkbox_group_profile <- function(question_map, survey) {
  checkbox_map <- question_map[question_map$is_checkbox, , drop = FALSE]
  if (nrow(checkbox_map) == 0) {
    return(data.frame())
  }

  groups <- split(checkbox_map, checkbox_map$question_group)
  dplyr::bind_rows(lapply(groups, function(group) {
    columns <- group$column
    checked_matrix <- as.data.frame(lapply(columns, function(column) as.numeric(survey[[column]]) == 1))
    names(checked_matrix) <- columns
    checked_count <- rowSums(checked_matrix, na.rm = TRUE)
    data.frame(
      question_group = group$question_group[[1]],
      theme = group$theme[[1]],
      question_text = group$question_text[[1]],
      checkbox_columns = nrow(group),
      options = paste(group$option_text, collapse = " | "),
      respondents_with_any_checked = sum(checked_count > 0, na.rm = TRUE),
      respondents_with_multiple_checked = sum(checked_count > 1, na.rm = TRUE),
      max_checked_by_respondent = max(checked_count, na.rm = TRUE),
      mutually_exclusive_in_practice = all(checked_count <= 1, na.rm = TRUE),
      stringsAsFactors = FALSE
    )
  })) |>
    dplyr::arrange(theme, question_group)
}

build_survey_cleaning_readiness_note <- function(survey,
                                                 question_map,
                                                 checkbox_group_profile,
                                                 survey_scope = NULL) {
  theme_counts <- question_map |>
    dplyr::count(theme, name = "variables") |>
    dplyr::arrange(theme)
  theme_lines <- paste0("- ", theme_counts$theme, ": ", theme_counts$variables, " variables")
  checkbox_lines <- paste0(
    "- ",
    checkbox_group_profile$question_group,
    ": ",
    checkbox_group_profile$checkbox_columns,
    " options; ",
    checkbox_group_profile$respondents_with_any_checked,
    " respondents with at least one checked option"
  )

  c(
    "# Survey Cleaning Readiness",
    "",
    "## Scope",
    "",
    paste0("- Raw survey rows: ", nrow(survey), "."),
    if (!is.null(survey_scope)) paste0(
      "- Central-seven analysis rows: ",
      nrow(survey_scope$survey_analysis),
      "; excluded cancelled-edge-site rows: ",
      sum(survey_scope$scope_audit$included_in_central_7 %in% FALSE),
      "."
    ) else NULL,
    paste0("- Raw survey columns: ", ncol(survey), "."),
    paste0("- Labelled checkbox columns: ", sum(question_map$is_checkbox), "."),
    paste0("- Checkbox question groups: ", nrow(checkbox_group_profile), "."),
    "",
    "## Variable Themes",
    "",
    theme_lines,
    "",
    "## Checkbox Groups",
    "",
    checkbox_lines,
    "",
    "## Recommended Analysis-Ready Tables",
    "",
    "- Respondent-level survey theme table: one row per response, with readable labelled fields and key theme flags for satisfaction, NPS, transport, counterfactual choice, message recall, environmental belief, and demographics/car access.",
    "- Survey checkbox-long table: one row per respondent-option for checked checkbox choices, preserving the source column, question group, option label, and theme.",
    "- Survey question map: one row per source variable, retaining the SPSS question label, value labels, checkbox grouping, theme, and analysis note.",
    "",
    "## VDS Position",
    "",
    "This step is source understanding and cleaning readiness. It should support later exploratory analysis, but it does not interpret customer behavior or make causal claims."
  )
}

is_survey_missing_value <- function(x) {
  if (is.character(x)) {
    return(is.na(x) | x == "")
  }
  is.na(x)
}

survey_variable_label <- function(x) {
  label <- attr(x, "label")
  if (is.null(label) || is.na(label)) {
    return("")
  }
  as.character(label)
}

is_survey_checkbox <- function(x) {
  labels <- attr(x, "labels")
  if (is.null(labels)) {
    return(FALSE)
  }
  identical(sort(unname(as.numeric(labels))), c(0, 1)) &&
    all(c("Unchecked", "Checked") %in% names(labels))
}

is_survey_open_text <- function(x) {
  is.null(attr(x, "labels")) && (is.character(x) || inherits(x, "character"))
}

survey_value_label_string <- function(x) {
  labels <- attr(x, "labels")
  if (is.null(labels)) {
    return("")
  }
  paste(paste0(as.numeric(labels), "=", names(labels)), collapse = " | ")
}

survey_question_group_id <- function(column) {
  group <- sub("O[[:alnum:]]+(Othr)?$", "", column)
  if (identical(group, column)) {
    return(column)
  }
  group
}

survey_checkbox_question_text <- function(label) {
  parts <- strsplit(label, ":", fixed = TRUE)[[1]]
  if (length(parts) < 2) {
    return(label)
  }
  normalize_survey_text(paste(parts[-1], collapse = ":"))
}

survey_checkbox_option_text <- function(label) {
  parts <- strsplit(label, ":", fixed = TRUE)[[1]]
  normalize_survey_text(parts[[1]])
}

normalize_survey_text <- function(x) {
  x <- as.character(x)
  x <- gsub(intToUtf8(160), " ", x, fixed = TRUE)
  x <- gsub("[[:space:]]+", " ", x)
  trimws(x)
}

classify_survey_variable_role <- function(column) {
  if (grepl("^V", column)) {
    return("survey_admin_metadata")
  }
  if (grepl("Othr$", column) || column %in% c("var107", "var77", "var43", "Vcomment")) {
    return("open_text")
  }
  if (grepl("O[0-9]+", column)) {
    return("checkbox_option")
  }
  "single_choice_or_scale"
}

classify_survey_theme <- function(column) {
  if (grepl("^V", column) || column %in% c("var43")) {
    return("survey_admin_provenance")
  }
  if (column %in% c("var106", "var90", "var76", "var91", "var74", "var75", "var77")) {
    return("satisfaction_nps_experience")
  }
  if (column %in% c("var101O322", "var101O323", "var101O324", "var101O325", "var101O326",
                    "var101O327", "var101O328", "var101O329", "var101O330", "var101O331",
                    "var101O332", "var101O333", "var101O334", "var101O335", "var100O306",
                    "var100O307", "var100O308", "var100O309", "var100O310", "var100O311",
                    "var100O312", "var100O313", "var100O314", "var100O315", "var100O316",
                    "var100O317", "var100O318", "var100O319", "var109", "var86", "var88",
                    "var108")) {
    return("transport_to_pickup")
  }
  if (grepl("^var103", column)) {
    return("counterfactual_choice")
  }
  if (grepl("^var97|^var98|^var99", column) || column %in% c("var18", "var112")) {
    return("communication_message_recall")
  }
  if (column %in% c("var71", "var72", "var60", "var61", "var64", "var65", "var66", "var67", "var104", "var107")) {
    return("environmental_belief_choice_motives")
  }
  if (column %in% c("var4", "var5", "var78")) {
    return("demographics_car_access")
  }
  "unclassified_review"
}

survey_variable_analysis_note <- function(column) {
  theme <- classify_survey_theme(column)
  switch(
    theme,
    survey_admin_provenance = "Use for provenance, response status, and submission timing; avoid personal identifiers in analysis outputs.",
    satisfaction_nps_experience = "Candidate outcome/experience measure for descriptive survey reporting.",
    transport_to_pickup = "Key input for customer travel mode and trip-purpose assumptions; checkbox questions may have multiple selections.",
    counterfactual_choice = "Key input for what customers say they would have chosen if CCNY was unavailable.",
    communication_message_recall = "Use to describe awareness and recall of CCNY/environmental messages.",
    environmental_belief_choice_motives = "Use to describe stated environmental belief and decision factors.",
    demographics_car_access = "Use for respondent context and subgroup checks; keep descriptive unless design supports stronger claims.",
    "Needs manual review before use in analysis."
  )
}
