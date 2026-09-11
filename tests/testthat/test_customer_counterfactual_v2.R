find_customer_counterfactual_v2_root <- function(start = getwd()) {
  path <- normalizePath(start, mustWork = TRUE)
  repeat {
    if (file.exists(file.path(path, "README.md")) &&
        file.exists(file.path(path, "R", "07_customer_behavior.R"))) {
      return(path)
    }
    parent <- dirname(path)
    if (identical(parent, path)) {
      stop("Could not find project root.")
    }
    path <- parent
  }
}

customer_counterfactual_v2_root <- find_customer_counterfactual_v2_root()
source(file.path(customer_counterfactual_v2_root, "R", "00_config.R"))
source(file.path(customer_counterfactual_v2_root, "R", "07_customer_behavior.R"))

test_that("counterfactual v2 store audit covers both approved stores without personal locations", {
  pickup_context <- read.csv(
    file.path(
      customer_counterfactual_v2_root,
      "outputs",
      "03_cleaned_data",
      "data",
      "pickup_context_clean.csv"
    ),
    check.names = FALSE
  )
  audit <- build_counterfactual_v2_store_route_audit(
    pickup_context,
    codezero_config(customer_counterfactual_v2_root)
  )

  expect_equal(nrow(audit), 20)
  expect_equal(sort(unique(audit$site_id)), 1:10)
  expect_equal(sort(unique(audit$store_id)), c("billingstad", "furuset"))
  expect_equal(as.integer(table(audit$store_id)), c(10L, 10L))
  expect_true(all(audit$route_status == "ok"))
  expect_true(all(audit$routed_roundtrip_km > 0))
  expect_true(all(!audit$personal_location_data_used))
  expect_true(all(!audit$ready_for_emissions_claim))

  private_columns <- c("respondent_id", "email", "ip", "customer_address", "customer_postcode")
  expect_false(any(tolower(names(audit)) %in% private_columns))
})

test_that("counterfactual v2 store summary implements the approved 50/50 rule", {
  audit <- read.csv(
    file.path(
      customer_counterfactual_v2_root,
      "outputs",
      "08_exploratory_analysis",
      "customer_behavior",
      "counterfactual_v2",
      "audit",
      "counterfactual_v2_store_route_audit.csv"
    ),
    check.names = FALSE
  )
  summary <- build_counterfactual_v2_store_distance_summary(audit)
  primary <- summary[summary$store_choice_scenario == "primary_50_50", , drop = FALSE]
  billingstad <- summary[summary$store_choice_scenario == "all_billingstad", , drop = FALSE]
  furuset <- summary[summary$store_choice_scenario == "all_furuset", , drop = FALSE]

  expect_equal(primary$billingstad_choice_share_pct, 50)
  expect_equal(primary$furuset_choice_share_pct, 50)
  expect_equal(primary$pickup_point_count, 10)
  expect_equal(
    primary$mean_store_roundtrip_km,
    (billingstad$mean_store_roundtrip_km + furuset$mean_store_roundtrip_km) / 2,
    tolerance = 1e-6
  )
  expect_equal(primary$mean_store_roundtrip_km, 31.46145, tolerance = 1e-6)
})

test_that("counterfactual v2 central-seven sensitivity uses each site's nearer approved store", {
  audit <- read.csv(
    file.path(
      customer_counterfactual_v2_root,
      "outputs",
      "08_exploratory_analysis",
      "customer_behavior",
      "counterfactual_v2",
      "audit",
      "counterfactual_v2_store_route_audit.csv"
    ),
    check.names = FALSE
  )
  summary <- build_counterfactual_v2_store_distance_summary(audit)
  central <- summary[
    summary$store_choice_scenario == "central7_nearest_store",
    ,
    drop = FALSE
  ]

  expect_equal(nrow(central), 1)
  expect_equal(central$pickup_point_count, 7)
  expect_equal(central$mean_store_roundtrip_km, 20.225571, tolerance = 1e-6)
  expect_equal(central$minimum_site_store_roundtrip_km, 16.814, tolerance = 1e-6)
  expect_equal(central$maximum_site_store_roundtrip_km, 27.557, tolerance = 1e-6)
  expect_match(
    central$pickup_point_aggregation_rule,
    "assigning_each_site_to_nearest_approved_store",
    fixed = TRUE
  )
  expect_false(central$ready_for_emissions_claim)
})

test_that("counterfactual v2 uses audited store-car proxies and fractional allocation", {
  car_audit <- read.csv(
    file.path(
      customer_counterfactual_v2_root,
      "outputs",
      "08_exploratory_analysis",
      "customer_behavior",
      "counterfactual_v2",
      "audit",
      "counterfactual_v2_store_car_share_audit.csv"
    ),
    check.names = FALSE
  )
  expect_equal(
    car_audit$store_car_use_share_pct[
      car_audit$car_share_scenario == "current_pickup_car_proxy"
    ],
    40.8
  )
  expect_equal(
    car_audit$store_car_use_share_pct[
      car_audit$car_share_scenario == "car_access_proxy"
    ],
    62.5
  )
  expect_equal(car_audit$raw_store_selector_n, rep(72, 3))

  components <- read.csv(
    file.path(
      customer_counterfactual_v2_root,
      "outputs",
      "08_exploratory_analysis",
      "customer_behavior",
      "counterfactual_v2",
      "tables",
      "counterfactual_v2_components.csv"
    ),
    check.names = FALSE
  )
  primary_store <- components[
    components$model_scope_id == "full_oslo_pilot_l3" &
      components$scenario_id == "primary" &
      components$counterfactual_option == "IKEA store trip",
    ,
    drop = FALSE
  ]
  primary_total <- components[
    components$model_scope_id == "full_oslo_pilot_l3" &
      components$scenario_id == "primary" &
      components$counterfactual_option == "Total counterfactual",
    ,
    drop = FALSE
  ]
  zero_rows <- components[
    components$counterfactual_option %in% c(
      "Post/parcel pickup",
      "No IKEA purchase",
      "Other"
    ),
    ,
    drop = FALSE
  ]

  expect_equal(primary_total$fractional_allocation_pct, 100, tolerance = 1e-6)
  expect_equal(primary_store$store_car_use_share_pct, 62.5)
  expect_equal(
    primary_store$vehicle_km_per_allocated_option,
    primary_store$store_route_roundtrip_km * 0.625,
    tolerance = 1e-6
  )
  expect_true(all(zero_rows$vehicle_km_per_allocated_option == 0))
  expect_true(any(grepl("omitted", zero_rows$omitted_footprint_note, ignore.case = TRUE)))
})

test_that("counterfactual v2 comparison preserves Level 3 and current-footprint values", {
  comparison <- read.csv(
    file.path(
      customer_counterfactual_v2_root,
      "outputs",
      "08_exploratory_analysis",
      "customer_behavior",
      "counterfactual_v2",
      "tables",
      "counterfactual_v2_level3_comparison.csv"
    ),
    check.names = FALSE
  )
  primary <- comparison[comparison$scenario_id == "primary", , drop = FALSE]
  primary <- primary[
    match(c("full_oslo_pilot_l3", "central7_3km_l3"), primary$model_scope_id),
    ,
    drop = FALSE
  ]

  expect_equal(nrow(primary), 2)
  expect_equal(primary$n_survey_records, c(141, 141))
  expect_equal(primary$observed_ccny_km_per_delivery, c(4.34726038903625, 3.8396024691358))
  expect_equal(primary$observed_home_km_per_delivery, c(7.06526224156692, 7.50792507204611))
  expect_equal(primary$current_ccny_footprint_km_per_delivery, c(5.830473, 5.322815))
  expect_equal(primary$p3_ccny_home_ratio, c(0.904132756965976, 0.680533763145512))
  expect_equal(
    primary$counterfactual_vehicle_km_per_original_ccny_order,
    c(10.153896, 10.258544)
  )
  expect_true(all(!primary$operational_level3_baseline_modified))
  expect_true(all(!primary$p3_modified_or_refit))
  expect_true(all(!primary$ready_for_emissions_claim))
  expect_true(all(!primary$ready_for_causal_claim))
  expect_true(all(!primary$ready_for_final_net_impact_claim))
})

test_that("counterfactual v2 central-seven sensitivity is scoped and remains exploratory", {
  comparison <- read.csv(
    file.path(
      customer_counterfactual_v2_root,
      "outputs",
      "08_exploratory_analysis",
      "customer_behavior",
      "counterfactual_v2",
      "tables",
      "counterfactual_v2_level3_comparison.csv"
    ),
    check.names = FALSE
  )
  central <- comparison[
    comparison$scenario_id == "central7_nearest_store",
    ,
    drop = FALSE
  ]

  expect_equal(nrow(central), 1)
  expect_equal(central$model_scope_id, "central7_3km_l3")
  expect_equal(
    central$counterfactual_vehicle_km_per_original_ccny_order,
    7.228775,
    tolerance = 1e-6
  )
  expect_equal(
    central$exploratory_counterfactual_minus_current_km_per_order,
    1.905960,
    tolerance = 1e-6
  )
  expect_true(central$exploratory_counterfactual_minus_current_km_per_order > 0)
  expect_false(central$ready_for_emissions_claim)
  expect_false(central$ready_for_causal_claim)
})

test_that("counterfactual v2 formal outputs are present and versioned", {
  exploratory_root <- file.path(
    customer_counterfactual_v2_root,
    "outputs",
    "08_exploratory_analysis",
    "customer_behavior",
    "counterfactual_v2"
  )
  sensitivity_root <- file.path(
    customer_counterfactual_v2_root,
    "outputs",
    "11_sensitivity_validation",
    "customer_behavior",
    "counterfactual_v2"
  )
  expected <- c(
    file.path(exploratory_root, "audit", "counterfactual_v2_assumption_audit.csv"),
    file.path(exploratory_root, "audit", "counterfactual_v2_scenario_spec.csv"),
    file.path(exploratory_root, "audit", "counterfactual_v2_store_car_share_audit.csv"),
    file.path(exploratory_root, "audit", "counterfactual_v2_store_route_audit.csv"),
    file.path(exploratory_root, "docs", "counterfactual_v2_notes.md"),
    file.path(exploratory_root, "tables", "counterfactual_v2_components.csv"),
    file.path(exploratory_root, "tables", "counterfactual_v2_level3_comparison.csv"),
    file.path(exploratory_root, "tables", "counterfactual_v2_store_distance_summary.csv"),
    file.path(sensitivity_root, "tables", "counterfactual_v2_level3_sensitivity.csv"),
    file.path(
      customer_counterfactual_v2_root,
      "outputs",
      "12_decision_outputs",
      "briefs",
      "customer_behavior_counterfactual_vehicle_km_v2.md"
    )
  )
  expect_true(all(file.exists(expected)))

  brief_text <- paste(
    readLines(expected[[length(expected)]], warn = FALSE),
    collapse = "\n"
  )
  expect_match(brief_text, "## Step 1: Questionnaire Answers And Fractional Allocation", fixed = TRUE)
  expect_match(brief_text, "60.833333", fixed = TRUE)
  expect_match(brief_text, "31.46145 km", fixed = TRUE)
  expect_match(brief_text, "10.153896", fixed = TRUE)
  expect_match(brief_text, "### How customer travel to the CCNY pickup point is calculated", fixed = TRUE)
  expect_match(brief_text, "193.666667", fixed = TRUE)
  expect_match(brief_text, "206.166667 total vehicle-km / 139", fixed = TRUE)
  expect_match(brief_text, "Central-seven nearest-store lower-bound sensitivity", fixed = TRUE)
  expect_match(brief_text, "7.228775", fixed = TRUE)
  expect_match(brief_text, "## Where Every Input Can Be Audited", fixed = TRUE)

  old_first_pass <- file.path(
    customer_counterfactual_v2_root,
    "outputs",
    "08_exploratory_analysis",
    "customer_behavior",
    "tables",
    "counterfactual_vehicle_km_first_pass.csv"
  )
  expect_true(file.exists(old_first_pass))
})
