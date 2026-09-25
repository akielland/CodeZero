# CodeZero step-by-step runner.
#
# This file is intentionally written like a familiar R script. It executes the
# first pipeline stages and leaves objects in the global environment so you can
# inspect them interactively with View(), str(), names(), head(), etc.

source("R/00_config.R")
source("R/01_load_raw_data.R")
source("R/02_inspect_raw_data.R")
source("R/03_clean_orders.R")
source("R/04_clean_survey.R")
source("R/05_build_analysis_tables.R")
source("R/06_operational_efficiency.R")
source("R/07_customer_behavior.R")
source("R/08_emissions_scenarios.R")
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

config <- codezero_config()

raw_data <- load_raw_data(config)
raw_profiles <- inspect_raw_data(raw_data, config)
clean_orders_data <- clean_orders(raw_data, config)
clean_survey_data <- clean_survey(raw_data, config)
analysis_tables <- build_analysis_tables(clean_orders_data, clean_survey_data, config)
operational_efficiency <- operational_efficiency_metrics(analysis_tables, config)
exploratory_analysis <- run_exploratory_analysis(operational_efficiency, config)
payload_comparability <- run_payload_comparability_exploration(analysis_tables, operational_efficiency, config)
customer_behavior <- customer_behavior_metrics(analysis_tables, config, operational_efficiency)
pickup_area_coverage <- pickup_area_coverage_estimates(analysis_tables, customer_behavior, config)
delivery_time <- delivery_time_diagnostic(analysis_tables, config)
traffic_congestion <- delivery_vehicle_congestion_pressure(delivery_time, config)
emissions_results <- emissions_scenarios(
  analysis_tables,
  config,
  operational_efficiency,
  payload_comparability,
  pickup_area_coverage
)
modeling_results <- run_modeling(
  analysis_tables,
  payload_comparability,
  pickup_area_coverage,
  delivery_time,
  traffic_congestion,
  config
)
store_zone_access <- run_store_zone_access_sensitivity(
  analysis_tables,
  modeling_results,
  config
)
survey_central7_reanalysis <- run_survey_central7_reanalysis(
  raw_data,
  analysis_tables,
  customer_behavior,
  modeling_results,
  config
)
weekly_orders_by_delivery_mode <- run_weekly_orders_by_delivery_mode(
  modeling_results,
  config
)
customer_car_break_even <- run_customer_car_break_even(
  modeling_results,
  store_zone_access,
  config
)
monthly_deliveries_by_delivery_mode <- run_monthly_deliveries_by_delivery_mode(
  modeling_results,
  config
)
visualizations <- build_visualizations(analysis_tables, operational_efficiency, customer_behavior, config)
report_inputs <- build_report_inputs(
  analysis_tables,
  operational_efficiency,
  customer_behavior,
  emissions_results,
  config,
  pickup_area_coverage,
  delivery_time,
  traffic_congestion,
  modeling_results
)
raw_profiles$source_profile

cat("\nLoaded raw data objects:\n")
print(raw_profiles$object_profile)

cat("\nUseful objects now available:\n")
cat("- config\n")
cat("- raw_data$ccny_orders\n")
cat("- raw_data$home_delivery\n")
cat("- raw_data$route_orders\n")
cat("- raw_data$survey\n")
cat("- raw_data$pickup_context\n")
cat("- raw_data$driver_observations\n")
cat("- raw_profiles\n\n")
cat("- clean_orders_data$ccny_orders_clean\n")
cat("- clean_orders_data$ccny_route_blocks\n\n")
cat("- clean_survey_data$survey_clean\n")
cat("- clean_survey_data$pickup_context_clean\n")
cat("- clean_survey_data$driver_observations_clean\n\n")
cat("- analysis_tables$ikea_delivery_shipments_analysis_candidate\n")
cat("- analysis_tables$ikea_delivery_shipments_variable_review\n\n")
cat("- operational_efficiency$route_effort_by_mode\n")
cat("- operational_efficiency$distance_efficiency_by_mode\n")
cat("- operational_efficiency$vehicle_fuel_mix_by_mode\n\n")
cat("- exploratory_analysis$mode_summary\n")
cat("- exploratory_analysis$outlier_routes\n")
cat("- exploratory_analysis$outlier_influence_summary\n\n")
cat("- payload_comparability$route_payload_features\n")
cat("- payload_comparability$common_support_candidates\n\n")
cat("- emissions_results$electric_van_ghg_by_mode\n")
cat("- emissions_results$electric_van_ghg_assumptions\n\n")
cat("- emissions_results$delivery_van_pm_by_scope_mode\n")
cat("- emissions_results$delivery_van_pm_assumptions\n\n")
cat("- modeling_results$h_a1_operational_efficiency$model_comparison\n\n")
cat("- customer_behavior$survey_single_choice_distributions\n")
cat("- customer_behavior$survey_checkbox_distributions\n")
cat("- customer_behavior$driver_observation_summary\n\n")
cat("- pickup_area_coverage$coverage_table\n")
cat("- pickup_area_coverage$pairwise_distances\n\n")
cat("- delivery_time$home_delivery_route_time_diagnostic\n")
cat("- delivery_time$home_delivery_pickup_return_feasibility_summary\n\n")
cat("- traffic_congestion$delivery_vehicle_congestion_pressure\n")
cat("- traffic_congestion$delivery_vehicle_congestion_pressure_comparison\n\n")
cat("- store_zone_access$summary\n")
cat("- store_zone_access$comparison\n")
cat("- store_zone_access$scope_reconciliation\n\n")
cat("- survey_central7_reanalysis$descriptive_statistics\n")
cat("- weekly_orders_by_delivery_mode$weekly_table\n")
cat("- weekly_orders_by_delivery_mode$ccny_weekly_trend$model_summary\n")
cat("- customer_car_break_even$scenario_table\n\n")
cat("- monthly_deliveries_by_delivery_mode$monthly_table\n\n")
cat("- visualizations$ccny_route_distance_validation\n\n")
cat("- report_inputs$route_km_comparison\n")
cat("- report_inputs$central7_kpis\n")
cat("- report_inputs$figure_manifest\n\n")

cat("Example next commands in RStudio:\n")
cat("View(raw_data$ccny_orders)\n")
cat("names(raw_data$survey)\n")
cat("str(raw_data, max.level = 1)\n")
