library(dplyr)
library(ggplot2)
library(haven)
library(janitor)
library(readxl)
library(stringr)
library(tidyr)

source("R/00_config.R")

raw_dir <- codezero_config()$raw_dir
out_dir <- file.path("outputs", "initial_exploration")
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

read_weekly_ccny <- function(path) {
  sheets <- excel_sheets(path)
  weeks <- sheets[str_detect(sheets, "^Uke")]
  bind_rows(lapply(weeks, function(sheet) {
    df <- read_excel(path, sheet = sheet)
    if (!"OrderId" %in% names(df) || nrow(df) == 0) {
      return(NULL)
    }
    df %>% mutate(source_sheet = sheet)
  }))
}

read_home_delivery <- function(path) {
  files <- list.files(path, pattern = "\\.xlsx$", full.names = TRUE)
  files <- files[!str_detect(basename(files), "^~\\$")]
  bind_rows(lapply(files, function(file) {
    read_excel(file, sheet = "Sheet1") %>%
      mutate(source_file = basename(file))
  }))
}

safe_sum <- function(x) sum(x, na.rm = TRUE)

ccny <- read_weekly_ccny(file.path(raw_dir, "Code Zero Ordre data (Okt 2025-April 2026).xlsx"))
home <- read_home_delivery(file.path(raw_dir, "Hjemmelevering Okt 2025-April 2026"))
route_orders <- read_excel(file.path(raw_dir, "RouteOrders_okt 2025-Jan 2026.xlsx"), sheet = "Sheet1")
survey <- read_sav(file.path(raw_dir, "survey.sav"))

ccny <- ccny %>%
  mutate(
    pickup_dt = as.POSIXct(Pickup, tz = "Europe/Oslo"),
    pickup_date = as.Date(pickup_dt),
    completed = Status == "Completed"
  )

home <- home %>%
  mutate(
    date = as.Date(Date),
    completed_delivery = Status == "Completed" & StopType == "Delivery"
  )

route_orders <- route_orders %>%
  mutate(
    route_group = `Route tag (simple`,
    date = as.Date(Date),
    completed_delivery = Status == "Completed" & StopType == "Delivery"
  )

ccny_overview <- tibble(
  metric = c(
    "Source period",
    "Rows",
    "Unique orders",
    "Completed rows",
    "Completed unique orders",
    "Unique route slugs",
    "Actual kg, completed rows",
    "Actual m3, completed rows"
  ),
  value = c(
    paste(min(ccny$pickup_date, na.rm = TRUE), max(ccny$pickup_date, na.rm = TRUE), sep = " to "),
    as.character(nrow(ccny)),
    as.character(n_distinct(ccny$OrderId, na.rm = TRUE)),
    as.character(sum(ccny$completed, na.rm = TRUE)),
    as.character(n_distinct(ccny$OrderId[ccny$completed], na.rm = TRUE)),
    as.character(n_distinct(ccny$RouteSlug, na.rm = TRUE)),
    sprintf("%.0f", safe_sum(ccny$Act_kg[ccny$completed])),
    sprintf("%.1f", safe_sum(ccny$Act_m3[ccny$completed]))
  )
)

ccny_by_week <- ccny %>%
  group_by(source_sheet) %>%
  summarise(
    rows = n(),
    unique_orders = n_distinct(OrderId, na.rm = TRUE),
    completed_rows = sum(completed, na.rm = TRUE),
    actual_kg = safe_sum(Act_kg[completed]),
    actual_m3 = safe_sum(Act_m3[completed]),
    .groups = "drop"
  ) %>%
  mutate(week_num = as.integer(str_extract(source_sheet, "\\d+"))) %>%
  arrange(if_else(week_num >= 40, week_num - 53L, week_num))

home_route_level <- route_orders %>%
  filter(route_group == "Home Delivery") %>%
  group_by(RouteID) %>%
  summarise(
    completed_deliveries = sum(completed_delivery, na.rm = TRUE),
    route_km = max(`RouteActualDistance (km)`, na.rm = TRUE),
    volume_m3 = safe_sum(Volume),
    weight_kg = safe_sum(Weight),
    .groups = "drop"
  ) %>%
  filter(completed_deliveries > 0, is.finite(route_km))

ccny_route_distances <- route_orders %>%
  filter(route_group == "CCNY") %>%
  group_by(RouteSlug) %>%
  summarise(
    route_km = max(`RouteActualDistance (km)`, na.rm = TRUE),
    route_date = first(date),
    .groups = "drop"
  ) %>%
  filter(is.finite(route_km))

ccny_orders_by_route <- ccny %>%
  filter(completed, pickup_date >= as.Date("2025-10-01"), pickup_date <= as.Date("2026-01-31")) %>%
  group_by(RouteSlug) %>%
  summarise(
    completed_orders = n_distinct(OrderId, na.rm = TRUE),
    completed_rows = n(),
    actual_kg = safe_sum(Act_kg),
    actual_m3 = safe_sum(Act_m3),
    pickup_date = first(pickup_date),
    .groups = "drop"
  )

ccny_distance_matched <- ccny_orders_by_route %>%
  inner_join(ccny_route_distances, by = "RouteSlug")

route_comparison <- bind_rows(
  tibble(
    delivery_type = "CCNY",
    period = "2025-10-01 to 2026-01-31",
    routes = n_distinct(ccny_distance_matched$RouteSlug),
    completed_customer_orders = safe_sum(ccny_distance_matched$completed_orders),
    route_km = safe_sum(ccny_distance_matched$route_km),
    km_per_customer_order = route_km / completed_customer_orders,
    kg_per_customer_order = safe_sum(ccny_distance_matched$actual_kg) / completed_customer_orders,
    m3_per_customer_order = safe_sum(ccny_distance_matched$actual_m3) / completed_customer_orders,
    note = "CCNY route km matched to customer orders by RouteSlug."
  ),
  tibble(
    delivery_type = "Home delivery",
    period = "2025-10-01 to 2026-01-31",
    routes = n_distinct(home_route_level$RouteID),
    completed_customer_orders = safe_sum(home_route_level$completed_deliveries),
    route_km = safe_sum(home_route_level$route_km),
    km_per_customer_order = route_km / completed_customer_orders,
    kg_per_customer_order = safe_sum(home_route_level$weight_kg) / completed_customer_orders,
    m3_per_customer_order = safe_sum(home_route_level$volume_m3) / completed_customer_orders,
    note = "Home route km divided by completed delivery stops."
  )
) %>%
  mutate(across(where(is.numeric), ~ round(.x, 3)))

survey_summary <- tibble(
  metric = c(
    "Survey responses",
    "Satisfied or very satisfied",
    "NPS",
    "Would otherwise drive/travel to IKEA store",
    "Would otherwise choose home delivery",
    "Used walking to reach pickup point",
    "Used fossil car to reach pickup point",
    "Used electric car to reach pickup point",
    "Pickup was a dedicated trip",
    "Pickup combined with other errands",
    "Believe CCNY reduces emissions vs home delivery",
    "Believe CCNY reduces traffic vs home delivery"
  ),
  value = c(
    nrow(survey),
    {
      x <- as.numeric(survey$var106)
      sprintf("%d of %d (%.1f%%)", sum(x %in% c(4, 5), na.rm = TRUE), sum(!is.na(x) & x != 0), 100 * sum(x %in% c(4, 5), na.rm = TRUE) / sum(!is.na(x) & x != 0))
    },
    {
      x <- as.numeric(survey$var90)
      valid <- !is.na(x)
      sprintf("%.1f", 100 * (sum(x[valid] >= 9) - sum(x[valid] <= 6)) / sum(valid))
    },
    sprintf("%d of %d (%.1f%%)", sum(survey$var103O341 == 1, na.rm = TRUE), nrow(survey), 100 * mean(survey$var103O341 == 1, na.rm = TRUE)),
    sprintf("%d of %d (%.1f%%)", sum(survey$var103O342 == 1, na.rm = TRUE), nrow(survey), 100 * mean(survey$var103O342 == 1, na.rm = TRUE)),
    sprintf("%d of %d (%.1f%%)", sum(as.numeric(survey$var101O333) > 0, na.rm = TRUE), nrow(survey), 100 * mean(as.numeric(survey$var101O333) > 0, na.rm = TRUE)),
    sprintf("%d of %d (%.1f%%)", sum(as.numeric(survey$var101O322) > 0, na.rm = TRUE), nrow(survey), 100 * mean(as.numeric(survey$var101O322) > 0, na.rm = TRUE)),
    sprintf("%d of %d (%.1f%%)", sum(as.numeric(survey$var101O323) > 0, na.rm = TRUE), nrow(survey), 100 * mean(as.numeric(survey$var101O323) > 0, na.rm = TRUE)),
    sprintf("%d of %d (%.1f%%)", sum(survey$var86 == 1, na.rm = TRUE), nrow(survey), 100 * mean(survey$var86 == 1, na.rm = TRUE)),
    sprintf("%d of %d (%.1f%%)", sum(survey$var86 == 2, na.rm = TRUE), nrow(survey), 100 * mean(survey$var86 == 2, na.rm = TRUE)),
    sprintf("%d of %d (%.1f%%)", sum(survey$var71 == 3, na.rm = TRUE), nrow(survey), 100 * mean(survey$var71 == 3, na.rm = TRUE)),
    sprintf("%d of %d (%.1f%%)", sum(survey$var72 == 3, na.rm = TRUE), nrow(survey), 100 * mean(survey$var72 == 3, na.rm = TRUE))
  )
)

data_inventory <- tibble(
  source = c(
    "Code Zero Ordre data (Okt 2025-April 2026).xlsx",
    "Hjemmelevering Okt 2025-April 2026/*.xlsx",
    "RouteOrders_okt 2025-Jan 2026.xlsx",
    "survey.sav",
    "Rådatafil_270326_TME.xlsx",
    "Pick up point context.csv",
    "Sjåfør registrering av kunder Code Zero (Oct-Dec 2025)(Aggregert).csv"
  ),
  role = c(
    "CCNY customer-order and shipment detail by week",
    "Home-delivery stop and route detail by month",
    "Oct-Jan route-distance comparison source, with Home Delivery / CCNY route labels",
    "Survey response data with value labels",
    "Survey response data joined to OrderId and logistics variables",
    "Pickup point local context and public transport proximity",
    "Manual customer pickup observations by location/date"
  ),
  immediate_use = c(
    "Volume, weight, order counts, route slug matching",
    "Home delivery route km per completed delivery",
    "Route km comparison and CCNY route distances",
    "Customer counterfactuals, modes, satisfaction, NPS",
    "Order matching between survey and logistics",
    "Later spatial/accessibility analysis",
    "Later validation of customer pickup mode / no-show patterns"
  )
)

write.csv(data_inventory, file.path(out_dir, "data_inventory.csv"), row.names = FALSE)
write.csv(ccny_overview, file.path(out_dir, "ccny_overview.csv"), row.names = FALSE)
write.csv(ccny_by_week, file.path(out_dir, "ccny_by_week.csv"), row.names = FALSE)
write.csv(route_comparison, file.path(out_dir, "route_comparison_oct_jan.csv"), row.names = FALSE)
write.csv(survey_summary, file.path(out_dir, "survey_summary.csv"), row.names = FALSE)
write.csv(ccny_distance_matched, file.path(out_dir, "ccny_route_distance_matched_oct_jan.csv"), row.names = FALSE)

ggplot(route_comparison, aes(x = delivery_type, y = km_per_customer_order, fill = delivery_type)) +
  geom_col(width = 0.65, show.legend = FALSE) +
  geom_text(aes(label = round(km_per_customer_order, 1)), vjust = -0.35, size = 4) +
  scale_fill_manual(values = c("CCNY" = "#3D7C6B", "Home delivery" = "#8B5E34")) +
  labs(x = NULL, y = "Route km per completed customer order", title = "Route-Distance Efficiency, Oct-Jan") +
  theme_minimal(base_size = 12)
ggsave(file.path(out_dir, "route_km_per_order.png"), width = 7, height = 4, dpi = 180)

ccny_week_plot <- ccny_by_week %>%
  mutate(week_label = source_sheet)

ggplot(ccny_week_plot, aes(x = reorder(week_label, seq_along(week_label)), y = unique_orders, group = 1)) +
  geom_line(color = "#3D7C6B", linewidth = 0.8) +
  geom_point(color = "#3D7C6B", size = 2) +
  labs(x = "Week sheet", y = "Unique CCNY orders", title = "CCNY Orders by Week") +
  theme_minimal(base_size = 12) +
  theme(axis.text.x = element_text(angle = 45, hjust = 1))
ggsave(file.path(out_dir, "ccny_orders_by_week.png"), width = 8, height = 4, dpi = 180)

km_ccny <- route_comparison$km_per_customer_order[route_comparison$delivery_type == "CCNY"]
km_home <- route_comparison$km_per_customer_order[route_comparison$delivery_type == "Home delivery"]
km_reduction <- 100 * (1 - km_ccny / km_home)

memo <- c(
  "# CodeZero Initial Exploration",
  "",
  "## Main Early Read",
  "",
  sprintf("- For the Oct-Jan period where CCNY route distance can be matched to customer orders, CCNY uses %.2f route km per completed customer order versus %.2f for home delivery, a %.1f%% lower route-km intensity.", km_ccny, km_home, km_reduction),
  "- This is a route-distance efficiency result, not yet a full emissions result. The route data indicate different fuel/vehicle assumptions across services, so CO2 needs an explicit emissions model before we make a green-delivery claim.",
  "- The survey supports the behavioural mechanism: many CCNY users say they would otherwise have gone to an IKEA store, and many used walking/public/low-car access to the pickup point.",
  "",
  "## Evidence Generated",
  "",
  paste0("- CCNY overview: ", paste(ccny_overview$metric, ccny_overview$value, sep = " = ", collapse = "; "), "."),
  sprintf("- Route comparison table written to `%s`.", file.path(out_dir, "route_comparison_oct_jan.csv")),
  sprintf("- Survey summary table written to `%s`.", file.path(out_dir, "survey_summary.csv")),
  "",
  "## Caveats",
  "",
  "- CCNY route-distance comparison currently covers matched Oct-Jan route slugs only, while CCNY order data continues through early May.",
  "- Home-delivery distance uses route-level actual distance divided by completed delivery stops. CCNY distance uses route-level actual distance divided by customer orders assigned to that pickup-point route.",
  "- Driving to IKEA store is not yet modelled with actual origin-store distances. The first pass uses survey counterfactuals only.",
  "- Survey percentages use the labelled SPSS file (`survey.sav`), which contains 141 labelled responses. The Excel survey/logistics file has 157 rows and is useful for OrderId matching.",
  "",
  "## Recommended Next Steps",
  "",
  "1. Build an emissions model with explicit assumptions for diesel van, electric van, customer car, electric car, public transport, walking/cycling, and marginal combined-trip allocation.",
  "2. Add geography: customer postcode or coordinates to pickup point and to relevant IKEA stores to estimate avoided car kilometres.",
  "3. Reconcile CCNY route distances after January or identify whether equivalent route-distance exports exist for February-April.",
  "4. Formalize this script into an R project with `renv`, `targets`, and a parameterized report."
)
writeLines(memo, file.path(out_dir, "initial_findings.md"))

message("Wrote initial exploration outputs to: ", normalizePath(out_dir))
