pickup_area_coverage_estimates <- function(analysis_tables = NULL,
                                           customer_behavior = NULL,
                                           config = codezero_config(),
                                           radii_m = c(250, 500, 1000, 1500, 2000, 3000),
                                           grid_cell_size_m = 25) {
  ensure_codezero_output_stage(config, "analysis_ready", subdirs = c("data", "audit", "docs"))
  ensure_codezero_output_stage(config, "exploratory_analysis", subdirs = c("tables", "figures", "docs"))

  analysis_ready_data_dir <- codezero_analysis_ready_topic_dir(config, "data", "pickup_area_coverage")
  analysis_ready_docs_dir <- codezero_analysis_ready_topic_dir(config, "docs", "pickup_area_coverage")
  coverage_dir <- file.path(codezero_output_stage_dir(config, "exploratory_analysis"), "pickup_area_coverage")
  tables_dir <- file.path(coverage_dir, "tables")
  figures_dir <- file.path(coverage_dir, "figures")
  docs_dir <- file.path(coverage_dir, "docs")
  dir.create(tables_dir, recursive = TRUE, showWarnings = FALSE)
  dir.create(figures_dir, recursive = TRUE, showWarnings = FALSE)
  dir.create(docs_dir, recursive = TRUE, showWarnings = FALSE)

  pickup_context <- load_pickup_area_context(analysis_tables, customer_behavior, config)
  pickup_sites <- build_pickup_area_site_coordinates(pickup_context)
  projected_sites <- project_pickup_area_sites(pickup_sites)
  coverage_table <- build_pickup_area_coverage_table(projected_sites, radii_m, grid_cell_size_m)
  pairwise_distances <- build_pickup_area_pairwise_distances(projected_sites)
  coverage_notes <- build_pickup_area_coverage_notes(coverage_table, pairwise_distances)
  placement_optimization_notes <- build_pickup_point_placement_optimization_notes()
  coverage_figure <- build_pickup_area_coverage_figure(coverage_table, figures_dir)
  coverage_maps <- build_pickup_area_coverage_maps(
    projected_sites,
    radii_m = c(1000, 3000),
    grid_cell_size_m = grid_cell_size_m,
    figures_dir = figures_dir
  )

  write.csv(
    projected_sites,
    file.path(analysis_ready_data_dir, "ccny_pickup_points_with_coordinates.csv"),
    row.names = FALSE
  )
  write.csv(
    coverage_table,
    file.path(tables_dir, "ccny_pickup_area_coverage.csv"),
    row.names = FALSE
  )
  write.csv(
    pairwise_distances,
    file.path(tables_dir, "ccny_pickup_area_pairwise_distances.csv"),
    row.names = FALSE
  )
  writeLines(
    coverage_notes,
    file.path(docs_dir, "ccny_pickup_area_coverage_notes.md")
  )
  writeLines(
    placement_optimization_notes,
    file.path(docs_dir, "ccny_pickup_point_placement_optimization_notes.md")
  )
  writeLines(
    c(
      "# CCNY Pickup Area Coverage",
      "",
      "The analysis-ready site table stores parsed latitude/longitude and local projected metre coordinates used by the first-pass circular catchment estimate.",
      "",
      "- `outputs/07_analysis_ready/data/pickup_area_coverage/ccny_pickup_points_with_coordinates.csv`: one row per CCNY pickup point.",
      "- `outputs/08_exploratory_analysis/pickup_area_coverage/tables/ccny_pickup_area_coverage.csv`: gross and de-overlapped circular catchment areas.",
      "- `outputs/08_exploratory_analysis/pickup_area_coverage/tables/ccny_pickup_area_pairwise_distances.csv`: pairwise straight-line distances between pickup points.",
      "- `outputs/08_exploratory_analysis/pickup_area_coverage/figures/ccny_pickup_area_map_1km.png`: primary 1 km coverage map.",
      "- `outputs/08_exploratory_analysis/pickup_area_coverage/figures/ccny_pickup_area_map_3km.png`: 3 km sensitivity coverage map.",
      "- `outputs/08_exploratory_analysis/pickup_area_coverage/docs/ccny_pickup_area_coverage_notes.md`: interpretation caveats and next steps.",
      "- `outputs/08_exploratory_analysis/pickup_area_coverage/docs/ccny_pickup_point_placement_optimization_notes.md`: methodology note for interpreting overlap metrics and planning future pickup-point placement optimization.",
      "",
      "These outputs are not clipped to an official Oslo municipality boundary and should be treated as exploratory."
    ),
    file.path(analysis_ready_docs_dir, "README.md")
  )

  list(
    claim_family = "pickup_area_coverage",
    purpose = "First-pass estimate of the geographic area covered by CCNY pickup-point catchments in Oslo.",
    pickup_sites = projected_sites,
    coverage_table = coverage_table,
    pairwise_distances = pairwise_distances,
    coverage_notes = coverage_notes,
    placement_optimization_notes = placement_optimization_notes,
    coverage_figure = coverage_figure,
    coverage_maps = coverage_maps,
    output_dir = coverage_dir
  )
}

load_pickup_area_context <- function(analysis_tables, customer_behavior, config) {
  if (!is.null(analysis_tables) && !is.null(analysis_tables$clean_survey$pickup_context_clean)) {
    return(analysis_tables$clean_survey$pickup_context_clean)
  }
  path <- file.path(codezero_output_stage_dir(config, "cleaned_data", "data"), "pickup_context_clean.csv")
  if (!file.exists(path)) {
    stop("Missing cleaned pickup context table: ", path, call. = FALSE)
  }
  read.csv(path, check.names = FALSE)
}

build_pickup_area_site_coordinates <- function(pickup_context) {
  required_columns <- c("site_id", "name", "coordinates")
  missing_columns <- setdiff(required_columns, names(pickup_context))
  if (length(missing_columns) > 0) {
    stop("Pickup context is missing required columns: ", paste(missing_columns, collapse = ", "), call. = FALSE)
  }

  parsed <- t(parse_pickup_area_coordinates(pickup_context$coordinates))
  sites <- data.frame(
    site_id = pickup_context$site_id,
    pickup_point_name = trimws(pickup_context$name),
    latitude = parsed[, "latitude"],
    longitude = parsed[, "longitude"],
    coordinate_source = "pickup_context_clean",
    stringsAsFactors = FALSE
  )
  excluded_from_central <- pickup_area_central_excluded_names()
  sites$central_7_role <- ifelse(
    sites$pickup_point_name %in% excluded_from_central,
    "excluded_from_central_7",
    "central_7_pickup_point"
  )
  sites$included_in_central_7 <- sites$central_7_role == "central_7_pickup_point"
  optional_columns <- intersect(
    c("population_within_250m", "population_within_1km", "dist_to_closest_PT", "dist_to_closest_pt_m", "parking_availability"),
    names(pickup_context)
  )
  if (length(optional_columns) > 0) {
    sites <- cbind(sites, pickup_context[, optional_columns, drop = FALSE])
  }
  sites
}

parse_pickup_area_coordinates <- function(coordinates) {
  vapply(coordinates, parse_single_pickup_area_coordinate, numeric(2))
}

parse_single_pickup_area_coordinate <- function(coordinate) {
  coordinate <- trimws(as.character(coordinate))
  if (is.na(coordinate) || coordinate == "") {
    return(c(latitude = NA_real_, longitude = NA_real_))
  }
  if (grepl(",", coordinate, fixed = TRUE) && !grepl("°", coordinate, fixed = TRUE)) {
    parts <- as.numeric(trimws(strsplit(coordinate, ",", fixed = TRUE)[[1]]))
    return(c(latitude = parts[[1]], longitude = parts[[2]]))
  }

  matches <- gregexpr("([0-9]+)°([0-9]+)'([0-9.]+)\"([NSEW])", coordinate, perl = TRUE)
  pieces <- regmatches(coordinate, matches)[[1]]
  if (length(pieces) != 2) {
    return(c(latitude = NA_real_, longitude = NA_real_))
  }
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

project_pickup_area_sites <- function(sites) {
  if (any(is.na(sites$latitude) | is.na(sites$longitude))) {
    stop("Pickup site coordinates could not be parsed for all rows.", call. = FALSE)
  }
  earth_radius_m <- 6371000
  lat0 <- mean(sites$latitude)
  lon0 <- mean(sites$longitude)
  to_rad <- pi / 180
  sites$projection_origin_latitude <- lat0
  sites$projection_origin_longitude <- lon0
  sites$x_m <- earth_radius_m * (sites$longitude - lon0) * to_rad * cos(lat0 * to_rad)
  sites$y_m <- earth_radius_m * (sites$latitude - lat0) * to_rad
  sites$projection_method <- "local_equirectangular_oslo_origin"
  sites
}

build_pickup_area_coverage_table <- function(projected_sites, radii_m, grid_cell_size_m) {
  groups <- pickup_area_group_definitions(projected_sites)
  rows <- lapply(names(groups), function(group_name) {
    group_sites <- groups[[group_name]]
    group_table <- build_pickup_area_coverage_table_for_group(group_sites, radii_m, grid_cell_size_m)
    group_table$pickup_point_group <- group_name
    group_table$pickup_point_group_definition <- pickup_area_group_definition_label(group_name)
    group_table
  })
  dplyr::bind_rows(rows) |>
    dplyr::select(
      pickup_point_group,
      pickup_point_group_definition,
      dplyr::everything()
    )
}

build_pickup_area_coverage_table_for_group <- function(projected_sites, radii_m, grid_cell_size_m) {
  radii_m <- sort(unique(as.numeric(radii_m)))
  if (any(is.na(radii_m)) || any(radii_m <= 0)) {
    stop("`radii_m` must contain positive numeric radii.", call. = FALSE)
  }
  if (!is.numeric(grid_cell_size_m) || length(grid_cell_size_m) != 1 || is.na(grid_cell_size_m) || grid_cell_size_m <= 0) {
    stop("`grid_cell_size_m` must be a positive numeric scalar.", call. = FALSE)
  }

  max_radius <- max(radii_m)
  x_seq <- seq(
    floor((min(projected_sites$x_m) - max_radius) / grid_cell_size_m) * grid_cell_size_m + grid_cell_size_m / 2,
    ceiling((max(projected_sites$x_m) + max_radius) / grid_cell_size_m) * grid_cell_size_m - grid_cell_size_m / 2,
    by = grid_cell_size_m
  )
  y_seq <- seq(
    floor((min(projected_sites$y_m) - max_radius) / grid_cell_size_m) * grid_cell_size_m + grid_cell_size_m / 2,
    ceiling((max(projected_sites$y_m) + max_radius) / grid_cell_size_m) * grid_cell_size_m - grid_cell_size_m / 2,
    by = grid_cell_size_m
  )
  grid <- expand.grid(x_m = x_seq, y_m = y_seq)
  min_distance_m <- rep(Inf, nrow(grid))
  for (i in seq_len(nrow(projected_sites))) {
    distance_m <- sqrt((grid$x_m - projected_sites$x_m[[i]])^2 + (grid$y_m - projected_sites$y_m[[i]])^2)
    min_distance_m <- pmin(min_distance_m, distance_m)
  }

  site_count <- nrow(projected_sites)
  pairwise_distances <- build_pickup_area_pairwise_distances(projected_sites)
  rows <- lapply(radii_m, function(radius_m) {
    covered_cells <- min_distance_m <= radius_m
    grid_union_area_km2 <- sum(covered_cells) * grid_cell_size_m^2 / 1e6
    gross_area_km2 <- site_count * pi * radius_m^2 / 1e6
    has_overlap <- any(pairwise_distances$straight_line_distance_m < 2 * radius_m)
    union_area_km2 <- if (has_overlap) {
      min(grid_union_area_km2, gross_area_km2)
    } else {
      gross_area_km2
    }
    overlap_removed_km2 <- max(gross_area_km2 - union_area_km2, 0)
    data.frame(
      catchment_radius_m = radius_m,
      pickup_point_count = site_count,
      gross_circular_area_km2 = round(gross_area_km2, 3),
      deoverlapped_union_area_km2 = round(union_area_km2, 3),
      overlap_removed_km2 = round(overlap_removed_km2, 3),
      overlap_removed_pct_of_gross = round(100 * overlap_removed_km2 / gross_area_km2, 1),
      equivalent_single_circle_radius_m = round(sqrt((union_area_km2 * 1e6) / pi), 0),
      grid_cell_size_m = grid_cell_size_m,
      grid_cells_evaluated = nrow(grid),
      radius_has_overlapping_site_pairs = has_overlap,
      coverage_method = "union_of_straight_line_circular_pickup_catchments",
      oslo_boundary_clip_status = "not_clipped_to_official_oslo_boundary",
      interpretation_status = "exploratory_first_pass_not_network_service_area",
      stringsAsFactors = FALSE
    )
  })

  dplyr::bind_rows(rows)
}

build_pickup_area_pairwise_distances <- function(projected_sites) {
  pairs <- utils::combn(seq_len(nrow(projected_sites)), 2)
  rows <- lapply(seq_len(ncol(pairs)), function(i) {
    a <- pairs[1, i]
    b <- pairs[2, i]
    distance_m <- sqrt(
      (projected_sites$x_m[[a]] - projected_sites$x_m[[b]])^2 +
        (projected_sites$y_m[[a]] - projected_sites$y_m[[b]])^2
    )
    data.frame(
      site_id_a = projected_sites$site_id[[a]],
      pickup_point_a = projected_sites$pickup_point_name[[a]],
      central_7_role_a = projected_sites$central_7_role[[a]],
      site_id_b = projected_sites$site_id[[b]],
      pickup_point_b = projected_sites$pickup_point_name[[b]],
      central_7_role_b = projected_sites$central_7_role[[b]],
      straight_line_distance_m = round(distance_m, 0),
      overlaps_at_250m_radius = distance_m < 500,
      overlaps_at_500m_radius = distance_m < 1000,
      overlaps_at_1km_radius = distance_m < 2000,
      overlaps_at_3km_radius = distance_m < 6000,
      stringsAsFactors = FALSE
    )
  })
  dplyr::bind_rows(rows) |>
    dplyr::arrange(straight_line_distance_m)
}

build_pickup_area_coverage_notes <- function(coverage_table, pairwise_distances) {
  all_10_1000 <- coverage_table[
    coverage_table$pickup_point_group == "all_10_pickup_points" &
      coverage_table$catchment_radius_m == 1000,
    ,
    drop = FALSE
  ]
  all_10_3000 <- coverage_table[
    coverage_table$pickup_point_group == "all_10_pickup_points" &
      coverage_table$catchment_radius_m == 3000,
    ,
    drop = FALSE
  ]
  central_7_1000 <- coverage_table[
    coverage_table$pickup_point_group == "central_7_pickup_points" &
      coverage_table$catchment_radius_m == 1000,
    ,
    drop = FALSE
  ]
  central_7_3000 <- coverage_table[
    coverage_table$pickup_point_group == "central_7_pickup_points" &
      coverage_table$catchment_radius_m == 3000,
    ,
    drop = FALSE
  ]
  closest_pair <- pairwise_distances[1, , drop = FALSE]
  one_km_overlap_pairs <- sum(pairwise_distances$overlaps_at_1km_radius, na.rm = TRUE)
  three_km_overlap_pairs <- sum(pairwise_distances$overlaps_at_3km_radius, na.rm = TRUE)

  c(
    "# CCNY Pickup Area Coverage: First-Pass Estimate",
    "",
    "## Definition",
    "",
    "Coverage is estimated as the union of straight-line circular catchments around the ten CCNY pickup points. This is a geographic approximation, not a walking-network or driving-network service area.",
    "",
    "The primary reporting radius is 1 km. A 3 km sensitivity radius is included because some survey responses indicate longer pickup travel distances.",
    "",
    "## Headline Estimates",
    "",
    paste0("- All 10 pickup points, 1 km radius: ", all_10_1000$deoverlapped_union_area_km2, " km2 after removing overlap; gross circular area is ", all_10_1000$gross_circular_area_km2, " km2."),
    paste0("- All 10 pickup points, 3 km radius: ", all_10_3000$deoverlapped_union_area_km2, " km2 after removing overlap; gross circular area is ", all_10_3000$gross_circular_area_km2, " km2."),
    paste0("- Central 7 pickup points, 1 km radius: ", central_7_1000$deoverlapped_union_area_km2, " km2 after removing overlap; gross circular area is ", central_7_1000$gross_circular_area_km2, " km2."),
    paste0("- Central 7 pickup points, 3 km radius: ", central_7_3000$deoverlapped_union_area_km2, " km2 after removing overlap; gross circular area is ", central_7_3000$gross_circular_area_km2, " km2."),
    paste0("- For all 10 pickup points at 1 km radius, overlap removes ", all_10_1000$overlap_removed_km2, " km2, or ", all_10_1000$overlap_removed_pct_of_gross, "% of gross circular area."),
    paste0("- The closest pair is ", closest_pair$pickup_point_a, " and ", closest_pair$pickup_point_b, " at about ", closest_pair$straight_line_distance_m, " m straight-line distance."),
    paste0("- ", one_km_overlap_pairs, " pickup-point pairs have overlapping 1 km circular catchments."),
    paste0("- ", three_km_overlap_pairs, " pickup-point pairs have overlapping 3 km circular catchments."),
    "",
    "## Grid Algorithm",
    "",
    "- Pickup-point latitude/longitude coordinates are converted to local metre coordinates using an Oslo-centred equirectangular approximation.",
    "- The calculation creates a grid of 25 m by 25 m cells around the pickup points.",
    "- For each cell, the algorithm measures the distance from the cell centre to every pickup point in the current group.",
    "- A cell is marked as covered if its centre is within the selected radius of at least one pickup point.",
    "- Each covered cell is counted once, even when it falls inside multiple overlapping pickup-point circles.",
    "- De-overlapped union area is calculated as covered cells multiplied by 625 m2, converted to km2.",
    "- Gross circular area is calculated separately as number of pickup points times pi times radius squared; overlap removed is gross area minus de-overlapped union area.",
    "",
    "## Caveats",
    "",
    "- The estimate is not clipped to an official Oslo municipality or Oslo-region boundary. Edge catchments near Hauketo/Rosenholm can extend outside the municipality or outside the operational Oslo framing.",
    "- Subtracting areas outside Oslo would require an official Oslo boundary polygon and GIS clipping, for example with `sf::st_intersection()` after creating proper buffer polygons.",
    "- Straight-line circles overstate reachable walking area where barriers, water, rail corridors, or street layout matter.",
    "- Population counts in the pickup-context source are point-level counts and can double count people where catchments overlap; this coverage table only de-overlaps area.",
    "- The grid approximation uses 25 m cells by default. This is sufficient for first-pass area estimates, but not a cadastral/GIS-quality measurement.",
    "",
    "## Next Step For A Stronger Claim",
    "",
    "Use an official Oslo boundary polygon and a walking-network isochrone source, then compute clipped service-area unions with `sf` or an equivalent GIS workflow."
  )
}

build_pickup_point_placement_optimization_notes <- function() {
  c(
    "# Pickup-Point Placement Optimization: Methodology Roadmap",
    "",
    "## Purpose",
    "",
    "This note explains why the current pickup-area coverage outputs report gross area, de-overlapped union area, and overlap removed. It also outlines how those descriptive metrics could become inputs to a future optimization analysis for CCNY pickup-point placement in Oslo.",
    "",
    "This is a methodology roadmap only. It does not recommend new pickup-point locations and does not run an optimization model.",
    "",
    "## Why Gross Area Is Calculated",
    "",
    "Gross circular area is the theoretical area covered if every pickup-point catchment were separate and did not overlap with any other pickup point.",
    "",
    "For a fixed catchment radius, the formula is:",
    "",
    "```text",
    "gross area = number of pickup points * pi * radius^2",
    "```",
    "",
    "This value is useful as a benchmark. It tells us the maximum possible geometric area from the chosen number of pickup points and catchment radius before accounting for clustering or overlap.",
    "",
    "## Why De-Overlapped Union Area Is Calculated",
    "",
    "De-overlapped union area is the estimated area covered by at least one pickup point. If a grid cell falls inside two or more pickup-point catchments, it is still counted only once.",
    "",
    "This is the better measure of actual geographic reach, because customers living in an overlapping area are not new area coverage for the second or third pickup point.",
    "",
    "## What Overlap Removed Means",
    "",
    "Overlap removed is calculated as:",
    "",
    "```text",
    "overlap removed = gross area - de-overlapped union area",
    "```",
    "",
    "This should be read as a redundancy or clustering indicator, not as a quality score by itself. A high overlap removed value means the pickup points are geographically close enough that part of their catchments serve the same area.",
    "",
    "Overlap is not automatically bad:",
    "",
    "- In central Oslo, overlap can be useful if demand density is high, customers walk or cycle, and multiple nearby pickup options reduce inconvenience.",
    "- In edge areas, overlap may be less useful if the goal is maximum geographic expansion.",
    "- If the goal is operational reliability, some overlap may provide resilience when one stop is unavailable or overloaded.",
    "- If the goal is broad access, high overlap can signal that some pickup points might be moved to increase coverage.",
    "",
    "The current overlap metrics therefore support discussion about placement, but they do not decide placement alone.",
    "",
    "## Optimization Methods To Consider",
    "",
    "### Maximal Covering Location Problem (MCLP)",
    "",
    "MCLP is the most natural first model for this project. It chooses a fixed number of pickup points to maximize weighted demand covered within a service radius, for example 1 km or 3 km.",
    "",
    "A simple version is:",
    "",
    "```text",
    "choose k pickup locations",
    "maximize sum of demand covered within radius R",
    "```",
    "",
    "This matches the current coverage logic, but upgrades grid cells from equal area units to weighted demand units. The model can compare the current CCNY layout with optimized alternatives for k = 7, k = 10, or k = 12.",
    "",
    "### p-Median",
    "",
    "The p-median problem chooses p facilities to minimize average demand-weighted travel distance. This is useful if the objective is not just coverage within a threshold, but reducing typical customer travel burden.",
    "",
    "### p-Center / k-Center",
    "",
    "The p-center or k-center problem chooses locations to minimize the worst-case distance from demand points to the nearest pickup point. This is useful for fairness or access guarantees, but it can place too much weight on remote low-demand areas unless demand and feasibility constraints are handled carefully.",
    "",
    "### Capacitated Facility Location",
    "",
    "A capacitated facility-location model adds operational constraints such as daily order capacity, van route time, loading feasibility, or service-window limits. This is more realistic for IKEA operations, but it requires more data and stronger assumptions.",
    "",
    "### Network Isochrone Analysis",
    "",
    "The current coverage estimate uses straight-line circular distance. A stronger future analysis should use walking-network distance or travel time, producing service areas based on the street network rather than circles. This matters because water, rail corridors, highways, steep terrain, and street layout can make straight-line distances misleading.",
    "",
    "## Data Needed For Future Optimization",
    "",
    "### Demand Data",
    "",
    "- Customer origins, postcode centroids, or population grid cells.",
    "- Weights for IKEA-relevant demand, not only total population.",
    "- Observed CCNY order volumes by pickup point.",
    "- Optional segmentation by order size, pickup mode, car access, or customer travel tolerance.",
    "",
    "### Candidate Location Data",
    "",
    "- Current pickup points.",
    "- Feasible van stopping and loading sites.",
    "- Potential future sites near transit, dense residential areas, high-order zones, or existing parking/loading infrastructure.",
    "- Site exclusion rules for unsafe, inaccessible, illegal, or operationally unsuitable stops.",
    "",
    "### Accessibility Data",
    "",
    "- Walking-network distances or travel times.",
    "- Public transport proximity.",
    "- Cycling accessibility if cycling is a relevant pickup mode.",
    "- Barriers such as water, rail, highways, steep terrain, and disconnected street networks.",
    "",
    "### Operational Constraints",
    "",
    "- Van route time and route sequencing constraints.",
    "- Daily order capacity at each pickup point.",
    "- Parking and loading feasibility.",
    "- Allowed service windows.",
    "- Staff/driver time and stop setup requirements.",
    "",
    "### Boundary And Geography Data",
    "",
    "- Official Oslo municipality or Oslo-region boundary.",
    "- Optional clipping of coverage areas outside the target region.",
    "- A documented rule for whether edge locations outside Oslo should count if they serve Oslo customers.",
    "",
    "## Suggested Analysis Roadmap",
    "",
    "### Phase 1: Improve Current Descriptive Coverage",
    "",
    "- Add Oslo boundary clipping.",
    "- Add population or demand weighting to grid cells.",
    "- Compare all 10 pickup points versus the central 7 at 1 km and 3 km.",
    "- Keep overlap removed as a descriptive redundancy metric, not as a standalone success metric.",
    "",
    "### Phase 2: Build A Simple Optimization Prototype",
    "",
    "- Define a candidate set of feasible pickup locations.",
    "- Use weighted grid cells or postcode centroids as demand points.",
    "- Run MCLP for k = 7, k = 10, and possibly k = 12.",
    "- Compare optimized layouts against the current CCNY layout using covered demand, area covered, overlap removed, and changes in central versus edge access.",
    "",
    "### Phase 3: Upgrade Realism",
    "",
    "- Replace straight-line distance with walking-network distance.",
    "- Add van feasibility and capacity constraints.",
    "- Run sensitivity analysis for 1 km, 2 km, and 3 km catchments.",
    "- Test whether conclusions change under population weights, observed-order weights, and scenario-based future-demand weights.",
    "",
    "### Phase 4: Build Decision Support",
    "",
    "- Produce maps showing current versus optimized layouts.",
    "- Report added coverage, lost coverage, overlap, demand served, and operational feasibility.",
    "- Flag tradeoffs explicitly: broad geographic reach, central convenience, operational simplicity, route efficiency, and equity of access.",
    "- Treat outputs as scenario evidence, not final site recommendations.",
    "",
    "## Critical Caveats",
    "",
    "- Optimizing only area covered can be misleading because it treats parks, water, low-demand areas, and dense residential areas equally.",
    "- Optimizing only population can be misleading because IKEA demand is not the same as total population.",
    "- Optimizing only current order volume can reinforce the current pilot design and miss latent demand in unserved areas.",
    "- Optimization results are only as credible as the candidate locations, demand weights, and distance assumptions.",
    "- Operational feasibility must be included before using any optimized layout as a real implementation recommendation.",
    "",
    "## Useful Methodology Links",
    "",
    "- [Google OR-Tools](https://developers.google.com/optimization): general-purpose optimization toolkit that can support integer programming and constraint optimization workflows.",
    "- [OSMnx street-network analysis](https://arxiv.org/abs/1611.01890): Python toolkit and paper for acquiring, constructing, analyzing, and visualizing OpenStreetMap street networks.",
    "- [Walkable/drivable network circuity](https://arxiv.org/abs/1708.00836): paper showing why network distance can differ from straight-line distance and why walking/driving networks should be distinguished.",
    "- [Maximal covering location problem example literature](https://arxiv.org/abs/2509.23334): example of MCLP framed as maximizing covered demand under location constraints.",
    "",
    "## Recommended Next Step",
    "",
    "For CodeZero, the most defensible next optimization step is not a full operational optimizer. It is a transparent MCLP prototype using candidate pickup sites and weighted demand cells, first with straight-line distance and then with walking-network distance when the necessary GIS/network data are available."
  )
}

build_pickup_area_coverage_figure <- function(coverage_table, figures_dir) {
  path <- file.path(figures_dir, "ccny_pickup_area_coverage_by_radius.png")
  plot_data <- coverage_table |>
    dplyr::select(catchment_radius_m, gross_circular_area_km2, deoverlapped_union_area_km2) |>
    dplyr::bind_cols(coverage_table[, c("pickup_point_group"), drop = FALSE]) |>
    tidyr::pivot_longer(
      cols = c("gross_circular_area_km2", "deoverlapped_union_area_km2"),
      names_to = "area_type",
      values_to = "area_km2"
    ) |>
    dplyr::mutate(
      area_type = dplyr::recode(
        area_type,
        gross_circular_area_km2 = "Gross circular area",
        deoverlapped_union_area_km2 = "De-overlapped union area"
      ),
      pickup_point_group = dplyr::recode(
        pickup_point_group,
        all_10_pickup_points = "All 10 pickup points",
        central_7_pickup_points = "Central 7 pickup points"
      )
    )

  figure <- ggplot2::ggplot(plot_data, ggplot2::aes(x = catchment_radius_m, y = area_km2, color = area_type)) +
    ggplot2::geom_line(linewidth = 0.9) +
    ggplot2::geom_point(size = 2) +
    ggplot2::scale_color_manual(values = c("Gross circular area" = "#6C757D", "De-overlapped union area" = "#0072B2")) +
    ggplot2::scale_x_continuous(breaks = coverage_table$catchment_radius_m) +
    ggplot2::labs(
      title = "CCNY Pickup-Point Area Coverage",
      subtitle = "Straight-line circular catchments; not clipped to an official Oslo boundary.",
      x = "Catchment radius (m)",
      y = "Area (km2)",
      color = NULL
    ) +
    ggplot2::facet_wrap(~pickup_point_group) +
    ggplot2::theme_minimal(base_size = 12) +
    ggplot2::theme(
      legend.position = "bottom",
      panel.grid.minor = ggplot2::element_blank()
    )
  ggplot2::ggsave(path, figure, width = 7.5, height = 4.8, dpi = 160)
  path
}

pickup_area_central_excluded_names <- function() {
  c("Ullern Idrettspark", "Rosenholm", "Hauketo stasjon parkering")
}

pickup_area_group_definitions <- function(projected_sites) {
  list(
    all_10_pickup_points = projected_sites,
    central_7_pickup_points = projected_sites[projected_sites$included_in_central_7, , drop = FALSE]
  )
}

pickup_area_group_definition_label <- function(group_name) {
  switch(
    group_name,
    all_10_pickup_points = "All ten CCNY pickup points.",
    central_7_pickup_points = "Central seven pickup points, excluding Ullern Idrettspark, Rosenholm, and Hauketo stasjon parkering.",
    group_name
  )
}

build_pickup_area_coverage_maps <- function(projected_sites,
                                            radii_m = c(1000, 3000),
                                            grid_cell_size_m,
                                            figures_dir) {
  paths <- lapply(radii_m, function(radius_m) {
    build_pickup_area_coverage_map(projected_sites, radius_m, grid_cell_size_m, figures_dir)
  })
  names(paths) <- paste0("radius_", radii_m, "m")
  unlist(paths)
}

build_pickup_area_coverage_map <- function(projected_sites, radius_m, grid_cell_size_m, figures_dir) {
  radius_label <- if (radius_m %% 1000 == 0) {
    paste0(radius_m / 1000, "km")
  } else {
    paste0(radius_m, "m")
  }
  path <- file.path(figures_dir, paste0("ccny_pickup_area_map_", radius_label, ".png"))
  coverage_grid <- build_pickup_area_coverage_grid(projected_sites, radius_m, grid_cell_size_m)
  circle_polygons <- build_pickup_area_circle_polygons(projected_sites, radius_m)
  point_data <- projected_sites |>
    dplyr::mutate(
      x_km = x_m / 1000,
      y_km = y_m / 1000,
      central_7_role_label = dplyr::recode(
        central_7_role,
        central_7_pickup_point = "Central 7 pickup point",
        excluded_from_central_7 = "Excluded from central 7"
      )
    )

  figure <- ggplot2::ggplot() +
    ggplot2::geom_tile(
      data = coverage_grid[coverage_grid$covered, , drop = FALSE],
      ggplot2::aes(x = x_km, y = y_km),
      width = grid_cell_size_m / 1000,
      height = grid_cell_size_m / 1000,
      fill = "#4C78A8",
      alpha = 0.32
    ) +
    ggplot2::geom_polygon(
      data = circle_polygons,
      ggplot2::aes(x = x_km, y = y_km, group = site_id, fill = central_7_role_label),
      color = "#2F3A45",
      linewidth = 0.35,
      alpha = 0.12
    ) +
    ggplot2::geom_point(
      data = point_data,
      ggplot2::aes(x = x_km, y = y_km, shape = central_7_role_label, color = central_7_role_label),
      size = 2.8,
      stroke = 0.9
    ) +
    ggplot2::geom_text(
      data = point_data,
      ggplot2::aes(x = x_km, y = y_km, label = pickup_point_name),
      size = 3,
      hjust = 0.5,
      vjust = -0.8,
      check_overlap = TRUE
    ) +
    ggplot2::scale_fill_manual(values = c("Central 7 pickup point" = "#0072B2", "Excluded from central 7" = "#D55E00")) +
    ggplot2::scale_color_manual(values = c("Central 7 pickup point" = "#005B8E", "Excluded from central 7" = "#B54800")) +
    ggplot2::scale_shape_manual(values = c("Central 7 pickup point" = 16, "Excluded from central 7" = 17)) +
    ggplot2::coord_equal(clip = "off") +
    ggplot2::labs(
      title = paste0("CCNY Pickup-Point Coverage Map: ", radius_label, " radius"),
      subtitle = "Blue cells show the de-overlapped footprint; not clipped to Oslo boundary.",
      x = "Local east/west distance from pickup-point centre (km)",
      y = "Local north/south distance from pickup-point centre (km)",
      fill = NULL,
      color = NULL,
      shape = NULL
    ) +
    ggplot2::theme_minimal(base_size = 12) +
    ggplot2::theme(
      legend.position = "bottom",
      panel.grid.minor = ggplot2::element_blank(),
      plot.margin = ggplot2::margin(10, 18, 10, 18)
    )
  ggplot2::ggsave(path, figure, width = 9.5, height = 7.2, dpi = 160)
  path
}

build_pickup_area_coverage_grid <- function(projected_sites, radius_m, grid_cell_size_m) {
  x_seq <- seq(
    floor((min(projected_sites$x_m) - radius_m) / grid_cell_size_m) * grid_cell_size_m + grid_cell_size_m / 2,
    ceiling((max(projected_sites$x_m) + radius_m) / grid_cell_size_m) * grid_cell_size_m - grid_cell_size_m / 2,
    by = grid_cell_size_m
  )
  y_seq <- seq(
    floor((min(projected_sites$y_m) - radius_m) / grid_cell_size_m) * grid_cell_size_m + grid_cell_size_m / 2,
    ceiling((max(projected_sites$y_m) + radius_m) / grid_cell_size_m) * grid_cell_size_m - grid_cell_size_m / 2,
    by = grid_cell_size_m
  )
  grid <- expand.grid(x_m = x_seq, y_m = y_seq)
  min_distance_m <- rep(Inf, nrow(grid))
  for (i in seq_len(nrow(projected_sites))) {
    distance_m <- sqrt((grid$x_m - projected_sites$x_m[[i]])^2 + (grid$y_m - projected_sites$y_m[[i]])^2)
    min_distance_m <- pmin(min_distance_m, distance_m)
  }
  grid$covered <- min_distance_m <= radius_m
  grid$x_km <- grid$x_m / 1000
  grid$y_km <- grid$y_m / 1000
  grid
}

build_pickup_area_circle_polygons <- function(projected_sites, radius_m, n_points = 181) {
  angles <- seq(0, 2 * pi, length.out = n_points)
  rows <- lapply(seq_len(nrow(projected_sites)), function(i) {
    data.frame(
      site_id = projected_sites$site_id[[i]],
      pickup_point_name = projected_sites$pickup_point_name[[i]],
      central_7_role_label = ifelse(
        projected_sites$central_7_role[[i]] == "central_7_pickup_point",
        "Central 7 pickup point",
        "Excluded from central 7"
      ),
      x_km = (projected_sites$x_m[[i]] + radius_m * cos(angles)) / 1000,
      y_km = (projected_sites$y_m[[i]] + radius_m * sin(angles)) / 1000,
      stringsAsFactors = FALSE
    )
  })
  dplyr::bind_rows(rows)
}
