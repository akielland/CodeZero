raw_source_paths <- function(config = codezero_config()) {
  raw_dir <- config$raw_dir

  list(
    ccny_orders_path = file.path(raw_dir, "Code Zero Ordre data (Okt 2025-April 2026).xlsx"),
    home_delivery_dir = file.path(raw_dir, "Hjemmelevering Okt 2025-April 2026"),
    route_orders_path = file.path(raw_dir, "RouteOrders_okt 2025-Jan 2026.xlsx"),
    survey_path = file.path(raw_dir, "survey.sav"),
    survey_order_match_path = file.path(raw_dir, "Rådatafil_270326_TME.xlsx"),
    pickup_context_path = file.path(raw_dir, "Pick up point context.csv"),
    driver_observations_path = file.path(raw_dir, "Sjåfør registrering av kunder Code Zero (Oct-Dec 2025)(Aggregert).csv")
  )
}

read_ccny_orders <- function(path) {
  sheets <- readxl::excel_sheets(path)
  week_sheets <- sheets[grepl("^Uke", sheets)]

  dfs <- lapply(week_sheets, function(sheet) {
    df <- readxl::read_excel(path, sheet = sheet, .name_repair = "unique_quiet")
    if (!"OrderId" %in% names(df) || nrow(df) == 0) {
      return(NULL)
    }
    df$source_sheet <- sheet
    df
  })

  dplyr::bind_rows(dfs)
}

read_home_delivery_orders <- function(path) {
  files <- list.files(path, pattern = "\\.xlsx$", full.names = TRUE)
  files <- files[!grepl("^~\\$", basename(files))]

  dfs <- lapply(files, function(file) {
    df <- readxl::read_excel(file, sheet = "Sheet1", .name_repair = "unique_quiet")
    df$source_file <- basename(file)
    df
  })

  dplyr::bind_rows(dfs)
}

read_semicolon_csv <- function(path, encoding = "ISO-8859-1") {
  readr::read_delim(
    path,
    delim = ";",
    locale = readr::locale(encoding = encoding),
    show_col_types = FALSE,
    progress = FALSE
  )
}

load_raw_data <- function(config = codezero_config()) {
  paths <- raw_source_paths(config)

  missing_sources <- unlist(paths, use.names = TRUE)[!file.exists(unlist(paths, use.names = TRUE))]
  if (length(missing_sources) > 0) {
    stop(
      "Missing raw source file(s): ",
      paste(names(missing_sources), collapse = ", "),
      call. = FALSE
    )
  }

  data <- list(
    source_paths = paths,
    ccny_orders = read_ccny_orders(paths$ccny_orders_path),
    home_delivery = read_home_delivery_orders(paths$home_delivery_dir),
    route_orders = readxl::read_excel(paths$route_orders_path, sheet = "Sheet1", .name_repair = "unique_quiet"),
    survey = haven::read_sav(paths$survey_path),
    survey_order_match = readxl::read_excel(paths$survey_order_match_path, sheet = "Worksheet", .name_repair = "unique_quiet"),
    pickup_context = read_semicolon_csv(paths$pickup_context_path),
    driver_observations = read_semicolon_csv(paths$driver_observations_path)
  )

  # This is a light S3 class label. The object is still just a normal R list,
  # but the label lets tests and later helper functions recognize that it is
  # the loaded CodeZero raw-data bundle.
  class(data) <- c("codezero_raw_data", class(data))
  data
}
