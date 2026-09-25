if (!requireNamespace("targets", quietly = TRUE)) {
  stop(
    "Package 'targets' is required to run the pipeline. ",
    "Install it with install.packages('targets') before calling targets::tar_make().",
    call. = FALSE
  )
}

library(targets)

source("R/00_config.R")
source("R/01_load_raw_data.R")
source("R/02_inspect_raw_data.R")
source("R/03_clean_orders.R")
source("R/04_clean_survey.R")
source("R/05_build_analysis_tables.R")
source("R/06_operational_efficiency.R")
source("R/07_customer_behavior.R")
source("R/08_emissions_scenarios.R")
source("R/09_implementation_improvements.R")
source("R/10_modeling.R")
source("R/11_visualizations.R")
source("R/12_report_helpers.R")
source("R/13_exploratory_analysis.R")
source("R/14_payload_comparability_exploration.R")
source("R/15_pickup_area_coverage.R")
source("R/16_delivery_time_diagnostic.R")
source("R/17_traffic_congestion.R")
source("R/18_store_zone_access_sensitivity.R")
source("R/19_survey_central7_reanalysis.R")
source("R/20_weekly_orders_by_delivery_mode.R")
source("R/21_customer_car_break_even.R")
source("R/22_monthly_deliveries_by_delivery_mode.R")

tar_option_set(
  packages = c("dplyr", "ggplot2", "haven", "readr", "readxl", "stringr", "tidyr")
)

list(
  tar_target(config, codezero_config()),
  tar_target(raw_data, load_raw_data(config)),
  tar_target(raw_profiles, inspect_raw_data(raw_data, config)),
  tar_target(clean_orders_data, clean_orders(raw_data, config)),
  tar_target(clean_survey_data, clean_survey(raw_data, config)),
  tar_target(analysis_tables, build_analysis_tables(clean_orders_data, clean_survey_data, config)),
  tar_target(operational_efficiency, operational_efficiency_metrics(analysis_tables, config)),
  tar_target(exploratory_analysis, run_exploratory_analysis(operational_efficiency, config)),
  tar_target(payload_comparability, run_payload_comparability_exploration(analysis_tables, operational_efficiency, config)),
  tar_target(customer_behavior, customer_behavior_metrics(analysis_tables, config, operational_efficiency)),
  tar_target(pickup_area_coverage, pickup_area_coverage_estimates(analysis_tables, customer_behavior, config)),
  tar_target(delivery_time, delivery_time_diagnostic(analysis_tables, config)),
  tar_target(traffic_congestion, delivery_vehicle_congestion_pressure(delivery_time, config)),
  tar_target(
    emissions_scenarios,
    emissions_scenarios(
      analysis_tables,
      config,
      operational_efficiency,
      payload_comparability,
      pickup_area_coverage
    )
  ),
  tar_target(implementation_improvements, implementation_improvements(analysis_tables, config)),
  tar_target(
    modeling_results,
    run_modeling(
      analysis_tables,
      payload_comparability,
      pickup_area_coverage,
      delivery_time,
      traffic_congestion,
      config
    )
  ),
  tar_target(
    store_zone_access,
    run_store_zone_access_sensitivity(analysis_tables, modeling_results, config)
  ),
  tar_target(
    survey_central7_reanalysis,
    run_survey_central7_reanalysis(
      raw_data,
      analysis_tables,
      customer_behavior,
      modeling_results,
      config
    )
  ),
  tar_target(
    weekly_orders_by_delivery_mode,
    run_weekly_orders_by_delivery_mode(modeling_results, config)
  ),
  tar_target(
    customer_car_break_even,
    run_customer_car_break_even(modeling_results, store_zone_access, config)
  ),
  tar_target(
    monthly_deliveries_by_delivery_mode,
    run_monthly_deliveries_by_delivery_mode(modeling_results, config)
  ),
  tar_target(figures, build_visualizations(analysis_tables, operational_efficiency, customer_behavior, config)),
  tar_target(
    report_inputs,
    build_report_inputs(
      analysis_tables,
      operational_efficiency,
      customer_behavior,
      emissions_scenarios,
      config,
      pickup_area_coverage,
      delivery_time,
      traffic_congestion,
      modeling_results
    )
  )
)
