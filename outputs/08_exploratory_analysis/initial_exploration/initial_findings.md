---
output:
  pdf_document: default
  html_document: default
---
# CodeZero Initial Exploration

## Main Early Read

- For the Oct-Jan period where CCNY route distance can be matched to customer orders, CCNY uses 5.86 route km per completed customer order versus 14.74 for home delivery, a 60.2% lower route-km intensity.
- This is a route-distance efficiency result, not yet a full emissions result. The route data indicate different fuel/vehicle assumptions across services, so CO2 needs an explicit emissions model before we make a green-delivery claim.
- The survey supports the behavioural mechanism: many CCNY users say they would otherwise have gone to an IKEA store, and many used walking/public/low-car access to the pickup point.

## Evidence Generated

- CCNY overview: Source period = 2025-10-13 to 2026-05-02; Rows = 2851; Unique orders = 2213; Completed rows = 2288; Completed unique orders = 2182; Unique route slugs = 275; Actual kg, completed rows = 61895; Actual m3, completed rows = 315.8.
- Route comparison table written to `outputs/initial_exploration/route_comparison_oct_jan.csv`.
- Survey summary table written to `outputs/initial_exploration/survey_summary.csv`.

## Caveats

- CCNY route-distance comparison currently covers matched Oct-Jan route slugs only, while CCNY order data continues through early May.
- Home-delivery distance uses route-level actual distance divided by completed delivery stops. CCNY distance uses route-level actual distance divided by customer orders assigned to that pickup-point route.
- Driving to IKEA store is not yet modelled with actual origin-store distances. The first pass uses survey counterfactuals only.
- Survey percentages use the labelled SPSS file (`survey.sav`), which contains 141 labelled responses. The Excel survey/logistics file has 157 rows and is useful for OrderId matching.

## Recommended Next Steps

1. Build an emissions model with explicit assumptions for diesel van, electric van, customer car, electric car, public transport, walking/cycling, and marginal combined-trip allocation.
2. Add geography: customer postcode or coordinates to pickup point and to relevant IKEA stores to estimate avoided car kilometres.
3. Reconcile CCNY route distances after January or identify whether equivalent route-distance exports exist for February-April.
4. Formalize this script into an R project with `renv`, `targets`, and a parameterized report.
