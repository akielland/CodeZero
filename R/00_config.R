codezero_config <- function(root = ".") {
  list(
    root = normalizePath(root, mustWork = TRUE),
    raw_dir = file.path(root, "data", "raw"),
    output_dir = file.path(root, "outputs"),
    current_exploration_dir = file.path(root, "outputs", "initial_exploration"),
    expected_raw_files = c(
      "Code Zero Ordre data (Okt 2025-April 2026).xlsx",
      "RouteOrders_okt 2025-Jan 2026.xlsx",
      "Rådatafil_270326_TME.xlsx",
      "survey.sav",
      "Pick up point context.csv",
      "Sjåfør registrering av kunder Code Zero (Oct-Dec 2025)(Aggregert).csv"
    )
  )
}
