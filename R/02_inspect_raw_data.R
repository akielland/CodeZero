inspect_raw_data <- function(raw_data, config = codezero_config()) {
  out_dir <- file.path(config$output_dir, "02_raw_profiles")
  dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

  paths <- unlist(raw_data$source_paths %||% raw_source_paths(config), use.names = TRUE)
  source_profile <- data.frame(
    source = names(paths),
    path = unname(paths),
    exists = file.exists(paths),
    stringsAsFactors = FALSE
  )

  data_objects <- raw_data[setdiff(names(raw_data), "source_paths")]
  object_profile <- data.frame(
    object = names(data_objects),
    class = vapply(data_objects, function(x) paste(class(x), collapse = "/"), character(1)),
    rows = vapply(data_objects, nrow, integer(1)),
    columns = vapply(data_objects, ncol, integer(1)),
    stringsAsFactors = FALSE
  )

  write.csv(source_profile, file.path(out_dir, "raw_source_availability.csv"), row.names = FALSE)
  write.csv(object_profile, file.path(out_dir, "raw_object_profile.csv"), row.names = FALSE)

  list(
    source_profile = source_profile,
    object_profile = object_profile
  )
}

`%||%` <- function(x, y) {
  if (is.null(x)) y else x
}
