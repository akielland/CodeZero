clean_orders <- function(raw_data, config = codezero_config()) {
  list(
    purpose = "Clean CCNY, home delivery, and route-order datasets while preserving row grain.",
    expected_outputs = c(
      "outputs/03_cleaning_checks/order_grain_checks.csv",
      "outputs/04_canonical_tables/orders_clean.csv",
      "outputs/04_canonical_tables/routes_clean.csv"
    )
  )
}
