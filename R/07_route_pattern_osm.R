openrouteservice_key_status <- function(env_var = "OPENROUTESERVICE_API_KEY") {
  key <- Sys.getenv(env_var, unset = "")
  data.frame(
    env_var = env_var,
    key_found = nzchar(key),
    key_character_count = ifelse(nzchar(key), nchar(key), 0L),
    stringsAsFactors = FALSE
  )
}

require_openrouteservice_key <- function(env_var = "OPENROUTESERVICE_API_KEY") {
  key <- Sys.getenv(env_var, unset = "")
  if (!nzchar(key)) {
    stop(
      paste0(
        "Missing ", env_var, ". Add it to a local .Renviron file as ",
        env_var, "=your_key_here, then restart R or run readRenviron('.Renviron')."
      ),
      call. = FALSE
    )
  }
  key
}

split_route_stop_addresses <- function(stop_addresses) {
  if (is.na(stop_addresses) || stop_addresses == "") {
    return(character(0))
  }
  trimws(unlist(strsplit(stop_addresses, "\\|", fixed = FALSE)))
}

build_ccny_route_pattern_address_list <- function(patterns) {
  addresses <- unique(c(
    patterns$origin_address,
    unlist(lapply(patterns$stop_addresses, split_route_stop_addresses))
  ))
  addresses <- addresses[!is.na(addresses) & addresses != ""]
  data.frame(
    address_id = sprintf("address_%03d", seq_along(addresses)),
    address = addresses,
    stringsAsFactors = FALSE
  )
}

build_openrouteservice_geocode_request <- function(address, api_key = "<OPENROUTESERVICE_API_KEY>") {
  httr2::request("https://api.openrouteservice.org/geocode/search") |>
    httr2::req_url_query(
      api_key = api_key,
      text = address,
      size = 1,
      `boundary.country` = "NO"
    ) |>
    httr2::req_user_agent("CodeZero route distance validation")
}

geocode_openrouteservice_address <- function(address, api_key = require_openrouteservice_key()) {
  response <- build_openrouteservice_geocode_request(address, api_key) |>
    httr2::req_perform()
  parsed <- httr2::resp_body_json(response, simplifyVector = FALSE)

  if (length(parsed$features) == 0) {
    return(data.frame(
      address = address,
      longitude = NA_real_,
      latitude = NA_real_,
      geocode_status = "no_result",
      geocode_label = NA_character_,
      stringsAsFactors = FALSE
    ))
  }

  feature <- parsed$features[[1]]
  data.frame(
    address = address,
    longitude = feature$geometry$coordinates[[1]],
    latitude = feature$geometry$coordinates[[2]],
    geocode_status = "ok",
    geocode_label = feature$properties$label %||% NA_character_,
    stringsAsFactors = FALSE
  )
}

geocode_openrouteservice_addresses <- function(addresses, api_key = require_openrouteservice_key(), delay_seconds = 0.2) {
  results <- vector("list", length(addresses))
  for (i in seq_along(addresses)) {
    address <- addresses[[i]]
    results[[i]] <- tryCatch(
      geocode_openrouteservice_address(address, api_key = api_key),
      error = function(err) {
        data.frame(
          address = address,
          longitude = NA_real_,
          latitude = NA_real_,
          geocode_status = "error",
          geocode_label = NA_character_,
          geocode_error = conditionMessage(err),
          stringsAsFactors = FALSE
        )
      }
    )
    if (!"geocode_error" %in% names(results[[i]])) {
      results[[i]]$geocode_error <- NA_character_
    }
    if (delay_seconds > 0 && i < length(addresses)) {
      Sys.sleep(delay_seconds)
    }
  }
  dplyr::bind_rows(results)
}

build_ccny_route_pattern_geocoding_audit <- function(
  pattern_path,
  output_path,
  manual_override_path = "data/metadata/ccny_geocoding_manual_overrides.csv",
  api_key = require_openrouteservice_key()
) {
  patterns <- read.csv(pattern_path, stringsAsFactors = FALSE)
  address_list <- build_ccny_route_pattern_address_list(patterns)
  geocoded <- geocode_openrouteservice_addresses(address_list$address, api_key = api_key)
  if (file.exists(manual_override_path)) {
    manual_overrides <- read.csv(manual_override_path, stringsAsFactors = FALSE)
  } else {
    manual_overrides <- data.frame(
      address = character(),
      manual_longitude = numeric(),
      manual_latitude = numeric(),
      manual_coordinate_source = character(),
      manual_override_reason = character(),
      stringsAsFactors = FALSE
    )
  }
  audit <- address_list |>
    dplyr::left_join(geocoded, by = "address") |>
    dplyr::rename(
      ors_longitude = longitude,
      ors_latitude = latitude
    ) |>
    dplyr::left_join(manual_overrides, by = "address") |>
    dplyr::mutate(
      address_sent_to_api = address,
      ors_returned_label = geocode_label,
      final_longitude = dplyr::coalesce(manual_longitude, ors_longitude),
      final_latitude = dplyr::coalesce(manual_latitude, ors_latitude),
      coordinate_source = dplyr::case_when(
        !is.na(manual_longitude) & !is.na(manual_latitude) ~ manual_coordinate_source,
        geocode_status == "ok" ~ "openrouteservice",
        TRUE ~ NA_character_
      ),
      geocode_provider = "openrouteservice",
      geocode_country_boundary = "NO",
      sent_has_house_number = grepl("\\b[0-9]+\\b", address_sent_to_api),
      returned_label_has_house_number = grepl("\\b[0-9]+[A-Za-z]?\\b", ors_returned_label),
      geocode_audit_flag = dplyr::case_when(
        geocode_status != "ok" ~ "check_no_result_or_error",
        is.na(geocode_label) | geocode_label == "" ~ "check_missing_label",
        !is.na(manual_longitude) & !is.na(manual_latitude) ~ "manual_coordinate_override_applied",
        !is.na(manual_override_reason) & manual_override_reason != "" ~ "openrouteservice_coordinate_manually_accepted",
        sent_has_house_number & !returned_label_has_house_number ~ "check_house_number_missing_in_returned_label",
        TRUE ~ "check_label_and_coordinates"
      )
    ) |>
    dplyr::select(
      address_id,
      address,
      address_sent_to_api,
      final_longitude,
      final_latitude,
      coordinate_source,
      ors_longitude,
      ors_latitude,
      geocode_status,
      ors_returned_label,
      geocode_error,
      manual_longitude,
      manual_latitude,
      manual_coordinate_source,
      manual_override_reason,
      geocode_provider,
      geocode_country_boundary,
      geocode_audit_flag
    )
  write.csv(audit, output_path, row.names = FALSE)
  audit
}

build_openrouteservice_directions_request <- function(coordinates, api_key = "<OPENROUTESERVICE_API_KEY>") {
  httr2::request("https://api.openrouteservice.org/v2/directions/driving-car") |>
    httr2::req_headers(
      Authorization = api_key,
      Accept = "application/json"
    ) |>
    httr2::req_body_json(list(
      coordinates = coordinates,
      units = "km"
    )) |>
    httr2::req_user_agent("CodeZero route distance validation")
}

build_pattern_coordinates <- function(pattern_row, geocoded_addresses) {
  route_addresses <- c(
    pattern_row$origin_address,
    split_route_stop_addresses(pattern_row$stop_addresses),
    pattern_row$origin_address
  )
  matched <- geocoded_addresses[match(route_addresses, geocoded_addresses$address), ]
  longitude <- if ("final_longitude" %in% names(matched)) matched$final_longitude else matched$longitude
  latitude <- if ("final_latitude" %in% names(matched)) matched$final_latitude else matched$latitude
  if (any(is.na(longitude) | is.na(latitude))) {
    stop("Missing coordinates for one or more route addresses.", call. = FALSE)
  }
  Map(c, longitude, latitude)
}

route_openrouteservice_pattern <- function(pattern_row, geocoded_addresses, api_key = require_openrouteservice_key()) {
  coordinates <- build_pattern_coordinates(pattern_row, geocoded_addresses)
  response <- build_openrouteservice_directions_request(coordinates, api_key) |>
    httr2::req_perform()
  parsed <- httr2::resp_body_json(response, simplifyVector = FALSE)

  summary <- parsed$routes[[1]]$summary
  data.frame(
    ccny_route_pattern_id = pattern_row$ccny_route_pattern_id,
    osm_route_distance_km = summary$distance,
    osm_route_duration_min = summary$duration / 60,
    osm_route_provider = "openrouteservice",
    osm_route_profile = "driving-car",
    osm_route_status = "ok",
    osm_route_error = NA_character_,
    stringsAsFactors = FALSE
  )
}

route_openrouteservice_patterns <- function(patterns, geocoded_addresses, api_key = require_openrouteservice_key(), delay_seconds = 0.2) {
  results <- vector("list", nrow(patterns))
  for (i in seq_len(nrow(patterns))) {
    pattern_row <- patterns[i, ]
    results[[i]] <- tryCatch(
      route_openrouteservice_pattern(pattern_row, geocoded_addresses, api_key = api_key),
      error = function(err) {
        data.frame(
          ccny_route_pattern_id = pattern_row$ccny_route_pattern_id,
          osm_route_distance_km = NA_real_,
          osm_route_duration_min = NA_real_,
          osm_route_provider = "openrouteservice",
          osm_route_profile = "driving-car",
          osm_route_status = "error",
          osm_route_error = conditionMessage(err),
          stringsAsFactors = FALSE
        )
      }
    )
    if (delay_seconds > 0 && i < nrow(patterns)) {
      Sys.sleep(delay_seconds)
    }
  }
  dplyr::bind_rows(results) |>
    dplyr::mutate(osm_distance_retrieved_at = format(Sys.time(), "%Y-%m-%d %H:%M:%S %Z"))
}

append_openrouteservice_distances_to_patterns <- function(
  pattern_path,
  geocoding_audit_path,
  output_path = pattern_path,
  api_key = require_openrouteservice_key()
) {
  patterns <- read.csv(pattern_path, stringsAsFactors = FALSE)
  geocoded_addresses <- read.csv(geocoding_audit_path, stringsAsFactors = FALSE)
  route_results <- route_openrouteservice_patterns(patterns, geocoded_addresses, api_key = api_key)

  osm_columns <- c(
    "osm_route_distance_km",
    "osm_route_duration_min",
    "osm_route_provider",
    "osm_route_profile",
    "osm_route_status",
    "osm_route_error",
    "osm_distance_retrieved_at"
  )
  patterns <- patterns[, setdiff(names(patterns), osm_columns), drop = FALSE]
  enriched <- patterns |>
    dplyr::left_join(route_results, by = "ccny_route_pattern_id") |>
    add_osm_current_distance_comparison()

  write.csv(enriched, output_path, row.names = FALSE)
  enriched
}

add_osm_current_distance_comparison <- function(patterns) {
  if (!all(c("route_distance_km_current_median", "osm_route_distance_km") %in% names(patterns))) {
    return(patterns)
  }
  patterns |>
    dplyr::mutate(
      current_median_minus_osm_km = route_distance_km_current_median - osm_route_distance_km,
      current_median_vs_osm_abs_diff_km = abs(current_median_minus_osm_km),
      current_median_vs_osm_pct_diff = current_median_minus_osm_km / osm_route_distance_km,
      current_median_vs_osm_ratio = route_distance_km_current_median / osm_route_distance_km,
      current_vs_osm_distance_flag = dplyr::case_when(
        is.na(route_distance_km_current_median) | is.na(osm_route_distance_km) ~ "missing_comparison",
        current_median_vs_osm_abs_diff_km > 25 | abs(current_median_vs_osm_pct_diff) > 0.50 ~ "large_difference",
        current_median_vs_osm_abs_diff_km > 10 | abs(current_median_vs_osm_pct_diff) > 0.25 ~ "moderate_difference",
        TRUE ~ "small_difference"
      )
    )
}

parse_pickup_context_coordinates <- function(coordinates) {
  vapply(coordinates, parse_single_pickup_coordinate, numeric(2))
}

parse_single_pickup_coordinate <- function(coordinate) {
  coordinate <- trimws(as.character(coordinate))
  if (grepl(",", coordinate, fixed = TRUE) && !grepl("°", coordinate, fixed = TRUE)) {
    parts <- as.numeric(trimws(strsplit(coordinate, ",", fixed = TRUE)[[1]]))
    return(c(latitude = parts[[1]], longitude = parts[[2]]))
  }

  matches <- gregexpr("([0-9]+)°([0-9]+)'([0-9.]+)\"([NSEW])", coordinate, perl = TRUE)
  pieces <- regmatches(coordinate, matches)[[1]]
  parsed <- vapply(pieces, function(piece) {
    parts <- regmatches(piece, regexec("([0-9]+)°([0-9]+)'([0-9.]+)\"([NSEW])", piece, perl = TRUE))[[1]]
    value <- as.numeric(parts[[2]]) + as.numeric(parts[[3]]) / 60 + as.numeric(parts[[4]]) / 3600
    if (parts[[5]] %in% c("S", "W")) {
      value <- -value
    }
    value
  }, numeric(1))
  c(latitude = parsed[[1]], longitude = parsed[[2]])
}

build_pickup_context_site_address_map <- function() {
  data.frame(
    name = c(
      "Ullern Idrettspark",
      "Bjølsen",
      "Frognerbadet parkering",
      "Hauketo stasjon parkering",
      "Rosenholm",
      "Grønland",
      "Grûnerløkka",
      "Torshov",
      "Majorstuen",
      "Stortorvet"
    ),
    address = c(
      "Lysehagan 61 0383 Oslo, Norway",
      "Bjølsengata 1 0469 Oslo, Norway",
      "Middelthuns Gate 28 0368 Oslo, Norway",
      "Nedre Prinsdals Vei 5 1266 Oslo, Norway",
      "Holmliaveien 75 1255 Oslo, Norway",
      "Hollendergata 10 0190 Oslo, Norway",
      "Sofienberggata 8 0551 Oslo, Norway",
      "Vogts Gate 53 0477 Oslo, Norway",
      "Bogstadveien 8 0355 Oslo, Norway",
      "Stortorvet 7 0155 Oslo, Norway"
    ),
    stringsAsFactors = FALSE
  )
}

build_ccny_geocoding_context_comparison <- function(
  geocoding_audit_path,
  pickup_context,
  output_path = "outputs/05_external_enrichment/audit/ccny_route_pattern_geocoding_context_comparison.csv"
) {
  geocoding_audit <- read.csv(geocoding_audit_path, stringsAsFactors = FALSE)
  site_map <- build_pickup_context_site_address_map()
  parsed <- t(parse_pickup_context_coordinates(pickup_context$coordinates))
  pickup_context$name <- trimws(pickup_context$name)
  pickup_context$context_latitude <- parsed[, "latitude"]
  pickup_context$context_longitude <- parsed[, "longitude"]

  comparison <- site_map |>
    dplyr::left_join(pickup_context, by = "name") |>
    dplyr::left_join(
      geocoding_audit |>
        dplyr::select(
          address,
          final_longitude,
          final_latitude,
          coordinate_source,
          ors_returned_label,
          geocode_audit_flag
        ),
      by = "address"
    ) |>
    dplyr::mutate(
      context_vs_final_distance_m = haversine_distance_m(
        context_longitude,
        context_latitude,
        final_longitude,
        final_latitude
      ),
      context_comparison_flag = dplyr::case_when(
        is.na(final_longitude) | is.na(context_longitude) ~ "missing_coordinate",
        context_vs_final_distance_m > 500 ~ "large_difference_check",
        context_vs_final_distance_m > 100 ~ "moderate_difference_check",
        TRUE ~ "close_match"
      )
    ) |>
    dplyr::select(
      name,
      address,
      context_longitude,
      context_latitude,
      final_longitude,
      final_latitude,
      context_vs_final_distance_m,
      context_comparison_flag,
      coordinate_source,
      ors_returned_label,
      geocode_audit_flag
    )

  write.csv(comparison, output_path, row.names = FALSE)
  comparison
}

haversine_distance_m <- function(lon1, lat1, lon2, lat2) {
  radius_m <- 6371000
  to_rad <- pi / 180
  lon1 <- lon1 * to_rad
  lat1 <- lat1 * to_rad
  lon2 <- lon2 * to_rad
  lat2 <- lat2 * to_rad
  dlon <- lon2 - lon1
  dlat <- lat2 - lat1
  a <- sin(dlat / 2)^2 + cos(lat1) * cos(lat2) * sin(dlon / 2)^2
  2 * radius_m * atan2(sqrt(a), sqrt(1 - a))
}

`%||%` <- function(x, y) {
  if (is.null(x) || length(x) == 0) {
    y
  } else {
    x
  }
}
