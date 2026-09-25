# Weekly Completed Orders By Delivery Mode

## Scope And Count Definition

The table and figure use the current primary Level 3 comparison: central-seven CCNY and central 3 km home delivery. An order is counted as one verified completed-delivery position, the operational denominator used as N in the Level 3 route analysis.

The survey correction from 141 to 122 respondents does not itself change operational order counts. This output uses the operational central-seven scope, which already excludes Ullern, Rosenholm, and Hauketo.

## Descriptive Results

- CCNY contributes 2025 completed orders across 29 observed weeks (mean 69.8, median 67.0, range 12-110 per observed week).
- Home delivery contributes 347 completed orders across 21 observed weeks (mean 16.5, median 17.0, range 3-43 per observed week).

## Exploratory CCNY Weekly Trend Model

The primary negative-binomial model uses all 29 consecutive observed CCNY weeks and estimates a 1.38% multiplicative increase per week (rate ratio 1.0138; 95% CI 0.9993 to 1.0285; p = 0.063).
The unadjusted quasi-Poisson sensitivity estimates 1.50% per week (p = 0.037), while ordinary linear regression estimates 1.03 additional deliveries per week (95% CI 0.07 to 2.00; p = 0.036).
A negative-binomial sensitivity marking the four ISO weeks that contain Norwegian national holidays estimates 1.71% per week (rate ratio 1.0171; 95% CI 1.0036 to 1.0308; p = 0.013). The holiday indicator is not a verified operating-day schedule and is not used as an exposure offset.
All specifications point upward, but whether the conventional 0.05 threshold is crossed depends on model family and holiday handling. The result is therefore an exploratory temporal association rather than a claim-ready adoption effect.

## Interpretation Guardrails

The home series is sparse because it includes only continuous Pickup-to-Return Level 3 records inside the central 3 km comparison area. The CCNY reference does not have an analogous home-specific StopNumber completeness screen.

A blank mode-week means that no route meeting the selected analytical definition was observed in that week. It is not treated as zero service. The chart therefore describes the selected analytical sample and must not be interpreted as total weekly market demand, mode share, or a causal trend.

## Outputs

- `tables/weekly_completed_orders_by_delivery_mode.csv`
- `tables/ccny_weekly_delivery_trend_data.csv`
- `tables/ccny_weekly_delivery_trend_models.csv`
- `figures/weekly_completed_orders_by_delivery_mode.png`
- `figures/ccny_weekly_completed_delivery_trend.png`
