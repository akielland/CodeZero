# Weekly Completed Orders By Delivery Mode

This folder contains the publication-facing weekly order-count table and figure for the current primary Level 3 comparison.

- CCNY: 204 central-seven reference routes with 2,025 verified completed-delivery positions.
- Home delivery: 48 central 3 km Level 3 routes with 347 verified completed-delivery positions.
- `tables/weekly_completed_orders_by_delivery_mode.csv` contains the exact weekly counts.
- `figures/weekly_completed_orders_by_delivery_mode.png` visualizes the weekly series.
- `tables/ccny_weekly_delivery_trend_models.csv` reports the exploratory CCNY weekly trend models and specification sensitivities.
- `figures/ccny_weekly_completed_delivery_trend.png` shows the observed CCNY weekly counts and the primary negative-binomial trend.
- `docs/weekly_completed_orders_by_delivery_mode_notes.md` records definitions and limitations.

The counts describe the selected analytical population, not all service demand. Blank cells mean that no route meeting the selected Level 3 definition was observed for that mode-week; blanks are not imputed as zero.
