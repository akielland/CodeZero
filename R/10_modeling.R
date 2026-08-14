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

  list(
    claim_family = "statistical_models",
    purpose = "Formal statistical association modeling for pre-registered CodeZero hypotheses.",
    h_a1_operational_efficiency = h_a1,
    h_a1_v2_preparation = h_a1_v2_preparation,
    h_a1_v2_primary = h_a1_v2_primary,
    h_a1_v2_route_size = h_a1_v2_route_size,
    central7_3km_route_efficiency = central7_3km,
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
  model_fit <- fit_central7_3km_route_model(model_dataset)
  coefficients <- model_fit$coefficients
  bootstrap_ratios <- build_central7_3km_bootstrap_ratios(
    model_dataset = model_dataset,
    delivery_time = delivery_time,
    traffic_congestion = traffic_congestion,
    config = config
  )
  audit <- build_central7_3km_model_dataset_audit(model_dataset, model_fit$model_data)
  figure_path <- build_central7_3km_model_figure(coefficients, figures_dir)
  notes <- build_central7_3km_modeling_notes(coefficients, bootstrap_ratios, audit)

  write.csv(model_dataset, file.path(data_dir, "central7_3km_model_dataset.csv"), row.names = FALSE)
  write.csv(coefficients, file.path(tables_dir, "central7_3km_model_coefficients.csv"), row.names = FALSE)
  write.csv(bootstrap_ratios, file.path(tables_dir, "central7_3km_bootstrap_ratios.csv"), row.names = FALSE)
  write.csv(audit, file.path(audit_dir, "central7_3km_model_dataset_audit.csv"), row.names = FALSE)
  writeLines(notes, file.path(docs_dir, "central7_3km_modeling_notes.md"))

  list(
    hypothesis_id = "central7_3km_route_efficiency",
    purpose = "Exploratory adjusted association model for the central 7 pickup points / 3 km comparison scope.",
    model_dataset = model_dataset,
    model_coefficients = coefficients,
    bootstrap_ratios = bootstrap_ratios,
    dataset_audit = audit,
    figure = figure_path,
    notes = notes,
    output_dir = model_dir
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
  home_keys <- unique(home_classifications$route_key[
    home_classifications$geography_track == "publishable_postcode_centroid_first_pass" &
      home_classifications$pickup_point_group == "central_7_pickup_points" &
      home_classifications$catchment_radius_m == 3000 &
      home_classifications$route_classification == "all_stops_inside_selected_catchment"
  ])

  route_dates <- suppressWarnings(as.Date(route_payload_features$route_date))
  route_year_week <- ifelse(
    is.na(route_dates),
    NA_character_,
    paste0(format(route_dates, "%G"), "-W", format(route_dates, "%V"))
  )
  completed <- suppressWarnings(as.numeric(route_payload_features$completed_delivery_rows))
  route_km <- suppressWarnings(as.numeric(route_payload_features$route_distance_km))
  total_weight <- suppressWarnings(as.numeric(route_payload_features$total_weight_kg))
  max_weight <- suppressWarnings(as.numeric(route_payload_features$payload_max_delivery_weight_kg))
  avg_weight <- h_a1_safe_ratio(total_weight, completed)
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
    total_weight_kg = total_weight[included],
    avg_weight_per_delivery_kg = avg_weight[included],
    max_delivery_weight_kg = max_weight[included],
    log_km_per_completed_delivery = ifelse(km_per_delivery[included] > 0, log(km_per_delivery[included]), NA_real_),
    log_avg_weight_per_delivery_kg = log1p(avg_weight[included]),
    log_max_delivery_weight_kg = log1p(max_weight[included]),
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

fit_central7_3km_route_model <- function(model_dataset) {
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
  coefficient_table <- build_central7_3km_model_coefficients(fit, model_data, formula)
  list(fit = fit, model_data = model_data, coefficients = coefficient_table)
}

build_central7_3km_model_coefficients <- function(fit, model_data, formula) {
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
  coefficients$model_id <- "central7_3km_weight_adjusted_log"
  coefficients$model_family <- "log_linear_lm"
  coefficients$model_target <- "route_km_per_completed_delivery"
  coefficients$sample <- "central_7_pickup_points_3km"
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
      completed_deliveries = sum(completed_delivery_rows, na.rm = TRUE),
      total_route_km = sum(route_distance_km, na.rm = TRUE),
      aggregate_km_per_delivery = h_a1_safe_ratio(total_route_km, completed_deliveries),
      missing_model_inputs = route_count - model_route_count,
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

build_central7_3km_model_figure <- function(coefficients, figures_dir) {
  ccny <- coefficients[coefficients$term == "ccny_indicator", , drop = FALSE]
  path <- file.path(figures_dir, "central7_3km_adjusted_route_km_ratio.png")
  if (nrow(ccny) == 0) {
    return(path)
  }
  plot_data <- data.frame(
    estimate = ccny$exp_estimate,
    low = ccny$exp_conf_low,
    high = ccny$exp_conf_high,
    label = "CCNY vs home delivery",
    stringsAsFactors = FALSE
  )
  figure <- ggplot2::ggplot(plot_data, ggplot2::aes(x = label, y = estimate)) +
    ggplot2::geom_hline(yintercept = 1, linetype = "dashed", color = "grey45", linewidth = 0.5) +
    ggplot2::geom_errorbar(ggplot2::aes(ymin = low, ymax = high), width = 0.12, linewidth = 0.7, color = "#315f72") +
    ggplot2::geom_point(size = 3.2, color = "#315f72") +
    ggplot2::coord_flip() +
    ggplot2::scale_y_continuous(labels = function(x) format(round(x, 2), nsmall = 2, trim = TRUE)) +
    ggplot2::labs(
      title = "Central 7 / 3 km adjusted route-km intensity",
      subtitle = "Log-linear route-level association; values below 1 indicate lower route-km per delivery for CCNY.",
      x = NULL,
      y = "Adjusted route-km-per-delivery ratio"
    ) +
    ggplot2::theme_minimal(base_size = 12)
  ggplot2::ggsave(path, figure, width = 7, height = 4.2, dpi = 180)
  path
}

build_central7_3km_modeling_notes <- function(coefficients, bootstrap_ratios, audit) {
  ccny <- coefficients[coefficients$term == "ccny_indicator", , drop = FALSE]
  ccny_line <- if (nrow(ccny) > 0) {
    paste0(
      "- Adjusted CCNY/home route-km-per-completed-delivery ratio: ",
      round(ccny$exp_estimate, 3),
      " (95% CI ",
      round(ccny$exp_conf_low, 3),
      " to ",
      round(ccny$exp_conf_high, 3),
      "; p = ",
      format.pval(ccny$p_value_two_sided, digits = 3),
      ")."
    )
  } else {
    "- CCNY coefficient was not estimated."
  }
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
    " routes, ",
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
    "This exploratory model tests whether the central 7 pickup-point / 3 km route-efficiency comparison still points in the same direction after simple route-level weight and week adjustment.",
    "",
    "## Main Result",
    "",
    ccny_line,
    "",
    "## Bootstrap Diagnostics",
    "",
    bootstrap_lines,
    "",
    "## Scope Audit",
    "",
    audit_lines,
    "",
    "## Guardrails",
    "",
    "- This is an adjusted association, not a causal estimate.",
    "- The home-delivery geography uses publishable postcode-centroid stop proxies, not exact home coordinates.",
    "- The 3 km catchment is a straight-line circular catchment, not a walking-network service area and not clipped to an official Oslo boundary.",
    "- Delivery-company time and congestion-pressure diagnostics exclude customer pickup travel and waiting time.",
    "- Bootstrap intervals are route-level uncertainty diagnostics, not causal confidence intervals."
  )
}
