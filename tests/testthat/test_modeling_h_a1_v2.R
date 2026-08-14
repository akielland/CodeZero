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

source(file.path(project_root, "R", "00_config.R"))
source(file.path(project_root, "R", "10_modeling.R"))

test_that("H-A1 v2 P0 reproduces model-eligible delivery-weighted KPI ratio", {
  data <- data.frame(
    route_key = paste0("route_", 1:6),
    delivery_mode = rep(c("home_delivery", "ccny"), each = 3),
    ccny_indicator = rep(c(0, 1), each = 3),
    km_per_completed_delivery = c(12, 15, 18, 4, 5, 6),
    primary_model_weight = c(2, 4, 6, 3, 5, 7),
    stringsAsFactors = FALSE
  )
  definition <- h_a1_v2_primary_model_definitions()$P0
  fit <- fit_h_a1_v2_weighted_gamma(data, definition, "test_sample")

  home <- with(data[data$ccny_indicator == 0, ], weighted.mean(
    km_per_completed_delivery,
    primary_model_weight
  ))
  ccny <- with(data[data$ccny_indicator == 1, ], weighted.mean(
    km_per_completed_delivery,
    primary_model_weight
  ))

  expect_true(fit$optimization$convergence == 0)
  expect_equal(exp(fit$beta[["ccny_indicator"]]), ccny / home, tolerance = 1e-6)
})

test_that("H-A1 v2 P3 returns route-level robust and standardized results", {
  data <- data.frame(
    route_key = paste0("route_", 1:10),
    delivery_mode = rep(c("home_delivery", "ccny"), each = 5),
    ccny_indicator = rep(c(0, 1), each = 5),
    km_per_completed_delivery = c(11, 13, 16, 18, 20, 3, 4, 5, 6, 7),
    primary_model_weight = rep(c(2, 4, 6, 8, 10), 2),
    log_avg_weight_per_delivery_kg = log1p(c(20, 30, 40, 50, 60, 10, 20, 30, 40, 50)),
    log_avg_volume_per_delivery_m3 = log1p(c(0.1, 0.2, 0.3, 0.4, 0.5, 0.05, 0.1, 0.2, 0.3, 0.4)),
    route_distance_km = c(22, 52, 96, 144, 200, 6, 16, 30, 48, 70),
    completed_delivery_rows = rep(c(2, 4, 6, 8, 10), 2),
    route_date = rep("2026-01-05", 10),
    route_distance_is_modelled = FALSE,
    ccny_route_pattern_id = NA_character_,
    stringsAsFactors = FALSE
  )
  definition <- h_a1_v2_primary_model_definitions()$P3
  fit <- fit_h_a1_v2_weighted_gamma(data, definition, "test_sample")
  coefficients <- build_h_a1_v2_gamma_coefficients(fit)
  standardized <- build_h_a1_v2_standardized_results(fit)

  expect_true(fit$optimization$convergence == 0)
  expect_true(all(is.finite(coefficients$robust_standard_error)))
  expect_equal(
    standardized$standardized_ccny_home_ratio,
    exp(fit$beta[["ccny_indicator"]]),
    tolerance = 1e-6
  )
})

test_that("H-A1 v2 delivery payload summaries retain mean, median, and weight bands", {
  rows <- data.frame(
    delivery_mode = c("ccny", "ccny", "ccny", "home_delivery"),
    weight_kg = c(5, 10, 45, 60),
    volume_m3 = c(0.01, 0.02, 0.2, 0.3),
    in_full_oslo_pilot_scope = TRUE,
    in_ccny_p95_service_envelope = TRUE,
    in_strict_marginal_payload_overlap_01_99 = TRUE,
    stringsAsFactors = FALSE
  )
  summary <- build_h_a1_v2_delivery_payload_distribution(rows)
  ccny <- summary[
    summary$scope == "ccny_p95_service_envelope" &
      summary$delivery_mode == "ccny" &
      summary$metric == "weight_kg",
    ,
    drop = FALSE
  ]

  expect_equal(ccny$mean, 20)
  expect_equal(ccny$median, 10)
  expect_equal(ccny$share_le_10kg, 2 / 3)
  expect_equal(ccny$share_gt_30kg, 1 / 3)
  expect_identical(ccny$unit_of_analysis, "harmonized shipment/delivery comparison row")
})

test_that("H-A1 v2 route-size support is restricted to counts observed in both modes", {
  data <- data.frame(
    completed_delivery_rows = c(1, 2, 3, 1, 2, 4),
    delivery_mode = rep(c("ccny", "home_delivery"), each = 3),
    stringsAsFactors = FALSE
  )
  support <- build_h_a1_v2_route_size_support(data)

  expect_setequal(
    support$completed_delivery_rows[support$supported_by_both_modes],
    c(1, 2)
  )
  expect_true(all(support$shared_support_min == 1))
  expect_true(all(support$shared_support_max == 2))
})

test_that("H-A1 v2 route-size decomposition returns mode-specific predictions", {
  count <- rep(1:6, times = 4)
  mode <- rep(rep(c("home_delivery", "ccny"), each = 6), times = 2)
  replicate_id <- rep(1:2, each = 12)
  ccny <- as.integer(mode == "ccny")
  data <- data.frame(
    route_key = paste0("route_", seq_along(count)),
    delivery_mode = mode,
    ccny_indicator = ccny,
    completed_delivery_rows = count,
    route_distance_km = exp(
      4.6 - 1.0 * ccny - 0.12 * log(count) +
        0.18 * ccny * log(count) + 0.03 * replicate_id
    ),
    km_per_completed_delivery = NA_real_,
    log_avg_weight_per_delivery_kg = log1p(15 + count + 2 * replicate_id),
    log_avg_volume_per_delivery_m3 = log1p(0.05 + 0.02 * count + 0.01 * replicate_id),
    route_distance_is_modelled = ccny == 1,
    ccny_route_pattern_id = ifelse(ccny == 1, paste0("pattern_", replicate_id), NA_character_),
    stringsAsFactors = FALSE
  )
  data$km_per_completed_delivery <- data$route_distance_km / data$completed_delivery_rows

  fit <- fit_h_a1_v2_route_size_gamma(data, "test_sample")
  predictions <- build_h_a1_v2_route_size_predictions(fit)
  contrasts <- build_h_a1_v2_route_size_contrasts(list(test = fit))
  interaction <- build_h_a1_v2_route_size_interaction_test(fit)

  expect_true(fit$optimization$convergence == 0)
  expect_setequal(unique(predictions$completed_delivery_rows), 1:6)
  expect_setequal(unique(predictions$delivery_mode), c("ccny", "home_delivery"))
  expect_true(all(predictions$standardized_route_distance_km > 0))
  expect_true(all(contrasts$ratio_conf_low > 0))
  expect_equal(interaction$df, 3)
})
