clean_survey <- function(raw_data, config = codezero_config()) {
  ensure_codezero_output_stage(config, "cleaned_data")
  data_dir <- codezero_output_stage_dir(config, "cleaned_data", "data")
  audit_dir <- codezero_output_stage_dir(config, "cleaned_data", "audit")

  survey_clean <- raw_data$survey
  pickup_context_clean <- clean_pickup_context(raw_data$pickup_context)
  driver_observations_cleaning <- clean_driver_observations(raw_data$driver_observations)
  driver_observations_clean <- driver_observations_cleaning$clean
  driver_observations_excluded <- driver_observations_cleaning$excluded

  variable_profile <- build_survey_variable_profile(survey_clean)
  checkbox_checks <- build_survey_checkbox_checks(survey_clean)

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
    driver_observations_excluded,
    file.path(audit_dir, "driver_observations_excluded_rows.csv"),
    row.names = FALSE
  )

  list(
    purpose = "Clean labelled survey and customer-observation data for descriptive analysis.",
    survey_clean = survey_clean,
    pickup_context_clean = pickup_context_clean,
    driver_observations_clean = driver_observations_clean,
    driver_observations_excluded_rows = driver_observations_excluded,
    survey_variable_profile = variable_profile,
    survey_checkbox_checks = checkbox_checks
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
