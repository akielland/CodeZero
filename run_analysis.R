# CodeZero step-by-step runner.
#
# This file is intentionally written like a familiar R script. It executes the
# first pipeline stages and leaves objects in the global environment so you can
# inspect them interactively with View(), str(), names(), head(), etc.

source("R/00_config.R")
source("R/01_load_raw_data.R")
source("R/02_inspect_raw_data.R")
source("R/03_clean_orders.R")

config <- codezero_config()

raw_data <- load_raw_data(config)
raw_profiles <- inspect_raw_data(raw_data, config)
clean_orders_data <- clean_orders(raw_data, config)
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

cat("Example next commands in RStudio:\n")
cat("View(raw_data$ccny_orders)\n")
cat("names(raw_data$survey)\n")
cat("str(raw_data, max.level = 1)\n")
