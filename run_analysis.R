# CodeZero step-by-step runner.
#
# This file is intentionally written like a familiar R script. It executes the
# first pipeline stages and leaves objects in the global environment so you can
# inspect them interactively with View(), str(), names(), head(), etc.

source("R/00_config.R")
source("R/01_load_raw_data.R")
source("R/02_inspect_raw_data.R")
source("R/03_clean_orders.R")
source("R/05_build_analysis_tables.R")
source("R/06_operational_efficiency.R")
source("R/11_visualizations.R")
source("R/13_exploratory_analysis.R")
source("R/14_payload_comparability_exploration.R")

config <- codezero_config()

raw_data <- load_raw_data(config)
raw_profiles <- inspect_raw_data(raw_data, config)
clean_orders_data <- clean_orders(raw_data, config)
analysis_tables <- build_analysis_tables(clean_orders_data, clean_survey_data = NULL, config)
operational_efficiency <- operational_efficiency_metrics(analysis_tables, config)
exploratory_analysis <- run_exploratory_analysis(operational_efficiency, config)
payload_comparability <- run_payload_comparability_exploration(analysis_tables, operational_efficiency, config)
visualizations <- build_visualizations(analysis_tables, operational_efficiency, customer_behavior = NULL, config)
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
cat("- visualizations$ccny_route_distance_validation\n\n")

cat("Example next commands in RStudio:\n")
cat("View(raw_data$ccny_orders)\n")
cat("names(raw_data$survey)\n")
cat("str(raw_data, max.level = 1)\n")
