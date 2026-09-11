find_project_root <- function(start = getwd()) {
  path <- normalizePath(start, mustWork = TRUE)
  repeat {
    if (file.exists(file.path(path, "README.md")) &&
        file.exists(file.path(path, "R", "00_config.R"))) {
      return(path)
    }
    parent <- dirname(path)
    if (identical(parent, path)) stop("Could not find project root.", call. = FALSE)
    path <- parent
  }
}

project_root <- find_project_root()
source(file.path(project_root, "R", "00_config.R"))
source(file.path(project_root, "R", "18_store_zone_access_sensitivity.R"))

test_that("fixed store-zone reference has one directional leg per store", {
  reference <- load_store_zone_access_reference(codezero_config(project_root))

  expect_equal(nrow(reference), 4)
  expect_setequal(reference$store_id, c("billingstad", "furuset"))
  expect_setequal(reference$direction, c("store_to_zone", "zone_to_store"))
  expect_equal(
    reference$routed_distance_km[
      reference$store_id == "billingstad" & reference$direction == "store_to_zone"
    ],
    10.3056036890067,
    tolerance = 1e-10
  )
  expect_equal(
    reference$routed_distance_km[
      reference$store_id == "furuset" & reference$direction == "store_to_zone"
    ],
    4.1934109394905,
    tolerance = 1e-10
  )
})

test_that("scope selection refuses incomplete or expanded home populations", {
  selected <- read.csv(
    file.path(
      project_root,
      "outputs", "09_statistical_analysis",
      "home_delivery_stop_number_sensitivity", "data",
      "level3_operational_route_dataset.csv"
    ),
    check.names = FALSE,
    stringsAsFactors = FALSE
  )

  expect_silent(select_store_zone_level3_scope(selected))
  expect_error(
    select_store_zone_level3_scope(selected[selected$route_key != "M364172-01", ]),
    "48 central Level 3 home routes / 347 deliveries",
    fixed = TRUE
  )
})

test_that("store-zone analysis reconciles scope, crossings, and arithmetic", {
  result <- run_store_zone_access_sensitivity(
    config = codezero_config(project_root)
  )
  summary <- result$summary
  comparison <- result$comparison
  home <- summary[summary$delivery_mode == "home_delivery", , drop = FALSE]
  ccny <- summary[summary$delivery_mode == "ccny", , drop = FALSE]
  home_routes <- result$route_detail[
    result$route_detail$delivery_mode == "home_delivery",
    ,
    drop = FALSE
  ]
  ccny_routes <- result$route_detail[
    result$route_detail$delivery_mode == "ccny",
    ,
    drop = FALSE
  ]
  applied_overrides <- result$manual_override_application[
    result$manual_override_application$override_applied,
    ,
    drop = FALSE
  ]

  expect_true(all(result$scope_reconciliation$scope_reconciliation_pass))
  expect_equal(home$route_records, 48)
  expect_equal(home$completed_deliveries, 347)
  expect_equal(ccny$route_records, 204)
  expect_equal(ccny$completed_deliveries, 2025)
  expect_equal(c(home$furuset_outbound_count, home$furuset_inbound_count), c(78, 78))
  expect_equal(c(ccny$billingstad_outbound_count, ccny$billingstad_inbound_count), c(204, 204))
  expect_equal(home$manual_override_route_count, 15)
  expect_equal(
    as.integer(table(home_routes$furuset_outbound_count)),
    c(22, 22, 4)
  )
  expect_equal(sum(applied_overrides$furuset_outbound_add), 13)
  expect_equal(sum(applied_overrides$furuset_inbound_add), 2)
  expect_equal(
    sum(ccny_routes$classification_status == "raw_billingstad_start_and_return_assumed"),
    180
  )
  expect_equal(
    sum(ccny_routes$classification_status == "billingstad_start_inferred_from_route_name_and_return_assumed"),
    24
  )
  expect_false(any(result$route_detail$physical_store_class == "both_physical_stores"))
  expect_true(all(result$route_detail$estimated_in_zone_km >= 0))
  expect_equal(comparison$estimated_in_zone_ccny_km_per_delivery, 1.73847408305987)
  expect_equal(comparison$estimated_in_zone_home_km_per_delivery, 5.58617339776396)
  expect_gt(
    comparison$explicit_only_home_km_per_delivery,
    comparison$estimated_in_zone_home_km_per_delivery
  )
  expect_true(file.exists(result$figure))
  expect_true(file.exists(file.path(
    result$output_dir,
    "figures",
    "store_zone_fixed_crossings_map.png"
  )))
})
