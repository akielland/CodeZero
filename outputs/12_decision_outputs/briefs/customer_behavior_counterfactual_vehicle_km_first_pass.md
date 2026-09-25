# Customer Behavior Counterfactual Vehicle-Km First Pass

## Finding

- Baseline counterfactual vehicle-km per original CCNY delivery: 20.089114.
- Baseline CCNY vehicle-km per original CCNY delivery: 4.830221.
- The counterfactual is higher than home delivery alone because the without-CCNY mix includes IKEA store trips as well as home delivery.
- Baseline store-trip component: 43.032787% fractional allocation * 38.6281 km routed roundtrip = 16.622748 vehicle-km per original CCNY delivery.
- Baseline home-delivery component: 21.857923% fractional allocation * 15.858625 km/order = 3.466366 vehicle-km per original CCNY delivery.
- Baseline arithmetic: 16.622748 store-trip component + 3.466366 home-delivery component = 20.089114 vehicle-km per original CCNY delivery.

## Method In Brief

- Each original CCNY order/respondent is treated as one original CCNY delivery-equivalent unit, so the denominator matches the observed CCNY demand being compared.
- Survey counterfactual choices use respondent-level fractional allocation: each respondent contributes total weight 1 across the options they selected.
- Pickup points proxy customer origins because exact home origins are unavailable; IKEA store-trip distance uses OpenRouteService/OpenStreetMap routed driving roundtrips to IKEA Billingstad.
- Low store-trip distance is the shortest routed roundtrip from Ullern Idrettspark; baseline is the mean routed roundtrip across pickup points; high is the longest routed roundtrip from Rosenholm.
- Home delivery uses the existing home-delivery route km/order. Post/parcel pickup, no purchase, and other are set to 0 km in this first pass.

## First-Pass Numbers

- Low/baseline/high counterfactual vehicle-km per original CCNY delivery: 14.308477/20.089114/27.784194.
- Low/baseline/high CCNY vehicle-km per original CCNY delivery: 4.519008/4.830221/5.300716.
- Baseline total counterfactual vehicle-km: 45260.774.
- Baseline total CCNY vehicle-km: 10882.487.
- Baseline CCNY minus counterfactual vehicle-km per original CCNY delivery: -15.258893.

## Guardrails

- This brief interprets vehicle-km only. It does not estimate emissions and does not make a final net-impact claim.
- All related outputs remain `ready_for_emissions_claim = FALSE`.
- The store-trip result is sensitive to the pickup-point-as-origin proxy and routed roundtrip distance. The zero-km treatment for post/parcel, no purchase, and other also needs review before claims.

## Where To Find Details

- Counterfactual vehicle-km table: `outputs/08_exploratory_analysis/customer_behavior/tables/counterfactual_vehicle_km_first_pass.csv`.
- CCNY-vs-counterfactual comparison table: `outputs/08_exploratory_analysis/customer_behavior/tables/ccny_vs_counterfactual_vehicle_km_comparison.csv`.
- Routed pickup-point distance audit: `outputs/08_exploratory_analysis/customer_behavior/tables/counterfactual_store_trip_distance_audit.csv`.
- Detailed exploratory notes: `outputs/08_exploratory_analysis/customer_behavior/docs/counterfactual_vehicle_km_first_pass_notes.md`.
