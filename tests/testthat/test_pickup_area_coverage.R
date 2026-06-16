find_project_root <- function(start = getwd()) {
  path <- normalizePath(start, mustWork = TRUE)
  repeat {
    if (file.exists(file.path(path, "README.md")) && file.exists(file.path(path, "R", "00_config.R"))) {
      return(path)
    }
    parent <- dirname(path)
    if (identical(parent, path)) {
      stop("Could not find project root.", call. = FALSE)
    }
    path <- parent
  }
}

project_root <- find_project_root()

test_that("pickup area coverage estimates produce de-overlapped catchment areas", {
  source(file.path(project_root, "R", "00_config.R"))
  source(file.path(project_root, "R", "15_pickup_area_coverage.R"))

  cfg <- codezero_config(project_root)
  pickup_context <- read.csv(
    file.path(codezero_output_stage_dir(cfg, "cleaned_data", "data"), "pickup_context_clean.csv"),
    check.names = FALSE
  )
  coverage <- pickup_area_coverage_estimates(
    analysis_tables = list(clean_survey = list(pickup_context_clean = pickup_context)),
    config = cfg
  )

  expected_outputs <- c(
    "outputs/07_analysis_ready/data/pickup_area_coverage/ccny_pickup_points_with_coordinates.csv",
    "outputs/07_analysis_ready/docs/pickup_area_coverage/README.md",
    "outputs/08_exploratory_analysis/pickup_area_coverage/tables/ccny_pickup_area_coverage.csv",
    "outputs/08_exploratory_analysis/pickup_area_coverage/tables/ccny_pickup_area_pairwise_distances.csv",
    "outputs/08_exploratory_analysis/pickup_area_coverage/docs/ccny_pickup_area_coverage_notes.md",
    "outputs/08_exploratory_analysis/pickup_area_coverage/docs/ccny_pickup_point_placement_optimization_notes.md",
    "outputs/08_exploratory_analysis/pickup_area_coverage/figures/ccny_pickup_area_coverage_by_radius.png",
    "outputs/08_exploratory_analysis/pickup_area_coverage/figures/ccny_pickup_area_map_1km.png",
    "outputs/08_exploratory_analysis/pickup_area_coverage/figures/ccny_pickup_area_map_3km.png"
  )
  excluded_from_central <- c("Ullern Idrettspark", "Rosenholm", "Hauketo stasjon parkering")
  coverage_notes <- readLines(
    file.path(
      project_root,
      "outputs/08_exploratory_analysis/pickup_area_coverage/docs/ccny_pickup_area_coverage_notes.md"
    )
  )
  optimization_notes <- readLines(
    file.path(
      project_root,
      "outputs/08_exploratory_analysis/pickup_area_coverage/docs/ccny_pickup_point_placement_optimization_notes.md"
    )
  )
  coverage_readme <- readLines(
    file.path(project_root, "outputs/07_analysis_ready/docs/pickup_area_coverage/README.md")
  )

  expect_true(all(file.exists(file.path(project_root, expected_outputs))))
  expect_equal(nrow(coverage$pickup_sites), 10)
  expect_true(all(c(250, 500, 1000, 1500, 2000, 3000) %in% coverage$coverage_table$catchment_radius_m))
  expect_true(all(c("all_10_pickup_points", "central_7_pickup_points") %in% coverage$coverage_table$pickup_point_group))
  expect_equal(
    unique(coverage$coverage_table$pickup_point_count[
      coverage$coverage_table$pickup_point_group == "all_10_pickup_points"
    ]),
    10
  )
  expect_equal(
    unique(coverage$coverage_table$pickup_point_count[
      coverage$coverage_table$pickup_point_group == "central_7_pickup_points"
    ]),
    7
  )
  expect_false(any(
    coverage$pickup_sites$pickup_point_name[coverage$pickup_sites$included_in_central_7] %in%
      excluded_from_central
  ))
  expect_true(all(coverage$coverage_table$deoverlapped_union_area_km2 <= coverage$coverage_table$gross_circular_area_km2))
  expect_equal(
    coverage$coverage_table$deoverlapped_union_area_km2[
      coverage$coverage_table$pickup_point_group == "all_10_pickup_points" &
      coverage$coverage_table$catchment_radius_m == 250
    ],
    coverage$coverage_table$gross_circular_area_km2[
      coverage$coverage_table$pickup_point_group == "all_10_pickup_points" &
      coverage$coverage_table$catchment_radius_m == 250
    ]
  )
  expect_gt(
    coverage$coverage_table$overlap_removed_km2[
      coverage$coverage_table$pickup_point_group == "all_10_pickup_points" &
      coverage$coverage_table$catchment_radius_m == 1000
    ],
    0
  )
  expect_equal(nrow(coverage$pairwise_distances), 45)
  expect_true(any(coverage$pairwise_distances$overlaps_at_1km_radius))
  expect_true(any(coverage$pairwise_distances$overlaps_at_3km_radius))
  expect_true(all(coverage$coverage_table$oslo_boundary_clip_status == "not_clipped_to_official_oslo_boundary"))
  expect_true(any(grepl("25 m by 25 m cells", coverage_notes, fixed = TRUE)))
  expect_true(any(grepl("Each covered cell is counted once", coverage_notes, fixed = TRUE)))
  expect_true(any(grepl("official Oslo boundary polygon", coverage_notes, fixed = TRUE)))
  expect_true(any(grepl("ccny_pickup_point_placement_optimization_notes.md", coverage_readme, fixed = TRUE)))
  expect_true(any(grepl("gross area", optimization_notes, fixed = TRUE)))
  expect_true(any(grepl("de-overlapped union area", optimization_notes, fixed = TRUE)))
  expect_true(any(grepl("overlap removed", optimization_notes, fixed = TRUE)))
  expect_true(any(grepl("Maximal Covering Location Problem", optimization_notes, fixed = TRUE)))
  expect_true(any(grepl("p-median", optimization_notes, fixed = TRUE)))
  expect_true(any(grepl("p-center", optimization_notes, fixed = TRUE)))
  expect_true(any(grepl("capacity", optimization_notes, fixed = TRUE)))
  expect_true(any(grepl("Oslo boundary", optimization_notes, fixed = TRUE)))
  expect_true(any(grepl("walking-network distance", optimization_notes, fixed = TRUE)))
})
