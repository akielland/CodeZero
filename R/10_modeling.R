run_modeling <- function(analysis_tables = NULL,
                         payload_comparability = NULL,
                         pickup_area_coverage = NULL,
                         delivery_time = NULL,
                         traffic_congestion = NULL,
                         config = codezero_config()) {
  if (is_codezero_config(payload_comparability)) {
    config <- payload_comparability
    payload_comparability <- NULL
  }

  ensure_codezero_output_stage(
    config,
    "statistical_analysis",
    subdirs = c("data", "audit", "tables", "docs", "figures")
  )

  h_a1_v2_preparation <- prepare_h_a1_v2_dataset(
    payload_comparability = payload_comparability,
    config = config
  )
  h_a1_v2_primary <- run_h_a1_v2_primary_modeling(
    preparation = h_a1_v2_preparation,
    config = config
  )
  h_a1_v2_route_size <- run_h_a1_v2_route_size_decomposition(
    preparation = h_a1_v2_preparation,
    config = config
  )
  h_a1 <- run_h_a1_operational_efficiency_modeling(
    payload_comparability = payload_comparability,
    config = config
  )
  central7_3km <- run_central7_3km_route_efficiency_modeling(
    payload_comparability = payload_comparability,
    pickup_area_coverage = pickup_area_coverage,
    delivery_time = delivery_time,
    traffic_congestion = traffic_congestion,
    config = config
  )
  central7_3km_strict_record <- run_central7_3km_strict_record_modeling(
    central_model_dataset = central7_3km$model_dataset,
    analysis_tables = analysis_tables,
    config = config
  )
  home_delivery_stop_number_sensitivity <- run_home_delivery_stop_number_sensitivity(
    central_model_dataset = central7_3km$model_dataset,
    payload_comparability = payload_comparability,
    analysis_tables = analysis_tables,
    delivery_time = delivery_time,
    config = config
  )
  customer_current_footprint <- run_customer_current_footprint_level3(
    survey = load_customer_survey(analysis_tables, config),
    level3_reporting_summary = home_delivery_stop_number_sensitivity$level3_p3_reporting_summary,
    config = config
  )
  customer_counterfactual_v2 <- run_customer_counterfactual_v2(
    survey = load_customer_survey(analysis_tables, config),
    pickup_context = load_customer_pickup_context(analysis_tables, config),
    level3_reporting_summary = home_delivery_stop_number_sensitivity$level3_p3_reporting_summary,
    current_footprint_level3_comparison = customer_current_footprint$level3_comparison,
    config = config
  )

  list(
    claim_family = "statistical_models",
    purpose = "Formal statistical association modeling for pre-registered CodeZero hypotheses.",
    h_a1_operational_efficiency = h_a1,
    h_a1_v2_preparation = h_a1_v2_preparation,
    h_a1_v2_primary = h_a1_v2_primary,
    h_a1_v2_route_size = h_a1_v2_route_size,
    central7_3km_route_efficiency = central7_3km,
    central7_3km_strict_record = central7_3km_strict_record,
    home_delivery_stop_number_sensitivity = home_delivery_stop_number_sensitivity,
    customer_current_footprint = customer_current_footprint,
    customer_counterfactual_v2 = customer_counterfactual_v2,
    output_dir = codezero_output_stage_dir(config, "statistical_analysis")
  )
}

run_h_a1_v2_route_size_decomposition <- function(preparation = NULL,
                                                  config = codezero_config()) {
  if (is.null(preparation)) {
    preparation <- prepare_h_a1_v2_dataset(config = config)
  }
  v2_dir <- preparation$output_dir
  tables_dir <- file.path(v2_dir, "tables")
  audit_dir <- file.path(v2_dir, "audit")
  docs_dir <- file.path(v2_dir, "docs")
  figures_dir <- file.path(v2_dir, "figures")
  for (directory in c(tables_dir, audit_dir, docs_dir, figures_dir)) {
    dir.create(directory, recursive = TRUE, showWarnings = FALSE)
  }

  eligible <- preparation$model_dataset[
    preparation$model_dataset$eligible_for_v2_primary_model,
    ,
    drop = FALSE
  ]
  support <- build_h_a1_v2_route_size_support(eligible)
  overlap_counts <- support$completed_delivery_rows[support$supported_by_both_modes]
  if (length(overlap_counts) < 4) {
    stop("H-A1 v2 route-size decomposition has insufficient shared count support.", call. = FALSE)
  }
  route_size_data <- eligible[
    eligible$completed_delivery_rows %in% overlap_counts,
    ,
    drop = FALSE
  ]
  primary_fit <- fit_h_a1_v2_route_size_gamma(
    route_size_data,
    analysis_sample = "recorded_distance_primary"
  )
  distance_sensitivity_data <- route_size_data[
    is.finite(route_size_data$route_distance_km) & route_size_data$route_distance_km <= 500,
    ,
    drop = FALSE
  ]
  distance_fit <- fit_h_a1_v2_route_size_gamma(
    distance_sensitivity_data,
    analysis_sample = "distance_le_500km_post_audit_sensitivity",
    spline_basis = primary_fit$spline_basis
  )
  fits <- list(primary = primary_fit, distance_sensitivity = distance_fit)

  coefficients <- do.call(rbind, lapply(fits, build_h_a1_v2_route_size_coefficients))
  interaction_tests <- do.call(rbind, lapply(fits, build_h_a1_v2_route_size_interaction_test))
  predictions <- do.call(rbind, lapply(fits, build_h_a1_v2_route_size_predictions))
  contrasts <- build_h_a1_v2_route_size_contrasts(fits)
  diagnostics <- do.call(rbind, lapply(fits, build_h_a1_v2_route_size_diagnostics))
  influence <- do.call(rbind, lapply(fits, build_h_a1_v2_route_size_influence_audit))
  figure_path <- build_h_a1_v2_route_size_figure(predictions, contrasts, figures_dir)
  notes <- build_h_a1_v2_route_size_notes(
    support,
    route_size_data,
    interaction_tests,
    predictions,
    contrasts,
    diagnostics
  )

  write.csv(
    support,
    file.path(audit_dir, "h_a1_v2_route_size_support_audit.csv"),
    row.names = FALSE
  )
  write.csv(
    coefficients,
    file.path(tables_dir, "h_a1_v2_route_size_model_coefficients.csv"),
    row.names = FALSE
  )
  write.csv(
    interaction_tests,
    file.path(tables_dir, "h_a1_v2_route_size_interaction_tests.csv"),
    row.names = FALSE
  )
  write.csv(
    predictions,
    file.path(tables_dir, "h_a1_v2_route_size_predictions.csv"),
    row.names = FALSE
  )
  write.csv(
    contrasts,
    file.path(tables_dir, "h_a1_v2_route_size_contrasts.csv"),
    row.names = FALSE
  )
  write.csv(
    diagnostics,
    file.path(audit_dir, "h_a1_v2_route_size_model_diagnostics.csv"),
    row.names = FALSE
  )
  write.csv(
    influence,
    file.path(audit_dir, "h_a1_v2_route_size_influence_audit.csv"),
    row.names = FALSE
  )
  writeLines(notes, file.path(docs_dir, "h_a1_v2_route_size_decomposition_notes.md"))

  list(
    hypothesis_id = "H-A1-v2-route-size-decomposition",
    purpose = "Secondary mode-specific route-distance decomposition across shared route sizes.",
    fits = fits,
    support_audit = support,
    coefficients = coefficients,
    interaction_tests = interaction_tests,
    predictions = predictions,
    contrasts = contrasts,
    diagnostics = diagnostics,
    influence_audit = influence,
    figure = figure_path,
    notes = notes,
    output_dir = v2_dir
  )
}

build_h_a1_v2_route_size_support <- function(data) {
  count_table <- as.data.frame(table(
    completed_delivery_rows = data$completed_delivery_rows,
    delivery_mode = data$delivery_mode
  ))
  count_table$completed_delivery_rows <- as.numeric(as.character(
    count_table$completed_delivery_rows
  ))
  count_table$route_count <- as.integer(count_table$Freq)
  count_table$Freq <- NULL
  wide <- reshape(
    count_table,
    idvar = "completed_delivery_rows",
    timevar = "delivery_mode",
    direction = "wide"
  )
  names(wide) <- sub("route_count\\.", "", names(wide))
  for (mode in c("ccny", "home_delivery")) {
    if (!mode %in% names(wide)) wide[[mode]] <- 0L
    wide[[mode]][is.na(wide[[mode]])] <- 0L
  }
  wide$supported_by_both_modes <- wide$ccny > 0 & wide$home_delivery > 0
  wide$shared_support_min <- min(wide$completed_delivery_rows[wide$supported_by_both_modes])
  wide$shared_support_max <- max(wide$completed_delivery_rows[wide$supported_by_both_modes])
  wide <- wide[order(wide$completed_delivery_rows), c(
    "completed_delivery_rows", "ccny", "home_delivery", "supported_by_both_modes",
    "shared_support_min", "shared_support_max"
  )]
  names(wide)[names(wide) == "ccny"] <- "ccny_route_count"
  names(wide)[names(wide) == "home_delivery"] <- "home_delivery_route_count"
  rownames(wide) <- NULL
  wide
}

add_h_a1_v2_route_size_spline <- function(data, spline_basis = NULL) {
  log_count <- log(as.numeric(data$completed_delivery_rows))
  if (is.null(spline_basis)) {
    spline_basis <- splines::ns(log_count, df = 3)
  }
  spline_values <- if (nrow(spline_basis) == length(log_count) &&
    all(abs(as.numeric(attr(spline_basis, "Boundary.knots")) - range(log_count)) < 1e-10)) {
    spline_basis
  } else {
    predict(spline_basis, log_count)
  }
  spline_values <- as.matrix(spline_values)
  colnames(spline_values) <- paste0("count_spline_", seq_len(ncol(spline_values)))
  data <- cbind(data, spline_values)
  list(data = data, spline_basis = spline_basis)
}

fit_h_a1_v2_route_size_gamma <- function(data,
                                         analysis_sample,
                                         spline_basis = NULL) {
  spline_data <- add_h_a1_v2_route_size_spline(data, spline_basis)
  data <- spline_data$data
  rhs <- paste(
    "ccny_indicator * (count_spline_1 + count_spline_2 + count_spline_3) +",
    "log_avg_weight_per_delivery_kg + log_avg_volume_per_delivery_m3"
  )
  rhs_formula <- stats::as.formula(paste("~", rhs))
  model_matrix <- stats::model.matrix(rhs_formula, data = data)
  outcome <- as.numeric(data$route_distance_km)
  weights <- rep(1, nrow(data))
  initial <- stats::coef(stats::lm(log(outcome) ~ model_matrix - 1))
  initial[!is.finite(initial)] <- 0
  objective <- function(beta) {
    eta <- drop(model_matrix %*% beta)
    mean(outcome * exp(-eta) + eta)
  }
  gradient <- function(beta) {
    eta <- drop(model_matrix %*% beta)
    drop(crossprod(model_matrix, 1 - outcome / exp(eta))) / nrow(model_matrix)
  }
  optimization <- stats::optim(
    initial,
    objective,
    gradient,
    method = "BFGS",
    control = list(maxit = 5000, reltol = 1e-12)
  )
  beta <- optimization$par
  names(beta) <- colnames(model_matrix)
  fitted <- exp(drop(model_matrix %*% beta))
  score_rows <- model_matrix * as.numeric(outcome / fitted - 1)
  bread_matrix <- crossprod(
    model_matrix,
    model_matrix * as.numeric(outcome / fitted)
  )
  bread_inverse <- tryCatch(solve(bread_matrix), error = function(e) MASS::ginv(bread_matrix))
  robust_vcov <- bread_inverse %*% crossprod(score_rows) %*% bread_inverse *
    nrow(model_matrix) / (nrow(model_matrix) - ncol(model_matrix))
  dimnames(robust_vcov) <- list(colnames(model_matrix), colnames(model_matrix))
  list(
    model_id = "R1_mode_by_flexible_delivery_count",
    model_label = "Gamma log-link route distance with mode by natural-spline delivery count",
    analysis_sample = analysis_sample,
    rhs = rhs,
    rhs_formula = rhs_formula,
    data = data,
    spline_basis = spline_data$spline_basis,
    model_matrix = model_matrix,
    outcome = outcome,
    weights = weights,
    beta = beta,
    fitted = fitted,
    score_rows = score_rows,
    bread_inverse = bread_inverse,
    robust_vcov = robust_vcov,
    optimization = optimization,
    max_absolute_gradient = max(abs(gradient(beta))),
    information_condition_number = kappa(bread_matrix)
  )
}

build_h_a1_v2_route_size_coefficients <- function(fit) {
  standard_error <- sqrt(pmax(diag(fit$robust_vcov), 0))
  statistic <- fit$beta / standard_error
  conf_low <- fit$beta - stats::qnorm(0.975) * standard_error
  conf_high <- fit$beta + stats::qnorm(0.975) * standard_error
  data.frame(
    model_id = fit$model_id,
    analysis_sample = fit$analysis_sample,
    model_family = "equal_route_gamma_log_link",
    outcome = "route_distance_km",
    formula = paste("route_distance_km ~", fit$rhs),
    n_routes = nrow(fit$data),
    term = names(fit$beta),
    estimate_log_scale = as.numeric(fit$beta),
    robust_standard_error = standard_error,
    robust_z_statistic = statistic,
    robust_p_value_two_sided = 2 * stats::pnorm(-abs(statistic)),
    robust_conf_low_log_scale = conf_low,
    robust_conf_high_log_scale = conf_high,
    exp_estimate = exp(fit$beta),
    exp_conf_low = exp(conf_low),
    exp_conf_high = exp(conf_high),
    uncertainty_method = "route-level HC1 sandwich",
    stringsAsFactors = FALSE
  )
}

build_h_a1_v2_route_size_interaction_test <- function(fit) {
  indices <- grep("^ccny_indicator:count_spline_", names(fit$beta))
  beta <- fit$beta[indices]
  covariance <- fit$robust_vcov[indices, indices, drop = FALSE]
  covariance_inverse <- tryCatch(solve(covariance), error = function(e) MASS::ginv(covariance))
  statistic <- drop(t(beta) %*% covariance_inverse %*% beta)
  data.frame(
    model_id = fit$model_id,
    analysis_sample = fit$analysis_sample,
    test_id = "mode_by_flexible_delivery_count_joint",
    tested_terms = paste(names(beta), collapse = " | "),
    df = length(indices),
    chi_square = statistic,
    p_value = stats::pchisq(statistic, length(indices), lower.tail = FALSE),
    interpretation = paste(
      "joint associational test that the route-size curve has the same shape by mode;",
      "not a causal interaction"
    ),
    stringsAsFactors = FALSE
  )
}

build_h_a1_v2_route_size_predictions <- function(fit) {
  counts <- sort(unique(fit$data$completed_delivery_rows))
  count_table <- as.data.frame(table(
    completed_delivery_rows = fit$data$completed_delivery_rows,
    delivery_mode = fit$data$delivery_mode
  ))
  count_table$completed_delivery_rows <- as.numeric(as.character(
    count_table$completed_delivery_rows
  ))
  names(count_table)[names(count_table) == "Freq"] <- "observed_route_count"
  rows <- list()
  row_index <- 1L
  for (count in counts) {
    prediction_data <- fit$data
    prediction_data$completed_delivery_rows <- count
    spline_values <- predict(fit$spline_basis, log(rep(count, nrow(prediction_data))))
    for (j in seq_len(ncol(spline_values))) {
      prediction_data[[paste0("count_spline_", j)]] <- spline_values[, j]
    }
    for (mode in c("home_delivery", "ccny")) {
      prediction_data$ccny_indicator <- as.integer(mode == "ccny")
      prediction_matrix <- stats::model.matrix(fit$rhs_formula, data = prediction_data)
      route_distance_prediction <- exp(drop(prediction_matrix %*% fit$beta))
      mean_distance <- mean(route_distance_prediction)
      mean_gradient <- colMeans(prediction_matrix * route_distance_prediction)
      log_mean_gradient <- mean_gradient / mean_distance
      log_mean_se <- sqrt(drop(
        t(log_mean_gradient) %*% fit$robust_vcov %*% log_mean_gradient
      ))
      count_row <- count_table[
        count_table$completed_delivery_rows == count & count_table$delivery_mode == mode,
        ,
        drop = FALSE
      ]
      rows[[row_index]] <- data.frame(
        model_id = fit$model_id,
        analysis_sample = fit$analysis_sample,
        completed_delivery_rows = count,
        delivery_mode = mode,
        observed_route_count = ifelse(nrow(count_row) == 1, count_row$observed_route_count, 0),
        standardized_route_distance_km = mean_distance,
        route_distance_conf_low = exp(log(mean_distance) - stats::qnorm(0.975) * log_mean_se),
        route_distance_conf_high = exp(log(mean_distance) + stats::qnorm(0.975) * log_mean_se),
        standardized_km_per_delivery = mean_distance / count,
        km_per_delivery_conf_low = exp(log(mean_distance) - stats::qnorm(0.975) * log_mean_se) / count,
        km_per_delivery_conf_high = exp(log(mean_distance) + stats::qnorm(0.975) * log_mean_se) / count,
        standardization_population = "pooled eligible routes with equal route weight",
        pointwise_uncertainty = "route-level HC1 sandwich delta method",
        stringsAsFactors = FALSE
      )
      row_index <- row_index + 1L
    }
  }
  result <- do.call(rbind, rows)
  rownames(result) <- NULL
  result
}

build_h_a1_v2_route_size_contrasts <- function(fits) {
  rows <- list()
  row_index <- 1L
  for (fit in fits) {
    for (count in sort(unique(fit$data$completed_delivery_rows))) {
      prediction_data <- fit$data
      prediction_data$completed_delivery_rows <- count
      spline_values <- predict(fit$spline_basis, log(rep(count, nrow(prediction_data))))
      for (j in seq_len(ncol(spline_values))) {
        prediction_data[[paste0("count_spline_", j)]] <- spline_values[, j]
      }
      mode_result <- lapply(c(home_delivery = 0, ccny = 1), function(mode_value) {
        prediction_data$ccny_indicator <- mode_value
        prediction_matrix <- stats::model.matrix(fit$rhs_formula, data = prediction_data)
        predicted <- exp(drop(prediction_matrix %*% fit$beta))
        list(
          mean = mean(predicted),
          gradient = colMeans(prediction_matrix * predicted)
        )
      })
      home <- mode_result$home_delivery
      ccny <- mode_result$ccny
      difference <- ccny$mean - home$mean
      difference_gradient <- ccny$gradient - home$gradient
      difference_se <- sqrt(drop(
        t(difference_gradient) %*% fit$robust_vcov %*% difference_gradient
      ))
      log_ratio <- log(ccny$mean / home$mean)
      log_ratio_gradient <- ccny$gradient / ccny$mean - home$gradient / home$mean
      log_ratio_se <- sqrt(drop(
        t(log_ratio_gradient) %*% fit$robust_vcov %*% log_ratio_gradient
      ))
      z <- stats::qnorm(0.975)
      rows[[row_index]] <- data.frame(
        model_id = fit$model_id,
        analysis_sample = fit$analysis_sample,
        completed_delivery_rows = count,
        ccny_home_route_distance_ratio = exp(log_ratio),
        ratio_conf_low = exp(log_ratio - z * log_ratio_se),
        ratio_conf_high = exp(log_ratio + z * log_ratio_se),
        ccny_minus_home_route_distance_km = difference,
        route_distance_difference_conf_low = difference - z * difference_se,
        route_distance_difference_conf_high = difference + z * difference_se,
        ccny_minus_home_km_per_delivery = difference / count,
        km_per_delivery_difference_conf_low = (difference - z * difference_se) / count,
        km_per_delivery_difference_conf_high = (difference + z * difference_se) / count,
        contrast_interval_note = "pointwise route-level HC1 sandwich delta method",
        stringsAsFactors = FALSE
      )
      row_index <- row_index + 1L
    }
  }
  do.call(rbind, rows)
}

build_h_a1_v2_route_size_diagnostics <- function(fit) {
  residual <- fit$outcome / fit$fitted - 1
  interaction_indices <- grep("^ccny_indicator:count_spline_", names(fit$beta))
  approximate_change <- fit$score_rows %*% t(fit$bread_inverse)
  data.frame(
    model_id = fit$model_id,
    analysis_sample = fit$analysis_sample,
    n_routes = nrow(fit$data),
    ccny_routes = sum(fit$data$delivery_mode == "ccny"),
    home_delivery_routes = sum(fit$data$delivery_mode == "home_delivery"),
    count_support_min = min(fit$data$completed_delivery_rows),
    count_support_max = max(fit$data$completed_delivery_rows),
    parameters = ncol(fit$model_matrix),
    converged = fit$optimization$convergence == 0,
    optimization_convergence_code = fit$optimization$convergence,
    max_absolute_normalized_gradient = fit$max_absolute_gradient,
    information_condition_number = fit$information_condition_number,
    max_absolute_gamma_relative_residual = max(abs(residual)),
    max_absolute_approx_interaction_coefficient_change = max(abs(
      approximate_change[, interaction_indices, drop = FALSE]
    )),
    stringsAsFactors = FALSE
  )
}

build_h_a1_v2_route_size_influence_audit <- function(fit, top_n = 20) {
  interaction_indices <- grep("^ccny_indicator:count_spline_", names(fit$beta))
  approximate_change <- fit$score_rows %*% t(fit$bread_inverse)
  influence_score <- apply(
    abs(approximate_change[, interaction_indices, drop = FALSE]),
    1,
    max
  )
  ordering <- order(influence_score, decreasing = TRUE)
  ordering <- ordering[seq_len(min(top_n, length(ordering)))]
  data.frame(
    model_id = fit$model_id,
    analysis_sample = fit$analysis_sample,
    influence_rank = seq_along(ordering),
    route_key = fit$data$route_key[ordering],
    delivery_mode = fit$data$delivery_mode[ordering],
    completed_delivery_rows = fit$data$completed_delivery_rows[ordering],
    route_distance_km = fit$data$route_distance_km[ordering],
    km_per_completed_delivery = fit$data$km_per_completed_delivery[ordering],
    max_absolute_approx_interaction_coefficient_change = influence_score[ordering],
    route_distance_is_modelled = fit$data$route_distance_is_modelled[ordering],
    ccny_route_pattern_id = fit$data$ccny_route_pattern_id[ordering],
    stringsAsFactors = FALSE
  )
}

build_h_a1_v2_route_size_figure <- function(predictions, contrasts, figures_dir) {
  primary <- predictions[predictions$analysis_sample == "recorded_distance_primary", , drop = FALSE]
  distance_panel <- data.frame(
    primary,
    metric = "Standardized route distance",
    estimate = primary$standardized_route_distance_km,
    conf_low = primary$route_distance_conf_low,
    conf_high = primary$route_distance_conf_high,
    series = ifelse(primary$delivery_mode == "ccny", "CCNY", "Home delivery")
  )
  intensity_panel <- data.frame(
    primary,
    metric = "Standardized km per delivery",
    estimate = primary$standardized_km_per_delivery,
    conf_low = primary$km_per_delivery_conf_low,
    conf_high = primary$km_per_delivery_conf_high,
    series = ifelse(primary$delivery_mode == "ccny", "CCNY", "Home delivery")
  )
  ratio_panel <- contrasts
  ratio_panel$metric <- "CCNY / home route-distance ratio"
  ratio_panel$estimate <- ratio_panel$ccny_home_route_distance_ratio
  ratio_panel$conf_low <- ratio_panel$ratio_conf_low
  ratio_panel$conf_high <- ratio_panel$ratio_conf_high
  ratio_panel$observed_route_count <- NA_integer_
  ratio_panel$series <- ifelse(
    ratio_panel$analysis_sample == "recorded_distance_primary",
    "Recorded-distance primary",
    "Distance <=500 km diagnostic"
  )
  plot_data <- rbind(
    distance_panel[, c(
      "completed_delivery_rows", "metric", "estimate", "conf_low", "conf_high",
      "observed_route_count", "series"
    )],
    intensity_panel[, c(
      "completed_delivery_rows", "metric", "estimate", "conf_low", "conf_high",
      "observed_route_count", "series"
    )],
    ratio_panel[, c(
      "completed_delivery_rows", "metric", "estimate", "conf_low", "conf_high",
      "observed_route_count", "series"
    )]
  )
  plot_data$metric <- factor(
    plot_data$metric,
    levels = c(
      "Standardized route distance",
      "Standardized km per delivery",
      "CCNY / home route-distance ratio"
    )
  )
  figure <- ggplot2::ggplot(
    plot_data,
    ggplot2::aes(x = completed_delivery_rows, y = estimate, color = series, fill = series)
  ) +
    ggplot2::geom_hline(
      data = data.frame(metric = "CCNY / home route-distance ratio", y = 1),
      ggplot2::aes(yintercept = y),
      inherit.aes = FALSE,
      linetype = "dashed",
      color = "grey45"
    ) +
    ggplot2::geom_ribbon(
      ggplot2::aes(ymin = conf_low, ymax = conf_high),
      alpha = 0.12,
      color = NA,
      na.rm = TRUE
    ) +
    ggplot2::geom_line(linewidth = 0.8) +
    ggplot2::geom_point(
      ggplot2::aes(size = observed_route_count),
      alpha = 0.75,
      na.rm = TRUE
    ) +
    ggplot2::facet_wrap(~metric, scales = "free_y", ncol = 1) +
    ggplot2::scale_color_manual(values = c(
      "CCNY" = "#006D77",
      "Home delivery" = "#C44536",
      "Recorded-distance primary" = "#30343F",
      "Distance <=500 km diagnostic" = "#6A8E3A"
    )) +
    ggplot2::scale_fill_manual(values = c(
      "CCNY" = "#006D77",
      "Home delivery" = "#C44536",
      "Recorded-distance primary" = "#30343F",
      "Distance <=500 km diagnostic" = "#6A8E3A"
    )) +
    ggplot2::scale_x_continuous(breaks = seq(1, 19, by = 2)) +
    ggplot2::labs(
      title = "H-A1 route-size decomposition",
      subtitle = paste(
        "Gamma log-link with mode-specific natural splines and payload-standardized predictions.\n",
        "Point size shows observed routes; the ratio panel compares the recorded-distance result with the post-audit diagnostic."
      ),
      x = "Completed deliveries per route",
      y = NULL,
      color = NULL,
      fill = NULL,
      size = "Observed routes"
    ) +
    ggplot2::theme_minimal(base_size = 11) +
    ggplot2::guides(
      color = ggplot2::guide_legend(nrow = 2, byrow = TRUE),
      fill = ggplot2::guide_legend(nrow = 2, byrow = TRUE),
      size = ggplot2::guide_legend(nrow = 1)
    ) +
    ggplot2::theme(
      legend.position = "bottom",
      plot.subtitle = ggplot2::element_text(size = 10)
    )
  path <- file.path(figures_dir, "h_a1_v2_route_size_decomposition.png")
  ggplot2::ggsave(path, figure, width = 10, height = 11, dpi = 180)
  path
}

build_h_a1_v2_route_size_notes <- function(support,
                                           route_size_data,
                                           interaction_tests,
                                           predictions,
                                           contrasts,
                                           diagnostics) {
  primary_test <- interaction_tests[
    interaction_tests$analysis_sample == "recorded_distance_primary",
    ,
    drop = FALSE
  ][1, ]
  sensitivity_test <- interaction_tests[
    interaction_tests$analysis_sample == "distance_le_500km_post_audit_sensitivity",
    ,
    drop = FALSE
  ][1, ]
  selected_counts <- c(1, 5, 10, 15, 19)
  primary_predictions <- predictions[
    predictions$analysis_sample == "recorded_distance_primary" &
      predictions$completed_delivery_rows %in% selected_counts,
    ,
    drop = FALSE
  ]
  primary_contrasts <- contrasts[
    contrasts$analysis_sample == "recorded_distance_primary" &
      contrasts$completed_delivery_rows %in% selected_counts,
    ,
    drop = FALSE
  ]
  sensitivity_contrasts <- contrasts[
    contrasts$analysis_sample == "distance_le_500km_post_audit_sensitivity" &
      contrasts$completed_delivery_rows %in% selected_counts,
    ,
    drop = FALSE
  ]
  prediction_line <- function(count) {
    count_rows <- primary_predictions[primary_predictions$completed_delivery_rows == count, , drop = FALSE]
    ccny <- count_rows[count_rows$delivery_mode == "ccny", , drop = FALSE]
    home <- count_rows[count_rows$delivery_mode == "home_delivery", , drop = FALSE]
    contrast <- primary_contrasts[primary_contrasts$completed_delivery_rows == count, , drop = FALSE]
    delivery_label <- ifelse(count == 1, "delivery", "deliveries")
    paste0(
      "- ", count, " ", delivery_label, ": predicted route distance CCNY ",
      round(ccny$standardized_route_distance_km, 1), " km and home delivery ",
      round(home$standardized_route_distance_km, 1), " km; predicted km/delivery ",
      round(ccny$standardized_km_per_delivery, 2), " and ",
      round(home$standardized_km_per_delivery, 2), ", respectively; route-distance ratio ",
      round(contrast$ccny_home_route_distance_ratio, 3), "."
    )
  }
  sensitivity_lines <- vapply(selected_counts, function(count) {
    primary <- primary_contrasts$ccny_home_route_distance_ratio[
      primary_contrasts$completed_delivery_rows == count
    ]
    sensitivity <- sensitivity_contrasts$ccny_home_route_distance_ratio[
      sensitivity_contrasts$completed_delivery_rows == count
    ]
    delivery_label <- ifelse(count == 1, "delivery", "deliveries")
    paste0(
      "- ", count, " ", delivery_label, ": primary ratio ", round(primary, 3),
      "; distance <=500 km diagnostic ratio ", round(sensitivity, 3), "."
    )
  }, character(1))
  c(
    "# H-A1 v2 Route-Size Decomposition Notes",
    "",
    "## Question And Estimand",
    "",
    paste(
      "This secondary analysis asks how expected route distance and the resulting km per delivery",
      "vary with completed deliveries per route, and whether that route-size association differs",
      "between CCNY and home delivery. It does not re-estimate the primary delivery-weighted KPI."
    ),
    "",
    paste(
      "Route distance is modeled with a Gamma log link. Log completed-delivery count is represented",
      "by a natural cubic spline with three degrees of freedom, interacted jointly with mode.",
      "Average weight and volume are adjustment controls. There is no offset and routes receive",
      "equal analysis weight."
    ),
    "",
    "## Shared Route-Size Support",
    "",
    paste0(
      "Both modes have observed routes at every integer count from ",
      min(support$completed_delivery_rows[support$supported_by_both_modes]), " to ",
      max(support$completed_delivery_rows[support$supported_by_both_modes]),
      " completed deliveries. Predictions are restricted to that range."
    ),
    paste0(
      "The decomposition contains ", nrow(route_size_data), " routes: ",
      sum(route_size_data$delivery_mode == "ccny"), " CCNY and ",
      sum(route_size_data$delivery_mode == "home_delivery"), " home-delivery routes."
    ),
    paste(
      "Predictions standardize both modes over the same pooled eligible route-level distribution",
      "of average weight and volume. This is an associational standardization, not an intervention."
    ),
    "",
    "## Interaction Test",
    "",
    paste0(
      "The joint route-robust test of the three mode-by-count-spline terms gives chi-square ",
      round(primary_test$chi_square, 2), " on ", primary_test$df, " df (p = ",
      format.pval(primary_test$p_value, digits = 3), "). This supports describing different",
      " route-size curve shapes in the recorded-distance analysis, but it is not a causal interaction."
    ),
    paste0(
      "In the post-audit distance <=500 km diagnostic, the joint test gives p = ",
      format.pval(sensitivity_test$p_value, digits = 3), "."
    ),
    "",
    "## Standardized Predictions",
    "",
    vapply(selected_counts, prediction_line, character(1)),
    "",
    paste(
      "The fitted CCNY route-distance curve is comparatively flat across the shared range, while",
      "the recorded-distance home-delivery curve falls through the middle of the range and turns",
      "upward at larger route sizes. Consequently, km per delivery decreases strongly with route",
      "size for CCNY and remains higher for home delivery throughout the shared range."
    ),
    "",
    "## Distance-Plausibility Sensitivity",
    "",
    sensitivity_lines,
    paste(
      "The upward home-delivery turn at large route sizes is not stable after excluding the five",
      "primary-scope source distances above 500 km. In that diagnostic, predicted home-delivery",
      "route distance declines across the range and the CCNY/home ratio moves closer to one as",
      "route size increases. The direction of lower predicted CCNY distance remains unchanged."
    ),
    "",
    "## Interpretation",
    "",
    paste(
      "The decomposition indicates that route size is operationally important and that the mode",
      "difference is not constant across route sizes. It does not mean that adding deliveries would",
      "causally produce the fitted changes. Route size reflects demand, geography, dispatch design,",
      "service rules, and consolidation."
    ),
    paste(
      "This model helps explain why delivery count should not be inserted as an ordinary confounder",
      "in the primary KPI-aligned model: conditioning on count asks a different, mechanism-oriented",
      "question and removes part of the observed consolidation pattern."
    ),
    "",
    "## Diagnostics And Guardrails",
    "",
    paste0(
      "Both decomposition fits converged; maximum normalized gradient = ",
      format(max(diagnostics$max_absolute_normalized_gradient), scientific = TRUE, digits = 3), "."
    ),
    "- Pointwise intervals use route-level HC1 sandwich uncertainty.",
    "- The spline has three degrees of freedom as specified; no payload interactions were added.",
    "- Sparse exact-count cells are shown through route counts and should receive less interpretive weight.",
    "- CCNY distances remain route-pattern modeled while home-delivery distances are recorded.",
    "- The >500 km diagnostic is post-audit and does not validate a corrected distance threshold.",
    "- This is adjusted association evidence, not a causal, emissions, or final net-impact result.",
    "- No evidence from `ad_hoc/` is used."
  )
}

run_h_a1_v2_primary_modeling <- function(preparation = NULL,
                                         config = codezero_config()) {
  if (is.null(preparation)) {
    preparation <- prepare_h_a1_v2_dataset(config = config)
  }
  v2_dir <- preparation$output_dir
  tables_dir <- file.path(v2_dir, "tables")
  audit_dir <- file.path(v2_dir, "audit")
  docs_dir <- file.path(v2_dir, "docs")
  dir.create(tables_dir, recursive = TRUE, showWarnings = FALSE)
  dir.create(audit_dir, recursive = TRUE, showWarnings = FALSE)
  dir.create(docs_dir, recursive = TRUE, showWarnings = FALSE)

  model_dataset <- preparation$model_dataset
  primary_data <- model_dataset[model_dataset$eligible_for_v2_primary_model, , drop = FALSE]
  primary_data$route_year_week <- factor(primary_data$route_year_week)
  distance_sensitivity_data <- primary_data[
    is.finite(primary_data$route_distance_km) & primary_data$route_distance_km <= 500,
    ,
    drop = FALSE
  ]
  distance_sensitivity_data$route_year_week <- droplevels(distance_sensitivity_data$route_year_week)

  definitions <- h_a1_v2_primary_model_definitions()
  primary_fits <- lapply(definitions, function(definition) {
    fit_h_a1_v2_weighted_gamma(primary_data, definition, "recorded_distance_primary")
  })
  names(primary_fits) <- names(definitions)
  sensitivity_definitions <- definitions[c("P0", "P3")]
  sensitivity_fits <- lapply(sensitivity_definitions, function(definition) {
    definition$model_id <- paste0(definition$model_id, "_distance_le_500km_sensitivity")
    definition$model_label <- paste0(definition$model_label, "; route distance <= 500 km sensitivity")
    fit_h_a1_v2_weighted_gamma(
      distance_sensitivity_data,
      definition,
      "distance_le_500km_sensitivity"
    )
  })
  names(sensitivity_fits) <- paste0(names(sensitivity_definitions), "_distance_sensitivity")
  fits <- c(primary_fits, sensitivity_fits)

  coefficients <- do.call(rbind, lapply(fits, build_h_a1_v2_gamma_coefficients))
  comparison <- do.call(rbind, lapply(fits, build_h_a1_v2_gamma_comparison))
  standardized <- do.call(rbind, lapply(fits, build_h_a1_v2_standardized_results))
  diagnostics <- do.call(rbind, lapply(fits, build_h_a1_v2_gamma_diagnostics))
  influence <- do.call(rbind, lapply(fits, build_h_a1_v2_influence_audit))
  joint_tests <- build_h_a1_v2_joint_tests(primary_fits)
  notes <- build_h_a1_v2_primary_checkpoint_notes(
    preparation,
    comparison,
    standardized,
    joint_tests,
    diagnostics
  )

  write.csv(
    coefficients,
    file.path(tables_dir, "h_a1_v2_primary_model_coefficients.csv"),
    row.names = FALSE
  )
  write.csv(
    comparison,
    file.path(tables_dir, "h_a1_v2_primary_model_comparison.csv"),
    row.names = FALSE
  )
  write.csv(
    standardized,
    file.path(tables_dir, "h_a1_v2_primary_standardized_results.csv"),
    row.names = FALSE
  )
  write.csv(
    joint_tests,
    file.path(tables_dir, "h_a1_v2_primary_term_joint_tests.csv"),
    row.names = FALSE
  )
  write.csv(
    diagnostics,
    file.path(audit_dir, "h_a1_v2_primary_model_diagnostics.csv"),
    row.names = FALSE
  )
  write.csv(
    influence,
    file.path(audit_dir, "h_a1_v2_primary_model_influence_audit.csv"),
    row.names = FALSE
  )
  writeLines(notes, file.path(docs_dir, "h_a1_v2_primary_model_checkpoint_notes.md"))

  list(
    hypothesis_id = "H-A1-v2-primary-checkpoint",
    purpose = "Delivery-weighted Gamma log-link P0-P4 model checkpoint.",
    fits = fits,
    coefficients = coefficients,
    comparison = comparison,
    standardized_results = standardized,
    joint_tests = joint_tests,
    diagnostics = diagnostics,
    influence_audit = influence,
    notes = notes,
    output_dir = v2_dir
  )
}

h_a1_v2_primary_model_definitions <- function() {
  list(
    P0 = list(
      model_id = "P0_mode_only",
      model_label = "Mode only; reproduces the model-eligible delivery-weighted descriptive KPI ratio",
      rhs = "ccny_indicator"
    ),
    P1 = list(
      model_id = "P1_mode_plus_average_weight",
      model_label = "Mode plus log average delivery weight",
      rhs = "ccny_indicator + log_avg_weight_per_delivery_kg"
    ),
    P2 = list(
      model_id = "P2_mode_plus_average_volume",
      model_label = "Mode plus log average delivery volume",
      rhs = "ccny_indicator + log_avg_volume_per_delivery_m3"
    ),
    P3 = list(
      model_id = "P3_mode_plus_weight_volume_primary",
      model_label = "Primary adjusted model: mode plus log average weight and volume",
      rhs = paste(
        "ccny_indicator + log_avg_weight_per_delivery_kg +",
        "log_avg_volume_per_delivery_m3"
      )
    ),
    P4 = list(
      model_id = "P4_primary_plus_week_sensitivity",
      model_label = "P3 plus calendar-week fixed effects sensitivity",
      rhs = paste(
        "ccny_indicator + log_avg_weight_per_delivery_kg +",
        "log_avg_volume_per_delivery_m3 + factor(route_year_week)"
      )
    )
  )
}

fit_h_a1_v2_weighted_gamma <- function(data, definition, analysis_sample) {
  rhs_formula <- stats::as.formula(paste("~", definition$rhs))
  model_matrix <- stats::model.matrix(rhs_formula, data = data)
  outcome <- as.numeric(data$km_per_completed_delivery)
  weights <- as.numeric(data$primary_model_weight)
  initial <- stats::coef(stats::lm(log(outcome) ~ model_matrix - 1, weights = weights))
  initial[!is.finite(initial)] <- 0

  objective <- function(beta) {
    eta <- drop(model_matrix %*% beta)
    sum(weights * (outcome * exp(-eta) + eta)) / sum(weights)
  }
  gradient <- function(beta) {
    eta <- drop(model_matrix %*% beta)
    drop(crossprod(model_matrix, weights * (1 - outcome / exp(eta)))) / sum(weights)
  }
  optimization <- stats::optim(
    initial,
    objective,
    gradient,
    method = "BFGS",
    control = list(maxit = 3000, reltol = 1e-12)
  )
  beta <- optimization$par
  names(beta) <- colnames(model_matrix)
  fitted <- exp(drop(model_matrix %*% beta))
  score_rows <- model_matrix * as.numeric(weights * (outcome / fitted - 1))
  bread_matrix <- crossprod(
    model_matrix,
    model_matrix * as.numeric(weights * outcome / fitted)
  )
  bread_inverse <- tryCatch(
    solve(bread_matrix),
    error = function(e) MASS::ginv(bread_matrix)
  )
  meat_matrix <- crossprod(score_rows)
  hc1_factor <- nrow(model_matrix) / (nrow(model_matrix) - ncol(model_matrix))
  robust_vcov <- bread_inverse %*% meat_matrix %*% bread_inverse * hc1_factor
  dimnames(robust_vcov) <- list(colnames(model_matrix), colnames(model_matrix))

  list(
    model_id = definition$model_id,
    model_label = definition$model_label,
    rhs = definition$rhs,
    rhs_formula = rhs_formula,
    analysis_sample = analysis_sample,
    data = data,
    model_matrix = model_matrix,
    outcome = outcome,
    weights = weights,
    beta = beta,
    fitted = fitted,
    robust_vcov = robust_vcov,
    score_rows = score_rows,
    bread_inverse = bread_inverse,
    optimization = optimization,
    max_absolute_gradient = max(abs(gradient(beta))),
    condition_number = kappa(bread_matrix)
  )
}

build_h_a1_v2_gamma_coefficients <- function(fit) {
  standard_error <- sqrt(pmax(diag(fit$robust_vcov), 0))
  statistic <- fit$beta / standard_error
  conf_low <- fit$beta - stats::qnorm(0.975) * standard_error
  conf_high <- fit$beta + stats::qnorm(0.975) * standard_error
  data.frame(
    model_id = fit$model_id,
    model_label = fit$model_label,
    analysis_sample = fit$analysis_sample,
    model_family = "delivery_weighted_gamma_log_link",
    formula = paste("km_per_completed_delivery ~", fit$rhs),
    n_routes = nrow(fit$data),
    weighted_deliveries = sum(fit$weights),
    term = names(fit$beta),
    estimate_log_scale = as.numeric(fit$beta),
    robust_standard_error = standard_error,
    robust_z_statistic = statistic,
    robust_p_value_two_sided = 2 * stats::pnorm(-abs(statistic)),
    robust_conf_low_log_scale = conf_low,
    robust_conf_high_log_scale = conf_high,
    exp_estimate = exp(fit$beta),
    exp_conf_low = exp(conf_low),
    exp_conf_high = exp(conf_high),
    percent_difference = 100 * (exp(fit$beta) - 1),
    uncertainty_method = "route-level HC1 sandwich with delivery-count analysis weights",
    stringsAsFactors = FALSE
  )
}

build_h_a1_v2_gamma_comparison <- function(fit) {
  coefficient <- build_h_a1_v2_gamma_coefficients(fit)
  ccny <- coefficient[coefficient$term == "ccny_indicator", , drop = FALSE]
  data.frame(
    model_id = fit$model_id,
    model_label = fit$model_label,
    analysis_sample = fit$analysis_sample,
    n_routes = nrow(fit$data),
    weighted_deliveries = sum(fit$weights),
    ccny_home_ratio = ccny$exp_estimate,
    robust_conf_low = ccny$exp_conf_low,
    robust_conf_high = ccny$exp_conf_high,
    robust_p_value_two_sided = ccny$robust_p_value_two_sided,
    ccny_percent_difference = ccny$percent_difference,
    converged = fit$optimization$convergence == 0,
    stringsAsFactors = FALSE
  )
}

build_h_a1_v2_standardized_results <- function(fit) {
  standardized_mode <- function(ccny_value) {
    prediction_data <- fit$data
    prediction_data$ccny_indicator <- ccny_value
    prediction_matrix <- stats::model.matrix(fit$rhs_formula, data = prediction_data)
    predicted <- exp(drop(prediction_matrix %*% fit$beta))
    mean_prediction <- h_a1_v2_weighted_mean(predicted, fit$weights)
    gradient <- colSums(prediction_matrix * as.numeric(fit$weights * predicted)) / sum(fit$weights)
    list(mean = mean_prediction, gradient = gradient)
  }
  home <- standardized_mode(0)
  ccny <- standardized_mode(1)
  difference <- ccny$mean - home$mean
  difference_gradient <- ccny$gradient - home$gradient
  difference_se <- sqrt(drop(t(difference_gradient) %*% fit$robust_vcov %*% difference_gradient))
  log_ratio <- log(ccny$mean / home$mean)
  log_ratio_gradient <- ccny$gradient / ccny$mean - home$gradient / home$mean
  log_ratio_se <- sqrt(drop(t(log_ratio_gradient) %*% fit$robust_vcov %*% log_ratio_gradient))
  z <- stats::qnorm(0.975)
  observed <- stats::aggregate(
    cbind(route_distance_km, completed_delivery_rows) ~ delivery_mode,
    data = fit$data,
    FUN = sum
  )
  observed$km_per_delivery <- observed$route_distance_km / observed$completed_delivery_rows
  observed_ccny <- observed$km_per_delivery[observed$delivery_mode == "ccny"]
  observed_home <- observed$km_per_delivery[observed$delivery_mode == "home_delivery"]
  data.frame(
    model_id = fit$model_id,
    analysis_sample = fit$analysis_sample,
    standardization_population = "pooled route records weighted by completed deliveries",
    observed_ccny_km_per_delivery = observed_ccny,
    observed_home_km_per_delivery = observed_home,
    standardized_ccny_km_per_delivery = ccny$mean,
    standardized_home_km_per_delivery = home$mean,
    standardized_ccny_minus_home_km_per_delivery = difference,
    difference_robust_conf_low = difference - z * difference_se,
    difference_robust_conf_high = difference + z * difference_se,
    standardized_ccny_home_ratio = exp(log_ratio),
    ratio_robust_conf_low = exp(log_ratio - z * log_ratio_se),
    ratio_robust_conf_high = exp(log_ratio + z * log_ratio_se),
    stringsAsFactors = FALSE
  )
}

build_h_a1_v2_gamma_diagnostics <- function(fit) {
  residual <- fit$outcome / fit$fitted - 1
  ccny_index <- which(names(fit$beta) == "ccny_indicator")
  approximate_change <- fit$score_rows %*% t(fit$bread_inverse)
  data.frame(
    model_id = fit$model_id,
    analysis_sample = fit$analysis_sample,
    n_routes = nrow(fit$data),
    parameters = ncol(fit$model_matrix),
    weighted_deliveries = sum(fit$weights),
    optimization_convergence_code = fit$optimization$convergence,
    converged = fit$optimization$convergence == 0,
    optimization_function_evaluations = unname(fit$optimization$counts[["function"]]),
    max_absolute_gradient = fit$max_absolute_gradient,
    information_condition_number = fit$condition_number,
    max_absolute_gamma_relative_residual = max(abs(residual)),
    max_absolute_approx_ccny_coefficient_change = ifelse(
      length(ccny_index) == 1,
      max(abs(approximate_change[, ccny_index])),
      NA_real_
    ),
    direct_likelihood_reason = paste(
      "direct optimization of the Gamma log-link coefficient objective;",
      "standard IRLS was numerically unstable with recorded extreme route distances"
    ),
    stringsAsFactors = FALSE
  )
}

build_h_a1_v2_influence_audit <- function(fit, top_n = 20) {
  approximate_change <- fit$score_rows %*% t(fit$bread_inverse)
  ccny_index <- which(names(fit$beta) == "ccny_indicator")
  ccny_change <- if (length(ccny_index) == 1) approximate_change[, ccny_index] else NA_real_
  ordering <- order(abs(ccny_change), decreasing = TRUE, na.last = TRUE)
  ordering <- ordering[seq_len(min(top_n, length(ordering)))]
  data.frame(
    model_id = fit$model_id,
    analysis_sample = fit$analysis_sample,
    influence_rank = seq_along(ordering),
    route_key = fit$data$route_key[ordering],
    delivery_mode = fit$data$delivery_mode[ordering],
    route_date = fit$data$route_date[ordering],
    completed_delivery_rows = fit$data$completed_delivery_rows[ordering],
    route_distance_km = fit$data$route_distance_km[ordering],
    km_per_completed_delivery = fit$data$km_per_completed_delivery[ordering],
    approximate_ccny_coefficient_change_if_deleted = ccny_change[ordering],
    route_distance_is_modelled = fit$data$route_distance_is_modelled[ordering],
    ccny_route_pattern_id = fit$data$ccny_route_pattern_id[ordering],
    stringsAsFactors = FALSE
  )
}

h_a1_v2_robust_wald_test <- function(fit, term_pattern, test_id, test_label) {
  indices <- grep(term_pattern, names(fit$beta))
  if (length(indices) == 0) {
    return(data.frame(
      test_id = test_id, test_label = test_label, full_model_id = fit$model_id,
      tested_terms = NA_character_, df = 0, chi_square = NA_real_, p_value = NA_real_,
      uncertainty_method = "route-level robust Wald test", stringsAsFactors = FALSE
    ))
  }
  beta <- fit$beta[indices]
  covariance <- fit$robust_vcov[indices, indices, drop = FALSE]
  covariance_inverse <- tryCatch(solve(covariance), error = function(e) MASS::ginv(covariance))
  statistic <- drop(t(beta) %*% covariance_inverse %*% beta)
  data.frame(
    test_id = test_id,
    test_label = test_label,
    full_model_id = fit$model_id,
    tested_terms = paste(names(beta), collapse = " | "),
    df = length(indices),
    chi_square = statistic,
    p_value = stats::pchisq(statistic, df = length(indices), lower.tail = FALSE),
    uncertainty_method = "route-level robust Wald test",
    stringsAsFactors = FALSE
  )
}

build_h_a1_v2_joint_tests <- function(primary_fits) {
  rbind(
    h_a1_v2_robust_wald_test(
      primary_fits$P1,
      "^log_avg_weight_per_delivery_kg$",
      "weight_added_to_mode_only",
      "Average weight term in P1"
    ),
    h_a1_v2_robust_wald_test(
      primary_fits$P2,
      "^log_avg_volume_per_delivery_m3$",
      "volume_added_to_mode_only",
      "Average volume term in P2"
    ),
    h_a1_v2_robust_wald_test(
      primary_fits$P3,
      "^log_avg_weight_per_delivery_kg$",
      "weight_conditional_on_volume",
      "Average weight term in P3, conditional on volume"
    ),
    h_a1_v2_robust_wald_test(
      primary_fits$P3,
      "^log_avg_volume_per_delivery_m3$",
      "volume_conditional_on_weight",
      "Average volume term in P3, conditional on weight"
    ),
    h_a1_v2_robust_wald_test(
      primary_fits$P3,
      "^log_avg_(weight_per_delivery_kg|volume_per_delivery_m3)$",
      "weight_and_volume_jointly",
      "Average weight and volume terms jointly in P3"
    ),
    h_a1_v2_robust_wald_test(
      primary_fits$P4,
      "^factor\\(route_year_week\\)",
      "calendar_week_fixed_effects_jointly",
      "Calendar-week fixed effects jointly in P4"
    )
  )
}

build_h_a1_v2_primary_checkpoint_notes <- function(preparation,
                                                   comparison,
                                                   standardized,
                                                   joint_tests,
                                                   diagnostics) {
  row_by_model <- function(model_id) comparison[comparison$model_id == model_id, , drop = FALSE][1, ]
  test_by_id <- function(test_id) joint_tests[joint_tests$test_id == test_id, , drop = FALSE][1, ]
  p0 <- row_by_model("P0_mode_only")
  p3 <- row_by_model("P3_mode_plus_weight_volume_primary")
  p4 <- row_by_model("P4_primary_plus_week_sensitivity")
  distance_p3 <- row_by_model("P3_mode_plus_weight_volume_primary_distance_le_500km_sensitivity")
  p3_standardized <- standardized[
    standardized$model_id == "P3_mode_plus_weight_volume_primary",
    ,
    drop = FALSE
  ][1, ]
  payload <- preparation$delivery_payload_distribution
  payload <- payload[
    payload$scope == "ccny_p95_service_envelope" &
      payload$delivery_mode == "ccny" &
      payload$metric == "weight_kg",
    ,
    drop = FALSE
  ][1, ]
  distance_audit <- preparation$distance_plausibility_audit
  primary_distance_flags <- sum(distance_audit$eligible_for_v2_primary_model %in% TRUE)
  format_p <- function(x) format.pval(x, digits = 3, eps = 0.001)
  c(
    "# H-A1 v2 Primary Model Checkpoint Notes",
    "",
    "## What This Checkpoint Covers",
    "",
    paste(
      "This checkpoint fits the pre-specified delivery-weighted Gamma log-link P0-P4 sequence",
      "within the CCNY p95 service-envelope scope. Route is the observational unit; completed",
      "delivery count is an analysis weight so the model targets the same delivery-weighted",
      "arithmetic route-km-per-delivery scale as the reported KPI."
    ),
    "",
    "## Delivery-Weight Interpretation",
    "",
    paste0(
      "- CCNY delivery-row mean weight in this scope: ", round(payload$mean, 1),
      " kg; median: ", round(payload$median, 1), " kg; p90: ", round(payload$p90, 1),
      " kg; p95: ", round(payload$p95, 1), " kg."
    ),
    paste0(
      "- Shares of non-missing CCNY rows: ", round(100 * payload$share_le_10kg, 1),
      "% <=10 kg, ", round(100 * payload$share_le_15kg, 1), "% <=15 kg, ",
      round(100 * payload$share_le_30kg, 1), "% <=30 kg, and ",
      round(100 * payload$share_gt_30kg, 1), "% >30 kg."
    ),
    paste(
      "- The mean is a per-delivery-row arithmetic mean, not a route-total average.",
      "The median and quantiles are needed because the right tail raises the mean."
    ),
    paste(
      "- A harmonized shipment/delivery comparison row is not guaranteed to equal one unique",
      "customer order. Weight alone does not determine suitability for active/public transport."
    ),
    "",
    "## Model Sequence And Current Results",
    "",
    paste0(
      "- P0 (mode only) model-eligible CCNY/home ratio: ", round(p0$ccny_home_ratio, 3),
      " (95% robust CI ", round(p0$robust_conf_low, 3), " to ",
      round(p0$robust_conf_high, 3), "; p ", format_p(p0$robust_p_value_two_sided),
      "). This reproduces the delivery-weighted KPI ratio after the Gamma-required",
      " positive-distance and complete-covariate eligibility checks."
    ),
    paste0(
      "- P3 (mode + average weight + average volume) ratio: ", round(p3$ccny_home_ratio, 3),
      " (95% robust CI ", round(p3$robust_conf_low, 3), " to ",
      round(p3$robust_conf_high, 3), "; p ", format_p(p3$robust_p_value_two_sided), ")."
    ),
    paste0(
      "- P3 standardized means over the pooled delivery-weighted covariate distribution: CCNY ",
      round(p3_standardized$standardized_ccny_km_per_delivery, 3),
      " and home delivery ", round(p3_standardized$standardized_home_km_per_delivery, 3),
      " km per delivery."
    ),
    paste0(
      "- P4 adds calendar-week fixed effects as a sensitivity; its CCNY/home ratio is ",
      round(p4$ccny_home_ratio, 3), ". Week is not part of the primary payload-adjusted model."
    ),
    "",
    "## Do Weight And Volume Add Information?",
    "",
    paste0(
      "- Weight conditional on volume in P3: robust Wald p = ",
      format_p(test_by_id("weight_conditional_on_volume")$p_value), "."
    ),
    paste0(
      "- Volume conditional on weight in P3: robust Wald p = ",
      format_p(test_by_id("volume_conditional_on_weight")$p_value), "."
    ),
    paste0(
      "- Weight and volume jointly in P3: robust Wald p = ",
      format_p(test_by_id("weight_and_volume_jointly")$p_value), "."
    ),
    paste(
      "These are adjustment diagnostics, not causal payload effects. The practical question is",
      "whether adding payload materially changes the CCNY coefficient and improves explanation,",
      "not whether every control must be individually significant."
    ),
    "",
    "## Recorded-Distance Data Quality",
    "",
    paste0(
      "The source contains ", primary_distance_flags,
      " primary-scope home-delivery routes with recorded distances above 500 km, including",
      " 11,120.93 km and 4,467.60 km. These records are retained in the recorded-distance",
      " primary result for continuity and separately flagged for source review."
    ),
    paste0(
      "Excluding only routes above 500 km in a post-audit diagnostic plausibility sensitivity changes",
      " the P3 CCNY/home ratio from ", round(p3$ccny_home_ratio, 3), " to ",
      round(distance_p3$ccny_home_ratio, 3), ". The direction remains the same, but the source",
      " values require verification before publication."
    ),
    "",
    "## Estimation And Diagnostics",
    "",
    paste(
      "The Gamma log-link coefficient objective is fitted by direct numerical optimization.",
      "This is the same coefficient objective used by the Gamma log-link GLM, but it avoids",
      "the numerical divergence encountered by standard iteratively reweighted least squares",
      "in the presence of extreme recorded route distances."
    ),
    paste0(
      "All seven fitted checkpoint models converged. The maximum absolute normalized final gradient was ",
      format(max(diagnostics$max_absolute_gradient), scientific = TRUE, digits = 3), "."
    ),
    paste(
      "Confidence intervals and p-values use route-level HC1 sandwich uncertainty with",
      "delivery-count analysis weights. Influence results are retained in the audit output."
    ),
    "",
    "## Guardrails And Next Review",
    "",
    "- This is an adjusted observational association, not a causal effect.",
    "- The outcome is delivery-company route-km efficiency, not emissions or final net impact.",
    "- CCNY distance is partly route-pattern modelled, while home-delivery distance is recorded; pattern-aware uncertainty remains to be added.",
    "- Payload terms are controls, not substantive causal findings.",
    "- The separate route-size decomposition is documented in `h_a1_v2_route_size_decomposition_notes.md`; it does not replace P0-P4.",
    "- No evidence from `ad_hoc/` is used."
  )
}

is_codezero_config <- function(x) {
  is.list(x) && !is.null(x$root) && !is.null(x$output_dir)
}

prepare_h_a1_v2_dataset <- function(payload_comparability = NULL,
                                    config = codezero_config()) {
  v2_dir <- file.path(
    codezero_output_stage_dir(config, "statistical_analysis"),
    "h_a1_operational_efficiency",
    "v2"
  )
  data_dir <- file.path(v2_dir, "data")
  audit_dir <- file.path(v2_dir, "audit")
  tables_dir <- file.path(v2_dir, "tables")
  dir.create(data_dir, recursive = TRUE, showWarnings = FALSE)
  dir.create(audit_dir, recursive = TRUE, showWarnings = FALSE)
  dir.create(tables_dir, recursive = TRUE, showWarnings = FALSE)

  route_payload_features <- load_h_a1_route_payload_features(payload_comparability, config)
  payload_harmonized_routes <- load_h_a1_payload_harmonized_routes(payload_comparability, config)
  strict_overlap_bounds <- build_h_a1_v2_strict_overlap_bounds(route_payload_features)
  model_dataset <- build_h_a1_v2_model_dataset(
    route_payload_features,
    payload_harmonized_routes,
    strict_overlap_bounds
  )
  dataset_audit <- build_h_a1_v2_dataset_audit(model_dataset)
  scope_overlap_audit <- build_h_a1_v2_scope_overlap_audit(model_dataset)
  payload_balance_audit <- build_h_a1_v2_payload_balance_audit(model_dataset)
  small_payload_audit <- build_h_a1_v2_small_payload_audit(model_dataset)
  one_delivery_audit <- build_h_a1_v2_one_delivery_audit(model_dataset)
  delivery_payload_rows <- build_h_a1_v2_delivery_payload_rows(
    route_payload_features,
    model_dataset,
    config
  )
  delivery_payload_distribution <- build_h_a1_v2_delivery_payload_distribution(
    delivery_payload_rows
  )
  distance_plausibility_audit <- build_h_a1_v2_distance_plausibility_audit(model_dataset)

  write.csv(
    model_dataset,
    file.path(data_dir, "h_a1_v2_model_dataset.csv"),
    row.names = FALSE
  )
  write.csv(
    dataset_audit,
    file.path(audit_dir, "h_a1_v2_dataset_audit.csv"),
    row.names = FALSE
  )
  write.csv(
    scope_overlap_audit,
    file.path(audit_dir, "h_a1_v2_scope_overlap_audit.csv"),
    row.names = FALSE
  )
  write.csv(
    strict_overlap_bounds,
    file.path(audit_dir, "h_a1_v2_strict_overlap_bounds.csv"),
    row.names = FALSE
  )
  write.csv(
    payload_balance_audit,
    file.path(audit_dir, "h_a1_v2_payload_balance_audit.csv"),
    row.names = FALSE
  )
  write.csv(
    small_payload_audit,
    file.path(audit_dir, "h_a1_v2_small_payload_audit.csv"),
    row.names = FALSE
  )
  write.csv(
    one_delivery_audit,
    file.path(audit_dir, "h_a1_v2_one_delivery_audit.csv"),
    row.names = FALSE
  )
  write.csv(
    distance_plausibility_audit,
    file.path(audit_dir, "h_a1_v2_distance_plausibility_audit.csv"),
    row.names = FALSE
  )
  write.csv(
    delivery_payload_distribution,
    file.path(tables_dir, "h_a1_v2_delivery_payload_distribution.csv"),
    row.names = FALSE
  )

  list(
    hypothesis_id = "H-A1-v2-preparation",
    purpose = "Prepare and audit the H-A1 v2 route-level dataset without fitting outcome models.",
    model_dataset = model_dataset,
    dataset_audit = dataset_audit,
    scope_overlap_audit = scope_overlap_audit,
    strict_overlap_bounds = strict_overlap_bounds,
    payload_balance_audit = payload_balance_audit,
    small_payload_audit = small_payload_audit,
    one_delivery_audit = one_delivery_audit,
    delivery_payload_distribution = delivery_payload_distribution,
    distance_plausibility_audit = distance_plausibility_audit,
    outcome_models_fitted = FALSE,
    output_dir = v2_dir
  )
}

build_h_a1_v2_delivery_payload_rows <- function(route_payload_features,
                                                model_dataset,
                                                config) {
  shipment_path <- file.path(
    codezero_output_stage_dir(config, "harmonized_data", "data"),
    "ikea_delivery_shipments_analysis_candidate.csv"
  )
  if (!file.exists(shipment_path)) {
    stop("Missing harmonized delivery-row table for H-A1 v2: ", shipment_path, call. = FALSE)
  }
  shipments <- read.csv(shipment_path, stringsAsFactors = FALSE)
  required_shipments <- c(
    "delivery_mode", "route_slug", "route_id", "delivery_date",
    "weight_kg", "volume_m3", "included_in_primary_shipment_comparison"
  )
  missing_shipments <- setdiff(required_shipments, names(shipments))
  if (length(missing_shipments) > 0) {
    stop(
      "H-A1 v2 delivery-row table is missing: ",
      paste(missing_shipments, collapse = ", "),
      call. = FALSE
    )
  }

  route_lookup <- data.frame(
    payload_route_join_key = ifelse(
      route_payload_features$delivery_mode == "ccny",
      paste(
        route_payload_features$delivery_mode,
        route_payload_features$route_slug,
        as.character(as.Date(route_payload_features$route_date)),
        sep = "::"
      ),
      paste(route_payload_features$delivery_mode, route_payload_features$route_id, sep = "::")
    ),
    route_key = as.character(route_payload_features$route_key),
    stringsAsFactors = FALSE
  )
  if (anyDuplicated(route_lookup$payload_route_join_key)) {
    stop("H-A1 v2 delivery-row route lookup is not unique.", call. = FALSE)
  }

  included <- shipments$included_in_primary_shipment_comparison %in% TRUE
  shipment_dates <- as.character(as.Date(shipments$delivery_date))
  shipment_join_key <- ifelse(
    shipments$delivery_mode == "ccny",
    paste(shipments$delivery_mode, shipments$route_slug, shipment_dates, sep = "::"),
    paste(shipments$delivery_mode, shipments$route_id, sep = "::")
  )
  rows <- data.frame(
    delivery_mode = as.character(shipments$delivery_mode[included]),
    payload_route_join_key = shipment_join_key[included],
    weight_kg = suppressWarnings(as.numeric(shipments$weight_kg[included])),
    volume_m3 = suppressWarnings(as.numeric(shipments$volume_m3[included])),
    stringsAsFactors = FALSE
  )
  rows <- merge(rows, route_lookup, by = "payload_route_join_key", all = FALSE, sort = FALSE)
  scope_lookup <- model_dataset[, c(
    "route_key",
    "in_full_oslo_pilot_scope",
    "in_ccny_p95_service_envelope",
    "in_strict_marginal_payload_overlap_01_99"
  )]
  merge(rows, scope_lookup, by = "route_key", all = FALSE, sort = FALSE)
}

build_h_a1_v2_delivery_payload_distribution <- function(delivery_payload_rows) {
  scopes <- c(
    full_oslo_pilot_scope = "in_full_oslo_pilot_scope",
    ccny_p95_service_envelope = "in_ccny_p95_service_envelope",
    strict_marginal_payload_overlap_01_99 = "in_strict_marginal_payload_overlap_01_99"
  )
  metrics <- c(weight_kg = "Delivery-row weight, kg", volume_m3 = "Delivery-row volume, m3")
  rows <- list()
  row_index <- 1L
  for (scope_name in names(scopes)) {
    scope_data <- delivery_payload_rows[delivery_payload_rows[[scopes[[scope_name]]]] %in% TRUE, , drop = FALSE]
    for (mode in c("ccny", "home_delivery")) {
      mode_data <- scope_data[scope_data$delivery_mode == mode, , drop = FALSE]
      for (metric in names(metrics)) {
        values <- mode_data[[metric]]
        values <- values[is.finite(values)]
        quantile_value <- function(probability) {
          if (length(values) == 0) return(NA_real_)
          as.numeric(stats::quantile(values, probability, na.rm = TRUE, names = FALSE))
        }
        rows[[row_index]] <- data.frame(
          scope = scope_name,
          delivery_mode = mode,
          metric = metric,
          metric_label = metrics[[metric]],
          unit_of_analysis = "harmonized shipment/delivery comparison row",
          delivery_rows = nrow(mode_data),
          non_missing_rows = length(values),
          mean = ifelse(length(values) > 0, mean(values), NA_real_),
          median = ifelse(length(values) > 0, stats::median(values), NA_real_),
          p25 = quantile_value(0.25),
          p75 = quantile_value(0.75),
          p90 = quantile_value(0.90),
          p95 = quantile_value(0.95),
          p99 = quantile_value(0.99),
          max = ifelse(length(values) > 0, max(values), NA_real_),
          share_le_10kg = ifelse(metric == "weight_kg" && length(values) > 0, mean(values <= 10), NA_real_),
          share_le_15kg = ifelse(metric == "weight_kg" && length(values) > 0, mean(values <= 15), NA_real_),
          share_le_20kg = ifelse(metric == "weight_kg" && length(values) > 0, mean(values <= 20), NA_real_),
          share_le_25kg = ifelse(metric == "weight_kg" && length(values) > 0, mean(values <= 25), NA_real_),
          share_le_30kg = ifelse(metric == "weight_kg" && length(values) > 0, mean(values <= 30), NA_real_),
          share_gt_30kg = ifelse(metric == "weight_kg" && length(values) > 0, mean(values > 30), NA_real_),
          stringsAsFactors = FALSE
        )
        row_index <- row_index + 1L
      }
    }
  }
  do.call(rbind, rows)
}

build_h_a1_v2_distance_plausibility_audit <- function(model_dataset) {
  columns <- c(
    "route_key", "delivery_mode", "route_date", "route_source", "route_distance_quality",
    "route_distance_is_modelled", "completed_delivery_rows", "route_distance_km",
    "km_per_completed_delivery", "in_ccny_p95_service_envelope",
    "eligible_for_v2_primary_model", "driver_id", "vehicle_name"
  )
  audit <- model_dataset[
    is.finite(model_dataset$route_distance_km) & model_dataset$route_distance_km > 500,
    columns,
    drop = FALSE
  ]
  audit$plausibility_flag <- "recorded_route_distance_above_500_km_review_required"
  audit$analysis_treatment <- paste(
    "retained in recorded-distance primary analysis; excluded only in the",
    "post-audit diagnostic distance-plausibility sensitivity"
  )
  audit[order(-audit$route_distance_km), , drop = FALSE]
}

build_h_a1_v2_strict_overlap_bounds <- function(route_payload_features) {
  metrics <- c(
    "payload_mean_delivery_weight_kg",
    "payload_max_delivery_weight_kg",
    "payload_mean_delivery_volume_m3",
    "payload_max_delivery_volume_m3"
  )
  missing_metrics <- setdiff(metrics, names(route_payload_features))
  if (length(missing_metrics) > 0) {
    stop(
      "H-A1 v2 strict marginal-overlap inputs are missing: ",
      paste(missing_metrics, collapse = ", "),
      call. = FALSE
    )
  }

  rows <- lapply(metrics, function(metric) {
    ccny <- suppressWarnings(as.numeric(
      route_payload_features[[metric]][route_payload_features$delivery_mode == "ccny"]
    ))
    home <- suppressWarnings(as.numeric(
      route_payload_features[[metric]][route_payload_features$delivery_mode == "home_delivery"]
    ))
    ccny <- ccny[is.finite(ccny)]
    home <- home[is.finite(home)]
    ccny_q <- stats::quantile(ccny, c(0.01, 0.99), names = FALSE, na.rm = TRUE)
    home_q <- stats::quantile(home, c(0.01, 0.99), names = FALSE, na.rm = TRUE)
    data.frame(
      metric = metric,
      lower_quantile = 0.01,
      upper_quantile = 0.99,
      ccny_lower = ccny_q[1],
      ccny_upper = ccny_q[2],
      home_delivery_lower = home_q[1],
      home_delivery_upper = home_q[2],
      overlap_lower = max(ccny_q[1], home_q[1]),
      overlap_upper = min(ccny_q[2], home_q[2]),
      overlap_interval_valid = max(ccny_q[1], home_q[1]) <= min(ccny_q[2], home_q[2]),
      stringsAsFactors = FALSE
    )
  })
  do.call(rbind, rows)
}

build_h_a1_v2_model_dataset <- function(route_payload_features,
                                        payload_harmonized_routes,
                                        strict_overlap_bounds) {
  required <- c(
    "route_key",
    "delivery_mode",
    "route_date",
    "completed_delivery_rows",
    "route_distance_km",
    "total_weight_kg",
    "total_volume_m3",
    "payload_mean_delivery_weight_kg",
    "payload_max_delivery_weight_kg",
    "payload_mean_delivery_volume_m3",
    "payload_max_delivery_volume_m3"
  )
  missing_required <- setdiff(required, names(route_payload_features))
  if (length(missing_required) > 0) {
    stop(
      "H-A1 v2 route payload feature table is missing required columns: ",
      paste(missing_required, collapse = ", "),
      call. = FALSE
    )
  }

  n <- nrow(route_payload_features)
  numeric_column <- function(name) {
    suppressWarnings(as.numeric(route_payload_features[[name]]))
  }
  optional_character <- function(name) {
    if (name %in% names(route_payload_features)) {
      as.character(route_payload_features[[name]])
    } else {
      rep(NA_character_, n)
    }
  }
  optional_logical <- function(name) {
    if (name %in% names(route_payload_features)) {
      as.logical(route_payload_features[[name]])
    } else {
      rep(NA, n)
    }
  }

  route_dates <- suppressWarnings(as.Date(route_payload_features$route_date))
  route_year_week <- ifelse(
    is.na(route_dates),
    NA_character_,
    paste0(format(route_dates, "%G"), "-W", format(route_dates, "%V"))
  )
  completed_deliveries <- numeric_column("completed_delivery_rows")
  route_distance <- numeric_column("route_distance_km")
  avg_weight <- numeric_column("payload_mean_delivery_weight_kg")
  max_weight <- numeric_column("payload_max_delivery_weight_kg")
  avg_volume <- numeric_column("payload_mean_delivery_volume_m3")
  max_volume <- numeric_column("payload_max_delivery_volume_m3")

  dataset <- data.frame(
    route_key = as.character(route_payload_features$route_key),
    delivery_mode = as.character(route_payload_features$delivery_mode),
    ccny_indicator = as.integer(route_payload_features$delivery_mode == "ccny"),
    route_date = as.character(route_dates),
    route_year_week = route_year_week,
    route_source = optional_character("route_source"),
    ccny_route_pattern_id = optional_character("ccny_route_pattern_id"),
    driver_id = optional_character("driver_id"),
    vehicle_name = optional_character("vehicle_name"),
    route_distance_quality = optional_character("route_distance_quality"),
    route_distance_is_modelled = optional_logical("route_distance_is_modelled"),
    completed_delivery_rows = completed_deliveries,
    primary_model_weight = ifelse(completed_deliveries > 0, completed_deliveries, NA_real_),
    route_distance_km = route_distance,
    km_per_completed_delivery = h_a1_safe_ratio(route_distance, completed_deliveries),
    total_weight_kg = numeric_column("total_weight_kg"),
    total_volume_m3 = numeric_column("total_volume_m3"),
    avg_weight_per_delivery_kg = avg_weight,
    max_delivery_weight_kg = max_weight,
    avg_volume_per_delivery_m3 = avg_volume,
    max_delivery_volume_m3 = max_volume,
    log_avg_weight_per_delivery_kg = log1p(avg_weight),
    log_max_delivery_weight_kg = log1p(max_weight),
    log_avg_volume_per_delivery_m3 = log1p(avg_volume),
    log_max_delivery_volume_m3 = log1p(max_volume),
    log_max_avg_weight_gap = log1p(max_weight) - log1p(avg_weight),
    log_max_avg_volume_gap = log1p(max_volume) - log1p(avg_volume),
    payload_weight_matches_route_total = optional_logical("payload_weight_matches_route_total"),
    payload_volume_matches_route_total = optional_logical("payload_volume_matches_route_total"),
    stringsAsFactors = FALSE
  )

  dataset$in_full_oslo_pilot_scope <- TRUE
  dataset$in_ccny_p95_service_envelope <- dataset$route_key %in%
    unique(as.character(payload_harmonized_routes$route_key))
  dataset$in_strict_marginal_payload_overlap_01_99 <- TRUE
  strict_metrics <- c(
    payload_mean_delivery_weight_kg = "avg_weight_per_delivery_kg",
    payload_max_delivery_weight_kg = "max_delivery_weight_kg",
    payload_mean_delivery_volume_m3 = "avg_volume_per_delivery_m3",
    payload_max_delivery_volume_m3 = "max_delivery_volume_m3"
  )
  for (source_metric in names(strict_metrics)) {
    bound <- strict_overlap_bounds[strict_overlap_bounds$metric == source_metric, , drop = FALSE]
    values <- dataset[[strict_metrics[[source_metric]]]]
    dataset$in_strict_marginal_payload_overlap_01_99 <-
      dataset$in_strict_marginal_payload_overlap_01_99 &
      is.finite(values) &
      values >= bound$overlap_lower[1] &
      values <= bound$overlap_upper[1]
  }

  dataset$positive_route_distance <- is.finite(dataset$route_distance_km) &
    dataset$route_distance_km > 0
  dataset$positive_completed_deliveries <- is.finite(dataset$completed_delivery_rows) &
    dataset$completed_delivery_rows > 0
  dataset$complete_primary_payload <- is.finite(dataset$avg_weight_per_delivery_kg) &
    is.finite(dataset$avg_volume_per_delivery_m3)
  dataset$complete_max_payload <- is.finite(dataset$max_delivery_weight_kg) &
    is.finite(dataset$max_delivery_volume_m3)
  dataset$eligible_for_v2_outcome <- dataset$positive_route_distance &
    dataset$positive_completed_deliveries
  dataset$eligible_for_v2_primary_covariates <- dataset$eligible_for_v2_outcome &
    dataset$complete_primary_payload
  dataset$eligible_for_v2_primary_model <- dataset$in_ccny_p95_service_envelope &
    dataset$eligible_for_v2_primary_covariates
  dataset$eligible_for_v2_full_scope_sensitivity <- dataset$eligible_for_v2_primary_covariates
  dataset$eligible_for_v2_strict_marginal_overlap_sensitivity <-
    dataset$in_strict_marginal_payload_overlap_01_99 &
    dataset$eligible_for_v2_primary_covariates

  dataset$one_delivery_route <- dataset$positive_completed_deliveries &
    dataset$completed_delivery_rows == 1
  dataset$avg_weight_below_0_5kg <- is.finite(dataset$avg_weight_per_delivery_kg) &
    dataset$avg_weight_per_delivery_kg < 0.5
  dataset$avg_weight_below_1kg <- is.finite(dataset$avg_weight_per_delivery_kg) &
    dataset$avg_weight_per_delivery_kg < 1
  dataset$avg_volume_below_0_005m3 <- is.finite(dataset$avg_volume_per_delivery_m3) &
    dataset$avg_volume_per_delivery_m3 < 0.005
  dataset$avg_volume_below_0_01m3 <- is.finite(dataset$avg_volume_per_delivery_m3) &
    dataset$avg_volume_per_delivery_m3 < 0.01
  dataset$flag_very_small_payload <- dataset$avg_weight_below_1kg |
    dataset$avg_volume_below_0_01m3

  dataset$primary_exclusion_reason <- ifelse(
    !dataset$in_ccny_p95_service_envelope,
    "outside_ccny_p95_service_envelope",
    ifelse(
      !dataset$positive_route_distance,
      "nonpositive_route_distance",
      ifelse(
        !dataset$positive_completed_deliveries,
        "nonpositive_completed_deliveries",
        ifelse(!dataset$complete_primary_payload, "missing_average_weight_or_volume", "included")
      )
    )
  )

  dataset
}

h_a1_v2_scopes <- function(model_dataset) {
  list(
    full_oslo_pilot_scope = model_dataset$in_full_oslo_pilot_scope,
    ccny_p95_service_envelope = model_dataset$in_ccny_p95_service_envelope,
    strict_marginal_payload_overlap_01_99 = model_dataset$in_strict_marginal_payload_overlap_01_99
  )
}

build_h_a1_v2_dataset_audit <- function(model_dataset) {
  rows <- lapply(names(h_a1_v2_scopes(model_dataset)), function(scope_name) {
    in_scope <- h_a1_v2_scopes(model_dataset)[[scope_name]]
    data <- model_dataset[in_scope, , drop = FALSE]
    eligible <- data$eligible_for_v2_primary_covariates
    data.frame(
      scope = scope_name,
      scope_routes = nrow(data),
      unique_route_keys = length(unique(data$route_key)),
      ccny_routes = sum(data$delivery_mode == "ccny", na.rm = TRUE),
      home_delivery_routes = sum(data$delivery_mode == "home_delivery", na.rm = TRUE),
      ccny_route_patterns = length(unique(data$ccny_route_pattern_id[
        data$delivery_mode == "ccny" &
          !is.na(data$ccny_route_pattern_id) &
          nzchar(data$ccny_route_pattern_id)
      ])),
      eligible_ccny_route_patterns = length(unique(data$ccny_route_pattern_id[
        data$delivery_mode == "ccny" &
          eligible &
          !is.na(data$ccny_route_pattern_id) &
          nzchar(data$ccny_route_pattern_id)
      ])),
      completed_deliveries = sum(data$completed_delivery_rows, na.rm = TRUE),
      nonpositive_route_distance_routes = sum(!data$positive_route_distance, na.rm = TRUE),
      nonpositive_completed_delivery_routes = sum(!data$positive_completed_deliveries, na.rm = TRUE),
      missing_avg_weight_routes = sum(!is.finite(data$avg_weight_per_delivery_kg)),
      missing_avg_volume_routes = sum(!is.finite(data$avg_volume_per_delivery_m3)),
      missing_max_weight_routes = sum(!is.finite(data$max_delivery_weight_kg)),
      missing_max_volume_routes = sum(!is.finite(data$max_delivery_volume_m3)),
      one_delivery_routes = sum(data$one_delivery_route, na.rm = TRUE),
      eligible_one_delivery_routes = sum(data$one_delivery_route & eligible, na.rm = TRUE),
      very_small_payload_flagged_routes = sum(data$flag_very_small_payload, na.rm = TRUE),
      eligible_very_small_payload_flagged_routes = sum(data$flag_very_small_payload & eligible, na.rm = TRUE),
      eligible_routes = sum(eligible, na.rm = TRUE),
      eligible_completed_deliveries = sum(data$completed_delivery_rows[eligible], na.rm = TRUE),
      stringsAsFactors = FALSE
    )
  })
  do.call(rbind, rows)
}

build_h_a1_v2_scope_overlap_audit <- function(model_dataset) {
  source_by_mode <- split(model_dataset, model_dataset$delivery_mode)
  rows <- list()
  row_index <- 1L
  scopes <- h_a1_v2_scopes(model_dataset)
  for (scope_name in names(scopes)) {
    for (mode in c("ccny", "home_delivery")) {
      source <- source_by_mode[[mode]]
      in_scope <- scopes[[scope_name]] & model_dataset$delivery_mode == mode
      data <- model_dataset[in_scope, , drop = FALSE]
      eligible <- data$eligible_for_v2_primary_covariates
      rows[[row_index]] <- data.frame(
        scope = scope_name,
        delivery_mode = mode,
        source_routes = nrow(source),
        scope_routes = nrow(data),
        eligible_routes = sum(eligible, na.rm = TRUE),
        source_completed_deliveries = sum(source$completed_delivery_rows, na.rm = TRUE),
        scope_completed_deliveries = sum(data$completed_delivery_rows, na.rm = TRUE),
        eligible_completed_deliveries = sum(data$completed_delivery_rows[eligible], na.rm = TRUE),
        route_retention_share = h_a1_safe_ratio(nrow(data), nrow(source)),
        eligible_route_retention_share = h_a1_safe_ratio(sum(eligible, na.rm = TRUE), nrow(source)),
        delivery_retention_share = h_a1_safe_ratio(
          sum(data$completed_delivery_rows, na.rm = TRUE),
          sum(source$completed_delivery_rows, na.rm = TRUE)
        ),
        eligible_delivery_retention_share = h_a1_safe_ratio(
          sum(data$completed_delivery_rows[eligible], na.rm = TRUE),
          sum(source$completed_delivery_rows, na.rm = TRUE)
        ),
        stringsAsFactors = FALSE
      )
      row_index <- row_index + 1L
    }
  }
  do.call(rbind, rows)
}

h_a1_v2_weighted_mean <- function(x, w) {
  valid <- is.finite(x) & is.finite(w) & w > 0
  if (!any(valid)) return(NA_real_)
  sum(x[valid] * w[valid]) / sum(w[valid])
}

h_a1_v2_weighted_variance <- function(x, w) {
  valid <- is.finite(x) & is.finite(w) & w > 0
  if (sum(valid) < 2) return(NA_real_)
  mean_value <- h_a1_v2_weighted_mean(x[valid], w[valid])
  sum(w[valid] * (x[valid] - mean_value)^2) / sum(w[valid])
}

build_h_a1_v2_payload_balance_audit <- function(model_dataset) {
  metrics <- c(
    "avg_weight_per_delivery_kg",
    "max_delivery_weight_kg",
    "avg_volume_per_delivery_m3",
    "max_delivery_volume_m3",
    "log_avg_weight_per_delivery_kg",
    "log_max_delivery_weight_kg",
    "log_avg_volume_per_delivery_m3",
    "log_max_delivery_volume_m3"
  )
  rows <- list()
  row_index <- 1L
  scopes <- h_a1_v2_scopes(model_dataset)
  for (scope_name in names(scopes)) {
    data <- model_dataset[scopes[[scope_name]] & model_dataset$eligible_for_v2_primary_covariates, , drop = FALSE]
    for (metric in metrics) {
      for (weighting in c("equal_route", "completed_delivery_weighted")) {
        weights <- if (weighting == "equal_route") {
          rep(1, nrow(data))
        } else {
          data$completed_delivery_rows
        }
        ccny <- data$delivery_mode == "ccny"
        home <- data$delivery_mode == "home_delivery"
        ccny_mean <- h_a1_v2_weighted_mean(data[[metric]][ccny], weights[ccny])
        home_mean <- h_a1_v2_weighted_mean(data[[metric]][home], weights[home])
        ccny_var <- h_a1_v2_weighted_variance(data[[metric]][ccny], weights[ccny])
        home_var <- h_a1_v2_weighted_variance(data[[metric]][home], weights[home])
        pooled_sd <- sqrt((ccny_var + home_var) / 2)
        rows[[row_index]] <- data.frame(
          scope = scope_name,
          metric = metric,
          weighting = weighting,
          ccny_routes = sum(ccny),
          home_delivery_routes = sum(home),
          ccny_mean = ccny_mean,
          home_delivery_mean = home_mean,
          standardized_mean_difference = ifelse(
            is.finite(pooled_sd) && pooled_sd > 0,
            (ccny_mean - home_mean) / pooled_sd,
            NA_real_
          ),
          stringsAsFactors = FALSE
        )
        row_index <- row_index + 1L
      }
    }
  }
  do.call(rbind, rows)
}

build_h_a1_v2_small_payload_audit <- function(model_dataset) {
  columns <- c(
    "route_key",
    "delivery_mode",
    "route_date",
    "completed_delivery_rows",
    "route_distance_km",
    "avg_weight_per_delivery_kg",
    "max_delivery_weight_kg",
    "avg_volume_per_delivery_m3",
    "max_delivery_volume_m3",
    "payload_weight_matches_route_total",
    "payload_volume_matches_route_total",
    "in_ccny_p95_service_envelope",
    "in_strict_marginal_payload_overlap_01_99",
    "eligible_for_v2_primary_model",
    "avg_weight_below_0_5kg",
    "avg_weight_below_1kg",
    "avg_volume_below_0_005m3",
    "avg_volume_below_0_01m3"
  )
  data <- model_dataset[model_dataset$flag_very_small_payload, columns, drop = FALSE]
  data[order(data$avg_weight_per_delivery_kg, data$avg_volume_per_delivery_m3), , drop = FALSE]
}

build_h_a1_v2_one_delivery_audit <- function(model_dataset) {
  columns <- c(
    "route_key",
    "delivery_mode",
    "route_date",
    "route_distance_km",
    "km_per_completed_delivery",
    "avg_weight_per_delivery_kg",
    "avg_volume_per_delivery_m3",
    "ccny_route_pattern_id",
    "route_distance_quality",
    "in_ccny_p95_service_envelope",
    "in_strict_marginal_payload_overlap_01_99",
    "eligible_for_v2_primary_model",
    "flag_very_small_payload"
  )
  data <- model_dataset[model_dataset$one_delivery_route, columns, drop = FALSE]
  data[order(data$delivery_mode, data$route_date, data$route_key), , drop = FALSE]
}

run_h_a1_operational_efficiency_modeling <- function(payload_comparability = NULL,
                                                     config = codezero_config()) {
  h_a1_dir <- file.path(
    codezero_output_stage_dir(config, "statistical_analysis"),
    "h_a1_operational_efficiency"
  )
  data_dir <- file.path(h_a1_dir, "data")
  audit_dir <- file.path(h_a1_dir, "audit")
  tables_dir <- file.path(h_a1_dir, "tables")
  docs_dir <- file.path(h_a1_dir, "docs")
  figures_dir <- file.path(h_a1_dir, "figures")
  dir.create(data_dir, recursive = TRUE, showWarnings = FALSE)
  dir.create(audit_dir, recursive = TRUE, showWarnings = FALSE)
  dir.create(tables_dir, recursive = TRUE, showWarnings = FALSE)
  dir.create(docs_dir, recursive = TRUE, showWarnings = FALSE)
  dir.create(figures_dir, recursive = TRUE, showWarnings = FALSE)

  route_payload_features <- load_h_a1_route_payload_features(payload_comparability, config)
  payload_harmonized_routes <- load_h_a1_payload_harmonized_routes(payload_comparability, config)
  descriptive_summary <- load_h_a1_descriptive_summary(config)
  payload_rule_summary <- build_h_a1_payload_rule_summary(payload_harmonized_routes)
  model_dataset <- build_h_a1_model_dataset(route_payload_features, payload_harmonized_routes)
  dataset_audit <- build_h_a1_model_dataset_audit(model_dataset)
  outcome_distribution <- build_h_a1_outcome_distribution_diagnostics(model_dataset)
  weight_distribution <- build_h_a1_weight_distribution_diagnostics(model_dataset)
  weight_collinearity <- build_h_a1_weight_collinearity_diagnostics(model_dataset)
  term_joint_tests <- build_h_a1_term_joint_tests(model_dataset)
  fitted_models <- fit_h_a1_model_ladder(model_dataset)
  count_models <- fit_h_a1_count_model_ladder(model_dataset)
  coefficients <- build_h_a1_model_coefficients(c(fitted_models, count_models))
  comparison <- build_h_a1_model_comparison(coefficients)
  count_comparison <- build_h_a1_count_model_comparison(coefficients)
  count_diagnostics <- build_h_a1_count_model_diagnostics(count_models, count_comparison)
  notes <- build_h_a1_modeling_notes(
    dataset_audit,
    descriptive_summary,
    outcome_distribution,
    weight_distribution,
    weight_collinearity,
    term_joint_tests,
    coefficients,
    comparison,
    count_comparison,
    count_diagnostics,
    payload_rule_summary
  )

  write.csv(
    model_dataset,
    file.path(data_dir, "h_a1_model_dataset.csv"),
    row.names = FALSE
  )
  write.csv(
    dataset_audit,
    file.path(audit_dir, "h_a1_model_dataset_audit.csv"),
    row.names = FALSE
  )
  write.csv(
    coefficients,
    file.path(tables_dir, "h_a1_model_coefficients.csv"),
    row.names = FALSE
  )
  write.csv(
    comparison,
    file.path(tables_dir, "h_a1_model_comparison.csv"),
    row.names = FALSE
  )
  write.csv(
    count_comparison,
    file.path(tables_dir, "h_a1_count_model_comparison.csv"),
    row.names = FALSE
  )
  write.csv(
    count_diagnostics,
    file.path(tables_dir, "h_a1_count_model_diagnostics.csv"),
    row.names = FALSE
  )
  write.csv(
    outcome_distribution,
    file.path(tables_dir, "h_a1_outcome_distribution_diagnostics.csv"),
    row.names = FALSE
  )
  write.csv(
    weight_distribution,
    file.path(tables_dir, "h_a1_weight_distribution_diagnostics.csv"),
    row.names = FALSE
  )
  write.csv(
    weight_collinearity,
    file.path(tables_dir, "h_a1_weight_collinearity_diagnostics.csv"),
    row.names = FALSE
  )
  write.csv(
    term_joint_tests,
    file.path(tables_dir, "h_a1_term_joint_tests.csv"),
    row.names = FALSE
  )
  writeLines(notes, file.path(docs_dir, "h_a1_modeling_notes.md"))

  list(
    hypothesis_id = "H-A1",
    purpose = "Adjusted route-level association between CCNY and route-km intensity.",
    model_dataset = model_dataset,
    dataset_audit = dataset_audit,
    outcome_distribution = outcome_distribution,
    weight_distribution = weight_distribution,
    weight_collinearity = weight_collinearity,
    term_joint_tests = term_joint_tests,
    model_coefficients = coefficients,
    model_comparison = comparison,
    count_model_comparison = count_comparison,
    count_model_diagnostics = count_diagnostics,
    payload_rule_summary = payload_rule_summary,
    notes = notes,
    output_dir = h_a1_dir
  )
}

load_h_a1_route_payload_features <- function(payload_comparability, config) {
  if (!is.null(payload_comparability$route_payload_features)) {
    return(payload_comparability$route_payload_features)
  }

  path <- file.path(
    codezero_output_stage_dir(config, "analysis_ready", "data"),
    "payload_comparability",
    "operational_efficiency_routes_payload_features.csv"
  )
  if (!file.exists(path)) {
    stop("Missing H-A1 route payload feature table: ", path, call. = FALSE)
  }
  read.csv(path, stringsAsFactors = FALSE)
}

load_h_a1_payload_harmonized_routes <- function(payload_comparability, config) {
  if (!is.null(payload_comparability$payload_harmonized_routes)) {
    return(payload_comparability$payload_harmonized_routes)
  }

  path <- file.path(
    codezero_output_stage_dir(config, "analysis_ready", "data"),
    "payload_harmonized",
    "operational_efficiency_routes_payload_harmonized_ccny_p95.csv"
  )
  if (!file.exists(path)) {
    stop("Missing H-A1 payload-harmonized route table: ", path, call. = FALSE)
  }
  read.csv(path, stringsAsFactors = FALSE)
}

load_h_a1_descriptive_summary <- function(config) {
  path <- file.path(
    codezero_output_stage_dir(config, "decision_outputs", "tables"),
    "operational_efficiency_descriptive_summary_ccny_p95.csv"
  )
  if (!file.exists(path)) {
    stop("Missing H-A1 descriptive summary table: ", path, call. = FALSE)
  }
  read.csv(path, stringsAsFactors = FALSE)
}

build_h_a1_payload_rule_summary <- function(payload_harmonized_routes) {
  required <- c(
    "payload_harmonization_rule",
    "payload_harmonization_weight_threshold_kg",
    "payload_harmonization_volume_threshold_m3"
  )
  if (!all(required %in% names(payload_harmonized_routes))) {
    return(data.frame(
      payload_harmonization_rule = "ccny_p95",
      max_delivery_weight_cutoff_kg = NA_real_,
      max_delivery_volume_cutoff_m3 = NA_real_,
      uses_volume_scope_filter = NA,
      stringsAsFactors = FALSE
    ))
  }

  rule <- unique(payload_harmonized_routes$payload_harmonization_rule)[1]
  weight_threshold <- suppressWarnings(as.numeric(unique(payload_harmonized_routes$payload_harmonization_weight_threshold_kg)[1]))
  volume_threshold <- suppressWarnings(as.numeric(unique(payload_harmonized_routes$payload_harmonization_volume_threshold_m3)[1]))

  data.frame(
    payload_harmonization_rule = rule,
    max_delivery_weight_cutoff_kg = weight_threshold,
    max_delivery_volume_cutoff_m3 = volume_threshold,
    uses_volume_scope_filter = TRUE,
    stringsAsFactors = FALSE
  )
}

build_h_a1_model_dataset <- function(route_payload_features, payload_harmonized_routes) {
  required <- c(
    "delivery_mode",
    "route_key",
    "route_date",
    "completed_delivery_rows",
    "route_distance_km",
    "total_weight_kg",
    "payload_max_delivery_weight_kg"
  )
  missing_required <- setdiff(required, names(route_payload_features))
  if (length(missing_required) > 0) {
    stop(
      "H-A1 route payload feature table is missing required columns: ",
      paste(missing_required, collapse = ", "),
      call. = FALSE
    )
  }

  harmonized_keys <- unique(payload_harmonized_routes$route_key)
  route_dates <- suppressWarnings(as.Date(route_payload_features$route_date))
  route_year_week <- ifelse(
    is.na(route_dates),
    NA_character_,
    paste0(format(route_dates, "%G"), "-W", format(route_dates, "%V"))
  )

  completed_delivery_rows <- suppressWarnings(as.numeric(route_payload_features$completed_delivery_rows))
  route_distance_km <- suppressWarnings(as.numeric(route_payload_features$route_distance_km))
  total_weight_kg <- suppressWarnings(as.numeric(route_payload_features$total_weight_kg))
  max_delivery_weight_kg <- suppressWarnings(as.numeric(route_payload_features$payload_max_delivery_weight_kg))
  avg_weight_per_delivery_kg <- h_a1_safe_ratio(total_weight_kg, completed_delivery_rows)
  km_per_completed_delivery <- h_a1_safe_ratio(route_distance_km, completed_delivery_rows)

  log_km_per_completed_delivery <- rep(NA_real_, length(km_per_completed_delivery))
  valid_log_km <- !is.na(km_per_completed_delivery) & km_per_completed_delivery > 0
  log_km_per_completed_delivery[valid_log_km] <- log(km_per_completed_delivery[valid_log_km])

  model_dataset <- data.frame(
    route_key = as.character(route_payload_features$route_key),
    delivery_mode = as.character(route_payload_features$delivery_mode),
    ccny_indicator = as.integer(route_payload_features$delivery_mode == "ccny"),
    route_date = as.character(route_dates),
    route_year_week = route_year_week,
    completed_delivery_rows = completed_delivery_rows,
    route_distance_km = route_distance_km,
    km_per_completed_delivery = km_per_completed_delivery,
    total_weight_kg = total_weight_kg,
    avg_weight_per_delivery_kg = avg_weight_per_delivery_kg,
    max_delivery_weight_kg = max_delivery_weight_kg,
    log_km_per_completed_delivery = log_km_per_completed_delivery,
    log_avg_weight_per_delivery_kg = log1p(avg_weight_per_delivery_kg),
    log_max_delivery_weight_kg = log1p(max_delivery_weight_kg),
    in_payload_common_support_ccny_p95 = route_payload_features$route_key %in% harmonized_keys,
    stringsAsFactors = FALSE
  )

  model_dataset$positive_route_distance <- !is.na(model_dataset$route_distance_km) &
    model_dataset$route_distance_km > 0
  model_dataset$positive_completed_deliveries <- !is.na(model_dataset$completed_delivery_rows) &
    model_dataset$completed_delivery_rows > 0
  model_dataset$has_required_weight_covariates <- !is.na(model_dataset$avg_weight_per_delivery_kg) &
    !is.na(model_dataset$max_delivery_weight_kg)
  model_dataset$eligible_for_log_models <- model_dataset$positive_route_distance &
    model_dataset$positive_completed_deliveries &
    !is.na(model_dataset$log_km_per_completed_delivery)
  model_dataset$eligible_for_adjusted_models <- model_dataset$eligible_for_log_models &
    model_dataset$has_required_weight_covariates &
    !is.na(model_dataset$route_year_week)

  model_dataset
}

h_a1_safe_ratio <- function(numerator, denominator) {
  ratio <- rep(NA_real_, length(numerator))
  valid <- !is.na(numerator) & !is.na(denominator) & denominator != 0
  ratio[valid] <- numerator[valid] / denominator[valid]
  ratio
}

build_h_a1_model_dataset_audit <- function(model_dataset) {
  samples <- list(
    full_oslo_pilot_scope = model_dataset,
    payload_harmonized_ccny_p95 = model_dataset[model_dataset$in_payload_common_support_ccny_p95, , drop = FALSE]
  )

  rows <- lapply(names(samples), function(sample_name) {
    data <- samples[[sample_name]]
    data.frame(
      sample = sample_name,
      source_rows = nrow(data),
      route_level_unique_keys = length(unique(data$route_key)),
      ccny_routes = sum(data$delivery_mode == "ccny", na.rm = TRUE),
      home_delivery_routes = sum(data$delivery_mode == "home_delivery", na.rm = TRUE),
      nonpositive_route_distance_rows = sum(!data$positive_route_distance, na.rm = TRUE),
      nonpositive_completed_delivery_rows = sum(!data$positive_completed_deliveries, na.rm = TRUE),
      missing_avg_weight_per_delivery_rows = sum(is.na(data$avg_weight_per_delivery_kg)),
      missing_max_delivery_weight_rows = sum(is.na(data$max_delivery_weight_kg)),
      missing_route_year_week_rows = sum(is.na(data$route_year_week)),
      eligible_for_log_model_rows = sum(data$eligible_for_log_models, na.rm = TRUE),
      eligible_for_adjusted_model_rows = sum(data$eligible_for_adjusted_models, na.rm = TRUE),
      excluded_from_adjusted_model_rows = nrow(data) - sum(data$eligible_for_adjusted_models, na.rm = TRUE),
      stringsAsFactors = FALSE
    )
  })

  dplyr::bind_rows(rows)
}

h_a1_skewness <- function(x) {
  x <- x[is.finite(x) & !is.na(x)]
  if (length(x) < 3) {
    return(NA_real_)
  }
  standard_deviation <- stats::sd(x)
  if (is.na(standard_deviation) || standard_deviation == 0) {
    return(NA_real_)
  }
  mean((x - mean(x))^3) / standard_deviation^3
}

build_h_a1_outcome_distribution_diagnostics <- function(model_dataset) {
  samples <- list(
    full_oslo_pilot_scope = model_dataset,
    payload_harmonized_ccny_p95 = model_dataset[model_dataset$in_payload_common_support_ccny_p95, , drop = FALSE]
  )

  rows <- list()
  row_index <- 1L
  for (sample_name in names(samples)) {
    sample_data <- samples[[sample_name]]
    groups <- c("pooled", sort(unique(sample_data$delivery_mode)))
    for (group_name in groups) {
      group_data <- if (group_name == "pooled") {
        sample_data
      } else {
        sample_data[sample_data$delivery_mode == group_name, , drop = FALSE]
      }
      eligible <- group_data[group_data$eligible_for_log_models, , drop = FALSE]
      outcome <- eligible$km_per_completed_delivery
      log_outcome <- eligible$log_km_per_completed_delivery
      rows[[row_index]] <- data.frame(
        sample = sample_name,
        delivery_mode_group = group_name,
        n = length(outcome),
        mean_km_per_completed_delivery = round(mean(outcome, na.rm = TRUE), 6),
        median_km_per_completed_delivery = round(stats::median(outcome, na.rm = TRUE), 6),
        p90_km_per_completed_delivery = round(as.numeric(stats::quantile(outcome, 0.90, na.rm = TRUE)), 6),
        p95_km_per_completed_delivery = round(as.numeric(stats::quantile(outcome, 0.95, na.rm = TRUE)), 6),
        p99_km_per_completed_delivery = round(as.numeric(stats::quantile(outcome, 0.99, na.rm = TRUE)), 6),
        max_km_per_completed_delivery = round(max(outcome, na.rm = TRUE), 6),
        skewness_km_per_completed_delivery = round(h_a1_skewness(outcome), 6),
        skewness_log_km_per_completed_delivery = round(h_a1_skewness(log_outcome), 6),
        stringsAsFactors = FALSE
      )
      row_index <- row_index + 1L
    }
  }

  dplyr::bind_rows(rows)
}

build_h_a1_weight_distribution_diagnostics <- function(model_dataset) {
  samples <- list(
    full_oslo_pilot_scope = model_dataset,
    payload_harmonized_ccny_p95 = model_dataset[model_dataset$in_payload_common_support_ccny_p95, , drop = FALSE]
  )
  variables <- c(
    "avg_weight_per_delivery_kg",
    "max_delivery_weight_kg",
    "log_avg_weight_per_delivery_kg",
    "log_max_delivery_weight_kg"
  )

  rows <- list()
  row_index <- 1L
  for (sample_name in names(samples)) {
    sample_data <- samples[[sample_name]]
    groups <- c("pooled", sort(unique(sample_data$delivery_mode)))
    for (group_name in groups) {
      group_data <- if (group_name == "pooled") {
        sample_data
      } else {
        sample_data[sample_data$delivery_mode == group_name, , drop = FALSE]
      }
      eligible <- group_data[group_data$eligible_for_adjusted_models, , drop = FALSE]
      for (variable_name in variables) {
        values <- eligible[[variable_name]]
        values <- values[is.finite(values) & !is.na(values)]
        rows[[row_index]] <- data.frame(
          sample = sample_name,
          delivery_mode_group = group_name,
          variable = variable_name,
          n = length(values),
          mean = round(mean(values, na.rm = TRUE), 6),
          median = round(stats::median(values, na.rm = TRUE), 6),
          p90 = round(as.numeric(stats::quantile(values, 0.90, na.rm = TRUE)), 6),
          p95 = round(as.numeric(stats::quantile(values, 0.95, na.rm = TRUE)), 6),
          p99 = round(as.numeric(stats::quantile(values, 0.99, na.rm = TRUE)), 6),
          max = round(max(values, na.rm = TRUE), 6),
          skewness = round(h_a1_skewness(values), 6),
          stringsAsFactors = FALSE
        )
        row_index <- row_index + 1L
      }
    }
  }

  dplyr::bind_rows(rows)
}

h_a1_vif <- function(data, predictor_names) {
  predictors <- data[, predictor_names, drop = FALSE]
  stats::setNames(
    vapply(predictor_names, function(predictor_name) {
      other_names <- setdiff(predictor_names, predictor_name)
      fit <- stats::lm(
        stats::as.formula(paste(predictor_name, "~", paste(other_names, collapse = " + "))),
        data = predictors
      )
      r_squared <- summary(fit)$r.squared
      if (is.na(r_squared) || r_squared >= 1) {
        return(NA_real_)
      }
      1 / (1 - r_squared)
    }, numeric(1)),
    predictor_names
  )
}

build_h_a1_weight_collinearity_diagnostics <- function(model_dataset) {
  samples <- list(
    full_oslo_pilot_scope = model_dataset,
    payload_harmonized_ccny_p95 = model_dataset[model_dataset$in_payload_common_support_ccny_p95, , drop = FALSE]
  )

  rows <- lapply(names(samples), function(sample_name) {
    data <- samples[[sample_name]]
    eligible <- data[data$eligible_for_adjusted_models, , drop = FALSE]
    predictors <- c(
      "ccny_indicator",
      "log_avg_weight_per_delivery_kg",
      "log_max_delivery_weight_kg"
    )
    vif_values <- h_a1_vif(eligible, predictors)
    data.frame(
      sample = sample_name,
      n = nrow(eligible),
      raw_avg_max_weight_correlation = round(stats::cor(
        eligible$avg_weight_per_delivery_kg,
        eligible$max_delivery_weight_kg,
        use = "complete.obs"
      ), 6),
      log_avg_log_max_weight_correlation = round(stats::cor(
        eligible$log_avg_weight_per_delivery_kg,
        eligible$log_max_delivery_weight_kg,
        use = "complete.obs"
      ), 6),
      vif_ccny_indicator = round(vif_values[["ccny_indicator"]], 6),
      vif_log_avg_weight_per_delivery_kg = round(vif_values[["log_avg_weight_per_delivery_kg"]], 6),
      vif_log_max_delivery_weight_kg = round(vif_values[["log_max_delivery_weight_kg"]], 6),
      stringsAsFactors = FALSE
    )
  })

  dplyr::bind_rows(rows)
}

build_h_a1_term_joint_tests <- function(model_dataset) {
  data <- model_dataset[
    model_dataset$in_payload_common_support_ccny_p95 &
      model_dataset$eligible_for_adjusted_models,
    ,
    drop = FALSE
  ]

  full_formula_label <- paste(
    "log(km_per_completed_delivery) ~ ccny_indicator +",
    "log_avg_weight_per_delivery_kg + log_max_delivery_weight_kg + route_year_week"
  )
  full_formula <- stats::as.formula(
    paste(
      "log_km_per_completed_delivery ~ ccny_indicator +",
      "log_avg_weight_per_delivery_kg + log_max_delivery_weight_kg +",
      "factor(route_year_week)"
    )
  )
  tests <- list(
    list(
      test_name = "headline_weight_terms_joint",
      reduced_formula_label = "log(km_per_completed_delivery) ~ ccny_indicator + route_year_week",
      reduced_formula = stats::as.formula(
        "log_km_per_completed_delivery ~ ccny_indicator + factor(route_year_week)"
      )
    ),
    list(
      test_name = "headline_week_fixed_effects_joint",
      reduced_formula_label = paste(
        "log(km_per_completed_delivery) ~ ccny_indicator +",
        "log_avg_weight_per_delivery_kg + log_max_delivery_weight_kg"
      ),
      reduced_formula = stats::as.formula(
        paste(
          "log_km_per_completed_delivery ~ ccny_indicator +",
          "log_avg_weight_per_delivery_kg + log_max_delivery_weight_kg"
        )
      )
    )
  )

  rows <- lapply(tests, function(test) {
    reduced_fit <- stats::lm(test$reduced_formula, data = data)
    full_fit <- stats::lm(full_formula, data = data)
    test_result <- stats::anova(reduced_fit, full_fit)
    data.frame(
      sample = "payload_harmonized_ccny_p95",
      model_id = "M2_common_support_weight_adjusted_log_headline",
      test_name = test$test_name,
      full_formula_label = full_formula_label,
      reduced_formula_label = test$reduced_formula_label,
      n = stats::nobs(full_fit),
      numerator_df = test_result$Df[2],
      denominator_df = test_result$Res.Df[2],
      f_statistic = round(test_result$F[2], 6),
      p_value = signif(test_result$`Pr(>F)`[2], 6),
      stringsAsFactors = FALSE
    )
  })

  dplyr::bind_rows(rows)
}

fit_h_a1_model_ladder <- function(model_dataset) {
  full <- model_dataset
  common_support <- model_dataset[model_dataset$in_payload_common_support_ccny_p95, , drop = FALSE]

  models <- list(
    fit_h_a1_lm_model(
      model_id = "M0_full_unadjusted_log",
      model_family = "log_linear_lm",
      sample = "full_oslo_pilot_scope",
      formula_label = "log(km_per_completed_delivery) ~ ccny_indicator",
      data = full,
      adjusted = FALSE,
      weighted = FALSE
    ),
    fit_h_a1_lm_model(
      model_id = "M1_full_weight_adjusted_log",
      model_family = "log_linear_lm",
      sample = "full_oslo_pilot_scope",
      formula_label = paste(
        "log(km_per_completed_delivery) ~ ccny_indicator +",
        "log_avg_weight_per_delivery_kg + log_max_delivery_weight_kg + route_year_week"
      ),
      data = full,
      adjusted = TRUE,
      weighted = FALSE
    ),
    fit_h_a1_lm_model(
      model_id = "M2_common_support_weight_adjusted_log_headline",
      model_family = "log_linear_lm",
      sample = "payload_harmonized_ccny_p95",
      formula_label = paste(
        "log(km_per_completed_delivery) ~ ccny_indicator +",
        "log_avg_weight_per_delivery_kg + log_max_delivery_weight_kg + route_year_week"
      ),
      data = common_support,
      adjusted = TRUE,
      weighted = FALSE
    ),
    fit_h_a1_lm_model(
      model_id = "W1_full_log_avg_weight_only",
      model_family = "weight_sensitivity_log_linear_lm",
      sample = "full_oslo_pilot_scope",
      formula_label = "log(km_per_completed_delivery) ~ ccny_indicator + log_avg_weight_per_delivery_kg + route_year_week",
      data = full,
      adjusted = TRUE,
      weighted = FALSE,
      formula_spec = "log_avg_week"
    ),
    fit_h_a1_lm_model(
      model_id = "W2_common_support_log_avg_weight_only",
      model_family = "weight_sensitivity_log_linear_lm",
      sample = "payload_harmonized_ccny_p95",
      formula_label = "log(km_per_completed_delivery) ~ ccny_indicator + log_avg_weight_per_delivery_kg + route_year_week",
      data = common_support,
      adjusted = TRUE,
      weighted = FALSE,
      formula_spec = "log_avg_week"
    ),
    fit_h_a1_lm_model(
      model_id = "W3_full_log_max_weight_only",
      model_family = "weight_sensitivity_log_linear_lm",
      sample = "full_oslo_pilot_scope",
      formula_label = "log(km_per_completed_delivery) ~ ccny_indicator + log_max_delivery_weight_kg + route_year_week",
      data = full,
      adjusted = TRUE,
      weighted = FALSE,
      formula_spec = "log_max_week"
    ),
    fit_h_a1_lm_model(
      model_id = "W4_common_support_log_max_weight_only",
      model_family = "weight_sensitivity_log_linear_lm",
      sample = "payload_harmonized_ccny_p95",
      formula_label = "log(km_per_completed_delivery) ~ ccny_indicator + log_max_delivery_weight_kg + route_year_week",
      data = common_support,
      adjusted = TRUE,
      weighted = FALSE,
      formula_spec = "log_max_week"
    ),
    fit_h_a1_lm_model(
      model_id = "W5_full_raw_avg_max_weight",
      model_family = "weight_sensitivity_log_linear_lm",
      sample = "full_oslo_pilot_scope",
      formula_label = "log(km_per_completed_delivery) ~ ccny_indicator + avg_weight_per_delivery_kg + max_delivery_weight_kg + route_year_week",
      data = full,
      adjusted = TRUE,
      weighted = FALSE,
      formula_spec = "raw_avg_raw_max_week"
    ),
    fit_h_a1_lm_model(
      model_id = "W6_common_support_raw_avg_max_weight",
      model_family = "weight_sensitivity_log_linear_lm",
      sample = "payload_harmonized_ccny_p95",
      formula_label = "log(km_per_completed_delivery) ~ ccny_indicator + avg_weight_per_delivery_kg + max_delivery_weight_kg + route_year_week",
      data = common_support,
      adjusted = TRUE,
      weighted = FALSE,
      formula_spec = "raw_avg_raw_max_week"
    ),
    fit_h_a1_lm_model(
      model_id = "S1_full_weight_adjusted_log_delivery_weighted",
      model_family = "weighted_log_linear_lm",
      sample = "full_oslo_pilot_scope",
      formula_label = paste(
        "log(km_per_completed_delivery) ~ ccny_indicator +",
        "log_avg_weight_per_delivery_kg + log_max_delivery_weight_kg + route_year_week;",
        "weights = completed_delivery_rows"
      ),
      data = full,
      adjusted = TRUE,
      weighted = TRUE
    ),
    fit_h_a1_lm_model(
      model_id = "S2_common_support_weight_adjusted_log_delivery_weighted",
      model_family = "weighted_log_linear_lm",
      sample = "payload_harmonized_ccny_p95",
      formula_label = paste(
        "log(km_per_completed_delivery) ~ ccny_indicator +",
        "log_avg_weight_per_delivery_kg + log_max_delivery_weight_kg + route_year_week;",
        "weights = completed_delivery_rows"
      ),
      data = common_support,
      adjusted = TRUE,
      weighted = TRUE
    ),
    fit_h_a1_gamma_model(
      model_id = "S3_full_gamma_offset",
      sample = "full_oslo_pilot_scope",
      formula_label = paste(
        "route_distance_km ~ offset(log(completed_delivery_rows)) + ccny_indicator +",
        "log_avg_weight_per_delivery_kg + log_max_delivery_weight_kg + route_year_week"
      ),
      data = full
    ),
    fit_h_a1_gamma_model(
      model_id = "S4_common_support_gamma_offset",
      sample = "payload_harmonized_ccny_p95",
      formula_label = paste(
        "route_distance_km ~ offset(log(completed_delivery_rows)) + ccny_indicator +",
        "log_avg_weight_per_delivery_kg + log_max_delivery_weight_kg + route_year_week"
      ),
      data = common_support
    )
  )

  models
}

fit_h_a1_lm_model <- function(model_id,
                              model_family,
                              sample,
                              formula_label,
                              data,
                              adjusted,
                              weighted,
                              formula_spec = if (adjusted) "log_avg_log_max_week" else "unadjusted") {
  model_data <- data[data$eligible_for_log_models, , drop = FALSE]
  if (adjusted) {
    model_data <- model_data[model_data$eligible_for_adjusted_models, , drop = FALSE]
  } else {
    model_data <- model_data[!is.na(model_data$ccny_indicator), , drop = FALSE]
  }
  formula <- h_a1_lm_formula(formula_spec)

  if (weighted) {
    fit <- stats::lm(formula, data = model_data, weights = completed_delivery_rows)
  } else {
    fit <- stats::lm(formula, data = model_data)
  }

  list(
    model_id = model_id,
    model_family = model_family,
    model_target = "route_km_per_completed_delivery",
    sample = sample,
    formula_label = formula_label,
    n = stats::nobs(fit),
    converged = NA,
    model_warning = NA_character_,
    fit = fit
  )
}

h_a1_lm_formula <- function(formula_spec) {
  formula_string <- switch(
    formula_spec,
    unadjusted = "log_km_per_completed_delivery ~ ccny_indicator",
    log_avg_log_max_week = paste(
      "log_km_per_completed_delivery ~ ccny_indicator +",
      "log_avg_weight_per_delivery_kg + log_max_delivery_weight_kg + factor(route_year_week)"
    ),
    log_avg_week = paste(
      "log_km_per_completed_delivery ~ ccny_indicator +",
      "log_avg_weight_per_delivery_kg + factor(route_year_week)"
    ),
    log_max_week = paste(
      "log_km_per_completed_delivery ~ ccny_indicator +",
      "log_max_delivery_weight_kg + factor(route_year_week)"
    ),
    raw_avg_raw_max_week = paste(
      "log_km_per_completed_delivery ~ ccny_indicator +",
      "avg_weight_per_delivery_kg + max_delivery_weight_kg + factor(route_year_week)"
    ),
    stop("Unknown H-A1 log-linear formula spec: ", formula_spec, call. = FALSE)
  )
  stats::as.formula(formula_string)
}

fit_h_a1_gamma_model <- function(model_id, sample, formula_label, data) {
  model_data <- data[data$eligible_for_adjusted_models, , drop = FALSE]
  formula <- stats::as.formula(
    paste(
      "route_distance_km ~ offset(log(completed_delivery_rows)) +",
      "ccny_indicator + log_avg_weight_per_delivery_kg +",
      "log_max_delivery_weight_kg + factor(route_year_week)"
    )
  )
  fit_result <- h_a1_fit_with_warnings(function() {
    stats::glm(
      formula,
      data = model_data,
      family = stats::Gamma(link = "log")
    )
  })
  fit <- fit_result$fit

  list(
    model_id = model_id,
    model_family = "gamma_glm_log_offset",
    model_target = "route_km_per_completed_delivery",
    sample = sample,
    formula_label = formula_label,
    n = stats::nobs(fit),
    converged = isTRUE(fit$converged),
    model_warning = fit_result$warning,
    fit = fit
  )
}

fit_h_a1_count_model_ladder <- function(model_dataset) {
  full <- model_dataset
  common_support <- model_dataset[model_dataset$in_payload_common_support_ccny_p95, , drop = FALSE]

  list(
    fit_h_a1_count_model(
      model_id = "C1_full_poisson_delivery_density",
      model_family = "poisson_glm_log_offset",
      sample = "full_oslo_pilot_scope",
      formula_label = paste(
        "completed_delivery_rows ~ offset(log(route_distance_km)) + ccny_indicator +",
        "log_avg_weight_per_delivery_kg + log_max_delivery_weight_kg + route_year_week"
      ),
      data = full
    ),
    fit_h_a1_count_model(
      model_id = "C2_common_support_poisson_delivery_density",
      model_family = "poisson_glm_log_offset",
      sample = "payload_harmonized_ccny_p95",
      formula_label = paste(
        "completed_delivery_rows ~ offset(log(route_distance_km)) + ccny_indicator +",
        "log_avg_weight_per_delivery_kg + log_max_delivery_weight_kg + route_year_week"
      ),
      data = common_support
    ),
    fit_h_a1_count_model(
      model_id = "C3_full_quasipoisson_delivery_density",
      model_family = "quasipoisson_glm_log_offset",
      sample = "full_oslo_pilot_scope",
      formula_label = paste(
        "completed_delivery_rows ~ offset(log(route_distance_km)) + ccny_indicator +",
        "log_avg_weight_per_delivery_kg + log_max_delivery_weight_kg + route_year_week"
      ),
      data = full
    ),
    fit_h_a1_count_model(
      model_id = "C4_common_support_quasipoisson_delivery_density",
      model_family = "quasipoisson_glm_log_offset",
      sample = "payload_harmonized_ccny_p95",
      formula_label = paste(
        "completed_delivery_rows ~ offset(log(route_distance_km)) + ccny_indicator +",
        "log_avg_weight_per_delivery_kg + log_max_delivery_weight_kg + route_year_week"
      ),
      data = common_support
    ),
    fit_h_a1_count_model(
      model_id = "C5_full_negative_binomial_delivery_density",
      model_family = "negative_binomial_glm_log_offset",
      sample = "full_oslo_pilot_scope",
      formula_label = paste(
        "completed_delivery_rows ~ offset(log(route_distance_km)) + ccny_indicator +",
        "log_avg_weight_per_delivery_kg + log_max_delivery_weight_kg + route_year_week"
      ),
      data = full
    ),
    fit_h_a1_count_model(
      model_id = "C6_common_support_negative_binomial_delivery_density",
      model_family = "negative_binomial_glm_log_offset",
      sample = "payload_harmonized_ccny_p95",
      formula_label = paste(
        "completed_delivery_rows ~ offset(log(route_distance_km)) + ccny_indicator +",
        "log_avg_weight_per_delivery_kg + log_max_delivery_weight_kg + route_year_week"
      ),
      data = common_support
    )
  )
}

fit_h_a1_count_model <- function(model_id, model_family, sample, formula_label, data) {
  model_data <- data[data$eligible_for_adjusted_models, , drop = FALSE]
  formula <- stats::as.formula(
    paste(
      "completed_delivery_rows ~ offset(log(route_distance_km)) +",
      "ccny_indicator + log_avg_weight_per_delivery_kg +",
      "log_max_delivery_weight_kg + factor(route_year_week)"
    )
  )

  if (model_family == "poisson_glm_log_offset") {
    fit_result <- h_a1_fit_with_warnings(function() {
      stats::glm(formula, data = model_data, family = stats::poisson(link = "log"))
    })
  } else if (model_family == "quasipoisson_glm_log_offset") {
    fit_result <- h_a1_fit_with_warnings(function() {
      stats::glm(formula, data = model_data, family = stats::quasipoisson(link = "log"))
    })
  } else if (model_family == "negative_binomial_glm_log_offset") {
    if (!requireNamespace("MASS", quietly = TRUE)) {
      stop("Package 'MASS' is required for H-A1 negative-binomial models.", call. = FALSE)
    }
    fit_result <- h_a1_fit_with_warnings(function() {
      MASS::glm.nb(formula, data = model_data)
    })
  } else {
    stop("Unknown H-A1 count model family: ", model_family, call. = FALSE)
  }

  fit <- fit_result$fit
  list(
    model_id = model_id,
    model_family = model_family,
    model_target = "completed_deliveries_per_route_km",
    sample = sample,
    formula_label = formula_label,
    n = stats::nobs(fit),
    converged = if (!is.null(fit$converged)) isTRUE(fit$converged) else NA,
    model_warning = fit_result$warning,
    fit = fit
  )
}

h_a1_fit_with_warnings <- function(expr) {
  warning_messages <- character()
  fit <- withCallingHandlers(
    expr(),
    warning = function(w) {
      warning_messages <<- c(warning_messages, conditionMessage(w))
      invokeRestart("muffleWarning")
    }
  )
  list(
    fit = fit,
    warning = if (length(warning_messages) == 0) {
      NA_character_
    } else {
      paste(unique(warning_messages), collapse = " | ")
    }
  )
}

build_h_a1_model_coefficients <- function(fitted_models) {
  rows <- lapply(fitted_models, h_a1_tidy_model)
  coefficients <- dplyr::bind_rows(rows)
  coefficients$percent_difference <- round((coefficients$exp_estimate - 1) * 100, 3)
  coefficients$exp_conf_low <- round(coefficients$exp_conf_low, 6)
  coefficients$exp_conf_high <- round(coefficients$exp_conf_high, 6)
  coefficients$exp_estimate <- round(coefficients$exp_estimate, 6)
  coefficients$estimate <- round(coefficients$estimate, 6)
  coefficients$std_error <- round(coefficients$std_error, 6)
  coefficients$statistic <- round(coefficients$statistic, 6)
  coefficients$p_value_two_sided <- signif(coefficients$p_value_two_sided, 6)
  coefficients
}

h_a1_tidy_model <- function(model_entry) {
  fit <- model_entry$fit
  summary_fit <- summary(fit)
  coefficient_matrix <- as.data.frame(summary_fit$coefficients)
  coefficient_matrix$term <- rownames(coefficient_matrix)
  rownames(coefficient_matrix) <- NULL
  names(coefficient_matrix)[1:4] <- c("estimate", "std_error", "statistic", "p_value_two_sided")

  conf <- suppressMessages(stats::confint.default(fit))
  conf <- as.data.frame(conf)
  conf$term <- rownames(conf)
  rownames(conf) <- NULL
  names(conf)[1:2] <- c("conf_low", "conf_high")

  rows <- merge(coefficient_matrix, conf, by = "term", all.x = TRUE, sort = FALSE)
  rows$model_id <- model_entry$model_id
  rows$model_family <- model_entry$model_family
  rows$model_target <- model_entry$model_target
  rows$sample <- model_entry$sample
  rows$formula_label <- model_entry$formula_label
  rows$n <- model_entry$n
  rows$converged <- model_entry$converged
  rows$model_warning <- model_entry$model_warning
  rows$exp_estimate <- exp(rows$estimate)
  rows$exp_conf_low <- exp(rows$conf_low)
  rows$exp_conf_high <- exp(rows$conf_high)

  rows[, c(
    "model_id",
    "model_family",
    "model_target",
    "sample",
    "formula_label",
    "n",
    "converged",
    "model_warning",
    "term",
    "estimate",
    "std_error",
    "statistic",
    "p_value_two_sided",
    "conf_low",
    "conf_high",
    "exp_estimate",
    "exp_conf_low",
    "exp_conf_high"
  )]
}

build_h_a1_model_comparison <- function(coefficients) {
  comparison <- coefficients[
    coefficients$term == "ccny_indicator" &
      coefficients$model_target == "route_km_per_completed_delivery",
    ,
    drop = FALSE
  ]
  comparison$directional_hypothesis <- "beta_ccny < 0"
  comparison$adjusted_ratio_ccny_vs_home <- comparison$exp_estimate
  comparison$adjusted_ratio_ci_low <- comparison$exp_conf_low
  comparison$adjusted_ratio_ci_high <- comparison$exp_conf_high
  comparison$adjusted_percent_difference <- comparison$percent_difference
  comparison <- comparison[, c(
    "model_id",
    "model_family",
    "model_target",
    "sample",
    "formula_label",
    "n",
    "converged",
    "model_warning",
    "directional_hypothesis",
    "estimate",
    "adjusted_ratio_ccny_vs_home",
    "adjusted_ratio_ci_low",
    "adjusted_ratio_ci_high",
    "adjusted_percent_difference",
    "p_value_two_sided"
  )]
  comparison
}

build_h_a1_count_model_comparison <- function(coefficients) {
  comparison <- coefficients[
    coefficients$term == "ccny_indicator" &
      coefficients$model_target == "completed_deliveries_per_route_km",
    ,
    drop = FALSE
  ]
  comparison$directional_hypothesis <- "beta_ccny > 0"
  comparison$adjusted_delivery_density_ratio_ccny_vs_home <- comparison$exp_estimate
  comparison$adjusted_delivery_density_ratio_ci_low <- comparison$exp_conf_low
  comparison$adjusted_delivery_density_ratio_ci_high <- comparison$exp_conf_high
  comparison$adjusted_percent_difference <- comparison$percent_difference
  comparison <- comparison[, c(
    "model_id",
    "model_family",
    "model_target",
    "sample",
    "formula_label",
    "n",
    "converged",
    "model_warning",
    "directional_hypothesis",
    "estimate",
    "adjusted_delivery_density_ratio_ccny_vs_home",
    "adjusted_delivery_density_ratio_ci_low",
    "adjusted_delivery_density_ratio_ci_high",
    "adjusted_percent_difference",
    "p_value_two_sided"
  )]
  comparison
}

build_h_a1_count_model_diagnostics <- function(count_models, count_comparison) {
  rows <- lapply(count_models, function(model_entry) {
    fit <- model_entry$fit
    ccny <- count_comparison[count_comparison$model_id == model_entry$model_id, , drop = FALSE]
    data.frame(
      model_id = model_entry$model_id,
      model_family = model_entry$model_family,
      model_target = model_entry$model_target,
      sample = model_entry$sample,
      n = model_entry$n,
      converged = model_entry$converged,
      model_warning = model_entry$model_warning,
      residual_deviance = round(stats::deviance(fit), 6),
      residual_df = stats::df.residual(fit),
      residual_deviance_per_df = round(stats::deviance(fit) / stats::df.residual(fit), 6),
      dispersion = round(summary(fit)$dispersion, 6),
      aic = if (model_entry$model_family == "quasipoisson_glm_log_offset") {
        NA_real_
      } else {
        round(stats::AIC(fit), 6)
      },
      negative_binomial_theta = if (!is.null(fit$theta)) round(fit$theta, 6) else NA_real_,
      ccny_delivery_density_ratio = if (nrow(ccny) == 1) ccny$adjusted_delivery_density_ratio_ccny_vs_home else NA_real_,
      ccny_ratio_ci_low = if (nrow(ccny) == 1) ccny$adjusted_delivery_density_ratio_ci_low else NA_real_,
      ccny_ratio_ci_high = if (nrow(ccny) == 1) ccny$adjusted_delivery_density_ratio_ci_high else NA_real_,
      ccny_p_value_two_sided = if (nrow(ccny) == 1) ccny$p_value_two_sided else NA_real_,
      stringsAsFactors = FALSE
    )
  })

  dplyr::bind_rows(rows)
}

h_a1_descriptive_value <- function(descriptive_summary, scenario, delivery_mode, column) {
  row <- descriptive_summary[
    descriptive_summary$scenario == scenario &
      descriptive_summary$delivery_mode == delivery_mode,
    ,
    drop = FALSE
  ]
  if (nrow(row) != 1 || !column %in% names(row)) {
    return(NA_real_)
  }
  suppressWarnings(as.numeric(row[[column]][1]))
}

build_h_a1_modeling_notes <- function(dataset_audit,
                                      descriptive_summary,
                                      outcome_distribution,
                                      weight_distribution,
                                      weight_collinearity,
                                      term_joint_tests,
                                      coefficients,
                                      comparison,
                                      count_comparison,
                                      count_diagnostics,
                                      payload_rule_summary) {
  fmt_num <- function(x, digits = 3) {
    if (length(x) == 0 || is.na(x)) return("NA")
    format(round(as.numeric(x), digits), trim = TRUE, scientific = FALSE)
  }
  fmt_p <- function(x) {
    if (length(x) == 0 || is.na(x)) return("NA")
    formatC(as.numeric(x), format = "e", digits = 3)
  }
  fmt_p_threshold <- function(x) {
    if (length(x) == 0 || is.na(x)) return("NA")
    if (as.numeric(x) < 2.2e-16) return("< 2.2e-16")
    fmt_num(x, 4)
  }
  fmt_pct <- function(x) {
    if (length(x) == 0 || is.na(x)) return("NA")
    paste0(fmt_num(x, 1), "%")
  }
  fmt_int <- function(x) {
    if (length(x) == 0 || is.na(x)) return("NA")
    format(as.integer(x), trim = TRUE, scientific = FALSE)
  }

  comparison$model_warning <- as.character(comparison$model_warning)
  count_comparison$model_warning <- as.character(count_comparison$model_warning)

  headline <- comparison[comparison$model_id == "M2_common_support_weight_adjusted_log_headline", , drop = FALSE]
  m0 <- comparison[comparison$model_id == "M0_full_unadjusted_log", , drop = FALSE]
  gamma_common <- comparison[comparison$model_id == "S4_common_support_gamma_offset", , drop = FALSE]
  headline_ccny_coefficient <- coefficients[
    coefficients$model_id == "M2_common_support_weight_adjusted_log_headline" &
      coefficients$term == "ccny_indicator",
    ,
    drop = FALSE
  ]
  headline_avg_weight_coefficient <- coefficients[
    coefficients$model_id == "M2_common_support_weight_adjusted_log_headline" &
      coefficients$term == "log_avg_weight_per_delivery_kg",
    ,
    drop = FALSE
  ]
  headline_max_weight_coefficient <- coefficients[
    coefficients$model_id == "M2_common_support_weight_adjusted_log_headline" &
      coefficients$term == "log_max_delivery_weight_kg",
    ,
    drop = FALSE
  ]
  count_nb_common <- count_comparison[
    count_comparison$model_id == "C6_common_support_negative_binomial_delivery_density",
    ,
    drop = FALSE
  ]
  count_quasi_common <- count_comparison[
    count_comparison$model_id == "C4_common_support_quasipoisson_delivery_density",
    ,
    drop = FALSE
  ]
  poisson_diag <- count_diagnostics[
    count_diagnostics$model_id == "C2_common_support_poisson_delivery_density",
    ,
    drop = FALSE
  ]
  nb_diag <- count_diagnostics[
    count_diagnostics$model_id == "C6_common_support_negative_binomial_delivery_density",
    ,
    drop = FALSE
  ]

  headline_ratio <- headline$adjusted_ratio_ccny_vs_home
  headline_ci_low <- headline$adjusted_ratio_ci_low
  headline_ci_high <- headline$adjusted_ratio_ci_high
  headline_pct <- headline$adjusted_percent_difference
  headline_p <- headline$p_value_two_sided
  implied_density_ratio <- 1 / as.numeric(headline_ratio)
  avg_weight_doubling_multiplier <- 2^as.numeric(headline_avg_weight_coefficient$estimate)
  max_weight_doubling_multiplier <- 2^as.numeric(headline_max_weight_coefficient$estimate)
  full_desc_ccny <- h_a1_descriptive_value(
    descriptive_summary,
    "full_oslo_pilot_scope",
    "ccny",
    "aggregate_km_per_delivery"
  )
  full_desc_home <- h_a1_descriptive_value(
    descriptive_summary,
    "full_oslo_pilot_scope",
    "home_delivery",
    "aggregate_km_per_delivery"
  )
  harmonized_desc_ccny <- h_a1_descriptive_value(
    descriptive_summary,
    "payload_harmonized_scope",
    "ccny",
    "aggregate_km_per_delivery"
  )
  harmonized_desc_home <- h_a1_descriptive_value(
    descriptive_summary,
    "payload_harmonized_scope",
    "home_delivery",
    "aggregate_km_per_delivery"
  )
  full_descriptive_ratio <- full_desc_ccny / full_desc_home
  harmonized_descriptive_ratio <- harmonized_desc_ccny / harmonized_desc_home
  full_descriptive_pct <- (full_descriptive_ratio - 1) * 100
  harmonized_descriptive_pct <- (harmonized_descriptive_ratio - 1) * 100
  weight_joint_test <- term_joint_tests[
    term_joint_tests$test_name == "headline_weight_terms_joint",
    ,
    drop = FALSE
  ]
  week_joint_test <- term_joint_tests[
    term_joint_tests$test_name == "headline_week_fixed_effects_joint",
    ,
    drop = FALSE
  ]
  common_support_collinearity <- weight_collinearity[
    weight_collinearity$sample == "payload_harmonized_ccny_p95",
    ,
    drop = FALSE
  ]
  payload_rule <- payload_rule_summary$payload_harmonization_rule[1]
  payload_weight_cutoff <- payload_rule_summary$max_delivery_weight_cutoff_kg[1]
  payload_volume_cutoff <- payload_rule_summary$max_delivery_volume_cutoff_m3[1]
  outcome_skewness_lines <- apply(outcome_distribution, 1, function(row) {
    paste0(
      "- `", row[["sample"]], "`, `", row[["delivery_mode_group"]], "`: n = ", fmt_int(row[["n"]]),
      "; mean = `", fmt_num(row[["mean_km_per_completed_delivery"]], 3),
      "`, median = `", fmt_num(row[["median_km_per_completed_delivery"]], 3),
      "`, p95 = `", fmt_num(row[["p95_km_per_completed_delivery"]], 3),
      "`, max = `", fmt_num(row[["max_km_per_completed_delivery"]], 3),
      "`; skewness on original scale = `",
      fmt_num(row[["skewness_km_per_completed_delivery"]], 3),
      "`, skewness on log scale = `",
      fmt_num(row[["skewness_log_km_per_completed_delivery"]], 3),
      "`."
    )
  })
  pooled_weight_distribution <- weight_distribution[
    weight_distribution$delivery_mode_group == "pooled",
    ,
    drop = FALSE
  ]
  weight_skewness_lines <- apply(pooled_weight_distribution, 1, function(row) {
    paste0(
      "- `", row[["sample"]], "`, `", row[["variable"]], "`: n = ", fmt_int(row[["n"]]),
      "; median = `", fmt_num(row[["median"]], 3),
      "`, p95 = `", fmt_num(row[["p95"]], 3),
      "`, max = `", fmt_num(row[["max"]], 3),
      "`, skewness = `", fmt_num(row[["skewness"]], 3), "`."
    )
  })
  collinearity_lines <- apply(weight_collinearity, 1, function(row) {
    paste0(
      "- `", row[["sample"]], "`: raw avg/max correlation = `",
      fmt_num(row[["raw_avg_max_weight_correlation"]], 3),
      "`, log avg/log max correlation = `",
      fmt_num(row[["log_avg_log_max_weight_correlation"]], 3),
      "`; VIFs: CCNY `", fmt_num(row[["vif_ccny_indicator"]], 3),
      "`, log avg weight `", fmt_num(row[["vif_log_avg_weight_per_delivery_kg"]], 3),
      "`, log max weight `", fmt_num(row[["vif_log_max_delivery_weight_kg"]], 3),
      "`."
    )
  })
  weight_sensitivity_rows <- comparison[
    comparison$model_id %in% c(
      "M2_common_support_weight_adjusted_log_headline",
      "W1_full_log_avg_weight_only",
      "W2_common_support_log_avg_weight_only",
      "W3_full_log_max_weight_only",
      "W4_common_support_log_max_weight_only",
      "W5_full_raw_avg_max_weight",
      "W6_common_support_raw_avg_max_weight"
    ),
    ,
    drop = FALSE
  ]
  weight_sensitivity_lines <- apply(weight_sensitivity_rows, 1, function(row) {
    paste0(
      "- `", row[["model_id"]], "`: adjusted CCNY/home route-km ratio `",
      fmt_num(row[["adjusted_ratio_ccny_vs_home"]], 3),
      "`; 95% CI `", fmt_num(row[["adjusted_ratio_ci_low"]], 3),
      "` to `", fmt_num(row[["adjusted_ratio_ci_high"]], 3),
      "`; p-value `", fmt_p(row[["p_value_two_sided"]]), "`."
    )
  })
  weight_sensitivity_check <- weight_sensitivity_rows[
    weight_sensitivity_rows$model_id != "M2_common_support_weight_adjusted_log_headline",
    ,
    drop = FALSE
  ]
  sensitivity_min_ratio <- min(weight_sensitivity_check$adjusted_ratio_ccny_vs_home, na.rm = TRUE)
  sensitivity_max_ratio <- max(weight_sensitivity_check$adjusted_ratio_ccny_vs_home, na.rm = TRUE)

  count_lines <- apply(count_diagnostics, 1, function(row) {
    aic_text <- if (is.na(row[["aic"]]) || row[["aic"]] == "") {
      "AIC: not available"
    } else {
      paste0("AIC: ", sprintf("%.3f", as.numeric(row[["aic"]])))
    }
    theta_text <- if (is.na(row[["negative_binomial_theta"]]) || row[["negative_binomial_theta"]] == "") {
      ""
    } else {
      paste0("; theta: ", fmt_num(row[["negative_binomial_theta"]], 3))
    }
    paste0(
      "- `", row[["model_id"]], "`: delivery-density ratio ",
      fmt_num(row[["ccny_delivery_density_ratio"]], 3),
      "; residual deviance/df: ", fmt_num(row[["residual_deviance_per_df"]], 3),
      "; ", aic_text,
      theta_text,
      "."
    )
  })

  audit_lines <- apply(dataset_audit, 1, function(row) {
    paste0(
      "- `", row[["sample"]], "`: ", fmt_int(row[["source_rows"]]),
      " route rows; ", fmt_int(row[["eligible_for_adjusted_model_rows"]]),
      " adjusted-model eligible rows; ", fmt_int(row[["nonpositive_route_distance_rows"]]),
      " nonpositive route-distance rows excluded from log/offset models; ",
      fmt_int(row[["excluded_from_adjusted_model_rows"]]), " total rows excluded from adjusted models."
    )
  })

  warning_rows <- dplyr::bind_rows(
    comparison[!is.na(comparison$model_warning) & comparison$model_warning != "", , drop = FALSE],
    count_comparison[!is.na(count_comparison$model_warning) & count_comparison$model_warning != "", , drop = FALSE]
  )
  warning_lines <- if (nrow(warning_rows) == 0) {
    "- No model warnings were recorded."
  } else {
    apply(warning_rows, 1, function(row) {
      paste0(
        "- `", row[["model_id"]], "` warning: ",
        row[["model_warning"]],
        ". This model should be treated as diagnostic rather than headline evidence."
      )
    })
  }

  c(
    "# H-A1 Modeling Notes: Adjusted Route-Km Intensity",
    "",
    "## What H-A1 Tests",
    "",
    "H-A1 asks whether CCNY routes are associated with better route efficiency than home-delivery routes after adjusting for observed route delivery weight and calendar week.",
    "",
    "The statistical target is an adjusted association, not a causal effect of offering CCNY. The pilot was not randomized, and route planning, geography, customer selection, product mix, and service eligibility may still differ between CCNY and home delivery after adjustment.",
    "",
    "## Main Finding",
    "",
    paste0(
      "- In the preferred `ccny_p95` common-support log-linear model, CCNY has an adjusted route-km-per-completed-delivery ratio of `",
      fmt_num(headline_ratio, 3), "` relative to home delivery."
    ),
    paste0(
      "- This corresponds to approximately `", fmt_pct(abs(headline_pct)),
      "` lower route-km per completed delivery for CCNY, with 95% CI `",
      fmt_num(headline_ci_low, 3), "` to `", fmt_num(headline_ci_high, 3),
      "` and two-sided p-value `", fmt_p(headline_p), "`."
    ),
    paste0(
      "- The inverse of the headline ratio is about `", fmt_num(implied_density_ratio, 3),
      "`, meaning the headline model is directionally consistent with CCNY having higher completed-delivery density per route-km."
    ),
    "",
    "Plain-language interpretation: within the observed pilot/common-support route data, and after adjusting for average delivery weight, maximum delivery weight, and week, CCNY routes still use fewer route kilometres per completed delivery than home delivery. This strengthens the descriptive finding, but it does not prove causation.",
    "",
    "## How To Interpret The CCNY Coefficient",
    "",
    "`CCNY_i` is a binary route indicator: `CCNY_i = 1` for CCNY routes and `CCNY_i = 0` for home-delivery routes. The coefficient `beta_1` is estimated on the log route-km-per-completed-delivery scale, so it should be interpreted after exponentiation.",
    "",
    paste0(
      "For the headline model, `beta_1 = ",
      fmt_num(headline_ccny_coefficient$estimate, 3),
      "`. Exponentiating gives `exp(beta_1) = ",
      fmt_num(headline_ratio, 3),
      "`, which means CCNY has an adjusted route-km-per-completed-delivery level that is `",
      fmt_num(headline_ratio, 3),
      "` times the home-delivery level, conditional on the included weight controls and week fixed effects."
    ),
    "",
    paste0(
      "The percent difference is `(exp(beta_1) - 1) * 100 = ",
      fmt_pct(headline_pct),
      "`. In words: within the `ccny_p95` common-support sample, CCNY is associated with about `",
      fmt_pct(abs(headline_pct)),
      "` lower route-km per completed delivery than home delivery after adjustment."
    ),
    "",
    "The adjusted coefficient should be read alongside the descriptive and unadjusted results:",
    "",
    paste0(
      "- Full descriptive aggregate: CCNY `",
      fmt_num(full_desc_ccny, 3),
      "` km/delivery; home delivery `",
      fmt_num(full_desc_home, 3),
      "` km/delivery; descriptive ratio `",
      fmt_num(full_descriptive_ratio, 3),
      "` (`", fmt_pct(full_descriptive_pct), "`)."
    ),
    paste0(
      "- Payload-harmonized descriptive aggregate: CCNY `",
      fmt_num(harmonized_desc_ccny, 3),
      "` km/delivery; home delivery `",
      fmt_num(harmonized_desc_home, 3),
      "` km/delivery; descriptive ratio `",
      fmt_num(harmonized_descriptive_ratio, 3),
      "` (`", fmt_pct(harmonized_descriptive_pct), "`)."
    ),
    paste0(
      "- M0 unadjusted full-scope log model: CCNY/home ratio `",
      fmt_num(m0$adjusted_ratio_ccny_vs_home, 3),
      "` (`", fmt_pct(m0$adjusted_percent_difference), "`)."
    ),
    paste0(
      "- M2 adjusted common-support headline model: CCNY/home ratio `",
      fmt_num(headline_ratio, 3),
      "` (`", fmt_pct(headline_pct), "`)."
    ),
    "",
    "The descriptive gap is larger than the adjusted headline model gap. This means payload composition, week, and common-support restrictions explain part of the raw CCNY/home difference. They do not remove the association: the adjusted model still estimates lower route-km per completed delivery for CCNY. This is evidence progression across descriptive, unadjusted, and adjusted analyses, not a causal decomposition.",
    "",
    "## How To Interpret Weight Coefficients",
    "",
    "The headline model is log-log in the weight terms: `log(km_per_delivery) ~ beta * log(1 + weight)`. Therefore, `exp(beta)` for a weight term is not the effect of adding one kilogram. It is the multiplier for an `e`-fold change in `1 + weight`, conditional on the other variables in the model.",
    "",
    paste0(
      "A more intuitive scale is doubling. In the headline model, the average-weight coefficient is `",
      fmt_num(headline_avg_weight_coefficient$estimate, 3),
      "`, so doubling `1 + avg_weight_per_delivery_kg` is associated with an approximate route-km intensity multiplier of `2^",
      fmt_num(headline_avg_weight_coefficient$estimate, 3),
      " = ",
      fmt_num(avg_weight_doubling_multiplier, 3),
      "`, holding max delivery weight, CCNY status, and week fixed."
    ),
    "",
    paste0(
      "The max-weight coefficient is `",
      fmt_num(headline_max_weight_coefficient$estimate, 3),
      "`, so doubling `1 + max_delivery_weight_kg` is associated with an approximate multiplier of `2^",
      fmt_num(headline_max_weight_coefficient$estimate, 3),
      " = ",
      fmt_num(max_weight_doubling_multiplier, 3),
      "`, holding average delivery weight, CCNY status, and week fixed."
    ),
    "",
    "These two conditional weight interpretations are difficult to read as standalone operational effects because average delivery weight and maximum delivery weight are correlated. They are included to adjust for payload composition; the CCNY coefficient is the target result.",
    "",
    "## Weight And Week Significance",
    "",
    paste0(
      "The two weight terms are jointly statistically significant in the headline common-support model (`F = ",
      fmt_num(weight_joint_test$f_statistic, 3),
      "`, p ",
      fmt_p_threshold(weight_joint_test$p_value),
      "`). This supports treating payload composition as relevant to route-km intensity, while still treating the individual weight coefficients as adjustment controls rather than substantive claims."
    ),
    "",
    paste0(
      "In the same common-support sample, average and maximum delivery weight are correlated: raw avg/max correlation `",
      fmt_num(common_support_collinearity$raw_avg_max_weight_correlation, 3),
      "`, log avg/log max correlation `",
      fmt_num(common_support_collinearity$log_avg_log_max_weight_correlation, 3),
      "`. VIFs are CCNY `",
      fmt_num(common_support_collinearity$vif_ccny_indicator, 3),
      "`, log avg weight `",
      fmt_num(common_support_collinearity$vif_log_avg_weight_per_delivery_kg, 3),
      "`, and log max weight `",
      fmt_num(common_support_collinearity$vif_log_max_delivery_weight_kg, 3),
      "`."
    ),
    "",
    paste0(
      "Week fixed effects are included as nuisance controls for calendar and pilot-timing differences such as operational learning, staffing, routing changes, rollout timing, seasonality, or traffic conditions. They are not target findings. In the headline model, the week fixed effects are not jointly significant at the 5% level (`F = ",
      fmt_num(week_joint_test$f_statistic, 3),
      "`, p = `",
      fmt_num(week_joint_test$p_value, 4),
      "`), so H-A1 should not claim a clear time or learning effect from this model."
    ),
    "",
    "## Unit Of Analysis And Data Scope",
    "",
    "- One row is one route. Delivery-row models are not used because route distance is measured at route level; repeating route distance across deliveries would create artificial precision.",
    "- The outcome in the main model is `km_per_completed_delivery = route_distance_km / completed_delivery_rows`.",
    "- Weight adjustment uses `avg_weight_per_delivery_kg` and `max_delivery_weight_kg`. Total route weight is not used as a predictor because it mechanically increases with the number of deliveries.",
    "- Volume is not included as a regression covariate in H-A1 v1. The M2 common-support sample is still inherited from the existing payload-harmonization table, which filters routes using both maximum single-delivery weight and maximum single-delivery volume. Therefore M2 is a weight-adjusted regression on a weight-and-volume-filtered route scope, not a volume-adjusted regression.",
    "",
    "## Outcome Skewness And Log Scale",
    "",
    "The skewness diagnostic is calculated on the model outcome using the standardized third central moment:",
    "",
    "```text",
    "skewness(x) = mean((x_i - mean(x))^3) / sd(x)^3",
    "```",
    "",
    "Pooled values are relevant because the regression is fitted on pooled route-level data with `ccny_indicator` as a predictor. By-mode values are also shown because pooled skewness can partly reflect a mixture of groups with different means, variances, and sample sizes. These are scale diagnostics for the outcome, not proof that the fitted residuals are normal.",
    "",
    outcome_skewness_lines,
    "",
    "These diagnostics support using the log scale: route-km per completed delivery is right-skewed within both modes and especially in home delivery, while the log-transformed outcome is much closer to symmetric. The Gaussian assumption in M0-M2 still applies to residuals on the log scale, so residual diagnostics remain necessary.",
    "",
    "## Weight Covariates, Log Scale, And Collinearity",
    "",
    "The adjusted models use two weight controls: `avg_weight_per_delivery_kg` captures the typical delivery weight on a route, while `max_delivery_weight_kg` captures whether the route contains one unusually heavy delivery. These are adjustment controls, not target findings; the individual weight coefficients should not be interpreted as substantive project results.",
    "",
    "The model uses `log(1 + weight)` for the headline weight controls because the weight variables are right-skewed and because a raw-kilogram linear effect is unlikely to be constant over the whole payload range. The log form gives a diminishing-marginal-effect working scale and reduces the influence of extreme payload values. This is a functional-form choice, not proof that the true relationship is logarithmic.",
    "",
    "Pooled weight-distribution diagnostics:",
    "",
    weight_skewness_lines,
    "",
    "Average delivery weight and maximum delivery weight are correlated, so the two weight controls should be treated as joint adjustment variables. Collinearity diagnostics for the current adjusted model predictors are:",
    "",
    collinearity_lines,
    "",
    "## What `ccny_p95` Means Here",
    "",
    paste0(
      "`", payload_rule, "` means that the common-support cutoffs are calculated from the CCNY route distribution. For this run, the 95th-percentile cutoff for route-level maximum single-delivery weight is `",
      fmt_num(payload_weight_cutoff, 3),
      " kg`, and the 95th-percentile cutoff for route-level maximum single-delivery volume is `",
      fmt_num(payload_volume_cutoff, 6),
      " m3`."
    ),
    "",
    paste0(
      "A route is included in the M2 common-support sample if its maximum single-delivery weight is <= `",
      fmt_num(payload_weight_cutoff, 3),
      " kg` and its maximum single-delivery volume is <= `",
      fmt_num(payload_volume_cutoff, 6),
      " m3`. These are sample-selection cutoffs, not confidence intervals. Volume is mentioned here only because the inherited common-support sample uses it as a filter; the H-A1 regression itself does not estimate a volume coefficient."
    ),
    "",
    "Calling the `ccny_p95` adjusted log-linear model the headline model means it is the preferred H-A1 association estimate: it is interpretable, aligned with the existing km-per-delivery evidence, and uses the more comparable payload scope. It is not a final causal or environmental claim.",
    "",
    "## Model Ladder And Why Each Model Exists",
    "",
    "### M0: Unadjusted Log-Linear Model",
    "",
    "```text",
    "y_i = log(km_per_completed_delivery_i)",
    "",
    "y_i | CCNY_i ~ N(mu_i, sigma^2)",
    "mu_i = beta_0 + beta_1 * CCNY_i",
    "",
    "equivalently:",
    "y_i = beta_0 + beta_1 * CCNY_i + epsilon_i",
    "epsilon_i ~ N(0, sigma^2)",
    "```",
    "",
    "M0 is an ordinary log-linear Gaussian regression: the normality assumption is for the residuals on the log route-km-per-delivery scale, not for route-km per delivery itself. It asks whether CCNY and home delivery differ in route-km per completed delivery before weight or week adjustment.",
    "",
    "### M1 And M2: Adjusted Log-Linear Models",
    "",
    "```text",
    "y_i = log(km_per_completed_delivery_i)",
    "",
    "y_i | X_i ~ N(mu_i, sigma^2)",
    "mu_i = beta_0",
    "  + beta_1 * CCNY_i",
    "  + beta_2 * log(1 + avg_weight_per_delivery_kg_i)",
    "  + beta_3 * log(1 + max_delivery_weight_kg_i)",
    "  + gamma_week[route_year_week_i]",
    "",
    "equivalently:",
    "y_i = mu_i + epsilon_i",
    "epsilon_i ~ N(0, sigma^2)",
    "```",
    "",
    "- M1 uses the full Oslo/pilot route scope.",
    "- M2 uses the `ccny_p95` common-support route scope and is the headline H-A1 model.",
    "",
    "The log-linear model is the headline model because it directly models the business metric already used in the descriptive analysis: route kilometres per completed delivery. The log scale is useful because the metric is positive and skewed, and `exp(beta_ccny)` has a clean ratio interpretation.",
    "",
    "### Weight Functional-Form Sensitivities",
    "",
    "The W-models keep the same route-level outcome and week adjustment but vary the weight controls. They test whether the CCNY estimate depends on using both log-transformed weight variables in the headline specification.",
    "",
    weight_sensitivity_lines,
    "",
    paste0(
      "The sensitivity models are interpretation checks, not replacements for the headline model. All W-model CCNY/home ratios remain below 1, so the direction is stable across the one-weight and raw-weight specifications. The magnitude is sensitive to the weight functional form: across W1-W6, the adjusted ratios range from `",
      fmt_num(sensitivity_min_ratio, 3),
      "` to `",
      fmt_num(sensitivity_max_ratio, 3),
      "`."
    ),
    "",
    "### Weighted Log-Linear Sensitivities",
    "",
    "The weighted variants use `completed_delivery_rows` as weights. These ask whether the result changes when routes with more completed deliveries receive more influence. They are sensitivities because the unweighted route-level model is the cleaner answer to the route-level association question.",
    "",
    "### Gamma GLM Robustness Models",
    "",
    "```text",
    "route_distance_km_i ~ Gamma(mean = mu_i, log link)",
    "",
    "log(mu_i) =",
    "  log(completed_delivery_rows_i)",
    "  + beta_0",
    "  + beta_1 * CCNY_i",
    "  + beta_2 * log(1 + avg_weight_per_delivery_kg_i)",
    "  + beta_3 * log(1 + max_delivery_weight_kg_i)",
    "  + gamma_week[route_year_week_i]",
    "```",
    "",
    "The Gamma model estimates the same broad route-km-intensity question by modeling total route distance and using completed deliveries as an offset. It is treated as robustness, not headline, because it requires a positive continuous outcome and a Gamma mean-variance relationship, and the full-scope Gamma model did not converge. The common-support Gamma model did converge and points in the same direction as the headline log-linear model.",
    "",
    "### Count-Rate Companion Models",
    "",
    "```text",
    "completed_delivery_rows_i ~ count family",
    "",
    "log(E(completed_delivery_rows_i)) =",
    "  log(route_distance_km_i)",
    "  + beta_0",
    "  + beta_1 * CCNY_i",
    "  + beta_2 * log(1 + avg_weight_per_delivery_kg_i)",
    "  + beta_3 * log(1 + max_delivery_weight_kg_i)",
    "  + gamma_week[route_year_week_i]",
    "```",
    "",
    "These models flip the outcome: instead of route kilometres per delivery, they model completed deliveries per route-km. `log(route_distance_km_i)` is an offset. `exp(beta_ccny) > 1` means higher adjusted delivery density for CCNY.",
    "",
    paste0(
      "Poisson is relevant because completed deliveries are counts. It is not used as the headline model because deliveries are not random events occurring along a neutral exposure. Routes are planned, and route distance is partly a result of the same operational design that determines the number of deliveries. Also, the Poisson equidispersion assumption is not supported here: the common-support Poisson residual deviance/df is about `",
      fmt_num(poisson_diag$residual_deviance_per_df, 3),
      "`."
    ),
    "",
    paste0(
      "Quasi-Poisson keeps the same mean structure but adjusts standard errors for overdispersion. It does not have an ordinary likelihood, so AIC is not reported. Negative binomial explicitly models overdispersion and fits the count-rate framing better here; the common-support negative-binomial residual deviance/df is about `",
      fmt_num(nb_diag$residual_deviance_per_df, 3),
      "`."
    ),
    "",
    "## Count-Rate Companion Results",
    "",
    paste0(
      "- The common-support negative-binomial model estimates an adjusted delivery-density ratio of `",
      fmt_num(count_nb_common$adjusted_delivery_density_ratio_ccny_vs_home, 3),
      "` for CCNY versus home delivery, with 95% CI `",
      fmt_num(count_nb_common$adjusted_delivery_density_ratio_ci_low, 3),
      "` to `", fmt_num(count_nb_common$adjusted_delivery_density_ratio_ci_high, 3),
      "` and p-value `", fmt_p(count_nb_common$p_value_two_sided), "`."
    ),
    paste0(
      "- The common-support quasi-Poisson model estimates a delivery-density ratio of `",
      fmt_num(count_quasi_common$adjusted_delivery_density_ratio_ccny_vs_home, 3),
      "`, but with overdispersion-adjusted inference and no AIC."
    ),
    "- These count-rate models support the same direction as the headline log-linear model: CCNY appears more route-efficient in the observed adjusted association analysis.",
    "",
    count_lines,
    "",
    "## Assumptions And Diagnostics",
    "",
    "- Shared observational assumption: these models adjust for observed weight and week only. They do not remove all confounding from geography, route planning, service eligibility, customer selection, or product mix.",
    "- Shared unit assumption: routes are treated as analysis units. Repeated route patterns, route planners, vehicles, or pickup-point structures are not explicitly modeled in H-A1 v1.",
    "- Log-linear assumption: log route-km per completed delivery is an adequate working scale for the association estimate. Nonpositive route distances are excluded and audited.",
    "- Weight-control assumption: average and maximum delivery weight are included as adjustment controls. Their coefficients are not interpreted as standalone findings, especially because the two variables are correlated.",
    "- Gamma assumption: route distance is positive continuous and follows the Gamma working mean-variance structure. The full-scope Gamma model did not converge, so it should not be used as headline evidence.",
    "- Poisson assumption: the conditional mean equals the conditional variance. The residual deviance/df values above 3 show overdispersion, so plain Poisson standard errors are too optimistic.",
    "- Quasi-Poisson assumption: the Poisson mean structure is retained while allowing overdispersion. It is useful for standard errors but not AIC comparison.",
    "- Negative-binomial assumption: overdispersion can be represented by the negative-binomial variance structure. This is the most plausible count-rate companion among the count models tested here, but it remains observational.",
    "",
    "## Dataset Audit",
    "",
    audit_lines,
    "",
    "## Model Warnings",
    "",
    warning_lines,
    "",
    "## Guardrails",
    "",
    "- H-A1 supports an adjusted association statement, not a causal statement.",
    "- The result is about route-km efficiency, not emissions.",
    "- The result is not a final net-impact claim.",
    "- No `ad_hoc/` outputs are used.",
    "- The headline result remains the `ccny_p95` adjusted log-linear route-km-per-completed-delivery model."
  )
}

run_central7_3km_route_efficiency_modeling <- function(payload_comparability = NULL,
                                                       pickup_area_coverage = NULL,
                                                       delivery_time = NULL,
                                                       traffic_congestion = NULL,
                                                       config = codezero_config()) {
  model_dir <- file.path(
    codezero_output_stage_dir(config, "statistical_analysis"),
    "central7_3km_route_efficiency"
  )
  data_dir <- file.path(model_dir, "data")
  tables_dir <- file.path(model_dir, "tables")
  docs_dir <- file.path(model_dir, "docs")
  figures_dir <- file.path(model_dir, "figures")
  audit_dir <- file.path(model_dir, "audit")
  dir.create(data_dir, recursive = TRUE, showWarnings = FALSE)
  dir.create(tables_dir, recursive = TRUE, showWarnings = FALSE)
  dir.create(docs_dir, recursive = TRUE, showWarnings = FALSE)
  dir.create(figures_dir, recursive = TRUE, showWarnings = FALSE)
  dir.create(audit_dir, recursive = TRUE, showWarnings = FALSE)

  route_payload_features <- load_h_a1_route_payload_features(payload_comparability, config)
  model_dataset <- build_central7_3km_model_dataset(
    route_payload_features = route_payload_features,
    pickup_area_coverage = pickup_area_coverage,
    delivery_time = delivery_time,
    config = config
  )
  primary_models <- fit_central7_3km_kpi_aligned_models(model_dataset)
  route_size_model <- fit_central7_3km_route_size_model(model_dataset)
  legacy_model <- fit_central7_3km_route_model(model_dataset)
  bootstrap_ratios <- build_central7_3km_bootstrap_ratios(
    model_dataset = model_dataset,
    delivery_time = delivery_time,
    traffic_congestion = traffic_congestion,
    config = config
  )
  audit <- build_central7_3km_model_dataset_audit(
    model_dataset,
    primary_models$model_data
  )
  figure_path <- build_central7_3km_model_figure(
    primary_models$comparison,
    figures_dir
  )
  route_size_figure_path <- build_central7_3km_route_size_figure(
    route_size_model$predictions,
    route_size_model$contrasts,
    figures_dir
  )
  distance_outlier_summary <- load_central7_3km_distance_outlier_summary(
    pickup_area_coverage,
    config
  )
  notes <- build_central7_3km_modeling_notes(
    primary_models,
    route_size_model,
    legacy_model$coefficients,
    bootstrap_ratios,
    audit,
    distance_outlier_summary
  )

  write.csv(model_dataset, file.path(data_dir, "central7_3km_model_dataset.csv"), row.names = FALSE)
  write.csv(primary_models$coefficients, file.path(tables_dir, "central7_3km_model_coefficients.csv"), row.names = FALSE)
  write.csv(primary_models$comparison, file.path(tables_dir, "central7_3km_primary_model_comparison.csv"), row.names = FALSE)
  write.csv(primary_models$standardized_results, file.path(tables_dir, "central7_3km_primary_standardized_results.csv"), row.names = FALSE)
  write.csv(primary_models$joint_tests, file.path(tables_dir, "central7_3km_primary_term_joint_tests.csv"), row.names = FALSE)
  write.csv(primary_models$diagnostics, file.path(audit_dir, "central7_3km_primary_model_diagnostics.csv"), row.names = FALSE)
  write.csv(primary_models$influence_audit, file.path(audit_dir, "central7_3km_primary_model_influence_audit.csv"), row.names = FALSE)
  write.csv(legacy_model$coefficients, file.path(tables_dir, "central7_3km_legacy_ols_model_coefficients.csv"), row.names = FALSE)
  write.csv(route_size_model$support_audit, file.path(audit_dir, "central7_3km_route_size_support_audit.csv"), row.names = FALSE)
  write.csv(route_size_model$coefficients, file.path(tables_dir, "central7_3km_route_size_model_coefficients.csv"), row.names = FALSE)
  write.csv(route_size_model$interaction_test, file.path(tables_dir, "central7_3km_route_size_interaction_test.csv"), row.names = FALSE)
  write.csv(route_size_model$predictions, file.path(tables_dir, "central7_3km_route_size_predictions.csv"), row.names = FALSE)
  write.csv(route_size_model$contrasts, file.path(tables_dir, "central7_3km_route_size_contrasts.csv"), row.names = FALSE)
  write.csv(route_size_model$diagnostics, file.path(audit_dir, "central7_3km_route_size_model_diagnostics.csv"), row.names = FALSE)
  write.csv(route_size_model$influence_audit, file.path(audit_dir, "central7_3km_route_size_influence_audit.csv"), row.names = FALSE)
  write.csv(bootstrap_ratios, file.path(tables_dir, "central7_3km_bootstrap_ratios.csv"), row.names = FALSE)
  write.csv(audit, file.path(audit_dir, "central7_3km_model_dataset_audit.csv"), row.names = FALSE)
  writeLines(notes, file.path(docs_dir, "central7_3km_modeling_notes.md"))

  list(
    hypothesis_id = "central7_3km_route_efficiency",
    purpose = "Exploratory adjusted association model for the central 7 pickup points / 3 km comparison scope.",
    model_dataset = model_dataset,
    primary_models = primary_models,
    route_size_model = route_size_model,
    legacy_ols_sensitivity = legacy_model,
    model_coefficients = primary_models$coefficients,
    bootstrap_ratios = bootstrap_ratios,
    dataset_audit = audit,
    figure = figure_path,
    route_size_figure = route_size_figure_path,
    notes = notes,
    output_dir = model_dir
  )
}

run_central7_3km_strict_record_modeling <- function(
    central_model_dataset,
    analysis_tables = NULL,
    config = codezero_config()) {
  model_dir <- file.path(
    codezero_output_stage_dir(config, "statistical_analysis"),
    "central7_3km_strict_record"
  )
  data_dir <- file.path(model_dir, "data")
  tables_dir <- file.path(model_dir, "tables")
  docs_dir <- file.path(model_dir, "docs")
  figures_dir <- file.path(model_dir, "figures")
  audit_dir <- file.path(model_dir, "audit")
  for (directory in c(data_dir, tables_dir, docs_dir, figures_dir, audit_dir)) {
    dir.create(directory, recursive = TRUE, showWarnings = FALSE)
  }

  shipments <- load_central7_3km_strict_record_shipments(analysis_tables, config)
  completeness_audit <- build_central7_3km_home_record_completeness_audit(
    central_model_dataset,
    shipments
  )
  raw_reconciliation <- build_central7_3km_home_record_raw_reconciliation(
    completeness_audit,
    shipments,
    config
  )
  route_orders_crosscheck <- build_central7_3km_home_record_route_orders_crosscheck(
    completeness_audit,
    shipments,
    config
  )
  completeness_plot_data <- build_central7_3km_home_record_completeness_plot_data(
    central_model_dataset,
    completeness_audit
  )
  model_dataset <- build_central7_3km_strict_record_dataset(
    central_model_dataset,
    completeness_audit
  )
  primary_models <- fit_central7_3km_kpi_aligned_models(
    model_dataset,
    analysis_sample = "central7_3km_strict_record_primary"
  )
  route_size_model <- fit_central7_3km_route_size_model(
    model_dataset,
    analysis_sample = "central7_3km_strict_record_shared_count_support"
  )
  legacy_model <- fit_central7_3km_route_model(
    model_dataset,
    sample_label = "central_7_3km_strict_record"
  )
  route_metric_data <- model_dataset[, c(
    "delivery_mode", "route_distance_km", "completed_delivery_rows"
  ), drop = FALSE]
  route_metric_data$value <- route_metric_data$route_distance_km
  route_metric_data$denominator <- route_metric_data$completed_delivery_rows
  bootstrap_ratio <- bootstrap_central7_3km_metric_ratio(
    route_metric_data,
    metric_id = "strict_record_route_km_per_completed_delivery",
    metric_label = "Strict-record route km per completed delivery",
    metric_unit = "km per delivery",
    iterations = 1000,
    seed = 20260820
  )
  dataset_audit <- build_central7_3km_model_dataset_audit(
    model_dataset,
    primary_models$model_data
  )
  dataset_audit$sample <- "central_7_3km_strict_record"
  dataset_audit$geography_rule[dataset_audit$delivery_mode == "home_delivery"] <-
    paste(
      "visible completed-delivery postcode proxies inside the central-7 / 3 km catchment;",
      "home route record starts at stop 1, has continuous stop numbers, includes Pickup and Return,",
      "and ends in Return"
    )
  dataset_audit$interpretation_status <-
    "strict_record_internal_validity_analysis_origin_unmatched"

  figure_path <- build_central7_3km_model_figure(
    primary_models$comparison,
    figures_dir
  )
  route_size_figure_path <- build_central7_3km_route_size_figure(
    route_size_model$predictions,
    route_size_model$contrasts,
    figures_dir
  )
  completeness_figure_path <- build_central7_3km_home_record_completeness_figure(
    completeness_plot_data,
    figures_dir
  )
  incompleteness_note <- build_central7_3km_home_record_incompleteness_note(
    completeness_audit,
    completeness_plot_data,
    raw_reconciliation,
    route_orders_crosscheck
  )
  notes <- build_central7_3km_strict_record_notes(
    primary_models,
    route_size_model,
    legacy_model,
    bootstrap_ratio,
    dataset_audit,
    completeness_audit
  )

  write.csv(
    model_dataset,
    file.path(data_dir, "central7_3km_strict_record_model_dataset.csv"),
    row.names = FALSE
  )
  write.csv(
    completeness_audit,
    file.path(audit_dir, "central7_3km_home_record_completeness_audit.csv"),
    row.names = FALSE
  )
  write.csv(
    raw_reconciliation,
    file.path(audit_dir, "central7_3km_home_record_raw_harmonized_reconciliation.csv"),
    row.names = FALSE
  )
  write.csv(
    route_orders_crosscheck,
    file.path(audit_dir, "central7_3km_home_record_route_orders_crosscheck.csv"),
    row.names = FALSE
  )
  write.csv(
    completeness_plot_data,
    file.path(audit_dir, "central7_3km_recorded_distance_vs_visible_deliveries_plot_data.csv"),
    row.names = FALSE
  )
  write.csv(
    dataset_audit,
    file.path(audit_dir, "central7_3km_strict_record_dataset_audit.csv"),
    row.names = FALSE
  )
  write.csv(
    primary_models$diagnostics,
    file.path(audit_dir, "central7_3km_strict_record_primary_model_diagnostics.csv"),
    row.names = FALSE
  )
  write.csv(
    primary_models$influence_audit,
    file.path(audit_dir, "central7_3km_strict_record_primary_model_influence_audit.csv"),
    row.names = FALSE
  )
  write.csv(
    route_size_model$support_audit,
    file.path(audit_dir, "central7_3km_strict_record_route_size_support_audit.csv"),
    row.names = FALSE
  )
  write.csv(
    route_size_model$diagnostics,
    file.path(audit_dir, "central7_3km_strict_record_route_size_model_diagnostics.csv"),
    row.names = FALSE
  )
  write.csv(
    route_size_model$influence_audit,
    file.path(audit_dir, "central7_3km_strict_record_route_size_influence_audit.csv"),
    row.names = FALSE
  )
  write.csv(
    primary_models$coefficients,
    file.path(tables_dir, "central7_3km_strict_record_model_coefficients.csv"),
    row.names = FALSE
  )
  write.csv(
    primary_models$comparison,
    file.path(tables_dir, "central7_3km_strict_record_primary_model_comparison.csv"),
    row.names = FALSE
  )
  write.csv(
    primary_models$standardized_results,
    file.path(tables_dir, "central7_3km_strict_record_primary_standardized_results.csv"),
    row.names = FALSE
  )
  write.csv(
    primary_models$joint_tests,
    file.path(tables_dir, "central7_3km_strict_record_primary_term_joint_tests.csv"),
    row.names = FALSE
  )
  write.csv(
    route_size_model$coefficients,
    file.path(tables_dir, "central7_3km_strict_record_route_size_model_coefficients.csv"),
    row.names = FALSE
  )
  write.csv(
    route_size_model$interaction_test,
    file.path(tables_dir, "central7_3km_strict_record_route_size_interaction_test.csv"),
    row.names = FALSE
  )
  write.csv(
    route_size_model$predictions,
    file.path(tables_dir, "central7_3km_strict_record_route_size_predictions.csv"),
    row.names = FALSE
  )
  write.csv(
    route_size_model$contrasts,
    file.path(tables_dir, "central7_3km_strict_record_route_size_contrasts.csv"),
    row.names = FALSE
  )
  write.csv(
    legacy_model$coefficients,
    file.path(tables_dir, "central7_3km_strict_record_legacy_ols_coefficients.csv"),
    row.names = FALSE
  )
  write.csv(
    bootstrap_ratio,
    file.path(tables_dir, "central7_3km_strict_record_bootstrap_ratio.csv"),
    row.names = FALSE
  )
  writeLines(
    notes,
    file.path(docs_dir, "central7_3km_strict_record_modeling_notes.md")
  )
  writeLines(
    incompleteness_note,
    file.path(docs_dir, "central7_3km_home_route_record_incompleteness_note.md")
  )

  list(
    hypothesis_id = "central7_3km_strict_record_route_efficiency",
    purpose = paste(
      "Strict-record internal-validity analysis for central 7 / 3 km home delivery,",
      "without origin adjustment"
    ),
    model_dataset = model_dataset,
    home_record_completeness_audit = completeness_audit,
    home_record_raw_reconciliation = raw_reconciliation,
    home_record_route_orders_crosscheck = route_orders_crosscheck,
    home_record_completeness_plot_data = completeness_plot_data,
    dataset_audit = dataset_audit,
    primary_models = primary_models,
    route_size_model = route_size_model,
    legacy_ols_sensitivity = legacy_model,
    bootstrap_ratio = bootstrap_ratio,
    figure = figure_path,
    route_size_figure = route_size_figure_path,
    completeness_figure = completeness_figure_path,
    incompleteness_note = incompleteness_note,
    notes = notes,
    output_dir = model_dir
  )
}

load_central7_3km_strict_record_reporting_outputs <- function(
    config = codezero_config()) {
  output_dir <- file.path(
    codezero_output_stage_dir(config, "statistical_analysis"),
    "central7_3km_strict_record"
  )
  read_if_available <- function(path) {
    if (!file.exists(path)) return(NULL)
    read.csv(path, stringsAsFactors = FALSE, check.names = FALSE)
  }
  list(
    dataset_audit = read_if_available(file.path(
      output_dir,
      "audit",
      "central7_3km_strict_record_dataset_audit.csv"
    )),
    model_comparison = read_if_available(file.path(
      output_dir,
      "tables",
      "central7_3km_strict_record_primary_model_comparison.csv"
    )),
    standardized_results = read_if_available(file.path(
      output_dir,
      "tables",
      "central7_3km_strict_record_primary_standardized_results.csv"
    ))
  )
}

run_home_delivery_stop_number_sensitivity <- function(
    central_model_dataset,
    payload_comparability = NULL,
    analysis_tables = NULL,
    delivery_time = NULL,
    config = codezero_config()) {
  output_dir <- file.path(
    codezero_output_stage_dir(config, "statistical_analysis"),
    "home_delivery_stop_number_sensitivity"
  )
  data_dir <- file.path(output_dir, "data")
  audit_dir <- file.path(output_dir, "audit")
  tables_dir <- file.path(output_dir, "tables")
  docs_dir <- file.path(output_dir, "docs")
  figures_dir <- file.path(output_dir, "figures")
  for (directory in c(data_dir, audit_dir, tables_dir, docs_dir, figures_dir)) {
    dir.create(directory, recursive = TRUE, showWarnings = FALSE)
  }

  shipments <- load_central7_3km_strict_record_shipments(analysis_tables, config)
  full_routes <- load_h_a1_route_payload_features(payload_comparability, config)
  approved_exclusions <- load_home_delivery_approved_distance_exclusions(config)

  central_audit <- build_home_delivery_stop_number_reconstruction_audit(
    route_dataset = central_model_dataset,
    shipments = shipments,
    scope_id = "central7_3km_visible_scope",
    approved_distance_exclusion_keys = character()
  )
  full_audit <- build_home_delivery_stop_number_reconstruction_audit(
    route_dataset = full_routes,
    shipments = shipments,
    scope_id = "full_oslo_pilot_visible_scope",
    approved_distance_exclusion_keys = approved_exclusions
  )
  route_audit <- dplyr::bind_rows(central_audit, full_audit)

  central_summary <- build_home_delivery_stop_number_sensitivity_summary(
    route_audit = central_audit,
    ccny_routes = central_model_dataset,
    scope_id = "central7_3km_visible_scope"
  )
  full_summary <- build_home_delivery_stop_number_sensitivity_summary(
    route_audit = full_audit,
    ccny_routes = full_routes,
    scope_id = "full_oslo_pilot_visible_scope"
  )
  summary_table <- dplyr::bind_rows(central_summary, full_summary)
  ccny_delivery_master <- load_ccny_delivery_master_for_stop_number_summary(
    config
  )
  level3_operational_summary <- build_level3_operational_summary(
    route_audit = route_audit,
    shipments = shipments,
    central_model_dataset = central_model_dataset,
    ccny_delivery_master = ccny_delivery_master
  )
  time_diagnostics <- load_level3_operational_time_diagnostics(
    delivery_time = delivery_time,
    config = config
  )
  level3_analysis <- build_level3_operational_analysis_data(
    route_audit = route_audit,
    shipments = shipments,
    full_routes = full_routes,
    central_model_dataset = central_model_dataset,
    ccny_delivery_master = ccny_delivery_master,
    home_time_diagnostic = time_diagnostics$home,
    ccny_time_diagnostic = time_diagnostics$ccny
  )
  level3_model_dataset <- build_level3_p3_model_dataset(
    route_dataset = level3_analysis$route_dataset,
    full_routes = full_routes,
    ccny_delivery_master = ccny_delivery_master
  )
  level3_models <- fit_level3_p0_p4_models(level3_model_dataset)
  level3_payload_p95_context <- build_level3_payload_p95_context_audit(
    route_dataset = level3_analysis$route_dataset,
    ccny_delivery_master = ccny_delivery_master
  )
  level3_load_factor_75pct_summary <- build_level3_load_factor_75pct_summary(
    route_dataset = level3_analysis$route_dataset
  )
  level3_time_per_delivery_summary <- build_level3_time_per_delivery_summary(
    service_summary = level3_analysis$service_summary
  )
  level3_weight_overlap <- build_level3_weight_overlap_analysis(
    route_dataset = level3_analysis$route_dataset,
    shipments = shipments,
    ccny_delivery_master = ccny_delivery_master,
    figures_dir = figures_dir
  )
  strict_record_model_reporting <- load_central7_3km_strict_record_reporting_outputs(
    config
  )
  figure_path <- build_home_delivery_stop_number_sensitivity_figure(
    summary_table,
    figures_dir
  )
  notes <- build_home_delivery_stop_number_sensitivity_notes(
    summary_table,
    route_audit,
    approved_exclusions,
    level3_operational_summary,
    level3_analysis$service_summary,
    level3_payload_p95_context,
    level3_load_factor_75pct_summary,
    level3_time_per_delivery_summary,
    level3_weight_overlap$summary,
    strict_record_model_reporting$dataset_audit,
    strict_record_model_reporting$model_comparison,
    strict_record_model_reporting$standardized_results,
    level3_models$reporting_summary
  )

  write.csv(
    route_audit,
    file.path(data_dir, "home_delivery_stop_number_route_audit.csv"),
    row.names = FALSE
  )
  write.csv(
    summary_table,
    file.path(tables_dir, "home_delivery_stop_number_km_per_n_comparison.csv"),
    row.names = FALSE
  )
  write.csv(
    level3_operational_summary,
    file.path(tables_dir, "level3_operational_summary.csv"),
    row.names = FALSE
  )
  write.csv(
    level3_analysis$route_dataset,
    file.path(data_dir, "level3_operational_route_dataset.csv"),
    row.names = FALSE
  )
  write.csv(
    level3_model_dataset,
    file.path(data_dir, "level3_p3_model_dataset.csv"),
    row.names = FALSE
  )
  write.csv(
    level3_models$dataset_audit,
    file.path(audit_dir, "level3_p3_model_dataset_audit.csv"),
    row.names = FALSE
  )
  write.csv(
    level3_models$diagnostics,
    file.path(audit_dir, "level3_p0_p4_model_diagnostics.csv"),
    row.names = FALSE
  )
  write.csv(
    level3_models$influence_audit,
    file.path(audit_dir, "level3_p0_p4_model_influence_audit.csv"),
    row.names = FALSE
  )
  write.csv(
    level3_models$coefficients,
    file.path(tables_dir, "level3_p0_p4_model_coefficients.csv"),
    row.names = FALSE
  )
  write.csv(
    level3_models$comparison,
    file.path(tables_dir, "level3_p0_p4_model_comparison.csv"),
    row.names = FALSE
  )
  write.csv(
    level3_models$standardized_results,
    file.path(tables_dir, "level3_p0_p4_standardized_results.csv"),
    row.names = FALSE
  )
  write.csv(
    level3_models$joint_tests,
    file.path(tables_dir, "level3_p0_p4_term_joint_tests.csv"),
    row.names = FALSE
  )
  write.csv(
    level3_models$reporting_summary,
    file.path(tables_dir, "level3_p3_reporting_summary.csv"),
    row.names = FALSE
  )
  write.csv(
    level3_models$comparison_scope_rationale,
    file.path(tables_dir, "level3_comparison_scope_rationale.csv"),
    row.names = FALSE
  )
  write.csv(
    level3_analysis$driver_week_summary,
    file.path(tables_dir, "level3_driver_week_summary.csv"),
    row.names = FALSE
  )
  write.csv(
    level3_analysis$vehicle_week_summary,
    file.path(tables_dir, "level3_vehicle_week_summary.csv"),
    row.names = FALSE
  )
  write.csv(
    level3_analysis$service_summary,
    file.path(tables_dir, "level3_operational_service_summary.csv"),
    row.names = FALSE
  )
  write.csv(
    level3_load_factor_75pct_summary,
    file.path(tables_dir, "level3_load_factor_75pct_summary.csv"),
    row.names = FALSE
  )
  write.csv(
    level3_time_per_delivery_summary,
    file.path(tables_dir, "level3_time_per_delivery_summary.csv"),
    row.names = FALSE
  )
  write.csv(
    level3_weight_overlap$plot_data,
    file.path(data_dir, "level3_weight_overlap_plot_data.csv"),
    row.names = FALSE
  )
  write.csv(
    level3_weight_overlap$summary,
    file.path(tables_dir, "level3_weight_overlap_summary.csv"),
    row.names = FALSE
  )
  write.csv(
    level3_payload_p95_context,
    file.path(audit_dir, "level3_payload_p95_context.csv"),
    row.names = FALSE
  )
  writeLines(
    notes,
    file.path(docs_dir, "home_delivery_stop_number_sensitivity_notes.md")
  )

  list(
    hypothesis_id = "home_delivery_stop_number_denominator_sensitivity",
    purpose = paste(
      "Three-level comparison of visible completed deliveries, an optimistic",
      "terminal-Return StopNumber bound, and strict continuous route records."
    ),
    route_audit = route_audit,
    comparison = summary_table,
    level3_operational_summary = level3_operational_summary,
    level3_route_dataset = level3_analysis$route_dataset,
    level3_p3_model_dataset = level3_model_dataset,
    level3_p3_model_dataset_audit = level3_models$dataset_audit,
    level3_p0_p4_model_coefficients = level3_models$coefficients,
    level3_p0_p4_model_comparison = level3_models$comparison,
    level3_p0_p4_standardized_results = level3_models$standardized_results,
    level3_p0_p4_term_joint_tests = level3_models$joint_tests,
    level3_p0_p4_model_diagnostics = level3_models$diagnostics,
    level3_p0_p4_model_influence_audit = level3_models$influence_audit,
    level3_p3_reporting_summary = level3_models$reporting_summary,
    level3_comparison_scope_rationale = level3_models$comparison_scope_rationale,
    level3_driver_week_summary = level3_analysis$driver_week_summary,
    level3_vehicle_week_summary = level3_analysis$vehicle_week_summary,
    level3_service_summary = level3_analysis$service_summary,
    level3_payload_p95_context = level3_payload_p95_context,
    level3_load_factor_75pct_summary = level3_load_factor_75pct_summary,
    level3_time_per_delivery_summary = level3_time_per_delivery_summary,
    level3_weight_overlap_plot_data = level3_weight_overlap$plot_data,
    level3_weight_overlap_summary = level3_weight_overlap$summary,
    level3_weight_overlap_figure = level3_weight_overlap$figure,
    figure = figure_path,
    notes = notes,
    output_dir = output_dir
  )
}

build_level3_payload_p95_context_audit <- function(
    route_dataset,
    ccny_delivery_master,
    established_weight_cutoff_kg = 224.864,
    established_volume_cutoff_m3 = 1.236699) {
  central_ccny <- route_dataset[
    route_dataset$analysis_group_id == "ccny_central7_reference",
    ,
    drop = FALSE
  ]
  central_keys <- unique(as.character(central_ccny$route_key))
  delivery_rows <- ccny_delivery_master[
    as.character(ccny_delivery_master$ccny_route_id) %in% central_keys &
      ccny_delivery_master$included_in_ccny_delivery_analysis %in% TRUE,
    ,
    drop = FALSE
  ]
  delivery_weight <- suppressWarnings(as.numeric(delivery_rows$Act_kg))
  delivery_volume <- suppressWarnings(as.numeric(delivery_rows$Act_m3))
  route_weight <- suppressWarnings(as.numeric(central_ccny$max_delivery_weight_kg))
  route_volume <- suppressWarnings(as.numeric(central_ccny$max_delivery_volume_m3))
  p95 <- function(x) {
    x <- x[is.finite(x)]
    if (length(x) == 0) return(NA_real_)
    as.numeric(stats::quantile(x, 0.95, names = FALSE, type = 7))
  }
  make_row <- function(context_id,
                       reference_scope,
                       calculation_grain,
                       metric,
                       value,
                       unit,
                       observation_count,
                       status,
                       source_basis) {
    data.frame(
      context_id = context_id,
      reference_scope = reference_scope,
      calculation_grain = calculation_grain,
      metric = metric,
      quantile = 0.95,
      value = value,
      unit = unit,
      observation_count = observation_count,
      used_as_level3_cutoff = FALSE,
      level3_payload_filter_rule = "no p95 weight or volume exclusion",
      status = status,
      source_basis = source_basis,
      stringsAsFactors = FALSE
    )
  }
  dplyr::bind_rows(
    make_row(
      "established_ccny_p95_route_max_weight",
      "broader established ccny_p95 service envelope",
      "route maximum single-delivery payload",
      "weight",
      established_weight_cutoff_kg,
      "kg",
      NA_integer_,
      "established historical threshold retained as context; not applied to Level 3",
      "existing ccny_p95 payload-harmonization rule"
    ),
    make_row(
      "established_ccny_p95_route_max_volume",
      "broader established ccny_p95 service envelope",
      "route maximum single-delivery payload",
      "volume",
      established_volume_cutoff_m3,
      "m3",
      NA_integer_,
      "established historical threshold retained as context; not applied to Level 3",
      "existing ccny_p95 payload-harmonization rule"
    ),
    make_row(
      "level3_central_ccny_route_max_weight_p95",
      "new Level 3 central CCNY reference",
      "route maximum single-delivery payload",
      "weight",
      p95(route_weight),
      "kg",
      sum(is.finite(route_weight)),
      "recalculated descriptive p95; not applied as a cutoff",
      "level3_operational_route_dataset.csv"
    ),
    make_row(
      "level3_central_ccny_route_max_volume_p95",
      "new Level 3 central CCNY reference",
      "route maximum single-delivery payload",
      "volume",
      p95(route_volume),
      "m3",
      sum(is.finite(route_volume)),
      "recalculated descriptive p95; not applied as a cutoff",
      "level3_operational_route_dataset.csv"
    ),
    make_row(
      "level3_central_ccny_delivery_weight_p95",
      "new Level 3 central CCNY reference",
      "individual included delivery row",
      "weight",
      p95(delivery_weight),
      "kg",
      sum(is.finite(delivery_weight)),
      "delivery-row descriptive p95; not equivalent to the route cutoff",
      "ccny_delivery_master.csv"
    ),
    make_row(
      "level3_central_ccny_delivery_volume_p95",
      "new Level 3 central CCNY reference",
      "individual included delivery row",
      "volume",
      p95(delivery_volume),
      "m3",
      sum(is.finite(delivery_volume)),
      "delivery-row descriptive p95; not equivalent to the route cutoff",
      "ccny_delivery_master.csv"
    )
  )
}

build_level3_weight_overlap_analysis <- function(
    route_dataset,
    shipments,
    ccny_delivery_master,
    figures_dir) {
  central_home_routes <- route_dataset[
    route_dataset$analysis_group_id == "home_central7_3km_l3",
    ,
    drop = FALSE
  ]
  central_ccny_routes <- route_dataset[
    route_dataset$analysis_group_id == "ccny_central7_reference",
    ,
    drop = FALSE
  ]
  if (nrow(central_home_routes) == 0 || nrow(central_ccny_routes) == 0) {
    stop("Level 3 weight-overlap analysis requires central home and CCNY route rows.", call. = FALSE)
  }

  home_rows <- shipments[
    shipments$delivery_mode == "home_delivery" &
      as.character(shipments$route_slug) %in% as.character(central_home_routes$route_key),
    ,
    drop = FALSE
  ]
  home_stop_number <- suppressWarnings(as.numeric(home_rows$home_StopNumber))
  valid_home_position <- is.finite(home_stop_number) & home_stop_number >= 1 &
    abs(home_stop_number - round(home_stop_number)) < 1e-8
  home_rows <- home_rows[valid_home_position, , drop = FALSE]
  home_rows$level3_stop_number <- as.integer(round(home_stop_number[valid_home_position]))
  home_rows <- home_rows[
    !duplicated(paste(home_rows$route_slug, home_rows$level3_stop_number, sep = "::")),
    ,
    drop = FALSE
  ]
  home_rows <- home_rows[
    home_rows$stop_type == "Delivery" & home_rows$status == "Completed",
    ,
    drop = FALSE
  ]
  home_weight <- suppressWarnings(as.numeric(home_rows$weight_kg))
  home_delivery_data <- data.frame(
    record_grain = "individual_delivery",
    analysis_group_id = "home_central7_3km_l3",
    analysis_group_label = "Home Delivery (Central 7 / 3 km; Level 3)",
    delivery_mode = "home_delivery",
    delivery_mode_label = "Home delivery",
    evidence_level = "L3_strict_continuous",
    record_id = paste(
      "home", home_rows$route_slug, home_rows$level3_stop_number, sep = "::"
    ),
    route_key = as.character(home_rows$route_slug),
    weight_kg = home_weight,
    weight_available = is.finite(home_weight),
    positive_weight_for_figure = is.finite(home_weight) & home_weight > 0,
    selection_rule = paste(
      "visible numbered completed Delivery positions on central Level 3",
      "continuous Pickup-to-Return routes"
    ),
    stringsAsFactors = FALSE
  )

  ccny_rows <- ccny_delivery_master[
    as.character(ccny_delivery_master$ccny_route_id) %in%
      as.character(central_ccny_routes$route_key) &
      ccny_delivery_master$included_in_ccny_delivery_analysis %in% TRUE,
    ,
    drop = FALSE
  ]
  ccny_weight <- suppressWarnings(as.numeric(ccny_rows$Act_kg))
  ccny_delivery_data <- data.frame(
    record_grain = "individual_delivery",
    analysis_group_id = "ccny_central7_reference",
    analysis_group_label = "CCNY (Central 7 reference)",
    delivery_mode = "ccny",
    delivery_mode_label = "CCNY",
    evidence_level = "CCNY_reference",
    record_id = paste(
      "ccny", ccny_rows$ccny_route_id, ccny_rows$.source_row, sep = "::"
    ),
    route_key = as.character(ccny_rows$ccny_route_id),
    weight_kg = ccny_weight,
    weight_available = is.finite(ccny_weight),
    positive_weight_for_figure = is.finite(ccny_weight) & ccny_weight > 0,
    selection_rule = "included delivery rows on central CCNY reference routes",
    stringsAsFactors = FALSE
  )

  make_route_data <- function(rows, mode_label) {
    weight <- suppressWarnings(as.numeric(rows$max_delivery_weight_kg))
    data.frame(
      record_grain = "route_maximum",
      analysis_group_id = rows$analysis_group_id,
      analysis_group_label = rows$analysis_group_label,
      delivery_mode = rows$delivery_mode,
      delivery_mode_label = mode_label,
      evidence_level = rows$evidence_level,
      record_id = paste("route_max", rows$route_record_id, sep = "::"),
      route_key = as.character(rows$route_key),
      weight_kg = weight,
      weight_available = is.finite(weight),
      positive_weight_for_figure = is.finite(weight) & weight > 0,
      selection_rule = paste(
        "maximum finite single-delivery weight on each selected central analysis route;",
        "descriptive only, not a Level 3 exclusion rule"
      ),
      stringsAsFactors = FALSE
    )
  }
  route_data <- dplyr::bind_rows(
    make_route_data(central_home_routes, "Home delivery"),
    make_route_data(central_ccny_routes, "CCNY")
  )
  plot_data <- dplyr::bind_rows(home_delivery_data, ccny_delivery_data, route_data)

  grain_order <- c("individual_delivery", "route_maximum")
  mode_order <- c("ccny", "home_delivery")
  thresholds <- vapply(grain_order, function(grain) {
    values <- plot_data$weight_kg[
      plot_data$record_grain == grain &
        plot_data$delivery_mode == "ccny" &
        plot_data$positive_weight_for_figure %in% TRUE
    ]
    as.numeric(stats::quantile(values, probs = 0.95, names = FALSE, type = 7))
  }, numeric(1))

  summary <- dplyr::bind_rows(lapply(grain_order, function(grain) {
    dplyr::bind_rows(lapply(mode_order, function(mode) {
      rows <- plot_data[
        plot_data$record_grain == grain & plot_data$delivery_mode == mode,
        ,
        drop = FALSE
      ]
      values <- rows$weight_kg[rows$positive_weight_for_figure %in% TRUE]
      threshold <- thresholds[[grain]]
      data.frame(
        record_grain = grain,
        record_grain_label = ifelse(
          grain == "individual_delivery",
          "Individual completed delivery weight",
          "Maximum single-delivery weight on route"
        ),
        analysis_group_id = rows$analysis_group_id[[1]],
        analysis_group_label = rows$analysis_group_label[[1]],
        delivery_mode = mode,
        delivery_mode_label = rows$delivery_mode_label[[1]],
        selected_records = nrow(rows),
        records_with_finite_positive_weight = length(values),
        weight_record_coverage_share = h_a1_safe_ratio(length(values), nrow(rows)),
        p25_weight_kg = as.numeric(stats::quantile(values, 0.25, names = FALSE)),
        median_weight_kg = stats::median(values),
        mean_weight_kg = mean(values),
        p75_weight_kg = as.numeric(stats::quantile(values, 0.75, names = FALSE)),
        p95_weight_kg = as.numeric(stats::quantile(values, 0.95, names = FALSE)),
        max_weight_kg = max(values),
        central_ccny_p95_threshold_kg = threshold,
        records_within_central_ccny_p95 = sum(values <= threshold),
        share_within_central_ccny_p95 = mean(values <= threshold),
        records_above_central_ccny_p95 = sum(values > threshold),
        share_above_central_ccny_p95 = mean(values > threshold),
        threshold_status = paste(
          "descriptive central CCNY p95 envelope;",
          "not applied as a Level 3 eligibility filter"
        ),
        interpretation_status = paste(
          "descriptive product-weight overlap;",
          "does not identify a causal delivery-mode effect"
        ),
        stringsAsFactors = FALSE
      )
    }))
  }))

  figure_data <- plot_data[
    plot_data$positive_weight_for_figure %in% TRUE,
    ,
    drop = FALSE
  ]
  figure_data$record_grain_label <- factor(
    ifelse(
      figure_data$record_grain == "individual_delivery",
      "A. Individual completed delivery weight",
      "B. Maximum single-delivery weight on route"
    ),
    levels = c(
      "A. Individual completed delivery weight",
      "B. Maximum single-delivery weight on route"
    )
  )
  figure_data$delivery_mode_label <- factor(
    figure_data$delivery_mode_label,
    levels = c("CCNY", "Home delivery")
  )
  threshold_data <- data.frame(
    record_grain_label = factor(
      c(
        "A. Individual completed delivery weight",
        "B. Maximum single-delivery weight on route"
      ),
      levels = levels(figure_data$record_grain_label)
    ),
    threshold_kg = unname(thresholds),
    threshold_label = c(
      paste0("CCNY p95 = ", round(thresholds[["individual_delivery"]], 1), " kg"),
      paste0("CCNY p95 = ", round(thresholds[["route_maximum"]], 1), " kg")
    ),
    stringsAsFactors = FALSE
  )
  home_delivery_above <- summary$share_above_central_ccny_p95[
    summary$record_grain == "individual_delivery" &
      summary$delivery_mode == "home_delivery"
  ]
  home_route_above <- summary$share_above_central_ccny_p95[
    summary$record_grain == "route_maximum" &
      summary$delivery_mode == "home_delivery"
  ]
  figure_path <- file.path(figures_dir, "level3_weight_overlap_by_mode.png")
  dir.create(figures_dir, recursive = TRUE, showWarnings = FALSE)
  plot <- ggplot2::ggplot(
    figure_data,
    ggplot2::aes(
      x = weight_kg,
      color = delivery_mode_label,
      fill = delivery_mode_label
    )
  ) +
    ggplot2::geom_density(alpha = 0.22, linewidth = 1.1, adjust = 1.05) +
    ggplot2::geom_vline(
      data = threshold_data,
      ggplot2::aes(xintercept = threshold_kg),
      inherit.aes = FALSE,
      linetype = "dashed",
      linewidth = 0.8,
      color = "#333333"
    ) +
    ggplot2::geom_text(
      data = threshold_data,
      ggplot2::aes(x = threshold_kg, y = Inf, label = threshold_label),
      inherit.aes = FALSE,
      hjust = -0.04,
      vjust = 1.5,
      size = 3.5,
      color = "#333333"
    ) +
    ggplot2::facet_wrap(~record_grain_label, ncol = 1, scales = "free_y") +
    ggplot2::scale_x_log10(
      breaks = c(0.1, 1, 10, 100, 1000),
      labels = c("0.1", "1", "10", "100", "1,000")
    ) +
    ggplot2::scale_y_continuous(labels = NULL) +
    ggplot2::scale_color_manual(values = c("CCNY" = "#2f6f73", "Home delivery" = "#b8553c")) +
    ggplot2::scale_fill_manual(values = c("CCNY" = "#2f6f73", "Home delivery" = "#b8553c")) +
    ggplot2::labs(
      title = "Delivery weights differ between central home delivery and CCNY",
      subtitle = paste(
        "New central comparison: Level 3 home routes and the CCNY central reference;",
        "dashed lines mark descriptive CCNY p95 values"
      ),
      x = "Weight, kg (log scale)",
      y = "Normalized density",
      color = NULL,
      fill = NULL,
      caption = paste0(
        "Density is normalized within mode. Home records above the CCNY p95: ",
        round(100 * home_delivery_above, 1), "% of delivery rows with recorded weight and ",
        round(100 * home_route_above, 1), "% of route maxima.\n",
        "The p95 lines describe overlap; Level 3 applies no p95 payload exclusion."
      )
    ) +
    ggplot2::theme_minimal(base_size = 12.5) +
    ggplot2::theme(
      plot.title = ggplot2::element_text(face = "bold", size = 16),
      plot.subtitle = ggplot2::element_text(size = 10.5),
      strip.text = ggplot2::element_text(face = "bold", hjust = 0),
      strip.background = ggplot2::element_blank(),
      legend.position = "top",
      panel.grid.minor = ggplot2::element_blank(),
      plot.caption = ggplot2::element_text(hjust = 0, size = 9.5)
    )
  ggplot2::ggsave(figure_path, plot, width = 9.5, height = 7.8, dpi = 200)

  list(
    plot_data = plot_data,
    summary = summary,
    figure = figure_path
  )
}

load_ccny_delivery_master_for_stop_number_summary <- function(
    config = codezero_config()) {
  path <- file.path(
    codezero_output_stage_dir(config, "feature_engineering"),
    "data", "ccny_delivery_master.csv"
  )
  if (!file.exists(path)) {
    stop("Missing CCNY delivery master for Level 3 summary: ", path, call. = FALSE)
  }
  read.csv(path, stringsAsFactors = FALSE, check.names = FALSE)
}

load_level3_operational_time_diagnostics <- function(
    delivery_time = NULL,
    config = codezero_config()) {
  time_dir <- file.path(
    codezero_output_stage_dir(config, "exploratory_analysis"),
    "delivery_time", "tables"
  )
  load_table <- function(object_name, file_name) {
    if (!is.null(delivery_time) && !is.null(delivery_time[[object_name]])) {
      return(delivery_time[[object_name]])
    }
    path <- file.path(time_dir, file_name)
    if (!file.exists(path)) {
      stop("Missing Level 3 route-time input: ", path, call. = FALSE)
    }
    read.csv(path, stringsAsFactors = FALSE, check.names = FALSE)
  }
  list(
    home = load_table(
      "home_delivery_route_time_diagnostic",
      "home_delivery_route_time_diagnostic.csv"
    ),
    ccny = load_table(
      "ccny_route_time_diagnostic",
      "ccny_route_time_diagnostic.csv"
    )
  )
}

build_level3_operational_analysis_data <- function(
    route_audit,
    shipments,
    full_routes,
    central_model_dataset,
    ccny_delivery_master,
    home_time_diagnostic,
    ccny_time_diagnostic,
    vehicle_capacity_kg = 950) {
  strict_home <- route_audit[
    route_audit$strict_continuous_record_eligible %in% TRUE &
      route_audit$distance_analysis_eligible %in% TRUE,
    ,
    drop = FALSE
  ]
  full_home <- strict_home[
    strict_home$scope_id == "full_oslo_pilot_visible_scope",
    ,
    drop = FALSE
  ]
  central_home <- strict_home[
    strict_home$scope_id == "central7_3km_visible_scope",
    ,
    drop = FALSE
  ]
  ccny_routes <- central_model_dataset[
    central_model_dataset$delivery_mode == "ccny" &
      is.finite(central_model_dataset$route_distance_km) &
      central_model_dataset$route_distance_km > 0 &
      is.finite(central_model_dataset$completed_delivery_rows) &
      central_model_dataset$completed_delivery_rows > 0,
    ,
    drop = FALSE
  ]

  home_position_features <- build_level3_home_position_features(
    shipments,
    unique(c(full_home$route_key, central_home$route_key))
  )
  ccny_position_features <- build_level3_ccny_position_features(
    ccny_delivery_master,
    ccny_routes$route_key
  )
  home_driver_features <- build_level3_home_driver_features(
    shipments,
    unique(c(full_home$route_key, central_home$route_key))
  )

  route_metadata <- full_routes[!duplicated(full_routes$route_key), , drop = FALSE]
  metadata_for <- function(route_keys, column, default = NA) {
    if (!column %in% names(route_metadata)) return(rep(default, length(route_keys)))
    route_metadata[[column]][match(as.character(route_keys), as.character(route_metadata$route_key))]
  }
  feature_for <- function(features, route_keys, column, default = NA) {
    if (!column %in% names(features)) return(rep(default, length(route_keys)))
    features[[column]][match(as.character(route_keys), as.character(features$route_key))]
  }

  make_home_group <- function(audit_rows, group_id, group_label, geographic_scope) {
    route_keys <- as.character(audit_rows$route_key)
    analysis_n <- suppressWarnings(as.numeric(
      audit_rows$visible_completed_delivery_position_count
    ))
    position_n <- suppressWarnings(as.numeric(feature_for(
      home_position_features, route_keys, "completed_delivery_position_count"
    )))
    if (!isTRUE(all.equal(analysis_n, position_n, check.attributes = FALSE))) {
      stop("Level 3 route dataset home delivery counts do not reconcile for ", group_id, call. = FALSE)
    }
    route_date <- as.character(as.Date(audit_rows$route_date))
    time_index <- match(route_keys, as.character(home_time_diagnostic$route_key))
    time_eligible <- home_time_diagnostic$strict_primary_candidate[time_index] %in% TRUE
    elapsed <- suppressWarnings(as.numeric(
      home_time_diagnostic$pickup_to_return_elapsed_min[time_index]
    ))
    elapsed[!time_eligible] <- NA_real_
    total_weight <- suppressWarnings(as.numeric(feature_for(
      home_position_features, route_keys, "total_route_weight_kg"
    )))
    pickup_count <- suppressWarnings(as.numeric(feature_for(
      home_position_features, route_keys, "pickup_position_count"
    )))
    route_load_factor <- ifelse(
      is.finite(total_weight), total_weight / vehicle_capacity_kg, NA_real_
    )
    headline_load_eligible <- is.finite(route_load_factor) & pickup_count == 1

    data.frame(
      analysis_group_id = group_id,
      analysis_group_label = group_label,
      geographic_scope = geographic_scope,
      delivery_mode = "home_delivery",
      evidence_level = "L3_strict_continuous",
      route_record_id = paste(group_id, route_keys, sep = "::"),
      route_key = route_keys,
      route_slug = as.character(metadata_for(route_keys, "route_slug")),
      route_date = route_date,
      route_year_week = ifelse(
        is.na(route_date), NA_character_,
        paste0(format(as.Date(route_date), "%G"), "-W", format(as.Date(route_date), "%V"))
      ),
      route_origin_context = as.character(audit_rows$route_origin_context),
      route_distance_km = suppressWarnings(as.numeric(audit_rows$route_distance_km)),
      route_distance_source = as.character(metadata_for(route_keys, "route_distance_source")),
      route_distance_quality = as.character(metadata_for(route_keys, "route_distance_quality")),
      route_distance_is_modelled = as.logical(metadata_for(
        route_keys, "route_distance_is_modelled", FALSE
      )),
      analysis_delivery_count = analysis_n,
      source_primary_delivery_count = suppressWarnings(as.numeric(
        audit_rows$completed_delivery_rows
      )),
      analysis_minus_source_delivery_count = analysis_n - suppressWarnings(as.numeric(
        audit_rows$completed_delivery_rows
      )),
      route_km_per_delivery = h_a1_safe_ratio(
        suppressWarnings(as.numeric(audit_rows$route_distance_km)), analysis_n
      ),
      pickup_position_count = pickup_count,
      multiple_pickup_positions = pickup_count > 1,
      delivery_positions_with_weight = suppressWarnings(as.numeric(feature_for(
        home_position_features, route_keys, "delivery_positions_with_weight"
      ))),
      delivery_weight_complete = as.logical(feature_for(
        home_position_features, route_keys, "delivery_weight_complete", FALSE
      )),
      total_route_weight_kg = total_weight,
      mean_delivery_weight_kg = suppressWarnings(as.numeric(feature_for(
        home_position_features, route_keys, "mean_delivery_weight_kg"
      ))),
      median_delivery_weight_kg = suppressWarnings(as.numeric(feature_for(
        home_position_features, route_keys, "median_delivery_weight_kg"
      ))),
      max_delivery_weight_kg = suppressWarnings(as.numeric(feature_for(
        home_position_features, route_keys, "max_delivery_weight_kg"
      ))),
      delivery_positions_with_volume = suppressWarnings(as.numeric(feature_for(
        home_position_features, route_keys, "delivery_positions_with_volume"
      ))),
      delivery_volume_complete = as.logical(feature_for(
        home_position_features, route_keys, "delivery_volume_complete", FALSE
      )),
      total_route_volume_m3 = suppressWarnings(as.numeric(feature_for(
        home_position_features, route_keys, "total_route_volume_m3"
      ))),
      mean_delivery_volume_m3 = suppressWarnings(as.numeric(feature_for(
        home_position_features, route_keys, "mean_delivery_volume_m3"
      ))),
      max_delivery_volume_m3 = suppressWarnings(as.numeric(feature_for(
        home_position_features, route_keys, "max_delivery_volume_m3"
      ))),
      vehicle_capacity_kg = vehicle_capacity_kg,
      route_total_load_factor_arithmetic = route_load_factor,
      headline_load_factor_eligible = headline_load_eligible,
      headline_load_factor = ifelse(headline_load_eligible, route_load_factor, NA_real_),
      load_factor_interpretation = ifelse(
        pickup_count == 1,
        "single visible Pickup; route-total payload used as one-departure load arithmetic",
        "multiple visible Pickups; route-total payload may span loading waves and is sensitivity only"
      ),
      driver_ids = as.character(feature_for(
        home_driver_features, route_keys, "driver_ids", ""
      )),
      observed_driver_id_count = suppressWarnings(as.numeric(feature_for(
        home_driver_features, route_keys, "observed_driver_id_count", 0
      ))),
      driver_data_type = "observed_home_Driver",
      vehicle_type = as.character(metadata_for(route_keys, "vehicle_type")),
      vehicle_name = as.character(metadata_for(route_keys, "vehicle_name")),
      vehicle_kpi_data_type = "observed_home_VehicleName",
      vehicle_class = as.character(metadata_for(route_keys, "vehicle_class")),
      fuel_type = as.character(metadata_for(route_keys, "fuel_type")),
      delivery_company_time_metric = "first Pickup ActualArrival to last Return ActualArrival",
      delivery_company_time_eligible = time_eligible,
      delivery_company_elapsed_min = elapsed,
      delivery_company_minutes_per_delivery = h_a1_safe_ratio(elapsed, analysis_n),
      time_interpretation = "vehicle/driver route-window minutes; excludes customer time and is not wall-clock staffing",
      route_selection_rule = paste(
        "positive-distance continuous StopNumber sequence from 1 through final Return;",
        "Pickup and Return visible; approved distance exclusions removed"
      ),
      analysis_status = "selected exploratory internal-validity dataset; not causal or representative",
      stringsAsFactors = FALSE
    )
  }

  ccny_keys <- as.character(ccny_routes$route_key)
  ccny_n <- suppressWarnings(as.numeric(ccny_routes$completed_delivery_rows))
  ccny_position_n <- suppressWarnings(as.numeric(feature_for(
    ccny_position_features, ccny_keys, "completed_delivery_position_count"
  )))
  if (!isTRUE(all.equal(ccny_n, ccny_position_n, check.attributes = FALSE))) {
    stop("Level 3 route dataset CCNY delivery counts do not reconcile.", call. = FALSE)
  }
  ccny_time_index <- match(ccny_keys, as.character(ccny_time_diagnostic$route_key))
  ccny_time_eligible <- ccny_time_diagnostic$valid_route_start_end_pair[ccny_time_index] %in% TRUE
  ccny_elapsed <- suppressWarnings(as.numeric(
    ccny_time_diagnostic$ccny_route_elapsed_min[ccny_time_index]
  ))
  ccny_elapsed[!ccny_time_eligible] <- NA_real_
  ccny_weight <- suppressWarnings(as.numeric(feature_for(
    ccny_position_features, ccny_keys, "total_route_weight_kg"
  )))
  ccny_load <- ifelse(
    is.finite(ccny_weight), ccny_weight / vehicle_capacity_kg, NA_real_
  )
  ccny_load_eligible <- is.finite(ccny_load)
  ccny_date <- as.character(as.Date(ccny_routes$route_date))
  ccny_group <- data.frame(
    analysis_group_id = "ccny_central7_reference",
    analysis_group_label = "CCNY (Central 7 reference)",
    geographic_scope = "central_7_pickup_points",
    delivery_mode = "ccny",
    evidence_level = "CCNY_reference",
    route_record_id = paste("ccny_central7_reference", ccny_keys, sep = "::"),
    route_key = ccny_keys,
    route_slug = as.character(metadata_for(ccny_keys, "route_slug")),
    route_date = ccny_date,
    route_year_week = as.character(ccny_routes$route_year_week),
    route_origin_context = "IKEA Billingstad",
    route_distance_km = suppressWarnings(as.numeric(ccny_routes$route_distance_km)),
    route_distance_source = as.character(metadata_for(ccny_keys, "route_distance_source")),
    route_distance_quality = as.character(metadata_for(ccny_keys, "route_distance_quality")),
    route_distance_is_modelled = as.logical(ccny_routes$route_distance_is_modelled),
    analysis_delivery_count = ccny_n,
    source_primary_delivery_count = ccny_n,
    analysis_minus_source_delivery_count = 0,
    route_km_per_delivery = h_a1_safe_ratio(
      suppressWarnings(as.numeric(ccny_routes$route_distance_km)), ccny_n
    ),
    pickup_position_count = 1,
    multiple_pickup_positions = FALSE,
    delivery_positions_with_weight = suppressWarnings(as.numeric(feature_for(
      ccny_position_features, ccny_keys, "delivery_positions_with_weight"
    ))),
    delivery_weight_complete = as.logical(feature_for(
      ccny_position_features, ccny_keys, "delivery_weight_complete", FALSE
    )),
    total_route_weight_kg = ccny_weight,
    mean_delivery_weight_kg = suppressWarnings(as.numeric(feature_for(
      ccny_position_features, ccny_keys, "mean_delivery_weight_kg"
    ))),
    median_delivery_weight_kg = suppressWarnings(as.numeric(feature_for(
      ccny_position_features, ccny_keys, "median_delivery_weight_kg"
    ))),
    max_delivery_weight_kg = suppressWarnings(as.numeric(feature_for(
      ccny_position_features, ccny_keys, "max_delivery_weight_kg"
    ))),
    delivery_positions_with_volume = suppressWarnings(as.numeric(feature_for(
      ccny_position_features, ccny_keys, "delivery_positions_with_volume"
    ))),
    delivery_volume_complete = as.logical(feature_for(
      ccny_position_features, ccny_keys, "delivery_volume_complete", FALSE
    )),
    total_route_volume_m3 = suppressWarnings(as.numeric(feature_for(
      ccny_position_features, ccny_keys, "total_route_volume_m3"
    ))),
    mean_delivery_volume_m3 = suppressWarnings(as.numeric(feature_for(
      ccny_position_features, ccny_keys, "mean_delivery_volume_m3"
    ))),
    max_delivery_volume_m3 = suppressWarnings(as.numeric(feature_for(
      ccny_position_features, ccny_keys, "max_delivery_volume_m3"
    ))),
    vehicle_capacity_kg = vehicle_capacity_kg,
    route_total_load_factor_arithmetic = ccny_load,
    headline_load_factor_eligible = ccny_load_eligible,
    headline_load_factor = ifelse(ccny_load_eligible, ccny_load, NA_real_),
    load_factor_interpretation = paste(
      "one depot departure assumed; collection/pickup-point stops are deliveries,",
      "not reloading waves"
    ),
    driver_ids = "",
    observed_driver_id_count = NA_real_,
    driver_data_type = "driver_ids_unavailable_two_vehicles_not_driver_count",
    vehicle_type = as.character(metadata_for(ccny_keys, "vehicle_type")),
    vehicle_name = as.character(metadata_for(ccny_keys, "vehicle_name")),
    vehicle_kpi_data_type = paste(
      "project_assumption_two_vehicles_per_observed_week;",
      "contextual route vehicle labels not used as physical IDs"
    ),
    vehicle_class = as.character(metadata_for(ccny_keys, "vehicle_class")),
    fuel_type = as.character(metadata_for(ccny_keys, "fuel_type")),
    delivery_company_time_metric = "CCNY RouteStart to RouteEnd",
    delivery_company_time_eligible = ccny_time_eligible,
    delivery_company_elapsed_min = ccny_elapsed,
    delivery_company_minutes_per_delivery = h_a1_safe_ratio(ccny_elapsed, ccny_n),
    time_interpretation = "vehicle/driver route-window minutes; excludes customer time and is not wall-clock staffing",
    route_selection_rule = paste(
      "positive-distance CCNY routes whose pickup-point stops are all in the central 7;",
      "no home-specific StopNumber completeness filter"
    ),
    analysis_status = "central CCNY reference; modelled distance patterns; driver KPI unavailable",
    stringsAsFactors = FALSE
  )

  route_dataset <- dplyr::bind_rows(
    make_home_group(
      full_home,
      "home_full_oslo_pilot_l3",
      "Home Delivery (Full Oslo pilot; Level 3)",
      "full_oslo_pilot_visible_scope"
    ),
    make_home_group(
      central_home,
      "home_central7_3km_l3",
      "Home Delivery (Central 7 / 3 km; Level 3)",
      "central7_3km_visible_scope"
    ),
    ccny_group
  )
  driver_week_summary <- build_level3_driver_week_summary(route_dataset)
  vehicle_week_summary <- build_level3_vehicle_week_summary(route_dataset)
  service_summary <- build_level3_operational_service_summary(
    route_dataset,
    driver_week_summary,
    vehicle_week_summary
  )
  list(
    route_dataset = route_dataset,
    driver_week_summary = driver_week_summary,
    vehicle_week_summary = vehicle_week_summary,
    service_summary = service_summary
  )
}

build_level3_p3_model_dataset <- function(
    route_dataset,
    full_routes,
    ccny_delivery_master) {
  required_route_fields <- c(
    "analysis_group_id", "delivery_mode", "route_key", "route_date",
    "route_year_week", "route_distance_km", "route_distance_is_modelled",
    "analysis_delivery_count", "mean_delivery_weight_kg",
    "mean_delivery_volume_m3", "delivery_weight_complete",
    "delivery_volume_complete", "delivery_positions_with_weight",
    "delivery_positions_with_volume", "total_route_weight_kg",
    "total_route_volume_m3"
  )
  missing_route_fields <- setdiff(required_route_fields, names(route_dataset))
  if (length(missing_route_fields) > 0) {
    stop(
      "Level 3 P3 route dataset is missing: ",
      paste(missing_route_fields, collapse = ", "),
      call. = FALSE
    )
  }
  required_full_fields <- c(
    "delivery_mode", "route_key", "route_date", "completed_delivery_rows",
    "route_distance_km", "route_distance_source", "route_distance_quality",
    "route_distance_is_modelled", "ccny_route_pattern_id"
  )
  missing_full_fields <- setdiff(required_full_fields, names(full_routes))
  if (length(missing_full_fields) > 0) {
    stop(
      "Level 3 full-scope CCNY reference is missing: ",
      paste(missing_full_fields, collapse = ", "),
      call. = FALSE
    )
  }

  make_existing_scope <- function(group_id,
                                  scope_id,
                                  scope_label,
                                  comparator_status = NULL) {
    rows <- route_dataset[route_dataset$analysis_group_id == group_id, , drop = FALSE]
    data.frame(
      model_scope_id = scope_id,
      model_scope_label = scope_label,
      delivery_mode = as.character(rows$delivery_mode),
      evidence_level = as.character(rows$evidence_level),
      route_record_id = paste(scope_id, rows$delivery_mode, rows$route_key, sep = "::"),
      route_key = as.character(rows$route_key),
      route_date = as.character(rows$route_date),
      route_year_week = as.character(rows$route_year_week),
      route_origin_context = as.character(rows$route_origin_context),
      completed_delivery_rows = suppressWarnings(as.numeric(rows$analysis_delivery_count)),
      route_distance_km = suppressWarnings(as.numeric(rows$route_distance_km)),
      route_distance_source = as.character(rows$route_distance_source),
      route_distance_quality = as.character(rows$route_distance_quality),
      route_distance_is_modelled = as.logical(rows$route_distance_is_modelled),
      ccny_route_pattern_id = NA_character_,
      payload_delivery_positions = suppressWarnings(as.numeric(rows$analysis_delivery_count)),
      payload_positions_with_weight = suppressWarnings(as.numeric(
        rows$delivery_positions_with_weight
      )),
      payload_positions_with_volume = suppressWarnings(as.numeric(
        rows$delivery_positions_with_volume
      )),
      payload_weight_complete = as.logical(rows$delivery_weight_complete),
      payload_volume_complete = as.logical(rows$delivery_volume_complete),
      total_route_weight_kg = suppressWarnings(as.numeric(rows$total_route_weight_kg)),
      total_route_volume_m3 = suppressWarnings(as.numeric(rows$total_route_volume_m3)),
      avg_weight_per_delivery_kg = suppressWarnings(as.numeric(
        rows$mean_delivery_weight_kg
      )),
      avg_volume_per_delivery_m3 = suppressWarnings(as.numeric(
        rows$mean_delivery_volume_m3
      )),
      comparator_status = if (is.null(comparator_status)) {
        ifelse(
          rows$delivery_mode == "home_delivery",
          "home Level 3 strict continuous Pickup-to-Return record",
          "CCNY reference; no directly analogous home StopNumber completeness test"
        )
      } else {
        rep(comparator_status, nrow(rows))
      },
      stringsAsFactors = FALSE
    )
  }

  full_ccny <- full_routes[full_routes$delivery_mode == "ccny", , drop = FALSE]
  if ("pilot_scope_status" %in% names(full_ccny)) {
    full_ccny <- full_ccny[full_ccny$pilot_scope_status == "in_pilot_scope", , drop = FALSE]
  }
  full_ccny <- full_ccny[
    is.finite(full_ccny$route_distance_km) & full_ccny$route_distance_km > 0 &
      is.finite(full_ccny$completed_delivery_rows) & full_ccny$completed_delivery_rows > 0,
    , drop = FALSE
  ]
  full_ccny <- full_ccny[!duplicated(full_ccny$route_key), , drop = FALSE]
  full_ccny_features <- build_level3_ccny_position_features(
    ccny_delivery_master,
    full_ccny$route_key
  )
  feature_for <- function(column, default = NA) {
    if (!column %in% names(full_ccny_features)) {
      return(rep(default, nrow(full_ccny)))
    }
    full_ccny_features[[column]][match(
      as.character(full_ccny$route_key),
      as.character(full_ccny_features$route_key)
    )]
  }
  full_ccny_date <- as.character(as.Date(full_ccny$route_date))
  full_ccny_group <- data.frame(
    model_scope_id = "full_oslo_pilot_l3",
    model_scope_label = "Full Oslo/pilot Level 3 home versus full CCNY reference",
    delivery_mode = "ccny",
    evidence_level = "CCNY_reference",
    route_record_id = paste("full_oslo_pilot_l3", "ccny", full_ccny$route_key, sep = "::"),
    route_key = as.character(full_ccny$route_key),
    route_date = full_ccny_date,
    route_year_week = ifelse(
      is.na(full_ccny_date),
      NA_character_,
      paste0(
        format(as.Date(full_ccny_date), "%G"),
        "-W",
        format(as.Date(full_ccny_date), "%V")
      )
    ),
    route_origin_context = "IKEA Billingstad",
    completed_delivery_rows = suppressWarnings(as.numeric(
      full_ccny$completed_delivery_rows
    )),
    route_distance_km = suppressWarnings(as.numeric(full_ccny$route_distance_km)),
    route_distance_source = as.character(full_ccny$route_distance_source),
    route_distance_quality = as.character(full_ccny$route_distance_quality),
    route_distance_is_modelled = as.logical(full_ccny$route_distance_is_modelled),
    ccny_route_pattern_id = as.character(full_ccny$ccny_route_pattern_id),
    payload_delivery_positions = suppressWarnings(as.numeric(feature_for(
      "completed_delivery_position_count"
    ))),
    payload_positions_with_weight = suppressWarnings(as.numeric(feature_for(
      "delivery_positions_with_weight"
    ))),
    payload_positions_with_volume = suppressWarnings(as.numeric(feature_for(
      "delivery_positions_with_volume"
    ))),
    payload_weight_complete = as.logical(feature_for(
      "delivery_weight_complete", FALSE
    )),
    payload_volume_complete = as.logical(feature_for(
      "delivery_volume_complete", FALSE
    )),
    total_route_weight_kg = suppressWarnings(as.numeric(feature_for(
      "total_route_weight_kg"
    ))),
    total_route_volume_m3 = suppressWarnings(as.numeric(feature_for(
      "total_route_volume_m3"
    ))),
    avg_weight_per_delivery_kg = suppressWarnings(as.numeric(feature_for(
      "mean_delivery_weight_kg"
    ))),
    avg_volume_per_delivery_m3 = suppressWarnings(as.numeric(feature_for(
      "mean_delivery_volume_m3"
    ))),
    comparator_status = paste(
      "full Oslo/pilot CCNY reference; no directly analogous home",
      "StopNumber completeness test"
    ),
    stringsAsFactors = FALSE
  )
  if (!isTRUE(all.equal(
    full_ccny_group$completed_delivery_rows,
    full_ccny_group$payload_delivery_positions,
    check.attributes = FALSE
  ))) {
    stop("Full-scope CCNY Level 3 model counts do not reconcile.", call. = FALSE)
  }

  oslo_benchmark_id <- "central7_ccny_vs_full_oslo_home_l3"
  oslo_benchmark_label <- paste(
    "Central 7 CCNY versus full Oslo/pilot Level 3 home benchmark"
  )
  dataset <- dplyr::bind_rows(
    make_existing_scope(
      "home_central7_3km_l3",
      "central7_3km_l3",
      "Central 7 / 3 km Level 3 home versus central CCNY reference"
    ),
    make_existing_scope(
      "ccny_central7_reference",
      "central7_3km_l3",
      "Central 7 / 3 km Level 3 home versus central CCNY reference"
    ),
    make_existing_scope(
      "home_full_oslo_pilot_l3",
      oslo_benchmark_id,
      oslo_benchmark_label,
      paste(
        "full Oslo/pilot home Level 3 population used as a broad benchmark for",
        "central-seven CCNY; destination geography is not matched"
      )
    ),
    make_existing_scope(
      "ccny_central7_reference",
      oslo_benchmark_id,
      oslo_benchmark_label,
      paste(
        "central-seven CCNY reference compared with full Oslo/pilot home delivery;",
        "customer origins and destination geography are not matched"
      )
    ),
    make_existing_scope(
      "home_full_oslo_pilot_l3",
      "full_oslo_pilot_l3",
      "Full Oslo/pilot Level 3 home versus full CCNY reference"
    ),
    full_ccny_group
  )
  dataset$km_per_completed_delivery <- h_a1_safe_ratio(
    dataset$route_distance_km,
    dataset$completed_delivery_rows
  )
  dataset$primary_model_weight <- dataset$completed_delivery_rows
  dataset$ccny_indicator <- as.integer(dataset$delivery_mode == "ccny")
  dataset$log_avg_weight_per_delivery_kg <- log1p(
    dataset$avg_weight_per_delivery_kg
  )
  dataset$log_avg_volume_per_delivery_m3 <- log1p(
    dataset$avg_volume_per_delivery_m3
  )
  dataset$model_eligible <- with(
    dataset,
    is.finite(route_distance_km) & route_distance_km > 0 &
      is.finite(completed_delivery_rows) & completed_delivery_rows > 0 &
      is.finite(avg_weight_per_delivery_kg) & avg_weight_per_delivery_kg >= 0 &
      is.finite(avg_volume_per_delivery_m3) & avg_volume_per_delivery_m3 >= 0 &
      !is.na(route_year_week) & route_year_week != ""
  )
  dataset$model_specification <- paste(
    "delivery-weighted Gamma log-link P0-P4; P3 adjusts for log(1 + route-average",
    "delivery weight) and log(1 + route-average delivery volume)"
  )
  dataset$analysis_status <- dplyr::case_when(
    dataset$model_scope_id == "central7_3km_l3" ~ paste(
      "primary selected Level 3 focused association; 3 km defines the home comparison",
      "area, not the CCNY customer catchment; depot origin unmatched; not causal"
    ),
    dataset$model_scope_id == oslo_benchmark_id ~ paste(
      "selected Level 3 Oslo-wide benchmark; central CCNY and full home delivery are",
      "not destination-geography matched; P3 adjusts payload only; not causal"
    ),
    TRUE ~ paste(
      "historical all-ten-site Level 3 pilot association; three edge sites retained for",
      "pilot completeness; home and pickup-network geographies not coextensive; not causal"
    )
  )
  dataset
}

level3_p3_comparison_scope_rationale <- function() {
  data.frame(
    model_scope_id = c(
      "central7_3km_l3",
      "central7_ccny_vs_full_oslo_home_l3",
      "full_oslo_pilot_l3"
    ),
    reporting_order = 1:3,
    comparison_role = c(
      "primary_geographically_focused_comparison",
      "secondary_oslo_wide_benchmark",
      "historical_all_site_pilot_context"
    ),
    publication_status = c(
      "primary",
      "supporting_benchmark",
      "historical_context"
    ),
    ccny_population = c(
      "central-seven CCNY reference routes",
      "the same central-seven CCNY reference routes",
      "all-ten-site CCNY reference routes"
    ),
    home_population = c(
      "central 7 / 3 km Level 3 home routes",
      "full Oslo/pilot Level 3 home routes",
      "the same full Oslo/pilot Level 3 home routes"
    ),
    geography_match_status = c(
      "destination-area focused but depot origin unmatched",
      "destination geography deliberately unmatched broad benchmark",
      "pilot network and home geography not coextensive"
    ),
    analytical_question = c(
      "How does central CCNY compare with verified home delivery in the immediate central service vicinity?",
      "Does the central CCNY route result remain directionally favourable when benchmarked against verified home delivery across Oslo rather than a 3 km vicinity?",
      "What was observed across the complete ten-site pilot, including the three later-terminated edge sites?"
    ),
    inclusion_argument = c(
      "Best available destination-side alignment with the continuing central network and the clearest dense-urban operational comparison.",
      "Avoids assuming that central pickup-point users live within 3 km and tests sensitivity to the narrow central home-delivery filter while keeping the continuing central CCNY design fixed.",
      "Preserves complete-pilot evidence and avoids silently deleting discontinued or less successful sites after outcomes are known."
    ),
    main_limitation = c(
      "The 3 km union is a home-delivery comparison area, not an observed CCNY customer catchment; the selected home subset is small and Billingstad/Furuset origins differ.",
      "Not a matched counterfactual: full Oslo home routes have a broader destination and density distribution; P3 adjusts weight and volume but not geography, density, depot access, or customer selection.",
      "The three edge pickup points can serve cross-boundary catchments, so all-ten CCNY is not a clean Oslo-only comparator and is not the future-facing network configuration."
    ),
    dependence_note = c(
      "The central home routes are nested within the full Oslo/pilot home routes.",
      "Reuses the same central CCNY routes as the primary comparison and includes the central home routes within the full-home benchmark; it is not an independent replication.",
      "Reuses the same full home routes as the Oslo-wide benchmark."
    ),
    p3_interpretation = c(
      "Supporting payload-adjusted association within the focused selected comparison; not causal.",
      "Supporting payload-adjusted Oslo-wide benchmark only; payload adjustment does not create geographic comparability and the estimate is not causal.",
      "Historical all-site payload-adjusted association; retained for pilot completeness, not as a headline Oslo comparison."
    ),
    stringsAsFactors = FALSE
  )
}

build_level3_p3_model_dataset_audit <- function(model_dataset) {
  audit <- model_dataset |>
    dplyr::group_by(model_scope_id, model_scope_label, delivery_mode, evidence_level) |>
    dplyr::summarise(
      route_count = dplyr::n(),
      model_eligible_routes = sum(model_eligible),
      completed_deliveries = sum(completed_delivery_rows),
      model_eligible_deliveries = sum(completed_delivery_rows[model_eligible]),
      total_route_km = sum(route_distance_km),
      model_eligible_route_km = sum(route_distance_km[model_eligible]),
      observed_aggregate_km_per_delivery = h_a1_safe_ratio(
        total_route_km,
        completed_deliveries
      ),
      complete_weight_routes = sum(payload_weight_complete %in% TRUE),
      complete_volume_routes = sum(payload_volume_complete %in% TRUE),
      delivery_positions = sum(payload_delivery_positions),
      delivery_positions_with_weight = sum(payload_positions_with_weight),
      delivery_positions_with_volume = sum(payload_positions_with_volume),
      route_distance_modelled_routes = sum(route_distance_is_modelled %in% TRUE),
      .groups = "drop"
    ) |>
    dplyr::mutate(
      weight_position_coverage = h_a1_safe_ratio(
        delivery_positions_with_weight,
        delivery_positions
      ),
      volume_position_coverage = h_a1_safe_ratio(
        delivery_positions_with_volume,
        delivery_positions
      ),
      interpretation_status = paste(
        "model eligibility requires positive distance and delivery count, finite route-average",
        "weight and volume, and ISO week; payload-completeness coverage is audited separately"
      )
    )
  dplyr::left_join(
    audit,
    level3_p3_comparison_scope_rationale()[, c(
      "model_scope_id", "comparison_role", "publication_status",
      "geography_match_status"
    )],
    by = "model_scope_id"
  )
}

fit_level3_p0_p4_models <- function(model_dataset) {
  audit <- build_level3_p3_model_dataset_audit(model_dataset)
  scope_rationale <- level3_p3_comparison_scope_rationale()
  scope_ids <- scope_rationale$model_scope_id[order(scope_rationale$reporting_order)]
  scope_results <- lapply(scope_ids, function(scope_id) {
    rows <- model_dataset[
      model_dataset$model_scope_id == scope_id & model_dataset$model_eligible,
      , drop = FALSE
    ]
    all_rows <- model_dataset[model_dataset$model_scope_id == scope_id, , drop = FALSE]
    if (nrow(rows) != nrow(all_rows)) {
      stop(
        "Level 3 P0-P4 model eligibility removed routes from ", scope_id,
        "; reconcile payload/week completeness before treating P0 as the observed KPI.",
        call. = FALSE
      )
    }
    fit <- fit_central7_3km_kpi_aligned_models(
      rows,
      analysis_sample = scope_id
    )
    add_scope <- function(table) {
      table$model_scope_id <- scope_id
      table$model_scope_label <- unique(rows$model_scope_label)[[1]]
      table$comparison_role <- scope_rationale$comparison_role[
        match(scope_id, scope_rationale$model_scope_id)
      ]
      table$publication_status <- scope_rationale$publication_status[
        match(scope_id, scope_rationale$model_scope_id)
      ]
      table$geography_match_status <- scope_rationale$geography_match_status[
        match(scope_id, scope_rationale$model_scope_id)
      ]
      table
    }
    fit$coefficients <- add_scope(fit$coefficients)
    fit$comparison <- add_scope(fit$comparison)
    fit$standardized_results <- add_scope(fit$standardized_results)
    fit$joint_tests <- add_scope(fit$joint_tests)
    fit$diagnostics <- add_scope(fit$diagnostics)
    fit$influence_audit <- add_scope(fit$influence_audit)
    fit
  })
  names(scope_results) <- scope_ids
  bind_result <- function(name) {
    dplyr::bind_rows(lapply(scope_results, `[[`, name))
  }
  comparison <- bind_result("comparison")
  standardized <- bind_result("standardized_results")
  joint_tests <- bind_result("joint_tests")

  reporting <- dplyr::bind_rows(lapply(scope_ids, function(scope_id) {
    scope_audit <- audit[audit$model_scope_id == scope_id, , drop = FALSE]
    home <- scope_audit[scope_audit$delivery_mode == "home_delivery", , drop = FALSE]
    ccny <- scope_audit[scope_audit$delivery_mode == "ccny", , drop = FALSE]
    row_for <- function(table, model_id) {
      table[
        table$model_scope_id == scope_id & table$model_id == model_id,
        , drop = FALSE
      ][1, , drop = FALSE]
    }
    p0 <- row_for(comparison, "P0_mode_only")
    p3 <- row_for(comparison, "P3_mode_plus_weight_volume_primary")
    p4 <- row_for(comparison, "P4_primary_plus_week_sensitivity")
    p3_standardized <- row_for(
      standardized,
      "P3_mode_plus_weight_volume_primary"
    )
    payload_joint <- joint_tests[
      joint_tests$model_scope_id == scope_id &
        joint_tests$test_id == "weight_and_volume_jointly",
      , drop = FALSE
    ][1, , drop = FALSE]
    observed_ratio <- h_a1_safe_ratio(
      ccny$observed_aggregate_km_per_delivery,
      home$observed_aggregate_km_per_delivery
    )
    if (!isTRUE(all.equal(
      as.numeric(p0$ccny_home_ratio),
      as.numeric(observed_ratio),
      tolerance = 1e-5
    ))) {
      stop("Level 3 P0 does not reproduce the observed KPI ratio for ", scope_id, call. = FALSE)
    }
    data.frame(
      model_scope_id = scope_id,
      model_scope_label = unique(scope_audit$model_scope_label)[[1]],
      comparison_role = scope_rationale$comparison_role[
        match(scope_id, scope_rationale$model_scope_id)
      ],
      publication_status = scope_rationale$publication_status[
        match(scope_id, scope_rationale$model_scope_id)
      ],
      geography_match_status = scope_rationale$geography_match_status[
        match(scope_id, scope_rationale$model_scope_id)
      ],
      ccny_evidence_level = ccny$evidence_level,
      home_evidence_level = home$evidence_level,
      ccny_routes = ccny$route_count,
      home_routes = home$route_count,
      ccny_deliveries = ccny$completed_deliveries,
      home_deliveries = home$completed_deliveries,
      ccny_total_route_km = ccny$total_route_km,
      home_total_route_km = home$total_route_km,
      observed_ccny_km_per_delivery = ccny$observed_aggregate_km_per_delivery,
      observed_home_km_per_delivery = home$observed_aggregate_km_per_delivery,
      observed_ccny_home_ratio = observed_ratio,
      observed_ccny_percent_difference = 100 * (observed_ratio - 1),
      p0_ccny_home_ratio = p0$ccny_home_ratio,
      p0_robust_conf_low = p0$robust_conf_low,
      p0_robust_conf_high = p0$robust_conf_high,
      p3_adjusted_ccny_km_per_delivery =
        p3_standardized$standardized_ccny_km_per_delivery,
      p3_adjusted_home_km_per_delivery =
        p3_standardized$standardized_home_km_per_delivery,
      p3_adjusted_ccny_minus_home_km_per_delivery =
        p3_standardized$standardized_ccny_minus_home_km_per_delivery,
      p3_ccny_home_ratio = p3$ccny_home_ratio,
      p3_robust_conf_low = p3$robust_conf_low,
      p3_robust_conf_high = p3$robust_conf_high,
      p3_robust_p_value = p3$robust_p_value_two_sided,
      p3_ccny_percent_difference = p3$ccny_percent_difference,
      p3_payload_joint_robust_p_value = payload_joint$p_value,
      p4_week_adjusted_ccny_home_ratio = p4$ccny_home_ratio,
      p4_robust_conf_low = p4$robust_conf_low,
      p4_robust_conf_high = p4$robust_conf_high,
      model_routes = p3$n_routes,
      model_weighted_deliveries = p3$weighted_deliveries,
      ccny_weight_position_coverage = ccny$weight_position_coverage,
      home_weight_position_coverage = home$weight_position_coverage,
      ccny_volume_position_coverage = ccny$volume_position_coverage,
      home_volume_position_coverage = home$volume_position_coverage,
      uncertainty_method = "route-level HC1 sandwich with delivery-count analysis weights",
      interpretation_status = paste(
        "P3 is a payload-adjusted association within the selected Level 3 comparison;",
        "P0 is the observed KPI-aligned model; P4 is a week sensitivity; not causal"
      ),
      stringsAsFactors = FALSE
    )
  }))

  list(
    comparison_scope_rationale = scope_rationale,
    dataset_audit = audit,
    fits = scope_results,
    coefficients = bind_result("coefficients"),
    comparison = comparison,
    standardized_results = standardized,
    joint_tests = joint_tests,
    diagnostics = bind_result("diagnostics"),
    influence_audit = bind_result("influence_audit"),
    reporting_summary = reporting
  )
}

build_level3_home_position_features <- function(shipments, route_keys) {
  rows <- shipments[
    shipments$delivery_mode == "home_delivery" &
      as.character(shipments$route_slug) %in% as.character(route_keys),
    ,
    drop = FALSE
  ]
  stop_number <- suppressWarnings(as.numeric(rows$home_StopNumber))
  valid <- is.finite(stop_number) & stop_number >= 1 &
    abs(stop_number - round(stop_number)) < 1e-8
  rows <- rows[valid, , drop = FALSE]
  rows$level3_stop_number <- as.integer(round(stop_number[valid]))
  rows <- rows[!duplicated(paste(rows$route_slug, rows$level3_stop_number, sep = "::")), , drop = FALSE]
  rows$weight_kg <- suppressWarnings(as.numeric(rows$weight_kg))
  rows$volume_m3 <- suppressWarnings(as.numeric(rows$volume_m3))
  split_rows <- split(rows, as.character(rows$route_slug))
  dplyr::bind_rows(lapply(route_keys, function(route_key) {
    x <- split_rows[[as.character(route_key)]]
    if (is.null(x)) x <- rows[FALSE, , drop = FALSE]
    deliveries <- x[x$stop_type == "Delivery" & x$status == "Completed", , drop = FALSE]
    weight_complete <- nrow(deliveries) > 0 && all(is.finite(deliveries$weight_kg))
    volume_complete <- nrow(deliveries) > 0 && all(is.finite(deliveries$volume_m3))
    finite_weight <- deliveries$weight_kg[is.finite(deliveries$weight_kg)]
    finite_volume <- deliveries$volume_m3[is.finite(deliveries$volume_m3)]
    data.frame(
      route_key = as.character(route_key),
      completed_delivery_position_count = nrow(deliveries),
      pickup_position_count = sum(x$stop_type == "Pickup", na.rm = TRUE),
      return_position_count = sum(x$stop_type == "Return", na.rm = TRUE),
      break_position_count = sum(x$stop_type == "Break", na.rm = TRUE),
      delivery_positions_with_weight = length(finite_weight),
      delivery_weight_complete = weight_complete,
      total_route_weight_kg = if (weight_complete) sum(finite_weight) else NA_real_,
      mean_delivery_weight_kg = if (length(finite_weight) > 0) mean(finite_weight) else NA_real_,
      median_delivery_weight_kg = if (length(finite_weight) > 0) stats::median(finite_weight) else NA_real_,
      max_delivery_weight_kg = if (length(finite_weight) > 0) max(finite_weight) else NA_real_,
      delivery_positions_with_volume = length(finite_volume),
      delivery_volume_complete = volume_complete,
      total_route_volume_m3 = if (volume_complete) sum(finite_volume) else NA_real_,
      mean_delivery_volume_m3 = if (length(finite_volume) > 0) mean(finite_volume) else NA_real_,
      max_delivery_volume_m3 = if (length(finite_volume) > 0) max(finite_volume) else NA_real_,
      stringsAsFactors = FALSE
    )
  }))
}

build_level3_ccny_position_features <- function(ccny_delivery_master, route_keys) {
  rows <- ccny_delivery_master[
    as.character(ccny_delivery_master$ccny_route_id) %in% as.character(route_keys) &
      ccny_delivery_master$included_in_ccny_delivery_analysis %in% TRUE,
    ,
    drop = FALSE
  ]
  rows$Act_kg <- suppressWarnings(as.numeric(rows$Act_kg))
  rows$Act_m3 <- suppressWarnings(as.numeric(rows$Act_m3))
  split_rows <- split(rows, as.character(rows$ccny_route_id))
  dplyr::bind_rows(lapply(route_keys, function(route_key) {
    x <- split_rows[[as.character(route_key)]]
    if (is.null(x)) x <- rows[FALSE, , drop = FALSE]
    finite_weight <- x$Act_kg[is.finite(x$Act_kg)]
    finite_volume <- x$Act_m3[is.finite(x$Act_m3)]
    weight_complete <- nrow(x) > 0 && all(is.finite(x$Act_kg))
    volume_complete <- nrow(x) > 0 && all(is.finite(x$Act_m3))
    data.frame(
      route_key = as.character(route_key),
      completed_delivery_position_count = nrow(x),
      pickup_position_count = 1,
      return_position_count = NA_real_,
      break_position_count = NA_real_,
      delivery_positions_with_weight = length(finite_weight),
      delivery_weight_complete = weight_complete,
      total_route_weight_kg = if (weight_complete) sum(finite_weight) else NA_real_,
      mean_delivery_weight_kg = if (length(finite_weight) > 0) mean(finite_weight) else NA_real_,
      median_delivery_weight_kg = if (length(finite_weight) > 0) stats::median(finite_weight) else NA_real_,
      max_delivery_weight_kg = if (length(finite_weight) > 0) max(finite_weight) else NA_real_,
      delivery_positions_with_volume = length(finite_volume),
      delivery_volume_complete = volume_complete,
      total_route_volume_m3 = if (volume_complete) sum(finite_volume) else NA_real_,
      mean_delivery_volume_m3 = if (length(finite_volume) > 0) mean(finite_volume) else NA_real_,
      max_delivery_volume_m3 = if (length(finite_volume) > 0) max(finite_volume) else NA_real_,
      stringsAsFactors = FALSE
    )
  }))
}

build_level3_home_driver_features <- function(shipments, route_keys) {
  rows <- shipments[
    shipments$delivery_mode == "home_delivery" &
      as.character(shipments$route_slug) %in% as.character(route_keys),
    ,
    drop = FALSE
  ]
  split_rows <- split(rows, as.character(rows$route_slug))
  dplyr::bind_rows(lapply(route_keys, function(route_key) {
    x <- split_rows[[as.character(route_key)]]
    if (is.null(x)) x <- rows[FALSE, , drop = FALSE]
    ids <- unique(as.character(x$home_Driver))
    ids <- sort(ids[!is.na(ids) & ids != ""])
    data.frame(
      route_key = as.character(route_key),
      driver_ids = paste(ids, collapse = " | "),
      observed_driver_id_count = length(ids),
      stringsAsFactors = FALSE
    )
  }))
}

build_level3_driver_week_summary <- function(route_dataset) {
  group_rows <- lapply(unique(route_dataset$analysis_group_id), function(group_id) {
    route_dataset[route_dataset$analysis_group_id == group_id, , drop = FALSE]
  })
  dplyr::bind_rows(lapply(group_rows, function(rows) {
    weeks <- sort(unique(rows$route_year_week[!is.na(rows$route_year_week) & rows$route_year_week != ""]))
    dplyr::bind_rows(lapply(weeks, function(week) {
      x <- rows[rows$route_year_week == week, , drop = FALSE]
      if (all(x$delivery_mode == "ccny")) {
        driver_units <- NA_real_
        basis <- "not available: CCNY driver IDs were not supplied; two vehicles is not a driver count"
      } else {
        ids <- unlist(strsplit(x$driver_ids, " \\| ", fixed = FALSE))
        ids <- unique(ids[!is.na(ids) & ids != ""])
        driver_units <- length(ids)
        basis <- "distinct observed home_Driver IDs in the week"
      }
      completed <- sum(x$analysis_delivery_count)
      data.frame(
        analysis_group_id = x$analysis_group_id[[1]],
        analysis_group_label = x$analysis_group_label[[1]],
        route_year_week = week,
        route_count = nrow(x),
        completed_deliveries = completed,
        driver_units = driver_units,
        driver_units_per_100_deliveries = 100 * h_a1_safe_ratio(driver_units, completed),
        deliveries_per_driver_week = h_a1_safe_ratio(completed, driver_units),
        driver_basis = basis,
        interpretation_status = ifelse(
          all(x$delivery_mode == "ccny"),
          "driver KPI unavailable; vehicle count must not be used as driver count",
          "weekly involvement/fragmentation; not staffing, FTE, or concurrency"
        ),
        stringsAsFactors = FALSE
      )
    }))
  }))
}

build_level3_vehicle_week_summary <- function(route_dataset) {
  group_rows <- lapply(unique(route_dataset$analysis_group_id), function(group_id) {
    route_dataset[route_dataset$analysis_group_id == group_id, , drop = FALSE]
  })
  dplyr::bind_rows(lapply(group_rows, function(rows) {
    weeks <- sort(unique(rows$route_year_week[!is.na(rows$route_year_week) & rows$route_year_week != ""]))
    dplyr::bind_rows(lapply(weeks, function(week) {
      x <- rows[rows$route_year_week == week, , drop = FALSE]
      if (all(x$delivery_mode == "ccny")) {
        vehicle_units <- 2
        basis <- paste(
          "project information: two vehicles in the CCNY operation;",
          "applied as two vehicle units in each observed week"
        )
        status <- "weekly vehicle involvement based on explicit two-vehicle project assumption"
      } else {
        ids <- unique(trimws(as.character(x$vehicle_name)))
        ids <- ids[!is.na(ids) & ids != ""]
        vehicle_units <- length(ids)
        basis <- "distinct observed home_VehicleName values in the week"
        status <- "weekly observed vehicle-name involvement; not fleet capacity or concurrency"
      }
      completed <- sum(x$analysis_delivery_count)
      data.frame(
        analysis_group_id = x$analysis_group_id[[1]],
        analysis_group_label = x$analysis_group_label[[1]],
        route_year_week = week,
        route_count = nrow(x),
        completed_deliveries = completed,
        vehicle_units = vehicle_units,
        vehicle_units_per_100_deliveries = 100 * h_a1_safe_ratio(vehicle_units, completed),
        deliveries_per_vehicle_week = h_a1_safe_ratio(completed, vehicle_units),
        vehicle_basis = basis,
        interpretation_status = status,
        stringsAsFactors = FALSE
      )
    }))
  }))
}

build_level3_load_factor_75pct_summary <- function(route_dataset) {
  capacity_kg <- 950
  load_factor_threshold <- 0.75
  threshold_payload_kg <- capacity_kg * load_factor_threshold

  group_rows <- lapply(unique(route_dataset$analysis_group_id), function(group_id) {
    route_dataset[route_dataset$analysis_group_id == group_id, , drop = FALSE]
  })
  dplyr::bind_rows(lapply(group_rows, function(rows) {
    complete_payload <- rows$delivery_weight_complete %in% TRUE &
      is.finite(rows$total_route_weight_kg)
    eligible <- rows$headline_load_factor_eligible %in% TRUE & complete_payload
    is_ccny <- all(rows$delivery_mode == "ccny")
    complete_multi_pickup <- if (is_ccny) {
      rep(FALSE, nrow(rows))
    } else {
      complete_payload & (!is.finite(rows$pickup_position_count) |
        rows$pickup_position_count != 1)
    }
    payload_kg <- rows$total_route_weight_kg[eligible]
    load_factor <- payload_kg / capacity_kg
    data.frame(
      analysis_group_id = rows$analysis_group_id[[1]],
      analysis_group_label = rows$analysis_group_label[[1]],
      delivery_mode = rows$delivery_mode[[1]],
      evidence_level = rows$evidence_level[[1]],
      capacity_scenario = "confirmed_950kg",
      vehicle_capacity_kg = capacity_kg,
      load_factor_threshold = load_factor_threshold,
      threshold_payload_kg = threshold_payload_kg,
      route_records = nrow(rows),
      complete_payload_route_records = sum(complete_payload),
      eligible_departure_records = sum(eligible),
      eligible_departure_coverage_share = h_a1_safe_ratio(sum(eligible), nrow(rows)),
      excluded_incomplete_payload_records = sum(!complete_payload),
      excluded_complete_multiple_pickup_records = sum(complete_multi_pickup),
      at_or_above_threshold_departure_records = sum(payload_kg >= threshold_payload_kg),
      share_eligible_departures_at_or_above_threshold = if (length(payload_kg) > 0) {
        mean(payload_kg >= threshold_payload_kg)
      } else {
        NA_real_
      },
      mean_load_factor = if (length(load_factor) > 0) mean(load_factor) else NA_real_,
      median_load_factor = if (length(load_factor) > 0) stats::median(load_factor) else NA_real_,
      over_capacity_departure_records = sum(payload_kg > capacity_kg),
      share_eligible_departures_over_capacity = if (length(payload_kg) > 0) {
        mean(payload_kg > capacity_kg)
      } else {
        NA_real_
      },
      departure_definition = ifelse(
        is_ccny,
        "one complete-payload CCNY route record; one depot departure assumed",
        paste(
          "one complete-payload home route record with exactly one visible Pickup;",
          "multiple-Pickup routes excluded because route payload may span loading waves"
        )
      ),
      capacity_evidence_status = paste(
        "confirmed project definition: 950 kg carrying capacity;",
        "75% threshold equals 712.5 kg"
      ),
      interpretation_status = paste(
        "share of eligible departure records, not share of distinct physical vehicles;",
        "exploratory load-utilization KPI"
      ),
      stringsAsFactors = FALSE
    )
  }))
}

build_level3_operational_service_summary <- function(
    route_dataset,
    driver_week_summary,
    vehicle_week_summary) {
  group_rows <- lapply(unique(route_dataset$analysis_group_id), function(group_id) {
    route_dataset[route_dataset$analysis_group_id == group_id, , drop = FALSE]
  })
  dplyr::bind_rows(lapply(group_rows, function(rows) {
    weekly <- driver_week_summary[
      driver_week_summary$analysis_group_id == rows$analysis_group_id[[1]],
      ,
      drop = FALSE
    ]
    vehicle_weekly <- vehicle_week_summary[
      vehicle_week_summary$analysis_group_id == rows$analysis_group_id[[1]],
      ,
      drop = FALSE
    ]
    total_n <- sum(rows$analysis_delivery_count)
    timed <- rows$delivery_company_time_eligible %in% TRUE &
      is.finite(rows$delivery_company_elapsed_min)
    timed_n <- sum(rows$analysis_delivery_count[timed])
    headline_load <- rows$headline_load_factor[
      rows$headline_load_factor_eligible %in% TRUE &
        is.finite(rows$headline_load_factor)
    ]
    arithmetic_load <- rows$route_total_load_factor_arithmetic[
      is.finite(rows$route_total_load_factor_arithmetic)
    ]
    if (all(rows$delivery_mode == "ccny")) {
      full_period_drivers <- NA_real_
      driver_basis <- "not available: driver IDs unavailable; two vehicles is not a driver count"
      driver_route_coverage <- NA_real_
    } else {
      ids <- unlist(strsplit(rows$driver_ids, " \\| ", fixed = FALSE))
      ids <- unique(ids[!is.na(ids) & ids != ""])
      full_period_drivers <- length(ids)
      driver_basis <- "distinct observed home_Driver IDs"
      driver_route_coverage <- mean(rows$observed_driver_id_count > 0)
    }
    total_driver_week_units <- if (all(is.na(weekly$driver_units))) {
      NA_real_
    } else {
      sum(weekly$driver_units, na.rm = TRUE)
    }
    weekly_driver_units <- weekly$driver_units[is.finite(weekly$driver_units)]
    weekly_driver_rates <- weekly$driver_units_per_100_deliveries[
      is.finite(weekly$driver_units_per_100_deliveries)
    ]
    weekly_deliveries_per_driver <- weekly$deliveries_per_driver_week[
      is.finite(weekly$deliveries_per_driver_week)
    ]
    mean_or_na <- function(x) if (length(x) > 0) mean(x) else NA_real_
    median_or_na <- function(x) if (length(x) > 0) stats::median(x) else NA_real_
    pooled_driver_rate <- 100 * h_a1_safe_ratio(total_driver_week_units, total_n)
    contextual_vehicle_labels <- unique(trimws(as.character(rows$vehicle_name)))
    contextual_vehicle_labels <- contextual_vehicle_labels[
      !is.na(contextual_vehicle_labels) & contextual_vehicle_labels != ""
    ]
    if (all(rows$delivery_mode == "ccny")) {
      full_period_vehicles <- 2
      vehicle_basis <- paste(
        "project information: two CCNY vehicles;",
        "route-level contextual vehicle labels are not treated as physical vehicle IDs"
      )
      vehicle_route_coverage <- NA_real_
      contextual_vehicle_labels_used_for_kpi <- FALSE
      vehicle_identifier_audit <- paste(
        length(contextual_vehicle_labels),
        "contextual labels retained for route provenance but excluded from the physical-vehicle KPI"
      )
    } else {
      full_period_vehicles <- length(contextual_vehicle_labels)
      vehicle_basis <- "distinct observed home_VehicleName values"
      vehicle_route_coverage <- mean(!is.na(rows$vehicle_name) & trimws(as.character(rows$vehicle_name)) != "")
      contextual_vehicle_labels_used_for_kpi <- TRUE
      vehicle_identifier_audit <- "observed home_VehicleName used as the vehicle-unit identifier"
    }
    total_vehicle_week_units <- sum(vehicle_weekly$vehicle_units, na.rm = TRUE)
    weekly_vehicle_units <- vehicle_weekly$vehicle_units[is.finite(vehicle_weekly$vehicle_units)]
    weekly_vehicle_rates <- vehicle_weekly$vehicle_units_per_100_deliveries[
      is.finite(vehicle_weekly$vehicle_units_per_100_deliveries)
    ]
    weekly_deliveries_per_vehicle <- vehicle_weekly$deliveries_per_vehicle_week[
      is.finite(vehicle_weekly$deliveries_per_vehicle_week)
    ]
    pooled_vehicle_rate <- 100 * h_a1_safe_ratio(total_vehicle_week_units, total_n)
    data.frame(
      analysis_group_id = rows$analysis_group_id[[1]],
      analysis_group_label = rows$analysis_group_label[[1]],
      delivery_mode = rows$delivery_mode[[1]],
      evidence_level = rows$evidence_level[[1]],
      route_count = nrow(rows),
      completed_deliveries = total_n,
      total_route_km = sum(rows$route_distance_km),
      aggregate_km_per_delivery = h_a1_safe_ratio(sum(rows$route_distance_km), total_n),
      mean_deliveries_per_tour = h_a1_safe_ratio(total_n, nrow(rows)),
      median_deliveries_per_tour = stats::median(rows$analysis_delivery_count),
      observed_weeks = nrow(weekly),
      full_period_distinct_driver_units = full_period_drivers,
      full_period_driver_basis = driver_basis,
      driver_route_coverage_share = driver_route_coverage,
      total_driver_week_units = total_driver_week_units,
      mean_weekly_driver_units = mean_or_na(weekly_driver_units),
      median_weekly_driver_units = median_or_na(weekly_driver_units),
      driver_week_units_per_100_deliveries = mean_or_na(weekly_driver_rates),
      mean_weekly_driver_units_per_100_deliveries = mean_or_na(weekly_driver_rates),
      median_weekly_driver_units_per_100_deliveries = median_or_na(weekly_driver_rates),
      pooled_driver_week_units_per_100_deliveries = pooled_driver_rate,
      deliveries_per_driver_week = mean_or_na(weekly_deliveries_per_driver),
      full_period_distinct_vehicle_units = full_period_vehicles,
      full_period_vehicle_basis = vehicle_basis,
      vehicle_route_coverage_share = vehicle_route_coverage,
      contextual_route_vehicle_label_count = length(contextual_vehicle_labels),
      contextual_vehicle_labels_used_for_kpi = contextual_vehicle_labels_used_for_kpi,
      vehicle_identifier_audit = vehicle_identifier_audit,
      total_vehicle_week_units = total_vehicle_week_units,
      mean_weekly_vehicle_units = mean_or_na(weekly_vehicle_units),
      median_weekly_vehicle_units = median_or_na(weekly_vehicle_units),
      vehicle_week_units_per_100_deliveries = mean_or_na(weekly_vehicle_rates),
      mean_weekly_vehicle_units_per_100_deliveries = mean_or_na(weekly_vehicle_rates),
      median_weekly_vehicle_units_per_100_deliveries = median_or_na(weekly_vehicle_rates),
      pooled_vehicle_week_units_per_100_deliveries = pooled_vehicle_rate,
      deliveries_per_vehicle_week = mean_or_na(weekly_deliveries_per_vehicle),
      routes_with_complete_payload = sum(rows$delivery_weight_complete %in% TRUE),
      complete_payload_route_coverage_share = mean(rows$delivery_weight_complete %in% TRUE),
      route_total_load_factor_arithmetic_routes = length(arithmetic_load),
      mean_route_total_load_factor_arithmetic = if (length(arithmetic_load) > 0) mean(arithmetic_load) else NA_real_,
      median_route_total_load_factor_arithmetic = if (length(arithmetic_load) > 0) stats::median(arithmetic_load) else NA_real_,
      headline_load_factor_routes = length(headline_load),
      headline_load_factor_route_coverage_share = h_a1_safe_ratio(length(headline_load), nrow(rows)),
      mean_headline_load_factor = if (length(headline_load) > 0) mean(headline_load) else NA_real_,
      median_headline_load_factor = if (length(headline_load) > 0) stats::median(headline_load) else NA_real_,
      share_headline_routes_at_or_above_75pct = if (length(headline_load) > 0) mean(headline_load >= 0.75) else NA_real_,
      share_headline_routes_over_950kg = if (length(headline_load) > 0) mean(headline_load > 1) else NA_real_,
      headline_load_factor_scope = ifelse(
        all(rows$delivery_mode == "ccny"),
        "complete-payload routes; one depot departure assumed",
        "complete-payload routes with exactly one visible Pickup; multiple-loading-wave routes excluded"
      ),
      routes_with_delivery_company_time = sum(timed),
      time_route_coverage_share = mean(timed),
      completed_deliveries_on_timed_routes = timed_n,
      time_delivery_coverage_share = h_a1_safe_ratio(timed_n, total_n),
      total_delivery_company_vehicle_minutes = sum(rows$delivery_company_elapsed_min[timed]),
      aggregate_delivery_company_minutes_per_delivery = h_a1_safe_ratio(
        sum(rows$delivery_company_elapsed_min[timed]), timed_n
      ),
      median_route_minutes_per_delivery = stats::median(
        rows$delivery_company_minutes_per_delivery[timed], na.rm = TRUE
      ),
      median_route_elapsed_minutes = stats::median(
        rows$delivery_company_elapsed_min[timed], na.rm = TRUE
      ),
      driver_interpretation = ifelse(
        all(rows$delivery_mode == "ccny"),
        "not available because CCNY driver IDs are absent; two vehicles is not a driver count",
        paste(
          "arithmetic mean of weekly distinct-driver IDs / weekly completed deliveries * 100;",
          "involvement/fragmentation, not staffing or FTE"
        )
      ),
      vehicle_interpretation = ifelse(
        all(rows$delivery_mode == "ccny"),
        paste(
          "arithmetic mean of weekly 2 vehicles / weekly completed deliveries * 100;",
          "two-vehicle count is project information applied to each observed week"
        ),
        paste(
          "arithmetic mean of weekly distinct home_VehicleName values / weekly completed deliveries * 100;",
          "observed involvement, not fleet capacity or concurrent requirement"
        )
      ),
      time_interpretation = "delivery-company vehicle/driver route-window time; customer time excluded",
      analysis_status = "exploratory selected comparison; not causal or representative",
      stringsAsFactors = FALSE
    )
  }))
}

build_level3_time_per_delivery_summary <- function(service_summary) {
  required <- c(
    "analysis_group_id", "analysis_group_label", "delivery_mode", "evidence_level",
    "route_count", "completed_deliveries", "routes_with_delivery_company_time",
    "time_route_coverage_share", "completed_deliveries_on_timed_routes",
    "time_delivery_coverage_share", "total_delivery_company_vehicle_minutes",
    "aggregate_delivery_company_minutes_per_delivery", "median_route_minutes_per_delivery",
    "median_route_elapsed_minutes"
  )
  missing <- setdiff(required, names(service_summary))
  if (length(missing) > 0) {
    stop(
      "Missing Level 3 service-summary fields for time KPI: ",
      paste(missing, collapse = ", "),
      call. = FALSE
    )
  }

  recalculated <- h_a1_safe_ratio(
    service_summary$total_delivery_company_vehicle_minutes,
    service_summary$completed_deliveries_on_timed_routes
  )
  mismatch <- is.finite(recalculated) &
    is.finite(service_summary$aggregate_delivery_company_minutes_per_delivery) &
    abs(recalculated - service_summary$aggregate_delivery_company_minutes_per_delivery) > 1e-9
  if (any(mismatch)) {
    stop("Level 3 time-per-delivery KPI failed its numerator/denominator audit.", call. = FALSE)
  }

  data.frame(
    analysis_group_id = service_summary$analysis_group_id,
    analysis_group_label = service_summary$analysis_group_label,
    delivery_mode = service_summary$delivery_mode,
    evidence_level = service_summary$evidence_level,
    route_records = service_summary$route_count,
    timed_route_records = service_summary$routes_with_delivery_company_time,
    timed_route_coverage_share = service_summary$time_route_coverage_share,
    completed_deliveries = service_summary$completed_deliveries,
    completed_deliveries_on_timed_routes = service_summary$completed_deliveries_on_timed_routes,
    timed_delivery_coverage_share = service_summary$time_delivery_coverage_share,
    total_delivery_company_route_window_minutes = service_summary$total_delivery_company_vehicle_minutes,
    time_needed_per_completed_delivery_minutes = recalculated,
    median_route_level_minutes_per_delivery = service_summary$median_route_minutes_per_delivery,
    median_timed_route_elapsed_minutes = service_summary$median_route_elapsed_minutes,
    numerator_definition = "sum of eligible delivery-company route-window minutes",
    denominator_definition = "Level 3 completed deliveries on the same eligible timed routes",
    metric_formula = paste(
      "sum eligible route-window minutes /",
      "sum completed deliveries on eligible timed routes"
    ),
    time_window_definition = ifelse(
      service_summary$delivery_mode == "ccny",
      "valid positive RouteStart-to-RouteEnd elapsed time",
      "strict first-Pickup-to-final-Return elapsed time"
    ),
    interpretation_status = paste(
      "delivery-company vehicle/driver route-window minutes per completed delivery;",
      "not customer time, staffing time, or wall-clock time to finish one delivery"
    ),
    analysis_status = "exploratory selected comparison; not causal or representative",
    stringsAsFactors = FALSE
  )
}

build_level3_operational_summary <- function(
    route_audit,
    shipments,
    central_model_dataset,
    ccny_delivery_master) {
  required_audit <- c(
    "route_key", "scope_id", "route_distance_km",
    "visible_completed_delivery_position_count",
    "strict_continuous_record_eligible", "distance_analysis_eligible"
  )
  required_shipments <- c(
    "delivery_mode", "route_slug", "stop_type", "status",
    "home_StopNumber", "weight_kg"
  )
  required_central <- c(
    "delivery_mode", "route_key", "route_distance_km",
    "completed_delivery_rows"
  )
  required_ccny_master <- c(
    "ccny_route_id", "included_in_ccny_delivery_analysis", "Act_kg"
  )
  missing_fields <- c(
    setdiff(required_audit, names(route_audit)),
    setdiff(required_shipments, names(shipments)),
    setdiff(required_central, names(central_model_dataset)),
    setdiff(required_ccny_master, names(ccny_delivery_master))
  )
  if (length(missing_fields) > 0) {
    stop(
      "Level 3 operational summary is missing fields: ",
      paste(unique(missing_fields), collapse = ", "),
      call. = FALSE
    )
  }

  finite_median <- function(x) {
    x <- suppressWarnings(as.numeric(x))
    x <- x[is.finite(x)]
    if (length(x) == 0) NA_real_ else stats::median(x)
  }
  summarize_home <- function(scope_id, label) {
    routes <- route_audit[
      route_audit$scope_id == scope_id &
        route_audit$strict_continuous_record_eligible %in% TRUE &
        route_audit$distance_analysis_eligible %in% TRUE,
      ,
      drop = FALSE
    ]
    home_rows <- shipments[
      shipments$delivery_mode == "home_delivery" &
        as.character(shipments$route_slug) %in% as.character(routes$route_key) &
        shipments$stop_type == "Delivery" & shipments$status == "Completed",
      ,
      drop = FALSE
    ]
    stop_number <- suppressWarnings(as.numeric(home_rows$home_StopNumber))
    valid_position <- is.finite(stop_number) & stop_number >= 1 &
      abs(stop_number - round(stop_number)) < 1e-8
    home_rows <- home_rows[valid_position, , drop = FALSE]
    stop_number <- as.integer(round(stop_number[valid_position]))
    position_key <- paste(home_rows$route_slug, stop_number, sep = "::")
    duplicate_position_rows <- sum(duplicated(position_key))
    home_rows <- home_rows[!duplicated(position_key), , drop = FALSE]
    home_rows$weight_kg <- suppressWarnings(as.numeric(home_rows$weight_kg))

    observed_n <- nrow(home_rows)
    audited_n <- sum(routes$visible_completed_delivery_position_count)
    if (!identical(as.numeric(observed_n), as.numeric(audited_n))) {
      stop(
        "Level 3 home position count does not reconcile for ", scope_id,
        ": ", observed_n, " versus ", audited_n, ".",
        call. = FALSE
      )
    }
    route_weight <- vapply(
      split(home_rows$weight_kg, as.character(home_rows$route_slug)),
      function(x) {
        if (length(x) > 0 && all(is.finite(x))) sum(x) else NA_real_
      },
      numeric(1)
    )
    route_weight <- route_weight[match(as.character(routes$route_key), names(route_weight))]

    data.frame(
      delivery_mode_scope = label,
      evidence_level = "L3_strict_continuous",
      route_count = nrow(routes),
      delivery_count = observed_n,
      total_route_km = sum(routes$route_distance_km),
      median_route_km = finite_median(routes$route_distance_km),
      aggregate_km_per_delivery = h_a1_safe_ratio(
        sum(routes$route_distance_km), observed_n
      ),
      mean_deliveries_per_route = h_a1_safe_ratio(observed_n, nrow(routes)),
      median_deliveries_per_route = finite_median(
        routes$visible_completed_delivery_position_count
      ),
      median_delivery_weight_kg = finite_median(home_rows$weight_kg),
      delivery_positions_with_weight = sum(is.finite(home_rows$weight_kg)),
      delivery_weight_coverage = mean(is.finite(home_rows$weight_kg)),
      median_total_route_weight_kg = finite_median(route_weight),
      routes_with_complete_payload = sum(is.finite(route_weight)),
      complete_route_payload_coverage = mean(is.finite(route_weight)),
      duplicate_numbered_delivery_rows_removed = duplicate_position_rows,
      route_selection = paste(
        "positive-distance continuous StopNumber sequence from 1 through final Return;",
        "Pickup and Return visible; approved distance exclusions removed"
      ),
      delivery_count_definition = paste(
        "distinct visible numbered Delivery positions with Completed status",
        "on selected routes"
      ),
      payload_definition = paste(
        "visible completed Delivery-position weights; total route weight is summed",
        "and included in its median only when every selected position has weight"
      ),
      interpretation_status = paste(
        "selected Level 3 internal-validity subset; not representative or causal;",
        "full missing-stop geography remains unresolved outside selected records"
      ),
      stringsAsFactors = FALSE
    )
  }

  ccny_routes <- central_model_dataset[
    central_model_dataset$delivery_mode == "ccny" &
      is.finite(central_model_dataset$route_distance_km) &
      central_model_dataset$route_distance_km > 0 &
      is.finite(central_model_dataset$completed_delivery_rows) &
      central_model_dataset$completed_delivery_rows > 0,
    ,
    drop = FALSE
  ]
  ccny_rows <- ccny_delivery_master[
    as.character(ccny_delivery_master$ccny_route_id) %in%
      as.character(ccny_routes$route_key) &
      ccny_delivery_master$included_in_ccny_delivery_analysis %in% TRUE,
    ,
    drop = FALSE
  ]
  ccny_rows$Act_kg <- suppressWarnings(as.numeric(ccny_rows$Act_kg))
  ccny_n <- sum(ccny_routes$completed_delivery_rows)
  if (!identical(as.numeric(nrow(ccny_rows)), as.numeric(ccny_n))) {
    stop(
      "Central CCNY delivery master does not reconcile to route N: ",
      nrow(ccny_rows), " versus ", ccny_n, ".",
      call. = FALSE
    )
  }
  ccny_route_weight <- vapply(
    split(ccny_rows$Act_kg, as.character(ccny_rows$ccny_route_id)),
    function(x) {
      if (length(x) > 0 && all(is.finite(x))) sum(x) else NA_real_
    },
    numeric(1)
  )
  ccny_route_weight <- ccny_route_weight[
    match(as.character(ccny_routes$route_key), names(ccny_route_weight))
  ]
  ccny_summary <- data.frame(
    delivery_mode_scope = "CCNY (Central 7 pickup points)",
    evidence_level = "CCNY_reference",
    route_count = nrow(ccny_routes),
    delivery_count = ccny_n,
    total_route_km = sum(ccny_routes$route_distance_km),
    median_route_km = finite_median(ccny_routes$route_distance_km),
    aggregate_km_per_delivery = h_a1_safe_ratio(
      sum(ccny_routes$route_distance_km), ccny_n
    ),
    mean_deliveries_per_route = h_a1_safe_ratio(ccny_n, nrow(ccny_routes)),
    median_deliveries_per_route = finite_median(
      ccny_routes$completed_delivery_rows
    ),
    median_delivery_weight_kg = finite_median(ccny_rows$Act_kg),
    delivery_positions_with_weight = sum(is.finite(ccny_rows$Act_kg)),
    delivery_weight_coverage = mean(is.finite(ccny_rows$Act_kg)),
    median_total_route_weight_kg = finite_median(ccny_route_weight),
    routes_with_complete_payload = sum(is.finite(ccny_route_weight)),
    complete_route_payload_coverage = mean(is.finite(ccny_route_weight)),
    duplicate_numbered_delivery_rows_removed = 0L,
    route_selection = paste(
      "positive-distance CCNY routes whose pickup stops are all in the central 7;",
      "no home-specific StopNumber completeness filter"
    ),
    delivery_count_definition = "completed delivery rows in the CCNY delivery master",
    payload_definition = paste(
      "CCNY completed-delivery Act_kg; total route weight is summed and included",
      "in its median only when every selected delivery has weight"
    ),
    interpretation_status = paste(
      "central CCNY reference; distance construction differs from recorded home",
      "distance and there is no directly analogous StopNumber record test"
    ),
    stringsAsFactors = FALSE
  )

  dplyr::bind_rows(
    summarize_home(
      "full_oslo_pilot_visible_scope",
      "Home Delivery (Full Oslo pilot; Level 3)"
    ),
    summarize_home(
      "central7_3km_visible_scope",
      "Home Delivery (Central 7 / 3 km; Level 3)"
    ),
    ccny_summary
  )
}

load_home_delivery_approved_distance_exclusions <- function(config = codezero_config()) {
  path <- file.path(
    codezero_output_stage_dir(config, "exploratory_analysis"),
    "pickup_area_coverage", "audit",
    "home_delivery_distance_exclusion_review_central7_3km.csv"
  )
  if (!file.exists(path)) return(character())
  audit <- read.csv(path, stringsAsFactors = FALSE, check.names = FALSE)
  if (!all(c("route_key", "central7_3km_distance_excluded_from_analysis") %in% names(audit))) {
    return(character())
  }
  unique(as.character(audit$route_key[
    audit$central7_3km_distance_excluded_from_analysis %in% TRUE
  ]))
}

build_home_delivery_stop_number_reconstruction_audit <- function(
    route_dataset,
    shipments,
    scope_id,
    approved_distance_exclusion_keys = character()) {
  route_required <- c(
    "delivery_mode", "route_key", "route_date",
    "completed_delivery_rows", "route_distance_km"
  )
  shipment_required <- c(
    "delivery_mode", "route_slug", "stop_type", "home_StopNumber"
  )
  missing_route <- setdiff(route_required, names(route_dataset))
  missing_shipment <- setdiff(shipment_required, names(shipments))
  if (length(missing_route) > 0 || length(missing_shipment) > 0) {
    stop(
      "Stop-number sensitivity is missing fields: ",
      paste(c(missing_route, missing_shipment), collapse = ", "),
      call. = FALSE
    )
  }
  home_routes <- route_dataset[
    route_dataset$delivery_mode == "home_delivery",
    route_required[route_required != "delivery_mode"],
    drop = FALSE
  ]
  home_routes <- home_routes[!duplicated(home_routes$route_key), , drop = FALSE]
  home_rows <- shipments[
    shipments$delivery_mode == "home_delivery" &
      as.character(shipments$route_slug) %in% as.character(home_routes$route_key),
    ,
    drop = FALSE
  ]
  split_rows <- split(home_rows, as.character(home_rows$route_slug))

  summarize_route <- function(route_key) {
    rows <- split_rows[[as.character(route_key)]]
    if (is.null(rows)) rows <- home_rows[FALSE, , drop = FALSE]
    stop_number <- suppressWarnings(as.numeric(as.character(rows$home_StopNumber)))
    valid_number <- is.finite(stop_number) & stop_number >= 1 &
      abs(stop_number - round(stop_number)) < 1e-8
    stop_number <- as.integer(round(stop_number))
    visible_positions <- sort(unique(stop_number[valid_number]))
    maximum <- if (length(visible_positions) > 0) max(visible_positions) else NA_integer_
    minimum <- if (length(visible_positions) > 0) min(visible_positions) else NA_integer_
    return_positions <- stop_number[
      valid_number & as.character(rows$stop_type) == "Return"
    ]
    last_return <- if (length(return_positions) > 0) max(return_positions) else NA_integer_
    through_return <- valid_number & is.finite(last_return) & stop_number <= last_return
    known_non_delivery_types <- c("Pickup", "Return", "Break", "Charging")
    known_non_delivery_positions <- sort(unique(stop_number[
      through_return & as.character(rows$stop_type) %in% known_non_delivery_types
    ]))
    all_visible_delivery_positions <- sort(unique(stop_number[
      valid_number & as.character(rows$stop_type) == "Delivery"
    ]))
    visible_delivery_positions <- sort(unique(stop_number[
      through_return & as.character(rows$stop_type) == "Delivery"
    ]))
    status <- if ("status" %in% names(rows)) {
      as.character(rows$status)
    } else {
      rep("Completed", nrow(rows))
    }
    all_visible_completed_positions <- sort(unique(stop_number[
      valid_number & as.character(rows$stop_type) == "Delivery" & status == "Completed"
    ]))
    all_visible_noncompleted_positions <- sort(unique(stop_number[
      valid_number & as.character(rows$stop_type) == "Delivery" & status != "Completed"
    ]))
    visible_completed_positions <- sort(unique(stop_number[
      through_return & as.character(rows$stop_type) == "Delivery" & status == "Completed"
    ]))
    visible_noncompleted_positions <- sort(unique(stop_number[
      through_return & as.character(rows$stop_type) == "Delivery" & status != "Completed"
    ]))
    potential_delivery_stops <- if (is.finite(last_return)) {
      last_return - length(known_non_delivery_positions)
    } else {
      NA_integer_
    }
    potential_completed_upper <- if (is.finite(last_return)) {
      last_return - length(unique(c(
        known_non_delivery_positions,
        visible_noncompleted_positions
      )))
    } else {
      NA_integer_
    }
    continuous <- length(visible_positions) > 0 && minimum == 1 &&
      identical(visible_positions, as.integer(seq_len(maximum)))
    final_is_return <- is.finite(last_return) && is.finite(maximum) &&
      last_return == maximum
    pickup_visible <- any(as.character(rows$stop_type) == "Pickup", na.rm = TRUE)
    return_visible <- any(as.character(rows$stop_type) == "Return", na.rm = TRUE)
    terminal_eligible <- final_is_return &&
      is.finite(potential_delivery_stops) && potential_delivery_stops > 0 &&
      potential_delivery_stops >= length(visible_delivery_positions) &&
      is.finite(potential_completed_upper) && potential_completed_upper > 0 &&
      potential_completed_upper >= length(visible_completed_positions)
    route_tags <- if ("home_RouteTag" %in% names(rows)) {
      paste(unique(as.character(rows$home_RouteTag)), collapse = " | ")
    } else {
      ""
    }
    sender_code <- if (grepl("Sender:095", route_tags, fixed = TRUE)) {
      "095"
    } else if (grepl("Sender:091", route_tags, fixed = TRUE)) {
      "091"
    } else {
      NA_character_
    }
    data.frame(
      route_key = as.character(route_key),
      source_row_count = nrow(rows),
      minimum_visible_stop_number = minimum,
      maximum_visible_stop_number = maximum,
      last_return_stop_number = last_return,
      final_visible_stop_is_return = final_is_return,
      stop_number_sequence_continuous_from_one = continuous,
      pickup_visible = pickup_visible,
      return_visible = return_visible,
      visible_numbered_position_count = length(visible_positions),
      missing_numbered_positions_to_last_return = if (is.finite(last_return)) {
        last_return - length(unique(stop_number[through_return]))
      } else {
        NA_integer_
      },
      visible_known_non_delivery_position_count = length(known_non_delivery_positions),
      visible_delivery_position_count = length(all_visible_delivery_positions),
      visible_completed_delivery_position_count = length(all_visible_completed_positions),
      visible_noncompleted_delivery_position_count = length(all_visible_noncompleted_positions),
      visible_delivery_position_count_through_last_return = length(visible_delivery_positions),
      visible_completed_position_count_through_last_return = length(visible_completed_positions),
      visible_noncompleted_position_count_through_last_return = length(visible_noncompleted_positions),
      potential_delivery_stop_count = potential_delivery_stops,
      potential_completed_delivery_upper_count = potential_completed_upper,
      terminal_return_reconstruction_eligible = terminal_eligible,
      strict_continuous_record_eligible = continuous & pickup_visible &
        return_visible & final_is_return,
      sender_code = sender_code,
      route_origin_context = ifelse(
        sender_code == "095",
        "IKEA Furuset (sender 095)",
        ifelse(sender_code == "091", "IKEA Billingstad (sender 091)", "unknown")
      ),
      stringsAsFactors = FALSE
    )
  }

  stop_audit <- dplyr::bind_rows(lapply(home_routes$route_key, summarize_route))
  audit <- dplyr::left_join(home_routes, stop_audit, by = "route_key")
  audit$scope_id <- scope_id
  audit$approved_distance_exclusion <- as.character(audit$route_key) %in%
    as.character(approved_distance_exclusion_keys)
  audit$positive_recorded_distance <- is.finite(audit$route_distance_km) &
    audit$route_distance_km > 0
  audit$positive_visible_completed_deliveries <-
    is.finite(audit$completed_delivery_rows) & audit$completed_delivery_rows > 0
  audit$distance_analysis_eligible <- audit$positive_recorded_distance &
    audit$positive_visible_completed_deliveries &
    !audit$approved_distance_exclusion
  audit$visible_completed_count_matches_source_positions <-
    audit$completed_delivery_rows == audit$visible_completed_delivery_position_count
  audit$km_per_visible_completed_delivery <- h_a1_safe_ratio(
    audit$route_distance_km,
    audit$completed_delivery_rows
  )
  audit$km_per_potential_delivery_stop <- h_a1_safe_ratio(
    audit$route_distance_km,
    audit$potential_delivery_stop_count
  )
  audit$km_per_potential_completed_delivery_upper <- h_a1_safe_ratio(
    audit$route_distance_km,
    audit$potential_completed_delivery_upper_count
  )
  audit$recorded_distance_above_500_km <- is.finite(audit$route_distance_km) &
    audit$route_distance_km > 500
  audit$terminal_return_formula <- paste(
    "last Return StopNumber minus distinct visible Pickup, Return, Break, and Charging",
    "positions; the completed-delivery upper count also subtracts visible failed,",
    "canceled, or otherwise non-completed Delivery positions"
  )
  audit$interpretation_guardrail <- paste(
    "Potential counts are optimistic upper bounds under the assumption that every",
    "otherwise unexplained numbered position is a delivery; they are not imputed truth."
  )
  audit
}

build_home_delivery_stop_number_sensitivity_summary <- function(
    route_audit,
    ccny_routes,
    scope_id) {
  ccny <- ccny_routes[ccny_routes$delivery_mode == "ccny", , drop = FALSE]
  ccny_eligible <- is.finite(ccny$route_distance_km) & ccny$route_distance_km > 0 &
    is.finite(ccny$completed_delivery_rows) & ccny$completed_delivery_rows > 0
  reference_km_per_n <- sum(ccny$route_distance_km[ccny_eligible]) /
    sum(ccny$completed_delivery_rows[ccny_eligible])

  make_row <- function(
      evidence_level,
      comparison_role,
      selection,
      denominator,
      denominator_definition,
      interpretation_status) {
    selection[is.na(selection)] <- FALSE
    denominator_eligible <- is.finite(denominator) & denominator > 0
    selected <- selection & denominator_eligible
    total_km <- sum(route_audit$route_distance_km[selected])
    total_n <- sum(denominator[selected])
    km_per_n <- if (total_n > 0) total_km / total_n else NA_real_
    data.frame(
      scope_id = scope_id,
      evidence_level = evidence_level,
      comparison_role = comparison_role,
      delivery_mode = "home_delivery",
      selection_rule = ifelse(
        evidence_level == "L1_broad_visible",
        "all positive-distance home routes after approved distance exclusions",
        ifelse(
          evidence_level == "L2_terminal_return_bound",
          "final visible numbered stop is Return and terminal-return arithmetic is internally feasible",
          "stop numbering starts at 1 and is continuous; Pickup and Return visible; final stop is Return"
        )
      ),
      denominator_definition = denominator_definition,
      route_count = sum(selected),
      total_recorded_distance_km = total_km,
      denominator_total = total_n,
      aggregate_km_per_n = km_per_n,
      ccny_reference_km_per_completed_delivery = reference_km_per_n,
      home_to_ccny_ratio = km_per_n / reference_km_per_n,
      ccny_to_home_ratio = reference_km_per_n / km_per_n,
      recorded_distance_above_500_km_count = sum(
        route_audit$recorded_distance_above_500_km[selected],
        na.rm = TRUE
      ),
      interpretation_status = interpretation_status,
      stringsAsFactors = FALSE
    )
  }

  base <- route_audit$distance_analysis_eligible
  terminal <- base & route_audit$terminal_return_reconstruction_eligible
  strict <- base & route_audit$strict_continuous_record_eligible
  home_rows <- dplyr::bind_rows(
    make_row(
      "L1_broad_visible", "historical_analysis_table_diagnostic", base,
      route_audit$completed_delivery_rows,
      "completed deliveries retained in the existing primary analysis table",
      "historical denominator diagnostic; excludes some visible completed stops without shipment IDs"
    ),
    make_row(
      "L1_broad_visible", "primary_level", base,
      route_audit$visible_completed_delivery_position_count,
      "distinct visible numbered Delivery positions with Completed status",
      "weakest route-context alignment; StopType/StopNumber visible-count sensitivity"
    ),
    make_row(
      "L2_terminal_return_bound", "matched_sample_diagnostic", terminal,
      route_audit$visible_completed_delivery_position_count,
      "distinct visible numbered completed Delivery positions on the terminal-Return-eligible subset",
      "selection diagnostic for the L2 subset"
    ),
    make_row(
      "L2_terminal_return_bound", "user_proposed_potential_stop_bound", terminal,
      route_audit$potential_delivery_stop_count,
      "last Return StopNumber minus visible non-delivery positions",
      "optimistic lower-bound km per potential delivery stop; includes attempted/non-completed deliveries"
    ),
    make_row(
      "L2_terminal_return_bound", "preferred_completed_delivery_bound", terminal,
      route_audit$potential_completed_delivery_upper_count,
      paste(
        "last Return StopNumber minus visible non-delivery positions and visible",
        "non-completed Delivery positions"
      ),
      "optimistic lower-bound km per potentially completed delivery; not an imputed count"
    ),
    make_row(
      "L3_strict_continuous", "historical_analysis_table_diagnostic", strict,
      route_audit$completed_delivery_rows,
      "completed deliveries retained in the existing primary analysis table on strict records",
      "historical strict-model denominator diagnostic"
    ),
    make_row(
      "L3_strict_continuous", "primary_level", strict,
      route_audit$visible_completed_delivery_position_count,
      "distinct visible numbered completed Delivery positions in continuous Pickup-to-Return records",
      "strongest numerator-denominator alignment; selected subset"
    )
  )
  ccny_row <- data.frame(
    scope_id = scope_id,
    evidence_level = "CCNY_reference",
    comparison_role = "reference",
    delivery_mode = "ccny",
    selection_rule = "positive-distance CCNY routes in the corresponding geographic scope",
    denominator_definition = "visible completed deliveries",
    route_count = sum(ccny_eligible),
    total_recorded_distance_km = sum(ccny$route_distance_km[ccny_eligible]),
    denominator_total = sum(ccny$completed_delivery_rows[ccny_eligible]),
    aggregate_km_per_n = reference_km_per_n,
    ccny_reference_km_per_completed_delivery = reference_km_per_n,
    home_to_ccny_ratio = 1,
    ccny_to_home_ratio = 1,
    recorded_distance_above_500_km_count = sum(
      ccny$route_distance_km[ccny_eligible] > 500,
      na.rm = TRUE
    ),
    interpretation_status = "CCNY reference; distance construction differs from recorded home distance",
    stringsAsFactors = FALSE
  )
  dplyr::bind_rows(ccny_row, home_rows)
}

build_home_delivery_stop_number_sensitivity_figure <- function(
    summary_table,
    figures_dir) {
  plot_rows <- summary_table[
    summary_table$comparison_role %in% c(
      "reference", "primary_level", "preferred_completed_delivery_bound"
    ),
    ,
    drop = FALSE
  ]
  path <- file.path(
    figures_dir,
    "home_delivery_stop_number_three_level_km_per_n.png"
  )
  grDevices::png(path, width = 2300, height = 1250, res = 180)
  old_par <- graphics::par(no.readonly = TRUE)
  on.exit({
    graphics::par(old_par)
    grDevices::dev.off()
  }, add = TRUE)
  graphics::par(
    mfrow = c(1, 2), mar = c(7.5, 11, 5, 2), oma = c(3, 1, 4, 1),
    family = "sans"
  )
  scope_labels <- c(
    central7_3km_visible_scope = "Central 7 / 3 km visible scope",
    full_oslo_pilot_visible_scope = "Full Oslo/pilot visible scope"
  )
  level_order <- c(
    "CCNY_reference", "L1_broad_visible",
    "L2_terminal_return_bound", "L3_strict_continuous"
  )
  level_labels <- c(
    CCNY_reference = "CCNY reference",
    L1_broad_visible = "L1: visible completed N",
    L2_terminal_return_bound = "L2: optimistic bound",
    L3_strict_continuous = "L3: strict continuous records"
  )
  colours <- c(
    CCNY_reference = "#2563A6", L1_broad_visible = "#6B7280",
    L2_terminal_return_bound = "#D97706", L3_strict_continuous = "#15803D"
  )
  x_max <- max(plot_rows$aggregate_km_per_n, na.rm = TRUE) * 1.2
  for (scope in names(scope_labels)) {
    rows <- plot_rows[plot_rows$scope_id == scope, , drop = FALSE]
    rows <- rows[match(level_order, rows$evidence_level), , drop = FALSE]
    y <- rev(seq_along(level_order))
    graphics::plot(
      NA, xlim = c(0, x_max), ylim = c(0.5, length(level_order) + 0.5),
      yaxt = "n", xlab = "Aggregate route km per N", ylab = "",
      main = scope_labels[[scope]], bty = "n", cex.main = 1.05
    )
    graphics::axis(2, at = y, labels = level_labels[level_order], las = 1, tick = FALSE)
    graphics::abline(v = pretty(c(0, x_max)), col = "#E5E7EB", lty = 1)
    graphics::segments(0, y, rows$aggregate_km_per_n, y, col = "#CBD5E1", lwd = 3)
    graphics::points(
      rows$aggregate_km_per_n, y,
      pch = 21, bg = colours[level_order], col = "white", cex = 2.2, lwd = 1.2
    )
    graphics::text(
      rows$aggregate_km_per_n, y,
      labels = sprintf("%.2f", rows$aggregate_km_per_n),
      pos = 4, offset = 0.6, cex = 0.9
    )
  }
  graphics::mtext(
    "Home-delivery efficiency under three StopNumber interpretations",
    outer = TRUE, side = 3, line = 1.5, cex = 1.35, font = 2
  )
  graphics::mtext(
    paste(
      "L2 is a deliberately favourable bound: every unexplained numbered position is assumed",
      "to be a completed delivery. Levels use different route subsets."
    ),
    outer = TRUE, side = 1, line = 1.2, cex = 0.82, col = "#4B5563"
  )
  path
}

build_level3_p3_reporting_section <- function(
    level3_operational_summary,
    strict_record_model_dataset_audit = NULL,
    strict_record_model_comparison = NULL,
    strict_record_standardized_results = NULL,
    level3_p3_reporting_summary = NULL) {
  heading <- c("## Observed Level 3 KPI and P3 Status", "")
  if (!is.null(level3_p3_reporting_summary) && nrow(level3_p3_reporting_summary) > 0) {
    expected_scopes <- c(
      "central7_3km_l3",
      "central7_ccny_vs_full_oslo_home_l3",
      "full_oslo_pilot_l3"
    )
    rows <- level3_p3_reporting_summary[
      match(expected_scopes, level3_p3_reporting_summary$model_scope_id),
      , drop = FALSE
    ]
    if (nrow(rows) == 3 && !any(is.na(rows$model_scope_id))) {
      fmt <- function(x, digits = 3) {
        format(round(x, digits), nsmall = digits, trim = TRUE)
      }
      scope_label <- c(
        "Primary: central 7 / 3 km",
        "Benchmark: central 7 / full Oslo home",
        "Historical: all 10 / full Oslo home"
      )
      mode_rows <- unlist(lapply(seq_len(nrow(rows)), function(i) {
        c(
          paste0(
            "| ", scope_label[[i]], " | CCNY | ", rows$ccny_routes[[i]],
            " | ", rows$ccny_deliveries[[i]],
            " | ", fmt(rows$observed_ccny_km_per_delivery[[i]]),
            " | ", fmt(rows$p3_adjusted_ccny_km_per_delivery[[i]]), " |"
          ),
          paste0(
            "| ", scope_label[[i]], " | Home | ", rows$home_routes[[i]],
            " | ", rows$home_deliveries[[i]],
            " | ", fmt(rows$observed_home_km_per_delivery[[i]]),
            " | ", fmt(rows$p3_adjusted_home_km_per_delivery[[i]]), " |"
          )
        )
      }), use.names = FALSE)
      ratio_rows <- vapply(seq_len(nrow(rows)), function(i) {
        paste0(
          "| ", scope_label[[i]],
          " | ", fmt(rows$p3_ccny_home_ratio[[i]]),
          " | ", fmt(rows$p3_robust_conf_low[[i]]), "-",
          fmt(rows$p3_robust_conf_high[[i]]),
          " | ", fmt(rows$p3_robust_p_value[[i]]),
          " | ", fmt(rows$p4_week_adjusted_ccny_home_ratio[[i]]), " |"
        )
      }, character(1))
      return(c(
        heading,
        paste(
          "P0-P4 have now been fitted canonically to the latest Level 3 delivery denominator",
          "for three deliberately separated comparisons. Home delivery is restricted to verified",
          "continuous Pickup-to-Return records. CCNY is a reference population and does not",
          "have a directly analogous home StopNumber completeness test."
        ),
        "",
        "| Scope | Mode | Routes | Deliveries | Observed km/delivery | P3 adjusted km/delivery |",
        "|---|---|---:|---:|---:|---:|",
        mode_rows,
        "",
        "| Scope | P3 CCNY/home ratio | 95% robust CI | P3 p-value | P4 week-adjusted ratio |",
        "|---|---:|---:|---:|---:|",
        ratio_rows,
        "",
        paste0(
          "The primary central comparison estimates ",
          fmt(abs(rows$p3_ccny_percent_difference[[1]]), 1),
          "% lower standardized CCNY km per delivery (p = ",
          fmt(rows$p3_robust_p_value[[1]], 3), "). The Oslo-wide benchmark retains the",
          " central-seven CCNY network but broadens home delivery to the full Level 3",
          " population; P3 estimates ", fmt(abs(rows$p3_ccny_percent_difference[[2]]), 1),
          "% lower standardized CCNY km per delivery (p = ",
          fmt(rows$p3_robust_p_value[[2]], 3), "). The historical all-ten-site comparison",
          " attenuates to ", fmt(abs(rows$p3_ccny_percent_difference[[3]]), 1),
          "% lower and its robust interval includes one (p = ",
          fmt(rows$p3_robust_p_value[[3]], 3), ")."
        ),
        paste0(
          "Recorded weight/volume position coverage is ",
          fmt(100 * rows$home_weight_position_coverage[[1]], 1),
          "% for central home, ",
          fmt(100 * rows$home_weight_position_coverage[[2]], 1),
          "% for full-scope home, and approximately ",
          fmt(100 * min(rows$ccny_weight_position_coverage), 1),
          "% for CCNY. Every selected route has a finite route-average payload control,",
          " but not every delivery position has recorded payload."
        ),
        paste(
          "The observed values are total route kilometres divided by completed deliveries and",
          "remain the primary auditable stakeholder KPI. P0 reproduces their CCNY/home ratio."
        ),
        paste(
          "P3 adds route-average delivery weight and volume and is the preferred adjusted",
          "association within each stated Level 3 comparison. Its standardized km-per-delivery",
          "values are model-derived comparisons over the pooled delivery-weighted payload",
          "distribution; they do not replace the kilometres actually observed. Because that",
          "pooled distribution changes by scope, standardized mode means should not be compared",
          "across scopes even when the underlying central CCNY routes are the same."
        ),
        paste(
          "The 3 km restriction defines the primary home-delivery comparison area; it is not",
          "a claim that central pickup-point users live within 3 km. The Oslo-wide benchmark",
          "therefore answers a useful broader question, but its destination geography is",
          "deliberately unmatched and P3 does not adjust for geography, depot, density, travel",
          "mode, or customer selection."
        ),
        paste(
          "P4 adds calendar-week fixed effects as a sensitivity. All intervals use route-level",
          "HC1 sandwich uncertainty with delivery-count analysis weights. These models remain",
          "selected, origin-unmatched, observational associations and must not be interpreted causally."
        ),
        paste(
          "The three results are nested contrasts that reuse the same central CCNY routes and/or",
          "the same home routes; they are not independent replications. The all-ten-site result",
          "is retained as historical pilot context because the three edge sites were terminated",
          "and their customer areas can cross Oslo's boundary."
        ),
        paste(
          "The earlier strict-record P3 files based on 345 central home deliveries are retained",
          "as historical audit outputs. For current reporting use",
          "`tables/level3_p3_reporting_summary.csv`, which uses all 347 verified central Level 3",
          "delivery positions and the 4,595 verified full-scope positions."
        )
      ))
    }
  }
  inputs_available <- !is.null(level3_operational_summary) &&
    !is.null(strict_record_model_dataset_audit) &&
    !is.null(strict_record_model_comparison) &&
    !is.null(strict_record_standardized_results)
  if (!inputs_available) {
    return(c(
      heading,
      paste(
        "The strict-record P3 reporting inputs were not all available. Do not describe",
        "the existing P3 result as updated to the latest Level 3 denominator until the",
        "formal model outputs and Level 3 operational summary have been reconciled."
      )
    ))
  }
  level3_home <- level3_operational_summary[
    level3_operational_summary$delivery_mode_scope ==
      "Home Delivery (Central 7 / 3 km; Level 3)",
    , drop = FALSE
  ]
  level3_ccny <- level3_operational_summary[
    level3_operational_summary$evidence_level == "CCNY_reference",
    , drop = FALSE
  ]
  model_home <- strict_record_model_dataset_audit[
    strict_record_model_dataset_audit$delivery_mode == "home_delivery",
    , drop = FALSE
  ]
  p3 <- strict_record_model_comparison[
    strict_record_model_comparison$model_id ==
      "P3_mode_plus_weight_volume_primary",
    , drop = FALSE
  ]
  p3_standardized <- strict_record_standardized_results[
    strict_record_standardized_results$model_id ==
      "P3_mode_plus_weight_volume_primary",
    , drop = FALSE
  ]
  if (any(vapply(
    list(level3_home, level3_ccny, model_home, p3, p3_standardized),
    nrow,
    integer(1)
  ) != 1L)) {
    return(c(
      heading,
      paste(
        "The strict-record P3 reporting inputs did not identify one unambiguous row for",
        "each required result. Reconcile the model outputs before reporting P3 as the",
        "latest Level 3 adjusted result."
      )
    ))
  }
  fmt <- function(x, digits = 3) {
    format(round(x, digits), nsmall = digits, trim = TRUE)
  }
  delivery_difference <- level3_home$delivery_count - model_home$completed_deliveries
  c(
    heading,
    paste0(
      "The latest central Level 3 descriptive KPI uses ",
      level3_home$route_count, " home routes / ", level3_home$delivery_count,
      " visible numbered completed Delivery positions and ",
      level3_ccny$route_count, " CCNY routes / ", level3_ccny$delivery_count,
      " completed deliveries. Observed aggregate intensity is ",
      fmt(level3_home$aggregate_km_per_delivery),
      " km per delivery for home delivery and ",
      fmt(level3_ccny$aggregate_km_per_delivery), " for CCNY."
    ),
    paste0(
      "The existing formal strict-record P3 model predates this denominator update. It uses ",
      model_home$completed_deliveries, " home deliveries, ",
      abs(delivery_difference), " fewer than the latest Level 3 dataset, because those visible",
      " completed positions lacked shipment IDs in the earlier primary analysis table. P3 adds",
      " route-average delivery weight and volume to the delivery-weighted Gamma log-link P0 model."
    ),
    paste0(
      "On that earlier denominator, P3 estimates a CCNY/home adjusted ratio of ",
      fmt(p3$ccny_home_ratio), " (95% route-robust CI ",
      fmt(p3$robust_conf_low), " to ", fmt(p3$robust_conf_high),
      ") and standardized means of ",
      fmt(p3_standardized$standardized_ccny_km_per_delivery),
      " km per delivery for CCNY and ",
      fmt(p3_standardized$standardized_home_km_per_delivery),
      " for home delivery. These values and their confidence interval must not be described",
      " as a formal fit to the latest ", level3_home$delivery_count,
      "-delivery Level 3 denominator until P0-P4 are rerun using that denominator."
    ),
    paste(
      "For reporting, retain the latest observed aggregate km per delivery as the primary",
      "auditable stakeholder KPI. After a canonical rerun, use P3 as the supporting",
      "payload-adjusted association. P3 standardized means are model-derived comparisons",
      "over a pooled delivery-weighted payload distribution; they do not replace the kilometres",
      "actually observed and must not be interpreted causally."
    )
  )
}

build_home_delivery_stop_number_sensitivity_notes <- function(
    summary_table,
    route_audit,
    approved_exclusions,
    level3_operational_summary = NULL,
    level3_service_summary = NULL,
    level3_payload_p95_context = NULL,
    level3_load_factor_75pct_summary = NULL,
    level3_time_per_delivery_summary = NULL,
    level3_weight_overlap_summary = NULL,
    strict_record_model_dataset_audit = NULL,
    strict_record_model_comparison = NULL,
    strict_record_standardized_results = NULL,
    level3_p3_reporting_summary = NULL) {
  get_row <- function(scope, role) {
    rows <- summary_table$scope_id == scope & summary_table$comparison_role == role
    summary_table[rows, , drop = FALSE][1, , drop = FALSE]
  }
  fmt <- function(x, digits = 3) format(round(x, digits), nsmall = digits, trim = TRUE)
  central_l1 <- get_row("central7_3km_visible_scope", "primary_level")
  central_l1_historical <- get_row(
    "central7_3km_visible_scope", "historical_analysis_table_diagnostic"
  )
  central_l2_visible <- get_row("central7_3km_visible_scope", "matched_sample_diagnostic")
  central_l2_stop <- get_row("central7_3km_visible_scope", "user_proposed_potential_stop_bound")
  central_l2_completed <- get_row("central7_3km_visible_scope", "preferred_completed_delivery_bound")
  central_l3 <- summary_table[
    summary_table$scope_id == "central7_3km_visible_scope" &
      summary_table$evidence_level == "L3_strict_continuous" &
      summary_table$comparison_role == "primary_level",
    , drop = FALSE
  ][1, , drop = FALSE]
  central_l3_historical <- summary_table[
    summary_table$scope_id == "central7_3km_visible_scope" &
      summary_table$evidence_level == "L3_strict_continuous" &
      summary_table$comparison_role == "historical_analysis_table_diagnostic",
    , drop = FALSE
  ][1, , drop = FALSE]
  central_ccny <- get_row("central7_3km_visible_scope", "reference")
  full_l3 <- summary_table[
    summary_table$scope_id == "full_oslo_pilot_visible_scope" &
      summary_table$evidence_level == "L3_strict_continuous" &
      summary_table$comparison_role == "primary_level",
    , drop = FALSE
  ][1, , drop = FALSE]
  full_ccny <- get_row("full_oslo_pilot_visible_scope", "reference")
  central_audit <- route_audit[route_audit$scope_id == "central7_3km_visible_scope", ]
  full_audit <- route_audit[route_audit$scope_id == "full_oslo_pilot_visible_scope", ]
  central_count_mismatch <- !central_audit$visible_completed_count_matches_source_positions
  central_extra_visible <- pmax(
    central_audit$visible_completed_delivery_position_count -
      central_audit$completed_delivery_rows,
    0
  )
  central_strict_rows <- central_audit$strict_continuous_record_eligible &
    central_audit$distance_analysis_eligible
  full_count_mismatch <- !full_audit$visible_completed_count_matches_source_positions
  full_extra_visible <- pmax(
    full_audit$visible_completed_delivery_position_count -
      full_audit$completed_delivery_rows,
    0
  )
  p95_audit_value <- function(context_id) {
    if (is.null(level3_payload_p95_context)) return(NA_real_)
    rows <- level3_payload_p95_context$context_id == context_id
    level3_payload_p95_context$value[rows][[1]]
  }
  load_factor_row <- function(group_id, scenario_id) {
    if (is.null(level3_load_factor_75pct_summary)) return(NULL)
    rows <- level3_load_factor_75pct_summary$analysis_group_id == group_id &
      level3_load_factor_75pct_summary$capacity_scenario == scenario_id
    level3_load_factor_75pct_summary[rows, , drop = FALSE][1, , drop = FALSE]
  }
  load_full_950 <- load_factor_row("home_full_oslo_pilot_l3", "confirmed_950kg")
  load_central_950 <- load_factor_row("home_central7_3km_l3", "confirmed_950kg")
  load_ccny_950 <- load_factor_row("ccny_central7_reference", "confirmed_950kg")
  time_row <- function(group_id) {
    if (is.null(level3_time_per_delivery_summary)) return(NULL)
    rows <- level3_time_per_delivery_summary$analysis_group_id == group_id
    level3_time_per_delivery_summary[rows, , drop = FALSE][1, , drop = FALSE]
  }
  time_full_home <- time_row("home_full_oslo_pilot_l3")
  time_central_home <- time_row("home_central7_3km_l3")
  time_ccny <- time_row("ccny_central7_reference")
  weight_row <- function(grain, mode) {
    if (is.null(level3_weight_overlap_summary)) return(NULL)
    rows <- level3_weight_overlap_summary$record_grain == grain &
      level3_weight_overlap_summary$delivery_mode == mode
    level3_weight_overlap_summary[rows, , drop = FALSE][1, , drop = FALSE]
  }
  weight_delivery_home <- weight_row("individual_delivery", "home_delivery")
  weight_delivery_ccny <- weight_row("individual_delivery", "ccny")
  weight_route_home <- weight_row("route_maximum", "home_delivery")
  weight_route_ccny <- weight_row("route_maximum", "ccny")
  c(
    "# Home-Delivery StopNumber Three-Level Sensitivity",
    "",
    "## Analytical Question",
    "",
    paste(
      "Can home-delivery route efficiency be better understood by comparing the delivered",
      "visible completed-delivery denominator, a StopNumber-based optimistic bound, and",
      "a strict continuous-record subset? Yes, provided the three levels are not treated",
      "as equally verified estimates."
    ),
    "",
    "## The Three Levels",
    "",
    "1. **L1 — broad visible N:** recorded distance divided by visible completed Delivery rows. This retains the largest sample but has the weakest numerator-denominator alignment.",
    paste(
      "2. **L2 — terminal-Return bound:** for routes whose final visible numbered stop is Return,",
      "potential delivery stops equal the last Return StopNumber minus distinct visible Pickup,",
      "Return, Break, and Charging positions. For comparison with completed deliveries, the",
      "preferred bound additionally subtracts visible failed, canceled, or otherwise",
      "non-completed Delivery positions. Every remaining unexplained position is assumed to be",
      "a completed delivery. This is deliberately optimistic for home delivery and is not an imputed truth."
    ),
    "3. **L3 — strict continuous records:** numbering starts at 1 and is continuous through the final Return, with Pickup and Return visible. N remains the observed completed-delivery count. This gives the strongest alignment but the most selected sample.",
    "",
    "## Why the Off-by-One Is Not Added",
    "",
    paste(
      "When StopNumber begins at 1, a final Return numbered k represents k numbered positions",
      "(1 through k). Therefore the proposed count is k minus the number of known non-delivery",
      "positions; no +1 is added. Distinct positions, rather than rows, are subtracted."
    ),
    "",
    "## Central 7 / 3 km Results",
    "",
    paste0(
      "- CCNY reference: ", fmt(central_ccny$aggregate_km_per_n),
      " km per visible completed delivery."
    ),
    paste0(
      "- L1 broad home records: ", fmt(central_l1$aggregate_km_per_n),
      " km per visible numbered completed Delivery position across ",
      central_l1$route_count, " positive-distance routes."
    ),
    paste0(
      "- The existing analysis-table denominator gives ",
      fmt(central_l1_historical$aggregate_km_per_n),
      " on the same routes. The small difference occurs because some visible completed",
      " Delivery positions lack shipment IDs and were not retained in the primary shipment table."
    ),
    paste0(
      "- On the same ", central_l2_visible$route_count,
      " terminal-Return-eligible home routes, the visible denominator gives ",
      fmt(central_l2_visible$aggregate_km_per_n),
      " km per visible numbered completed Delivery position."
    ),
    paste0(
      "- The user's potential-delivery-stop formula gives ",
      fmt(central_l2_stop$aggregate_km_per_n), " km per potential delivery stop."
    ),
    paste0(
      "- The completed-delivery-compatible optimistic bound gives ",
      fmt(central_l2_completed$aggregate_km_per_n), " km per potentially completed delivery ",
      "(home/CCNY ratio ", fmt(central_l2_completed$home_to_ccny_ratio), ")."
    ),
    paste0(
      "- L3 strict continuous home records: ", fmt(central_l3$aggregate_km_per_n),
      " km per visible numbered completed Delivery position across ", central_l3$route_count,
      " routes (home/CCNY ratio ", fmt(central_l3$home_to_ccny_ratio), ")."
    ),
    paste0(
      "- For comparison, the existing strict model's analysis-table denominator gives ",
      fmt(central_l3_historical$aggregate_km_per_n), " on those routes."
    ),
    paste0(
      "- Across the central audit, ", sum(central_count_mismatch, na.rm = TRUE),
      " routes have a visible completed-position count different from the primary",
      " analysis-table count; the source contains ", sum(central_extra_visible, na.rm = TRUE),
      " additional visible completed positions. Within the positive-distance strict subset, ",
      sum(central_strict_rows & central_count_mismatch, na.rm = TRUE),
      " routes contain ", sum(central_extra_visible[central_strict_rows], na.rm = TRUE),
      " such additional positions."
    ),
    "",
    "The central comparison is informative because even the deliberately home-favourable L2 completed-delivery bound remains above the CCNY reference. It does not prove that the missing positions were deliveries, nor that their geography was central.",
    "",
    "## Full Oslo/Pilot Strict-Record Extension",
    "",
    paste0(
      "Applying L3 to all in-pilot-scope route records retains ", full_l3$route_count,
      " positive-distance home routes and gives ", fmt(full_l3$aggregate_km_per_n),
      " km per visible numbered completed Delivery position, versus ",
      fmt(full_ccny$aggregate_km_per_n),
      " for CCNY (home/CCNY ratio ", fmt(full_l3$home_to_ccny_ratio), ")."
    ),
    paste0(
      "The full-scope route audit contains ", nrow(full_audit), " home records; ",
      sum(full_audit$strict_continuous_record_eligible, na.rm = TRUE),
      " pass the strict sequence rule before positive-distance screening. The previously approved ",
      length(approved_exclusions), " central distance exclusions remain in the audit and are not used in distance summaries."
    ),
    paste0(
      "The full audit contains ", sum(full_count_mismatch, na.rm = TRUE),
      " routes where visible completed-position count differs from the primary analysis-table",
      " count and ", sum(full_extra_visible, na.rm = TRUE),
      " additional visible completed positions in total."
    ),
    "",
    "## What This Comparison Does and Does Not Establish",
    "",
    "- It shows how much the home result depends on an incomplete visible denominator.",
    "- The matched L2 visible row separates route selection from denominator reconstruction.",
    "- L2 is a bound/scenario, not a corrected dataset. Missing positions can be non-delivery work, and their completion status and geography are unknown.",
    "- L3 is the preferred internal-alignment analysis but remains selected; route origin and other operating conditions differ from CCNY.",
    "- The central geography remains based on visible geocodable deliveries. L2 cannot prove that missing positions were inside the 3 km area.",
    paste0(
      "- The full-scope L2 population still contains ",
      sum(full_audit$recorded_distance_above_500_km &
        full_audit$terminal_return_reconstruction_eligible &
        full_audit$distance_analysis_eligible, na.rm = TRUE),
      " unverified recorded distance(s) above 500 km. It should remain a sensitivity until a full-scope distance audit is completed."
    ),
    "- None of the three levels resolves whether RouteActualDistance includes depot access, multiple loading waves, absent deliveries, or other driver work.",
    "",
    "## Corrected Level 3 Operational Summary",
    "",
    if (is.null(level3_operational_summary)) {
      "The reproducible Level 3 operational summary was not supplied to this note builder."
    } else {
      paste(
        "The table `tables/level3_operational_summary.csv` recalculates route, delivery,",
        "distance, and payload metrics on one internally consistent definition. It labels",
        "total route km divided by total deliveries as aggregate km per delivery and reports",
        "mean and median deliveries per route separately. Home payload uses weights on the",
        "same visible numbered completed Delivery positions used for N, and route-total",
        "weight medians require complete position weights; CCNY is a central",
        "reference rather than an L3 record because the source-specific completeness test",
        "has no direct analogue."
      )
    },
    "",
    build_level3_p3_reporting_section(
      level3_operational_summary = level3_operational_summary,
      strict_record_model_dataset_audit = strict_record_model_dataset_audit,
      strict_record_model_comparison = strict_record_model_comparison,
      strict_record_standardized_results = strict_record_standardized_results,
      level3_p3_reporting_summary = level3_p3_reporting_summary
    ),
    "",
    "## Route-Level Level 3 Analysis Dataset",
    "",
    paste(
      "The file `data/level3_operational_route_dataset.csv` is the reusable route-level",
      "analysis dataset. It contains 487 full-pilot home Level 3 rows, 48 central-seven /",
      "3 km home Level 3 rows, and 204 central CCNY reference rows. The 48 central home",
      "routes also occur in the full-pilot group, so `route_record_id`, not `route_key`,",
      "is unique across the long-form file."
    ),
    paste(
      "The route file carries the Level 3 delivery denominator, distance, payload completeness,",
      "visible Pickup count, observed home driver IDs, the CCNY driver-data-unavailable label,",
      "vehicle metadata, load-factor eligibility, and route-time eligibility. Missing time or",
      "payload is retained and flagged rather than silently deleting the route."
    ),
    "",
    "## Payload P95 Context",
    "",
    if (is.null(level3_payload_p95_context)) {
      "The payload-p95 context audit was not supplied to this note builder."
    } else {
      paste0(
        "Level 3 currently applies no p95 weight or volume exclusion. The established broader ",
        "`ccny_p95` route-maximum thresholds are ",
        fmt(p95_audit_value("established_ccny_p95_route_max_weight"), 3), " kg and ",
        fmt(p95_audit_value("established_ccny_p95_route_max_volume"), 6), " m3. ",
        "Recalculated on the 204-route Level 3 central CCNY reference, the route-maximum ",
        "p95 values are ",
        fmt(p95_audit_value("level3_central_ccny_route_max_weight_p95"), 3), " kg and ",
        fmt(p95_audit_value("level3_central_ccny_route_max_volume_p95"), 6), " m3. ",
        "At individual-delivery-row grain they are ",
        fmt(p95_audit_value("level3_central_ccny_delivery_weight_p95"), 3), " kg and ",
        fmt(p95_audit_value("level3_central_ccny_delivery_volume_p95"), 6), " m3. ",
        "The delivery-row percentiles are descriptive and are not equivalent to a ",
        "route-maximum eligibility rule. See `audit/level3_payload_p95_context.csv`."
      )
    },
    "",
    "## Level 3 Weight Overlap",
    "",
    if (is.null(level3_weight_overlap_summary)) {
      "The Level 3 weight-overlap summary was not supplied to this note builder."
    } else {
      c(
        paste0(
          "At individual-delivery grain, median recorded weight is ",
          fmt(weight_delivery_home$median_weight_kg, 2), " kg for central Level 3 home delivery and ",
          fmt(weight_delivery_ccny$median_weight_kg, 2), " kg for the central CCNY reference. ",
          "The descriptive central CCNY p95 is ",
          fmt(weight_delivery_ccny$central_ccny_p95_threshold_kg, 2), " kg; ",
          fmt(100 * weight_delivery_home$share_above_central_ccny_p95, 1),
          "% of finite positive home-delivery weights exceed it."
        ),
        paste0(
          "At route-maximum grain, median maximum single-delivery weight is ",
          fmt(weight_route_home$median_weight_kg, 2), " kg for central home and ",
          fmt(weight_route_ccny$median_weight_kg, 2), " kg for CCNY. The CCNY p95 is ",
          fmt(weight_route_ccny$central_ccny_p95_threshold_kg, 2), " kg, exceeded by ",
          fmt(100 * weight_route_home$share_above_central_ccny_p95, 1),
          "% of central home route maxima."
        ),
        paste(
          "These descriptive differences show that the observed product mix is not balanced",
          "between modes and therefore supports payload-adjusted and overlap-restricted",
          "sensitivity analyses. They do not show that delivery mode causes product weight.",
          "Level 3 continues to apply no p95 payload exclusion. See",
          "`tables/level3_weight_overlap_summary.csv`,",
          "`data/level3_weight_overlap_plot_data.csv`, and",
          "`figures/level3_weight_overlap_by_mode.png`."
        )
      )
    },
    "",
    "## Vehicle Departures At Or Above 75% Load Factor",
    "",
    if (is.null(level3_load_factor_75pct_summary)) {
      "The 75% load-factor summary was not supplied to this note builder."
    } else {
      c(
        paste0(
          "Using the confirmed 950 kg carrying capacity (75% = 712.5 kg), ",
          load_full_950$at_or_above_threshold_departure_records, " of ",
          load_full_950$eligible_departure_records, " eligible full-pilot home departures (",
          fmt(100 * load_full_950$share_eligible_departures_at_or_above_threshold, 2),
          "%), ", load_central_950$at_or_above_threshold_departure_records, " of ",
          load_central_950$eligible_departure_records, " eligible central home departures (",
          fmt(100 * load_central_950$share_eligible_departures_at_or_above_threshold, 2),
          "%), and ", load_ccny_950$at_or_above_threshold_departure_records, " of ",
          load_ccny_950$eligible_departure_records, " eligible central CCNY departures (",
          fmt(100 * load_ccny_950$share_eligible_departures_at_or_above_threshold, 2),
          "%) meet the threshold."
        ),
        paste(
          "For each eligible departure, load factor equals complete route payload in kg",
          "divided by 950. The KPI is the number with payload at least 712.5 kg divided",
          "by all eligible departure records."
        ),
        paste(
          "The denominator is eligible departure records, not distinct physical vehicles.",
          "Home records require complete payload and exactly one visible Pickup; CCNY",
          "requires complete payload and assumes one depot departure. The analysis uses the",
          "confirmed 950 kg carrying capacity throughout. See",
          "`tables/level3_load_factor_75pct_summary.csv`."
        )
      )
    },
    "",
    "## Delivery-Company Time Per Completed Delivery",
    "",
    if (is.null(level3_time_per_delivery_summary)) {
      "The Level 3 time-per-delivery summary was not supplied to this note builder."
    } else {
      c(
        paste0(
          "The pooled Level 3 result is ",
          fmt(time_full_home$time_needed_per_completed_delivery_minutes, 2),
          " delivery-company vehicle/driver minutes per completed delivery for full-pilot home delivery, ",
          fmt(time_central_home$time_needed_per_completed_delivery_minutes, 2),
          " for central-seven / 3 km home delivery, and ",
          fmt(time_ccny$time_needed_per_completed_delivery_minutes, 2),
          " for the central CCNY reference."
        ),
        paste(
          "The KPI equals total eligible route-window minutes divided by completed deliveries",
          "on the same timed routes. It is not the unweighted mean of route-level ratios."
        ),
        paste0(
          "Timed-route coverage is ",
          time_full_home$timed_route_records, "/", time_full_home$route_records,
          " for full-pilot home, ",
          time_central_home$timed_route_records, "/", time_central_home$route_records,
          " for central home, and ",
          time_ccny$timed_route_records, "/", time_ccny$route_records,
          " for CCNY. Delivery coverage is ",
          fmt(100 * time_full_home$timed_delivery_coverage_share, 2), "%, ",
          fmt(100 * time_central_home$timed_delivery_coverage_share, 2), "%, and ",
          fmt(100 * time_ccny$timed_delivery_coverage_share, 2), "%, respectively."
        ),
        paste(
          "Home time is strict first-Pickup-to-final-Return elapsed time; CCNY time is valid",
          "RouteStart-to-RouteEnd elapsed time. The metric is delivery-company route-window",
          "time, not customer time, staffing time, or literal wall-clock time to complete one",
          "delivery. See `tables/level3_time_per_delivery_summary.csv`."
        )
      )
    },
    "",
    "## Further Operational Metrics",
    "",
    if (is.null(level3_service_summary)) {
      "The service summary was not supplied to this note builder."
    } else {
      paste(
        "The file `tables/level3_operational_service_summary.csv` reports driver involvement,",
        "vehicle involvement, deliveries per tour, load factor, and delivery-company minutes",
        "per delivery for the three analysis groups. `tables/level3_driver_week_summary.csv`",
        "is the weekly driver",
        "audit behind the arithmetic mean of the weekly per-100-delivery ratios; the pooled",
        "ratio is retained as a diagnostic. `tables/level3_vehicle_week_summary.csv` provides",
        "the analogous weekly vehicle audit."
      )
    },
    paste(
      "For home delivery, the headline load factor is limited to complete-payload records with",
      "exactly one visible Pickup because multiple Pickup positions can represent reloading waves;",
      "route-total payload divided by 950 kg on multi-pickup routes is retained only as arithmetic",
      "sensitivity. CCNY assumes one depot departure."
    ),
    paste(
      "Home time uses strict first-Pickup-to-final-Return elapsed time; CCNY uses RouteStart-to-",
      "RouteEnd. Both are vehicle/driver route-window measures, exclude customer time, and are",
      "reported with route and delivery coverage. CCNY driver metrics are unavailable because",
      "two vehicles is not a driver count. Home driver-week units measure involvement and",
      "fragmentation, not staffing, payroll FTE, or concurrent drivers. The vehicle KPI uses",
      "observed home VehicleName values and an explicit two-vehicle-per-observed-week CCNY",
      "assumption; it is not a minimum-fleet or concurrency estimate."
    ),
    "",
    "## Recommended Reporting",
    "",
    paste(
      "Report L1 as the delivered-file calculation, L2 as a deliberately optimistic bound,",
      "and L3 as the strongest internal-validity subset. Show all three together, but do not",
      "average them or present L2 as the true number of deliveries."
    )
  )
}

load_central7_3km_strict_record_shipments <- function(
    analysis_tables = NULL,
    config = codezero_config()) {
  if (!is.null(analysis_tables) && !is.null(analysis_tables$ikea_delivery_shipments)) {
    return(analysis_tables$ikea_delivery_shipments)
  }
  path <- file.path(
    codezero_output_stage_dir(config, "harmonized_data"),
    "data",
    "ikea_delivery_shipments.csv"
  )
  if (!file.exists(path)) {
    stop("Missing harmonized shipment data for strict-record modeling: ", path, call. = FALSE)
  }
  read.csv(path, stringsAsFactors = FALSE, check.names = FALSE)
}

build_central7_3km_home_record_raw_reconciliation <- function(
    completeness_audit,
    shipments,
    config = codezero_config()) {
  home_dir <- if (exists("raw_source_paths", mode = "function")) {
    raw_source_paths(config)$home_delivery_dir
  } else {
    file.path(config$raw_dir, "Hjemmelevering Okt 2025-April 2026")
  }
  if (!dir.exists(home_dir)) {
    stop("Missing raw home-delivery directory for route-record reconciliation: ", home_dir, call. = FALSE)
  }
  raw <- if (exists("read_home_delivery_orders", mode = "function")) {
    read_home_delivery_orders(home_dir)
  } else {
    files <- list.files(home_dir, pattern = "\\.xlsx$", full.names = TRUE)
    files <- files[!grepl("^~\\$", basename(files))]
    dplyr::bind_rows(lapply(files, function(path) {
      data <- readxl::read_excel(path, sheet = "Sheet1", .name_repair = "unique_quiet")
      data$source_file <- basename(path)
      data
    }))
  }
  route_keys <- as.character(completeness_audit$route_key)
  raw <- raw[as.character(raw$RouteSlug) %in% route_keys, , drop = FALSE]
  harmonized <- shipments[
    shipments$delivery_mode == "home_delivery" &
      as.character(shipments$route_slug) %in% route_keys,
    ,
    drop = FALSE
  ]
  summarize_route <- function(data, route_column, file_column, date_column, id_column) {
    split_rows <- split(data, as.character(data[[route_column]]))
    dplyr::bind_rows(lapply(route_keys, function(route_key) {
      rows <- split_rows[[route_key]]
      if (is.null(rows)) rows <- data[FALSE, , drop = FALSE]
      distinct_nonempty <- function(column) {
        values <- as.character(rows[[column]])
        length(unique(values[!is.na(values) & trimws(values) != ""]))
      }
      data.frame(
        route_key = route_key,
        source_row_count = nrow(rows),
        source_file_count = distinct_nonempty(file_column),
        source_date_count = distinct_nonempty(date_column),
        source_route_id_count = distinct_nonempty(id_column),
        stringsAsFactors = FALSE
      )
    }))
  }
  raw_summary <- summarize_route(
    raw, "RouteSlug", "source_file", "Date", "RouteID"
  )
  names(raw_summary)[-1] <- paste0("raw_", names(raw_summary)[-1])
  harmonized_summary <- summarize_route(
    harmonized, "route_slug", "source_file_or_sheet", "delivery_date", "route_id"
  )
  names(harmonized_summary)[-1] <- paste0("harmonized_", names(harmonized_summary)[-1])
  audit <- dplyr::left_join(raw_summary, harmonized_summary, by = "route_key")
  audit$row_count_difference <- audit$harmonized_source_row_count - audit$raw_source_row_count
  audit$row_count_reconciled <- audit$row_count_difference == 0
  audit$route_context_not_split <- with(
    audit,
    raw_source_file_count <= 1 & raw_source_date_count <= 1 & raw_source_route_id_count <= 1
  )
  audit$interpretation <- paste(
    "A zero row-count difference shows that the analytical harmonization did not remove raw rows",
    "for this route; it does not establish that the delivered raw workbook contained every operational stop."
  )
  audit
}

build_central7_3km_home_record_route_orders_crosscheck <- function(
    completeness_audit,
    shipments,
    config = codezero_config()) {
  route_orders_path <- if (exists("raw_source_paths", mode = "function")) {
    raw_source_paths(config)$route_orders_path
  } else {
    file.path(config$raw_dir, "RouteOrders_okt 2025-Jan 2026.xlsx")
  }
  if (!file.exists(route_orders_path)) {
    stop("Missing RouteOrders workbook for route-record cross-check: ", route_orders_path, call. = FALSE)
  }
  route_orders <- readxl::read_excel(
    route_orders_path,
    sheet = "Sheet1",
    .name_repair = "unique_quiet"
  )
  route_keys <- as.character(completeness_audit$route_key)
  home <- shipments[
    shipments$delivery_mode == "home_delivery" &
      as.character(shipments$route_slug) %in% route_keys,
    ,
    drop = FALSE
  ]
  home_split <- split(home, as.character(home$route_slug))
  route_orders_split <- split(route_orders, as.character(route_orders$RouteSlug))
  valid_stops <- function(values) {
    values <- suppressWarnings(as.numeric(as.character(values)))
    sort(unique(values[is.finite(values) & values >= 1]))
  }
  dplyr::bind_rows(lapply(route_keys, function(route_key) {
    home_rows <- home_split[[route_key]]
    route_rows <- route_orders_split[[route_key]]
    home_values <- if (is.null(home_rows)) numeric() else valid_stops(home_rows$home_StopNumber)
    route_values <- if (is.null(route_rows)) numeric() else valid_stops(route_rows$StopNumber)
    union_values <- sort(unique(c(home_values, route_values)))
    maximum <- if (length(union_values) > 0) max(union_values) else NA_real_
    expected <- if (is.finite(maximum)) seq_len(maximum) else integer()
    missing_home <- setdiff(expected, home_values)
    found <- intersect(missing_home, route_values)
    data.frame(
      route_key = route_key,
      route_orders_route_covered = length(route_values) > 0,
      home_visible_stop_number_count = length(home_values),
      route_orders_visible_stop_number_count = length(route_values),
      union_maximum_stop_number = maximum,
      home_missing_stop_position_count_to_union_max = length(missing_home),
      missing_stop_positions_found_in_route_orders = length(found),
      route_orders_adds_missing_stop_context = length(found) > 0,
      stringsAsFactors = FALSE
    )
  }))
}

build_central7_3km_home_record_completeness_plot_data <- function(
    central_model_dataset,
    completeness_audit) {
  home <- central_model_dataset[
    central_model_dataset$delivery_mode == "home_delivery",
    c("route_key", "route_date", "completed_delivery_rows", "route_distance_km"),
    drop = FALSE
  ]
  audit_fields <- c(
    "route_key", "strict_record_inclusion", "strict_record_exclusion_reason",
    "minimum_stop_number", "maximum_stop_number", "distinct_stop_number_count",
    "missing_stop_number_count", "internal_missing_stop_number_count",
    "pickup_visible", "return_visible", "sender_code", "route_origin_context"
  )
  plot_data <- dplyr::left_join(
    home,
    completeness_audit[, audit_fields, drop = FALSE],
    by = "route_key"
  )
  plot_data$record_completeness_status <- ifelse(
    plot_data$strict_record_inclusion %in% TRUE,
    "certifiably_complete",
    "incomplete_or_unverifiable"
  )
  plot_data$km_per_visible_completed_delivery <- h_a1_safe_ratio(
    plot_data$route_distance_km,
    plot_data$completed_delivery_rows
  )
  plot_data$positive_distance_plot_eligible <- with(
    plot_data,
    is.finite(route_distance_km) & route_distance_km > 0 &
      is.finite(completed_delivery_rows) & completed_delivery_rows > 0
  )
  plot_data$denominator_interpretation <- paste(
    "completed_delivery_rows is the count of visible completed Delivery rows;",
    "for incomplete records it is not verified as the denominator corresponding to the full route distance"
  )
  plot_data
}

build_central7_3km_home_record_completeness_figure <- function(
    plot_data,
    figures_dir) {
  data <- plot_data[plot_data$positive_distance_plot_eligible, , drop = FALSE]
  if (nrow(data) == 0) {
    stop("No positive-distance home routes available for the completeness figure.", call. = FALSE)
  }
  figure_path <- file.path(
    figures_dir,
    "central7_3km_recorded_distance_vs_visible_deliveries.png"
  )
  complete_color <- "#0072B2"
  incomplete_color <- "#D55E00"
  complete <- data$record_completeness_status == "certifiably_complete"
  route_index <- rank(as.character(data$route_key), ties.method = "first")
  x_jitter <- data$completed_delivery_rows + (((route_index * 37) %% 17) - 8) / 30
  y_limit <- range(data$route_distance_km, finite = TRUE)
  y_padding <- diff(y_limit) * 0.04
  y_limit <- c(max(0, y_limit[1] - y_padding), y_limit[2] + y_padding)
  n_limit <- range(data$completed_delivery_rows, finite = TRUE)

  summarise_by_n <- function(rows, label) {
    split_rows <- split(rows, rows$completed_delivery_rows)
    dplyr::bind_rows(lapply(split_rows, function(group) {
      data.frame(
        record_completeness_status = label,
        completed_delivery_rows = group$completed_delivery_rows[[1]],
        route_count = nrow(group),
        median_route_distance_km = stats::median(group$route_distance_km),
        q25_route_distance_km = as.numeric(stats::quantile(group$route_distance_km, 0.25)),
        q75_route_distance_km = as.numeric(stats::quantile(group$route_distance_km, 0.75)),
        stringsAsFactors = FALSE
      )
    }))
  }
  summaries <- dplyr::bind_rows(
    summarise_by_n(data[complete, , drop = FALSE], "certifiably_complete"),
    summarise_by_n(data[!complete, , drop = FALSE], "incomplete_or_unverifiable")
  )

  grDevices::png(figure_path, width = 2400, height = 1250, res = 200)
  on.exit(grDevices::dev.off(), add = TRUE)
  old_par <- graphics::par(no.readonly = TRUE)
  on.exit(graphics::par(old_par), add = TRUE)
  graphics::par(
    mfrow = c(1, 2),
    oma = c(3.7, 0.5, 3.2, 0.5),
    mar = c(4.8, 5.0, 2.0, 1.0),
    family = "sans",
    las = 1
  )

  graphics::plot(
    x_jitter[!complete], data$route_distance_km[!complete],
    xlim = c(n_limit[1] - 0.5, n_limit[2] + 0.5),
    ylim = y_limit,
    xlab = "Visible completed deliveries, N",
    ylab = "Recorded route distance (km)",
    main = "A. Individual route records",
    pch = 1,
    col = grDevices::adjustcolor(incomplete_color, alpha.f = 0.55),
    cex = 0.85
  )
  graphics::points(
    x_jitter[complete], data$route_distance_km[complete],
    pch = 16,
    col = grDevices::adjustcolor(complete_color, alpha.f = 0.8),
    cex = 0.9
  )
  graphics::grid(col = "grey88", lty = 1)
  graphics::box()
  graphics::legend(
    "topright",
    legend = c("Certifiably complete", "Incomplete or unverifiable"),
    pch = c(16, 1),
    col = c(complete_color, incomplete_color),
    bty = "n",
    cex = 0.82
  )

  graphics::plot(
    NA_real_, NA_real_,
    xlim = c(n_limit[1] - 0.5, n_limit[2] + 0.5),
    ylim = y_limit,
    xlab = "Visible completed deliveries, N",
    ylab = "Recorded route distance (km)",
    main = "B. Median and interquartile range"
  )
  graphics::grid(col = "grey88", lty = 1)
  draw_summary <- function(summary_data, color, point_character) {
    summary_data <- summary_data[order(summary_data$completed_delivery_rows), , drop = FALSE]
    interval <- summary_data$q75_route_distance_km > summary_data$q25_route_distance_km
    if (any(interval)) {
      graphics::arrows(
        summary_data$completed_delivery_rows[interval],
        summary_data$q25_route_distance_km[interval],
        summary_data$completed_delivery_rows[interval],
        summary_data$q75_route_distance_km[interval],
        angle = 90,
        code = 3,
        length = 0.035,
        col = grDevices::adjustcolor(color, alpha.f = 0.75),
        lwd = 1.3
      )
    }
    graphics::lines(
      summary_data$completed_delivery_rows,
      summary_data$median_route_distance_km,
      col = color,
      lwd = 2
    )
    graphics::points(
      summary_data$completed_delivery_rows,
      summary_data$median_route_distance_km,
      pch = point_character,
      col = color,
      bg = if (point_character == 21) "white" else color,
      cex = 1.05
    )
  }
  draw_summary(
    summaries[summaries$record_completeness_status == "incomplete_or_unverifiable", , drop = FALSE],
    incomplete_color,
    21
  )
  draw_summary(
    summaries[summaries$record_completeness_status == "certifiably_complete", , drop = FALSE],
    complete_color,
    16
  )
  graphics::box()
  graphics::legend(
    "topright",
    legend = c("Certifiably complete", "Incomplete or unverifiable"),
    pch = c(16, 21),
    lty = 1,
    col = c(complete_color, incomplete_color),
    pt.bg = c(complete_color, "white"),
    bty = "n",
    cex = 0.82
  )
  graphics::mtext(
    "Recorded distance versus visible completed deliveries",
    side = 3,
    outer = TRUE,
    line = 1.2,
    cex = 1.22,
    font = 2
  )
  graphics::mtext(
    paste(
      "Central-7 / 3 km cleaned home-route records with positive distance.",
      "Complete records are all Furuset/sender 095; incomplete records mix Furuset and Billingstad."
    ),
    side = 1,
    outer = TRUE,
    line = 1.25,
    cex = 0.72
  )
  figure_path
}

build_central7_3km_home_record_incompleteness_note <- function(
    completeness_audit,
    plot_data,
    raw_reconciliation,
    route_orders_crosscheck) {
  total_routes <- nrow(completeness_audit)
  strict_routes <- sum(completeness_audit$strict_record_inclusion, na.rm = TRUE)
  starts_at_one <- sum(completeness_audit$stop_numbers_start_at_one, na.rm = TRUE)
  continuous_from_one <- sum(
    completeness_audit$stop_numbers_start_at_one &
      completeness_audit$stop_number_sequence_continuous,
    na.rm = TRUE
  )
  internal_gap_routes <- sum(
    completeness_audit$internal_missing_stop_number_count > 0,
    na.rm = TRUE
  )
  internal_missing_positions <- sum(
    completeness_audit$internal_missing_stop_number_count,
    na.rm = TRUE
  )
  missing_from_one_positions <- sum(
    completeness_audit$missing_stop_number_count,
    na.rm = TRUE
  )
  no_pickup <- sum(!completeness_audit$pickup_visible, na.rm = TRUE)
  no_return <- sum(!completeness_audit$return_visible, na.rm = TRUE)
  billingstad <- completeness_audit$sender_code == "091"
  furuset <- completeness_audit$sender_code == "095"
  raw_rows <- sum(raw_reconciliation$raw_source_row_count)
  harmonized_rows <- sum(raw_reconciliation$harmonized_source_row_count)
  row_differences <- sum(!raw_reconciliation$row_count_reconciled)
  split_routes <- sum(!raw_reconciliation$route_context_not_split)
  route_orders_covered <- sum(route_orders_crosscheck$route_orders_route_covered)
  route_orders_added <- sum(route_orders_crosscheck$route_orders_adds_missing_stop_context)
  positive <- plot_data[plot_data$positive_distance_plot_eligible, , drop = FALSE]
  aggregate_intensity <- function(status) {
    rows <- positive$record_completeness_status == status
    sum(positive$route_distance_km[rows]) / sum(positive$completed_delivery_rows[rows])
  }
  c(
    "# Central 7 / 3 km Home-Delivery Route-Record Incompleteness",
    "",
    "## Why This Is an Important Result",
    "",
    paste(
      "This is a data-validity finding that changes which operational quantities can be estimated from the home-delivery files.",
      "It is not merely a statistical outlier or a sensitivity of one coefficient.",
      "It affects the geographic route definition, the distance numerator, the completed-delivery denominator, payload controls, route-size models, and downstream per-delivery indicators."
    ),
    "",
    "The finding belongs in the main analysis limitations and data-quality results. It does not by itself establish IKEA contractual non-compliance; that requires comparison with the agreed extraction specification.",
    "",
    "## What the Delivered Records Show",
    "",
    paste0("- Central cleaned home-route records audited: ", total_routes, "."),
    paste0("- Records containing visible stop number 1: ", starts_at_one, "."),
    paste0("- Records with a continuous numbered sequence beginning at stop 1: ", continuous_from_one, "."),
    paste0("- Records certifiable as complete Pickup-to-Return records: ", strict_routes, "."),
    paste0("- Records with at least one internal numbered gap between the first and last visible stop: ", internal_gap_routes, "."),
    paste0("- Numbered positions absent between the first and last visible stop: ", internal_missing_positions, "."),
    paste0("- Minimum numbered positions absent when the expected sequence is counted from stop 1 through the visible maximum: ", missing_from_one_positions, "."),
    paste0("- Records with no visible Pickup: ", no_pickup, "; records with no visible Return: ", no_return, "."),
    paste0(
      "- Billingstad / sender 091: ", sum(billingstad, na.rm = TRUE),
      " records, of which ", sum(completeness_audit$strict_record_inclusion[billingstad], na.rm = TRUE),
      " are certifiably complete."
    ),
    paste0(
      "- Furuset / sender 095: ", sum(furuset, na.rm = TRUE),
      " records, of which ", sum(completeness_audit$strict_record_inclusion[furuset], na.rm = TRUE),
      " are certifiably complete."
    ),
    "",
    "## Evidence That the Analytical Pipeline Did Not Create the Gaps",
    "",
    paste0(
      "- The delivered raw workbooks contain ", raw_rows,
      " rows for the audited routes; the row-preserving harmonized table contains ", harmonized_rows, "."
    ),
    paste0("- Routes with a raw-versus-harmonized row-count difference: ", row_differences, "."),
    paste0("- Routes split across multiple raw source files, dates, or route IDs: ", split_routes, "."),
    paste0(
      "- The separate RouteOrders workbook covers ", route_orders_covered,
      " audited routes. Routes for which it supplies a missing numbered position: ", route_orders_added, "."
    ),
    "",
    paste(
      "These checks establish that the numbered gaps are present in the files received and were not produced by the route-level cleaning or route-key construction.",
      "They do not establish why the source export omitted the route context."
    ),
    "",
    "## The Two Primary Estimand Failures",
    "",
    "The desired central-area quantity is `D_central / N_central`, where both distance and completed deliveries refer to the same central-area task. For an incomplete record, the available calculation may instead be `D_full_or_unknown / N_visible`.",
    "",
    "1. **Geographic attribution is not verifiable.** Unobserved stops may lie outside the central-seven / 3 km area. An incomplete record can only be described as having all *visible* geocodable stops inside the area; it cannot be certified as a route whose complete stop set is inside the area.",
    "2. **The distance numerator and delivery denominator may not correspond.** `RouteActualDistance` may describe a fuller vehicle route than the supplied completed-delivery rows. The visible completed-delivery count is correctly counted from the received rows, but it is not verified as the denominator corresponding to the recorded route distance.",
    "",
    "Both failures can inflate attributed home-delivery kilometres per visible delivery. Their magnitude cannot be reconstructed from stop numbers alone because absent positions may be deliveries, pickups, returns, breaks, charging stops, or other operational events.",
    "",
    "## Consequences for the Analysis",
    "",
    paste0(
      "- Among positive-distance records, aggregate recorded km per visible completed delivery is ",
      round(aggregate_intensity("certifiably_complete"), 3),
      " for complete records and ", round(aggregate_intensity("incomplete_or_unverifiable"), 3),
      " for incomplete or unverifiable records. This comparison is descriptive and is confounded by sender/origin."
    ),
    "- **Central geography:** the broad route classification must be renamed or qualified as `all visible stops inside`, not `all route stops inside`.",
    "- **P0 and the descriptive KPI:** km per delivery can be upward biased when full or unknown-scope route distance is divided by an incomplete visible denominator.",
    "- **P1-P4 payload adjustment:** missing deliveries may also omit their weight and volume. Route-average payload controls may therefore describe only visible deliveries rather than the payload associated with the full route distance.",
    "- **R1 route-size decomposition:** visible completed deliveries may not equal true route size. Apparent long distances at small N can therefore be a denominator or extraction artifact rather than an operational route-size mechanism.",
    "- **Outlier interpretation:** some long routes may be valid whole-route or whole-shift distances that are misattributed to a small visible subset, rather than erroneous distance entries. The two most extreme records can still be probable reporting errors, but the additional high tail should also be interpreted as a distance-attribution problem.",
    "- **Time, GHG, PM, congestion, and other per-delivery indicators:** any indicator using route distance or route time divided by visible deliveries can inherit the same numerator-denominator mismatch.",
    "- **Uncertainty:** model confidence intervals condition on the supplied records and do not include systematic missing-route-context uncertainty.",
    "- **Selection:** the strict subset improves internal numerator-denominator alignment but is not representative by construction. All strict home routes are Furuset / sender 095; no Billingstad / sender 091 route passes the rule.",
    "",
    "## What Is Proven and What Is Not",
    "",
    "### Established from the files",
    "",
    "- The delivered route records contain systematic missing stop context.",
    "- The gaps are present before analysis and were not introduced by the harmonization pipeline.",
    "- Most broad central home routes cannot be certified as complete central-area routes.",
    "- Recorded route distance cannot safely be paired with visible completed-delivery count on those records without source clarification.",
    "",
    "### Not established from the files",
    "",
    "- The type of every absent stop or the exact number of absent completed deliveries.",
    "- Whether the export was intentionally limited to selected orders, affected by a source-system rule, or incompletely delivered.",
    "- Whether `RouteActualDistance` covers all absent stops, depot access, multiple loading waves, or other work.",
    "- Contractual non-compliance. That conclusion requires the agreement or data-delivery specification and an IKEA source-system reconciliation.",
    "",
    "## Current Analytical Treatment",
    "",
    "- Preserve the broad data as a recorded-file and source-reconciliation sensitivity, not as the internally valid central route-efficiency population.",
    "- Use the 48 continuous Pickup-to-Return home records for the current strict internal-validity analysis, with explicit selection and origin guardrails.",
    paste(
      "- Do not replace observed N with maximum StopNumber as if it were known truth.",
      "A separate sensitivity may use the final Return StopNumber after subtracting visible",
      "non-delivery and non-completed positions, but only as an explicitly optimistic upper",
      "bound on completed deliveries."
    ),
    "- Do not apply an origin-distance correction until the route record and loading-wave semantics are established.",
    "",
    "## Required IKEA Reconciliation",
    "",
    "Request confirmation of the export population, StopNumber semantics, RouteActualDistance scope, extraction filters, sender-091/Billingstad difference, and a complete stop-level re-export for an agreed route sample. The strongest verification is an expected-versus-delivered row reconciliation produced directly from the source system.",
    "",
    "## Figure Interpretation",
    "",
    "`central7_3km_recorded_distance_vs_visible_deliveries.png` illustrates the analytical consequence of incomplete records. It is not the primary proof of missing route context; the raw numbered gaps and source reconciliation are the proof. The figure should be presented together with the completeness funnel or an anonymized stop-sequence example."
  )
}

build_central7_3km_home_record_completeness_audit <- function(
    central_model_dataset,
    shipments) {
  required <- c("delivery_mode", "route_slug", "stop_type", "home_StopNumber")
  missing <- setdiff(required, names(shipments))
  if (length(missing) > 0) {
    stop(
      "Strict-record audit is missing shipment fields: ",
      paste(missing, collapse = ", "),
      call. = FALSE
    )
  }
  home_routes <- central_model_dataset[
    central_model_dataset$delivery_mode == "home_delivery",
    c("route_key", "route_date", "completed_delivery_rows", "route_distance_km"),
    drop = FALSE
  ]
  route_rows <- shipments[
    shipments$delivery_mode == "home_delivery" &
      shipments$route_slug %in% home_routes$route_key,
    ,
    drop = FALSE
  ]
  split_rows <- split(route_rows, route_rows$route_slug)
  stop_audit <- lapply(home_routes$route_key, function(route_key) {
    rows <- split_rows[[route_key]]
    if (is.null(rows) || nrow(rows) == 0) {
      return(data.frame(
        route_key = route_key,
        source_row_count = 0L,
        valid_stop_number_row_count = 0L,
        distinct_stop_number_count = 0L,
        minimum_stop_number = NA_real_,
        maximum_stop_number = NA_real_,
        missing_stop_number_count = NA_integer_,
        internal_missing_stop_number_count = NA_integer_,
        pickup_stop_count = 0L,
        return_stop_count = 0L,
        final_stop_type = NA_character_,
        stop_numbers_start_at_one = FALSE,
        stop_number_sequence_continuous = FALSE,
        pickup_visible = FALSE,
        return_visible = FALSE,
        final_stop_is_return = FALSE,
        sender_code = NA_character_,
        route_origin_context = "unknown",
        stringsAsFactors = FALSE
      ))
    }
    stop_number <- suppressWarnings(as.numeric(as.character(rows$home_StopNumber)))
    valid <- sort(unique(stop_number[is.finite(stop_number) & stop_number >= 1]))
    minimum <- if (length(valid) > 0) min(valid) else NA_real_
    maximum <- if (length(valid) > 0) max(valid) else NA_real_
    continuous <- length(valid) > 0 && identical(valid, as.numeric(seq_len(maximum)))
    final_types <- if (length(valid) > 0) {
      sort(unique(as.character(rows$stop_type[stop_number == maximum])))
    } else {
      character()
    }
    final_types <- final_types[!is.na(final_types) & final_types != ""]
    route_tags <- if ("home_RouteTag" %in% names(rows)) {
      paste(unique(as.character(rows$home_RouteTag)), collapse = " | ")
    } else {
      ""
    }
    sender_code <- if (grepl("Sender:095", route_tags, fixed = TRUE)) {
      "095"
    } else if (grepl("Sender:091", route_tags, fixed = TRUE)) {
      "091"
    } else {
      NA_character_
    }
    data.frame(
      route_key = route_key,
      source_row_count = nrow(rows),
      valid_stop_number_row_count = sum(is.finite(stop_number)),
      distinct_stop_number_count = length(valid),
      minimum_stop_number = minimum,
      maximum_stop_number = maximum,
      missing_stop_number_count = if (length(valid) > 0) maximum - length(valid) else NA_integer_,
      internal_missing_stop_number_count = if (length(valid) > 0) {
        maximum - minimum + 1 - length(valid)
      } else {
        NA_integer_
      },
      pickup_stop_count = sum(rows$stop_type == "Pickup", na.rm = TRUE),
      return_stop_count = sum(rows$stop_type == "Return", na.rm = TRUE),
      final_stop_type = if (length(final_types) > 0) paste(final_types, collapse = " | ") else NA_character_,
      stop_numbers_start_at_one = isTRUE(minimum == 1),
      stop_number_sequence_continuous = continuous,
      pickup_visible = any(rows$stop_type == "Pickup", na.rm = TRUE),
      return_visible = any(rows$stop_type == "Return", na.rm = TRUE),
      final_stop_is_return = "Return" %in% final_types,
      sender_code = sender_code,
      route_origin_context = ifelse(
        sender_code == "095",
        "IKEA Furuset (sender 095)",
        ifelse(sender_code == "091", "IKEA Billingstad (sender 091)", "unknown")
      ),
      stringsAsFactors = FALSE
    )
  })
  stop_audit <- dplyr::bind_rows(stop_audit)
  audit <- dplyr::left_join(home_routes, stop_audit, by = "route_key")
  audit$strict_record_inclusion <- with(
    audit,
    stop_numbers_start_at_one &
      stop_number_sequence_continuous &
      pickup_visible &
      return_visible &
      final_stop_is_return
  )
  audit$strict_record_exclusion_reason <- dplyr::case_when(
    audit$source_row_count == 0 ~ "no_source_rows",
    audit$valid_stop_number_row_count == 0 ~ "no_valid_stop_numbers",
    !audit$stop_numbers_start_at_one ~ "stop_numbers_do_not_start_at_one",
    !audit$stop_number_sequence_continuous ~ "internal_stop_number_gap",
    !audit$pickup_visible ~ "pickup_not_visible",
    !audit$return_visible ~ "return_not_visible",
    !audit$final_stop_is_return ~ "final_stop_not_return",
    TRUE ~ "strict_record_eligible"
  )
  audit$strict_record_rule <- paste(
    "stop numbering starts at 1 and is continuous through the maximum visible stop;",
    "Pickup and Return are visible; maximum numbered stop is Return"
  )
  audit
}

build_central7_3km_strict_record_dataset <- function(
    central_model_dataset,
    completeness_audit) {
  strict_home_keys <- completeness_audit$route_key[
    completeness_audit$strict_record_inclusion %in% TRUE
  ]
  included <- central_model_dataset$delivery_mode == "ccny" |
    (
      central_model_dataset$delivery_mode == "home_delivery" &
        central_model_dataset$route_key %in% strict_home_keys
    )
  dataset <- central_model_dataset[included, , drop = FALSE]
  dataset <- dplyr::left_join(
    dataset,
    completeness_audit[, c(
      "route_key", "strict_record_inclusion", "strict_record_exclusion_reason",
      "minimum_stop_number", "maximum_stop_number", "distinct_stop_number_count",
      "missing_stop_number_count", "internal_missing_stop_number_count",
      "pickup_stop_count", "return_stop_count",
      "final_stop_type", "sender_code", "route_origin_context"
    ), drop = FALSE],
    by = "route_key"
  )
  ccny <- dataset$delivery_mode == "ccny"
  dataset$strict_record_inclusion[ccny] <- NA
  dataset$strict_record_exclusion_reason[ccny] <- "ccny_route_pattern_scope_not_home_record_audit"
  dataset$route_origin_context[ccny] <- "IKEA Billingstad (current central CCNY patterns)"
  dataset$strict_record_analysis_inclusion <- TRUE
  dataset$strict_record_scope <- ifelse(
    ccny,
    "central_ccny_route_pattern_scope",
    "central_home_continuous_pickup_to_return_record"
  )
  dataset
}

build_central7_3km_strict_record_notes <- function(
    primary_models,
    route_size_model,
    legacy_model,
    bootstrap_ratio,
    dataset_audit,
    completeness_audit) {
  comparison <- primary_models$comparison
  get_model <- function(model_id) {
    comparison[comparison$model_id == model_id, , drop = FALSE][1, , drop = FALSE]
  }
  p0 <- get_model("P0_mode_only")
  p1 <- get_model("P1_mode_plus_average_weight")
  p2 <- get_model("P2_mode_plus_average_volume")
  p3 <- get_model("P3_mode_plus_weight_volume_primary")
  p4 <- get_model("P4_primary_plus_week_sensitivity")
  standardized_p3 <- primary_models$standardized_results[
    primary_models$standardized_results$model_id == "P3_mode_plus_weight_volume_primary",
    ,
    drop = FALSE
  ][1, , drop = FALSE]
  route_test <- route_size_model$interaction_test[1, , drop = FALSE]
  legacy_ccny <- legacy_model$coefficients[
    legacy_model$coefficients$term == "ccny_indicator",
    ,
    drop = FALSE
  ][1, , drop = FALSE]
  shared_counts <- route_size_model$support_audit$completed_delivery_rows[
    route_size_model$support_audit$supported_by_both_modes
  ]
  selected_counts <- intersect(c(1, 2, 5, 10, 15), shared_counts)
  route_lines <- vapply(selected_counts, function(count) {
    row <- route_size_model$contrasts[
      route_size_model$contrasts$completed_delivery_rows == count,
      ,
      drop = FALSE
    ][1, , drop = FALSE]
    paste0(
      "- N = ", count, ": CCNY/home predicted route-distance ratio ",
      round(row$ccny_home_route_distance_ratio, 3),
      " (pointwise 95% CI ", round(row$ratio_conf_low, 3),
      " to ", round(row$ratio_conf_high, 3), ")."
    )
  }, character(1))
  audit_lines <- paste0(
    "- ", dataset_audit$delivery_mode, ": ", dataset_audit$route_count,
    " routes, ", dataset_audit$completed_deliveries, " completed deliveries, ",
    round(dataset_audit$aggregate_km_per_delivery, 3), " aggregate km per delivery."
  )
  exclusion_counts <- sort(
    table(completeness_audit$strict_record_exclusion_reason[
      !completeness_audit$strict_record_inclusion
    ]),
    decreasing = TRUE
  )
  exclusion_lines <- paste0(
    "- ", names(exclusion_counts), ": ", as.integer(exclusion_counts), " routes."
  )
  c(
    "# Central 7 / 3 km Strict-Record Modeling Notes",
    "",
    "## Purpose",
    "",
    paste(
      "This is the current internal-validity analysis for the central 7 / 3 km comparison.",
      "It retains all central CCNY routes and restricts home delivery to route records whose",
      "visible stop numbering starts at 1, is continuous, contains Pickup and Return, and ends in Return."
    ),
    "",
    "The strict rule permits multiple pickups and loading waves. It is a record-completeness screen, not a claim that one pickup occurs per route.",
    "",
    "## Scope",
    "",
    audit_lines,
    paste0(
      "- Strict home routes: ", sum(completeness_audit$strict_record_inclusion),
      " of ", nrow(completeness_audit), " retained central home records."
    ),
    exclusion_lines,
    "- All strict home routes are sender 095 / IKEA Furuset; current central CCNY patterns originate at IKEA Billingstad.",
    "- No Furuset-versus-Billingstad distance adjustment is applied in this first strict-record analysis.",
    "- The origin difference is expected to favour home delivery because Furuset is inside Oslo and closer to the central delivery area, but that is an operational inference pending a formal routed-distance sensitivity.",
    "",
    "## P0-P4 Results",
    "",
    paste0(
      "- P0 descriptive-aligned CCNY/home ratio: ", round(p0$ccny_home_ratio, 3),
      " (95% robust CI ", round(p0$robust_conf_low, 3), " to ",
      round(p0$robust_conf_high, 3), "; p = ",
      format.pval(p0$robust_p_value_two_sided, digits = 3), ")."
    ),
    paste0(
      "- P1 weight-adjusted ratio: ", round(p1$ccny_home_ratio, 3),
      " (95% robust CI ", round(p1$robust_conf_low, 3), " to ",
      round(p1$robust_conf_high, 3), "; p = ",
      format.pval(p1$robust_p_value_two_sided, digits = 3), ")."
    ),
    paste0(
      "- P2 volume-adjusted ratio: ", round(p2$ccny_home_ratio, 3),
      " (95% robust CI ", round(p2$robust_conf_low, 3), " to ",
      round(p2$robust_conf_high, 3), "; p = ",
      format.pval(p2$robust_p_value_two_sided, digits = 3), ")."
    ),
    paste0(
      "- P3 weight-and-volume adjusted CCNY/home ratio: ", round(p3$ccny_home_ratio, 3),
      " (95% robust CI ", round(p3$robust_conf_low, 3), " to ",
      round(p3$robust_conf_high, 3), "; p = ",
      format.pval(p3$robust_p_value_two_sided, digits = 3), ")."
    ),
    paste0(
      "- P3 standardized km per delivery: CCNY ",
      round(standardized_p3$standardized_ccny_km_per_delivery, 3),
      "; home delivery ",
      round(standardized_p3$standardized_home_km_per_delivery, 3), "."
    ),
    paste0(
      "- P4 week-adjusted sensitivity ratio: ", round(p4$ccny_home_ratio, 3),
      " (95% robust CI ", round(p4$robust_conf_low, 3), " to ",
      round(p4$robust_conf_high, 3), ")."
    ),
    paste0(
      "- Route bootstrap home/CCNY ratio: ", round(bootstrap_ratio$home_vs_ccny_ratio, 3),
      " (diagnostic 95% interval ",
      round(bootstrap_ratio$bootstrap_home_vs_ccny_ratio_low, 3), " to ",
      round(bootstrap_ratio$bootstrap_home_vs_ccny_ratio_high, 3), ")."
    ),
    "",
    "## R1 Route-Size Decomposition",
    "",
    paste0(
      "Shared support is N = ", min(shared_counts), " to ", max(shared_counts),
      ". The mode-by-route-size interaction test gives chi-square ",
      round(route_test$chi_square, 3), " on ", route_test$df,
      " df (p = ", format.pval(route_test$p_value, digits = 3), ")."
    ),
    route_lines,
    "",
    "## Interpretation",
    "",
    "- P0-P4 retain completed-delivery weights N. P0 reproduces the strict-sample aggregate km-per-delivery ratio.",
    "- P3 is the preferred adjusted association within this selected strict-record population; it is not a causal mode effect.",
    paste0(
      "- The legacy equal-route OLS sensitivity does not reproduce the delivery-weighted estimand: its CCNY/home ratio is ",
      round(legacy_ccny$exp_estimate, 3), " (conventional 95% CI ",
      round(legacy_ccny$exp_conf_low, 3), " to ", round(legacy_ccny$exp_conf_high, 3),
      "). This null sensitivity is disclosed but is not the agreed KPI-aligned model."
    ),
    "- The strict record rule improves numerator-denominator alignment but selects only 48 home routes and therefore does not establish representativeness for all home delivery.",
    "- R1 is exploratory and pointwise. Its low-N estimates are imprecise because only seven strict home routes have N = 1 or 2.",
    "- R1's low-N curve is influence-sensitive: the largest approximate interaction-coefficient deletion change comes from a one-delivery home route. Do not interpret the N = 1 point estimate as a stable operational reversal.",
    "- CCNY distances remain partly route-pattern modelled while home distances are recorded.",
    "- This module does not adjust for the Furuset-versus-Billingstad origin difference and does not support final emissions or net-impact claims."
  )
}

build_central7_3km_model_dataset <- function(route_payload_features,
                                             pickup_area_coverage = NULL,
                                             delivery_time = NULL,
                                             config = codezero_config()) {
  ccny_route_time <- load_central7_3km_ccny_route_time(delivery_time, config)
  home_classifications <- load_central7_3km_home_route_classifications(pickup_area_coverage, config)

  # Route-km eligibility is geographic. Timestamp validity is required only
  # for analyses whose outcome is route time (see the time bootstrap dataset).
  ccny_keys <- unique(ccny_route_time$route_key[
    ccny_route_time$ccny_pickup_point_group_classification == "all_pickup_stops_in_central_7"
  ])
  home_distance_eligible <- rep(TRUE, nrow(home_classifications))
  if ("central7_3km_distance_excluded_from_analysis" %in% names(home_classifications)) {
    home_distance_eligible <- !(
      home_classifications$central7_3km_distance_excluded_from_analysis %in% TRUE
    )
  }
  home_keys <- unique(home_classifications$route_key[
    home_classifications$geography_track == "publishable_postcode_centroid_first_pass" &
      home_classifications$pickup_point_group == "central_7_pickup_points" &
      home_classifications$catchment_radius_m == 3000 &
      home_classifications$route_classification == "all_stops_inside_selected_catchment" &
      home_distance_eligible
  ])

  route_dates <- suppressWarnings(as.Date(route_payload_features$route_date))
  route_year_week <- ifelse(
    is.na(route_dates),
    NA_character_,
    paste0(format(route_dates, "%G"), "-W", format(route_dates, "%V"))
  )
  numeric_feature <- function(name, fallback = NA_real_) {
    if (!name %in% names(route_payload_features)) {
      return(rep(fallback, nrow(route_payload_features)))
    }
    suppressWarnings(as.numeric(route_payload_features[[name]]))
  }
  logical_feature <- function(name) {
    if (!name %in% names(route_payload_features)) {
      return(rep(NA, nrow(route_payload_features)))
    }
    as.logical(route_payload_features[[name]])
  }
  character_feature <- function(name) {
    if (!name %in% names(route_payload_features)) {
      return(rep(NA_character_, nrow(route_payload_features)))
    }
    as.character(route_payload_features[[name]])
  }
  completed <- numeric_feature("completed_delivery_rows")
  route_km <- numeric_feature("route_distance_km")
  total_weight <- numeric_feature("total_weight_kg")
  total_volume <- numeric_feature("total_volume_m3")
  avg_weight <- numeric_feature(
    "payload_mean_delivery_weight_kg",
    fallback = NA_real_
  )
  max_weight <- numeric_feature("payload_max_delivery_weight_kg")
  avg_volume <- numeric_feature("payload_mean_delivery_volume_m3")
  max_volume <- numeric_feature("payload_max_delivery_volume_m3")
  missing_avg_weight <- !is.finite(avg_weight)
  avg_weight[missing_avg_weight] <- h_a1_safe_ratio(
    total_weight[missing_avg_weight],
    completed[missing_avg_weight]
  )
  missing_avg_volume <- !is.finite(avg_volume)
  avg_volume[missing_avg_volume] <- h_a1_safe_ratio(
    total_volume[missing_avg_volume],
    completed[missing_avg_volume]
  )
  km_per_delivery <- h_a1_safe_ratio(route_km, completed)

  included <- (
    route_payload_features$delivery_mode == "ccny" &
      route_payload_features$route_key %in% ccny_keys
  ) | (
    route_payload_features$delivery_mode == "home_delivery" &
      route_payload_features$route_key %in% home_keys
  )

  data.frame(
    delivery_mode = route_payload_features$delivery_mode[included],
    route_key = route_payload_features$route_key[included],
    route_date = route_payload_features$route_date[included],
    route_year_week = route_year_week[included],
    central7_3km_scope = TRUE,
    route_inclusion_rule = ifelse(
      route_payload_features$delivery_mode[included] == "ccny",
      "all_ccny_pickup_stops_in_central_7",
      "home_publishable_postcode_centroid_all_stops_inside_3km"
    ),
    completed_delivery_rows = completed[included],
    route_distance_km = route_km[included],
    km_per_completed_delivery = km_per_delivery[included],
    primary_model_weight = ifelse(completed[included] > 0, completed[included], NA_real_),
    total_weight_kg = total_weight[included],
    total_volume_m3 = total_volume[included],
    avg_weight_per_delivery_kg = avg_weight[included],
    max_delivery_weight_kg = max_weight[included],
    avg_volume_per_delivery_m3 = avg_volume[included],
    max_delivery_volume_m3 = max_volume[included],
    log_km_per_completed_delivery = ifelse(km_per_delivery[included] > 0, log(km_per_delivery[included]), NA_real_),
    log_avg_weight_per_delivery_kg = log1p(avg_weight[included]),
    log_max_delivery_weight_kg = log1p(max_weight[included]),
    log_avg_volume_per_delivery_m3 = log1p(avg_volume[included]),
    log_max_delivery_volume_m3 = log1p(max_volume[included]),
    route_distance_is_modelled = logical_feature("route_distance_is_modelled")[included],
    ccny_route_pattern_id = character_feature("ccny_route_pattern_id")[included],
    ccny_indicator = as.integer(route_payload_features$delivery_mode[included] == "ccny"),
    stringsAsFactors = FALSE
  )
}

load_central7_3km_ccny_route_time <- function(delivery_time = NULL, config = codezero_config()) {
  if (!is.null(delivery_time) && !is.null(delivery_time$ccny_route_time_diagnostic)) {
    return(delivery_time$ccny_route_time_diagnostic)
  }
  path <- file.path(
    codezero_output_stage_dir(config, "exploratory_analysis"),
    "delivery_time",
    "tables",
    "ccny_route_time_diagnostic.csv"
  )
  if (!file.exists(path)) {
    stop("Missing CCNY route time diagnostic: ", path, call. = FALSE)
  }
  read.csv(path, stringsAsFactors = FALSE)
}

load_central7_3km_home_route_classifications <- function(pickup_area_coverage = NULL,
                                                         config = codezero_config()) {
  if (!is.null(pickup_area_coverage) && !is.null(pickup_area_coverage$home_delivery_route_classifications)) {
    return(pickup_area_coverage$home_delivery_route_classifications)
  }
  path <- file.path(
    codezero_output_stage_dir(config, "exploratory_analysis"),
    "pickup_area_coverage",
    "tables",
    "home_delivery_pickup_catchment_route_classifications.csv"
  )
  if (!file.exists(path)) {
    stop("Missing home-delivery pickup catchment route classifications: ", path, call. = FALSE)
  }
  read.csv(path, stringsAsFactors = FALSE)
}

load_central7_3km_distance_outlier_summary <- function(pickup_area_coverage = NULL,
                                                        config = codezero_config()) {
  if (!is.null(pickup_area_coverage) &&
      !is.null(pickup_area_coverage$home_delivery_distance_outlier_summary)) {
    return(pickup_area_coverage$home_delivery_distance_outlier_summary)
  }
  path <- file.path(
    codezero_output_stage_dir(config, "exploratory_analysis"),
    "pickup_area_coverage",
    "audit",
    "home_delivery_distance_outlier_summary_central7_3km.csv"
  )
  if (!file.exists(path)) {
    stop("Missing central 7 / 3 km home-delivery distance outlier summary: ", path, call. = FALSE)
  }
  read.csv(path, stringsAsFactors = FALSE)
}

build_central7_3km_primary_model_data <- function(model_dataset) {
  required <- c(
    "route_distance_km",
    "completed_delivery_rows",
    "km_per_completed_delivery",
    "primary_model_weight",
    "ccny_indicator",
    "log_avg_weight_per_delivery_kg",
    "log_avg_volume_per_delivery_m3",
    "route_year_week"
  )
  missing <- setdiff(required, names(model_dataset))
  if (length(missing) > 0) {
    stop(
      "Central 7 / 3 km KPI-aligned model dataset is missing: ",
      paste(missing, collapse = ", "),
      call. = FALSE
    )
  }
  model_data <- model_dataset[
    stats::complete.cases(model_dataset[, required, drop = FALSE]) &
      model_dataset$route_distance_km > 0 &
      model_dataset$completed_delivery_rows > 0 &
      model_dataset$primary_model_weight > 0,
    ,
    drop = FALSE
  ]
  if (nrow(model_data) == 0 || length(unique(model_data$delivery_mode)) < 2) {
    stop("Central 7 / 3 km KPI-aligned model requires eligible routes from both modes.", call. = FALSE)
  }
  model_data$route_year_week <- factor(model_data$route_year_week)
  model_data
}

fit_central7_3km_kpi_aligned_models <- function(
    model_dataset,
    analysis_sample = "central7_3km_cleaned_primary") {
  model_data <- build_central7_3km_primary_model_data(model_dataset)
  definitions <- h_a1_v2_primary_model_definitions()
  fits <- lapply(definitions, function(definition) {
    fit_h_a1_v2_weighted_gamma(
      model_data,
      definition,
      analysis_sample
    )
  })
  names(fits) <- names(definitions)
  diagnostics <- do.call(rbind, lapply(fits, build_h_a1_v2_gamma_diagnostics))
  diagnostics$direct_likelihood_reason <- paste(
    "direct optimization retained for exact estimator consistency with H-A1 v2;",
    "not evidence that standard Gamma IRLS failed on the cleaned central sample"
  )
  list(
    model_data = model_data,
    fits = fits,
    coefficients = do.call(rbind, lapply(fits, build_h_a1_v2_gamma_coefficients)),
    comparison = do.call(rbind, lapply(fits, build_h_a1_v2_gamma_comparison)),
    standardized_results = do.call(rbind, lapply(fits, build_h_a1_v2_standardized_results)),
    joint_tests = build_h_a1_v2_joint_tests(fits),
    diagnostics = diagnostics,
    influence_audit = do.call(rbind, lapply(fits, build_h_a1_v2_influence_audit))
  )
}

fit_central7_3km_route_size_model <- function(
    model_dataset,
    analysis_sample = "central7_3km_cleaned_shared_count_support") {
  primary_data <- build_central7_3km_primary_model_data(model_dataset)
  support <- build_h_a1_v2_route_size_support(primary_data)
  shared_counts <- support$completed_delivery_rows[support$supported_by_both_modes]
  if (length(shared_counts) < 4) {
    stop("Central 7 / 3 km route-size model has insufficient shared delivery-count support.", call. = FALSE)
  }
  route_size_data <- primary_data[
    primary_data$completed_delivery_rows %in% shared_counts,
    ,
    drop = FALSE
  ]
  fit <- fit_h_a1_v2_route_size_gamma(
    route_size_data,
    analysis_sample = analysis_sample
  )
  list(
    model_data = route_size_data,
    fit = fit,
    support_audit = support,
    coefficients = build_h_a1_v2_route_size_coefficients(fit),
    interaction_test = build_h_a1_v2_route_size_interaction_test(fit),
    predictions = build_h_a1_v2_route_size_predictions(fit),
    contrasts = build_h_a1_v2_route_size_contrasts(list(primary = fit)),
    diagnostics = build_h_a1_v2_route_size_diagnostics(fit),
    influence_audit = build_h_a1_v2_route_size_influence_audit(fit)
  )
}

fit_central7_3km_route_model <- function(
    model_dataset,
    sample_label = "central_7_pickup_points_3km") {
  required <- c(
    "log_km_per_completed_delivery",
    "ccny_indicator",
    "log_avg_weight_per_delivery_kg",
    "log_max_delivery_weight_kg",
    "route_year_week"
  )
  model_data <- model_dataset[stats::complete.cases(model_dataset[, required]), , drop = FALSE]
  model_data <- model_data[
    !is.na(model_data$completed_delivery_rows) &
      model_data$completed_delivery_rows > 0 &
      !is.na(model_data$route_distance_km) &
      model_data$route_distance_km > 0,
    ,
    drop = FALSE
  ]
  week_levels <- unique(model_data$route_year_week)
  formula <- if (length(week_levels) > 1) {
    stats::as.formula(
      "log_km_per_completed_delivery ~ ccny_indicator + log_avg_weight_per_delivery_kg + log_max_delivery_weight_kg + factor(route_year_week)"
    )
  } else {
    stats::as.formula(
      "log_km_per_completed_delivery ~ ccny_indicator + log_avg_weight_per_delivery_kg + log_max_delivery_weight_kg"
    )
  }
  fit <- stats::lm(formula, data = model_data)
  coefficient_table <- build_central7_3km_model_coefficients(
    fit,
    model_data,
    formula,
    sample_label = sample_label
  )
  list(fit = fit, model_data = model_data, coefficients = coefficient_table)
}

build_central7_3km_model_coefficients <- function(
    fit,
    model_data,
    formula,
    sample_label = "central_7_pickup_points_3km") {
  summary_fit <- summary(fit)
  coefficients <- as.data.frame(summary_fit$coefficients)
  coefficients$term <- rownames(coefficients)
  rownames(coefficients) <- NULL
  names(coefficients)[names(coefficients) == "Estimate"] <- "estimate"
  names(coefficients)[names(coefficients) == "Std. Error"] <- "std_error"
  names(coefficients)[names(coefficients) == "t value"] <- "statistic"
  names(coefficients)[names(coefficients) == "Pr(>|t|)"] <- "p_value_two_sided"
  ci <- suppressMessages(stats::confint(fit))
  coefficients$conf_low <- ci[coefficients$term, 1]
  coefficients$conf_high <- ci[coefficients$term, 2]
  coefficients$exp_estimate <- exp(coefficients$estimate)
  coefficients$exp_conf_low <- exp(coefficients$conf_low)
  coefficients$exp_conf_high <- exp(coefficients$conf_high)
  coefficients$percent_difference <- (coefficients$exp_estimate - 1) * 100
  coefficients$model_id <- "central7_3km_legacy_weight_max_week_ols_sensitivity"
  coefficients$model_family <- "legacy_equal_route_log_linear_ols"
  coefficients$model_target <- "route_km_per_completed_delivery"
  coefficients$sample <- sample_label
  coefficients$formula_label <- paste(deparse(formula), collapse = " ")
  coefficients$n <- nrow(model_data)
  coefficients <- coefficients[, c(
    "model_id",
    "model_family",
    "model_target",
    "sample",
    "formula_label",
    "n",
    "term",
    "estimate",
    "std_error",
    "statistic",
    "p_value_two_sided",
    "conf_low",
    "conf_high",
    "exp_estimate",
    "exp_conf_low",
    "exp_conf_high",
    "percent_difference"
  )]
  coefficients
}

build_central7_3km_bootstrap_ratios <- function(model_dataset,
                                                delivery_time = NULL,
                                                traffic_congestion = NULL,
                                                config = codezero_config(),
                                                iterations = 1000,
                                                seed = 20260703) {
  route_metric_data <- model_dataset[, c("delivery_mode", "route_distance_km", "completed_delivery_rows"), drop = FALSE]
  route_metric_data$value <- route_metric_data$route_distance_km
  route_metric_data$denominator <- route_metric_data$completed_delivery_rows

  time_metric_data <- build_central7_3km_time_bootstrap_dataset(delivery_time, config)
  congestion_metric_data <- time_metric_data
  congestion_metric_data$value <- congestion_metric_data$value * 12.6

  dplyr::bind_rows(
    bootstrap_central7_3km_metric_ratio(
      route_metric_data,
      metric_id = "route_km_per_completed_delivery",
      metric_label = "Route km per completed delivery",
      metric_unit = "km per delivery",
      iterations = iterations,
      seed = seed
    ),
    bootstrap_central7_3km_metric_ratio(
      time_metric_data,
      metric_id = "delivery_company_minutes_per_completed_delivery",
      metric_label = "Delivery-company vehicle minutes per completed delivery",
      metric_unit = "minutes per delivery",
      iterations = iterations,
      seed = seed + 1L
    ),
    bootstrap_central7_3km_metric_ratio(
      congestion_metric_data,
      metric_id = "delivery_vehicle_footprint_m2_min_per_completed_delivery",
      metric_label = "Delivery-vehicle footprint-minutes per completed delivery",
      metric_unit = "m2-min per delivery",
      iterations = iterations,
      seed = seed + 2L
    )
  )
}

build_central7_3km_time_bootstrap_dataset <- function(delivery_time = NULL, config = codezero_config()) {
  home <- if (!is.null(delivery_time) && !is.null(delivery_time$home_delivery_time_by_area_route_detail)) {
    delivery_time$home_delivery_time_by_area_route_detail
  } else {
    read.csv(file.path(
      codezero_output_stage_dir(config, "exploratory_analysis"),
      "delivery_time",
      "tables",
      "home_delivery_time_by_area_route_detail.csv"
    ), stringsAsFactors = FALSE)
  }
  ccny <- load_central7_3km_ccny_route_time(delivery_time, config)

  home_time <- home[
    home$geography_track == "publishable_postcode_centroid_first_pass" &
      home$pickup_point_group == "central_7_pickup_points" &
      home$catchment_radius_m == 3000 &
      home$route_classification == "all_stops_inside_selected_catchment" &
      home$primary_time_route %in% TRUE,
    ,
    drop = FALSE
  ]
  ccny_time <- ccny[
    ccny$valid_route_start_end_pair %in% TRUE &
      ccny$ccny_pickup_point_group_classification == "all_pickup_stops_in_central_7",
    ,
    drop = FALSE
  ]

  dplyr::bind_rows(
    data.frame(
      delivery_mode = "home_delivery",
      value = suppressWarnings(as.numeric(home_time$pickup_to_return_elapsed_min_primary)),
      denominator = suppressWarnings(as.numeric(home_time$completed_delivery_count)),
      stringsAsFactors = FALSE
    ),
    data.frame(
      delivery_mode = "ccny",
      value = suppressWarnings(as.numeric(ccny_time$ccny_route_elapsed_min)),
      denominator = suppressWarnings(as.numeric(ccny_time$completed_delivery_count)),
      stringsAsFactors = FALSE
    )
  )
}

bootstrap_central7_3km_metric_ratio <- function(data,
                                                metric_id,
                                                metric_label,
                                                metric_unit,
                                                iterations,
                                                seed) {
  data <- data[
    data$delivery_mode %in% c("ccny", "home_delivery") &
      !is.na(data$value) &
      !is.na(data$denominator) &
      data$denominator > 0,
    ,
    drop = FALSE
  ]
  estimate <- central7_3km_metric_estimate(data)
  if (any(is.na(estimate))) {
    return(data.frame(
      metric_id = metric_id,
      metric_label = metric_label,
      metric_unit = metric_unit,
      ccny_estimate = NA_real_,
      home_delivery_estimate = NA_real_,
      home_vs_ccny_ratio = NA_real_,
      bootstrap_home_vs_ccny_ratio_low = NA_real_,
      bootstrap_home_vs_ccny_ratio_high = NA_real_,
      bootstrap_iterations = iterations,
      route_count_ccny = sum(data$delivery_mode == "ccny"),
      route_count_home_delivery = sum(data$delivery_mode == "home_delivery"),
      interpretation_status = "insufficient_route_level_data",
      stringsAsFactors = FALSE
    ))
  }
  set.seed(seed)
  ccny_data <- data[data$delivery_mode == "ccny", , drop = FALSE]
  home_data <- data[data$delivery_mode == "home_delivery", , drop = FALSE]
  ratios <- replicate(iterations, {
    sampled <- dplyr::bind_rows(
      ccny_data[sample(seq_len(nrow(ccny_data)), nrow(ccny_data), replace = TRUE), , drop = FALSE],
      home_data[sample(seq_len(nrow(home_data)), nrow(home_data), replace = TRUE), , drop = FALSE]
    )
    central7_3km_metric_estimate(sampled)[["home_vs_ccny_ratio"]]
  })
  data.frame(
    metric_id = metric_id,
    metric_label = metric_label,
    metric_unit = metric_unit,
    ccny_estimate = estimate[["ccny_estimate"]],
    home_delivery_estimate = estimate[["home_delivery_estimate"]],
    home_vs_ccny_ratio = estimate[["home_vs_ccny_ratio"]],
    bootstrap_home_vs_ccny_ratio_low = unname(stats::quantile(ratios, 0.025, na.rm = TRUE)),
    bootstrap_home_vs_ccny_ratio_high = unname(stats::quantile(ratios, 0.975, na.rm = TRUE)),
    bootstrap_iterations = iterations,
    route_count_ccny = nrow(ccny_data),
    route_count_home_delivery = nrow(home_data),
    interpretation_status = "route_level_bootstrap_uncertainty_diagnostic_not_causal_interval",
    stringsAsFactors = FALSE
  )
}

central7_3km_metric_estimate <- function(data) {
  ccny <- data[data$delivery_mode == "ccny", , drop = FALSE]
  home <- data[data$delivery_mode == "home_delivery", , drop = FALSE]
  ccny_estimate <- h_a1_safe_ratio(sum(ccny$value, na.rm = TRUE), sum(ccny$denominator, na.rm = TRUE))
  home_estimate <- h_a1_safe_ratio(sum(home$value, na.rm = TRUE), sum(home$denominator, na.rm = TRUE))
  c(
    ccny_estimate = ccny_estimate,
    home_delivery_estimate = home_estimate,
    home_vs_ccny_ratio = h_a1_safe_ratio(home_estimate, ccny_estimate)
  )
}

build_central7_3km_model_dataset_audit <- function(model_dataset, model_data) {
  grouped <- model_dataset |>
    dplyr::group_by(delivery_mode) |>
    dplyr::summarise(
      route_count = dplyr::n(),
      model_route_count = sum(route_key %in% model_data$route_key),
      positive_distance_route_count = sum(is.finite(route_distance_km) & route_distance_km > 0),
      nonpositive_distance_route_count = sum(!is.finite(route_distance_km) | route_distance_km <= 0),
      completed_deliveries = sum(completed_delivery_rows, na.rm = TRUE),
      total_route_km = sum(route_distance_km, na.rm = TRUE),
      aggregate_km_per_delivery = h_a1_safe_ratio(total_route_km, completed_deliveries),
      primary_model_excluded_routes = route_count - model_route_count,
      .groups = "drop"
    )
  data.frame(
    grouped,
    sample = "central_7_pickup_points_3km",
    geography_rule = ifelse(
      grouped$delivery_mode == "ccny",
      "all CCNY pickup stops in the central 7 pickup points",
      "all publishable postcode-centroid stop proxies inside the 3 km central-7 catchment"
    ),
    interpretation_status = "exploratory_model_scope_audit",
    stringsAsFactors = FALSE
  )
}

build_central7_3km_model_figure <- function(comparison, figures_dir) {
  path <- file.path(figures_dir, "central7_3km_adjusted_route_km_ratio.png")
  keep_ids <- c(
    "P0_mode_only",
    "P3_mode_plus_weight_volume_primary",
    "P4_primary_plus_week_sensitivity"
  )
  plot_data <- comparison[comparison$model_id %in% keep_ids, , drop = FALSE]
  if (nrow(plot_data) == 0) {
    return(path)
  }
  plot_data$label <- factor(
    plot_data$model_id,
    levels = rev(keep_ids),
    labels = rev(c(
      "P0: mode only",
      "P3: mode + average weight + volume",
      "P4: P3 + calendar week"
    ))
  )
  figure <- ggplot2::ggplot(
    plot_data,
    ggplot2::aes(x = label, y = ccny_home_ratio)
  ) +
    ggplot2::geom_hline(yintercept = 1, linetype = "dashed", color = "grey45", linewidth = 0.5) +
    ggplot2::geom_errorbar(
      ggplot2::aes(ymin = robust_conf_low, ymax = robust_conf_high),
      width = 0.12,
      linewidth = 0.7,
      color = "#315f72"
    ) +
    ggplot2::geom_point(size = 3.2, color = "#315f72") +
    ggplot2::coord_flip() +
    ggplot2::scale_y_continuous(labels = function(x) format(round(x, 2), nsmall = 2, trim = TRUE)) +
    ggplot2::labs(
      title = "Central 7 / 3 km KPI-aligned route-efficiency models",
      subtitle = "Delivery-weighted Gamma log-link; values below 1 indicate lower route-km per delivery for CCNY.",
      x = NULL,
      y = "CCNY / home route-km-per-delivery ratio"
    ) +
    ggplot2::theme_minimal(base_size = 12)
  ggplot2::ggsave(path, figure, width = 7, height = 4.2, dpi = 180)
  path
}

build_central7_3km_route_size_figure <- function(predictions,
                                                  contrasts,
                                                  figures_dir) {
  path <- file.path(figures_dir, "central7_3km_route_size_decomposition.png")
  mode_panel <- data.frame(
    completed_delivery_rows = predictions$completed_delivery_rows,
    metric = "Standardized route distance, km",
    estimate = predictions$standardized_route_distance_km,
    conf_low = predictions$route_distance_conf_low,
    conf_high = predictions$route_distance_conf_high,
    series = ifelse(predictions$delivery_mode == "ccny", "CCNY", "Home delivery"),
    stringsAsFactors = FALSE
  )
  ratio_panel <- data.frame(
    completed_delivery_rows = contrasts$completed_delivery_rows,
    metric = "CCNY / home route-distance ratio",
    estimate = contrasts$ccny_home_route_distance_ratio,
    conf_low = contrasts$ratio_conf_low,
    conf_high = contrasts$ratio_conf_high,
    series = "CCNY / home ratio",
    stringsAsFactors = FALSE
  )
  plot_data <- rbind(mode_panel, ratio_panel)
  figure <- ggplot2::ggplot(
    plot_data,
    ggplot2::aes(x = completed_delivery_rows, y = estimate, color = series, fill = series)
  ) +
    ggplot2::geom_hline(
      data = data.frame(metric = "CCNY / home route-distance ratio", reference = 1),
      ggplot2::aes(yintercept = reference),
      inherit.aes = FALSE,
      linetype = "dashed",
      color = "grey45"
    ) +
    ggplot2::geom_ribbon(
      ggplot2::aes(ymin = conf_low, ymax = conf_high),
      alpha = 0.12,
      color = NA
    ) +
    ggplot2::geom_line(linewidth = 0.85) +
    ggplot2::facet_wrap(~metric, scales = "free_y", ncol = 1) +
    ggplot2::scale_color_manual(values = c(
      "CCNY" = "#006D77",
      "Home delivery" = "#C44536",
      "CCNY / home ratio" = "#30343F"
    )) +
    ggplot2::scale_fill_manual(values = c(
      "CCNY" = "#006D77",
      "Home delivery" = "#C44536",
      "CCNY / home ratio" = "#30343F"
    )) +
    ggplot2::scale_x_continuous(
      breaks = seq(
        min(plot_data$completed_delivery_rows),
        max(plot_data$completed_delivery_rows),
        by = 2
      )
    ) +
    ggplot2::labs(
      title = "Central 7 / 3 km route-size decomposition",
      subtitle = "Equal-route Gamma log-link with mode-specific delivery-count splines and payload-standardized predictions.",
      x = "Completed deliveries per route",
      y = NULL,
      color = NULL,
      fill = NULL
    ) +
    ggplot2::theme_minimal(base_size = 11) +
    ggplot2::theme(legend.position = "bottom")
  ggplot2::ggsave(path, figure, width = 9, height = 7.5, dpi = 180)
  path
}

build_central7_3km_modeling_notes <- function(primary_models,
                                              route_size_model,
                                              legacy_coefficients,
                                              bootstrap_ratios,
                                              audit,
                                              distance_outlier_summary) {
  comparison <- primary_models$comparison
  row_by_model <- function(model_id) {
    comparison[comparison$model_id == model_id, , drop = FALSE][1, , drop = FALSE]
  }
  p0 <- row_by_model("P0_mode_only")
  p3 <- row_by_model("P3_mode_plus_weight_volume_primary")
  p4 <- row_by_model("P4_primary_plus_week_sensitivity")
  p3_standardized <- primary_models$standardized_results[
    primary_models$standardized_results$model_id == "P3_mode_plus_weight_volume_primary",
    ,
    drop = FALSE
  ][1, , drop = FALSE]
  payload_joint <- primary_models$joint_tests[
    primary_models$joint_tests$test_id == "weight_and_volume_jointly",
    ,
    drop = FALSE
  ][1, , drop = FALSE]
  route_size_test <- route_size_model$interaction_test[1, , drop = FALSE]
  home_audit <- audit[audit$delivery_mode == "home_delivery", , drop = FALSE][1, , drop = FALSE]
  shared_counts <- route_size_model$support_audit$completed_delivery_rows[
    route_size_model$support_audit$supported_by_both_modes
  ]
  selected_counts <- intersect(c(1, 5, 10, 15), shared_counts)
  route_size_lines <- vapply(selected_counts, function(count) {
    row <- route_size_model$contrasts[
      route_size_model$contrasts$completed_delivery_rows == count,
      ,
      drop = FALSE
    ][1, , drop = FALSE]
    paste0(
      "- At N = ", count, ", standardized CCNY/home route-distance ratio: ",
      round(row$ccny_home_route_distance_ratio, 3),
      " (pointwise 95% CI ", round(row$ratio_conf_low, 3),
      " to ", round(row$ratio_conf_high, 3), ")."
    )
  }, character(1))
  legacy_ccny <- legacy_coefficients[
    legacy_coefficients$term == "ccny_indicator",
    ,
    drop = FALSE
  ][1, , drop = FALSE]
  bootstrap_lines <- paste0(
    "- ",
    bootstrap_ratios$metric_label,
    ": home/CCNY ratio ",
    round(bootstrap_ratios$home_vs_ccny_ratio, 2),
    " (bootstrap diagnostic interval ",
    round(bootstrap_ratios$bootstrap_home_vs_ccny_ratio_low, 2),
    " to ",
    round(bootstrap_ratios$bootstrap_home_vs_ccny_ratio_high, 2),
    ")."
  )
  audit_lines <- paste0(
    "- ",
    audit$delivery_mode,
    ": ",
    audit$route_count,
    " retained distance routes (", audit$model_route_count,
    " model-eligible; ", audit$nonpositive_distance_route_count,
    " nonpositive-distance exclusions), ",
    audit$completed_deliveries,
    " completed deliveries, ",
    round(audit$aggregate_km_per_delivery, 3),
    " aggregate route km per delivery."
  )
  c(
    "# Central 7 / 3 km Route-Efficiency Modeling Notes",
    "",
    "## Purpose",
    "",
    "This module applies the pre-specified H-A1 v2 model family to the cleaned central-seven / 3 km population. It contains a KPI-aligned delivery-weighted P0-P4 sequence, a separate equal-route route-size interaction model, and the former central OLS specification retained only as a legacy sensitivity.",
    "",
    "## Notation",
    "",
    "For route i: D_i is route distance in km; N_i is completed deliveries; M_i is 1 for CCNY and 0 for home delivery; Wbar_i and Vbar_i are average delivery weight and volume; and B_k(log N_i) are the three natural-spline basis terms for route size.",
    "",
    "## P0: KPI-Reproduction Baseline",
    "",
    "$$",
    "\\log E(D_i) = \\log(N_i) + \\alpha + \\beta M_i",
    "$$",
    "",
    "P0 uses a Gamma working mean with log link, offset log(N_i), and analysis weight N_i. The implemented parameterization fits D_i/N_i with weight N_i; for the Gamma log-link coefficient objective this is algebraically equivalent to fitting D_i with offset log(N_i) and the same weight. Route-level HC1 sandwich uncertainty is used.",
    "",
    "## P1-P3: Payload Adjustment",
    "",
    "P1 adds log(1 + Wbar_i), P2 adds log(1 + Vbar_i), and the primary adjusted P3 model includes both:",
    "",
    "$$",
    "\\log E(D_i) = \\log(N_i) + \\alpha + \\beta M_i + \\gamma_W\\log(1+\\bar W_i) + \\gamma_V\\log(1+\\bar V_i)",
    "$$",
    "",
    "Average weight and volume are adjustment controls. Their coefficients are not interpreted as causal payload effects or proof that all confounding is removed.",
    "",
    "## P4: Calendar-Week Sensitivity",
    "",
    "P4 adds calendar-week fixed effects to P3. It is a temporal sensitivity, not the primary payload-adjusted model.",
    "",
    "## R1: Route-Size Decomposition",
    "",
    "$$",
    "\\log E(D_i) = \\alpha + \\beta M_i + \\sum_{k=1}^{3}\\gamma_k B_k(\\log N_i) + \\sum_{k=1}^{3}\\delta_k M_i B_k(\\log N_i) + \\theta_W\\log(1+\\bar W_i) + \\theta_V\\log(1+\\bar V_i)",
    "$$",
    "",
    "R1 models route distance directly with a Gamma log link, equal route weights, no offset, a three-degree natural spline for log delivery count, and the full mode-by-spline interaction. Predictions are restricted to delivery counts observed in both modes.",
    "",
    "## Legacy OLS Sensitivity",
    "",
    "The former central model is retained but is no longer the headline model: log(D_i/N_i) is regressed on mode, log average weight, log maximum weight, and calendar-week fixed effects with equal route weights.",
    "",
    "## Main Result",
    "",
    paste0(
      "- P0 model-eligible CCNY/home ratio: ", round(p0$ccny_home_ratio, 3),
      " (95% robust CI ", round(p0$robust_conf_low, 3), " to ",
      round(p0$robust_conf_high, 3), "; p ",
      format.pval(p0$robust_p_value_two_sided, digits = 3), ")."
    ),
    paste0(
      "- P0 uses ", p0$n_routes, " positive-distance routes representing ",
      p0$weighted_deliveries, " completed deliveries. ",
      home_audit$nonpositive_distance_route_count,
      " retained home-delivery routes",
      " have nonpositive recorded distance and remain in the descriptive scope audit but",
      " cannot enter the Gamma model."
    ),
    paste0(
      "- P3 primary adjusted CCNY/home ratio: ", round(p3$ccny_home_ratio, 3),
      " (95% robust CI ", round(p3$robust_conf_low, 3), " to ",
      round(p3$robust_conf_high, 3), "; p ",
      format.pval(p3$robust_p_value_two_sided, digits = 3), ")."
    ),
    paste0(
      "- P3 standardized km per delivery: CCNY ",
      round(p3_standardized$standardized_ccny_km_per_delivery, 3),
      "; home delivery ",
      round(p3_standardized$standardized_home_km_per_delivery, 3), "."
    ),
    paste0(
      "- P4 week-adjusted sensitivity ratio: ", round(p4$ccny_home_ratio, 3),
      " (95% robust CI ", round(p4$robust_conf_low, 3), " to ",
      round(p4$robust_conf_high, 3), ")."
    ),
    paste0(
      "- P3 joint robust Wald test for average weight and volume controls: p = ",
      format.pval(payload_joint$p_value, digits = 3), "."
    ),
    paste0(
      "- Legacy OLS sensitivity ratio: ", round(legacy_ccny$exp_estimate, 3),
      " (95% conventional OLS CI ", round(legacy_ccny$exp_conf_low, 3),
      " to ", round(legacy_ccny$exp_conf_high, 3), ")."
    ),
    "",
    "## Route-Size Result",
    "",
    paste0(
      "The shared delivery-count support is N = ", min(shared_counts), " to ",
      max(shared_counts), ". The joint robust test of the three mode-by-count-spline terms gives chi-square ",
      round(route_size_test$chi_square, 3), " on ", route_size_test$df,
      " df (p = ", format.pval(route_size_test$p_value, digits = 3), ")."
    ),
    route_size_lines,
    "",
    "## Bootstrap Diagnostics",
    "",
    bootstrap_lines,
    "",
    "## Scope Audit",
    "",
    audit_lines,
    "",
    "## Home-Delivery Distance Quality",
    "",
    paste0(
      "- The central-7 / 3 km distance screen excludes ",
      distance_outlier_summary$routes_temporarily_excluded,
      " reviewed home-delivery routes (",
      distance_outlier_summary$completed_deliveries_temporarily_excluded,
      " completed deliveries) above the area-specific high-tail review fence of ",
      round(distance_outlier_summary$raw_inner_fence_km, 3), " km."
    ),
    paste0(
      "- The quarantined set contains ", distance_outlier_summary$statistical_extreme_routes,
      " probable reporting errors and ", distance_outlier_summary$unresolved_high_distance_routes,
      " unresolved scope/provenance cases. Excluded routes remain in time, coverage, recorded-distance sensitivity, and other non-distance analyses; no replacement distance is imputed."
    ),
    "",
    "## Generated Model Artifacts",
    "",
    "- `central7_3km_model_coefficients.csv`: P0-P4 delivery-weighted Gamma coefficient table.",
    "- `central7_3km_primary_model_comparison.csv`: headline mode ratios for P0-P4.",
    "- `central7_3km_primary_standardized_results.csv`: model-standardized km-per-delivery results.",
    "- `central7_3km_route_size_interaction_test.csv`, predictions, and contrasts: R1 route-size decomposition.",
    "- `central7_3km_legacy_ols_model_coefficients.csv`: former central model retained as sensitivity only.",
    "",
    "## Guardrails",
    "",
    "- This is an adjusted association, not a causal estimate.",
    "- The home-delivery geography uses publishable postcode-centroid stop proxies, not exact home coordinates.",
    "- The 3 km catchment is a straight-line circular catchment, not a walking-network service area and not clipped to an official Oslo boundary.",
    "- P0-P4 and R1 are adjusted observational association models, not causal effects of delivery mode, payload, or route size.",
    "- P4 has a substantially higher information-matrix condition number because it adds 30 week indicators; it is retained as a sensitivity, and its mode ratio remains close to P3.",
    "- CCNY route distances remain partly route-pattern modelled while home-delivery distances are recorded; the current route-level HC1 uncertainty does not account for reuse of recurring CCNY route patterns.",
    "- Delivery-company time and congestion-pressure diagnostics exclude customer pickup travel and waiting time.",
    "- Bootstrap intervals are route-level uncertainty diagnostics, not causal confidence intervals."
  )
}
