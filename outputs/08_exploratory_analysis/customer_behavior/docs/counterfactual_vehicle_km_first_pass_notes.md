# Counterfactual Vehicle-Km First Pass

## Purpose

This output estimates exploratory vehicle-km for what surveyed CCNY customers said they would have done without CCNY. It is not an emissions estimate and not a final net-impact claim.

## Allocation Rule

- Survey counterfactual choices are multiple-response checkboxes.
- This first pass uses respondent-level fractional allocation from `customer_travel_counterfactual_allocation_review.csv`.
- Each respondent contributes total weight 1 across selected options: one selected option gets 1, two selected options get 0.5 each, three selected options get 0.333 each, and so on.
- Raw checked response shares are retained for descriptive audit, but they are not used as the model allocation because they give more total influence to respondents who selected more options.
- Raw checked response shares sum to 133.5%; fractional model allocation sums to 100%.
- The fractional allocation is a modelling convenience for exploratory arithmetic, not observed single-choice behavior.

## Delivery-Equivalent Denominator

- To compare CCNY with the without-CCNY situation, each survey respondent/original CCNY order is treated as one original CCNY delivery-equivalent unit.
- This does not mean every counterfactual option is literally a delivery. It means total vehicle-km is normalized to the same original CCNY demand unit so the result can be read like km per original CCNY delivery.
- The denominator is `n_original_ccny_deliveries = n_ccny_orders` from the operational CCNY route scope.
- The main comparison metric is `vehicle_km_per_original_ccny_delivery`.

## Distance Rules

- Store-trip distance uses 10 CCNY Oslo pickup-point coordinates as customer-origin proxies and the manual Billingstad coordinate in `data/metadata/ccny_geocoding_manual_overrides.csv`.
- Pickup points are used as customer-origin proxies because the CCNY service assumes nearby pickup catchments and exact customer home origins are unavailable for this survey allocation.
- Customer postcodes are not used in this first pass because postcode centroids are coarser, require additional geocoding assumptions, and can imply false precision.
- Store-trip low/baseline/high roundtrip distances are 25.195/38.6281/56.51 km.
- Low is the shortest ORS routed roundtrip, from Ullern Idrettspark; high is the longest ORS routed roundtrip, from Rosenholm; baseline is the mean routed roundtrip across all pickup points.
- Store-trip distances are OpenRouteService/OpenStreetMap `driving-car` routed roundtrip distances. They are ready for first-pass vehicle-km arithmetic, not for emissions claims.
- Home-delivery equivalent is the existing home-delivery route km per order: 15.858625 km/order.
- Post/parcel pickup, no IKEA purchase, and other are set to 0 km in this first pass.

## Formula

- `option_allocated_orders = N_ccny_orders * fractional_allocation_pct / 100`.
- `option_counterfactual_vehicle_km = option_allocated_orders * distance_km_per_counterfactual_order`.
- `total_counterfactual_vehicle_km = sum(option_counterfactual_vehicle_km)`.
- `vehicle_km_per_original_ccny_delivery = total_counterfactual_vehicle_km / n_original_ccny_deliveries`.
- `exploratory_delta_vehicle_km = ccny_total_vehicle_km - total_counterfactual_vehicle_km`.
- `exploratory_delta_vehicle_km_per_original_ccny_delivery = ccny_vehicle_km_per_original_ccny_delivery - counterfactual_vehicle_km_per_original_ccny_delivery`.

## First-Pass Results

- Low counterfactual vehicle-km: 32236.998.
- Baseline counterfactual vehicle-km: 45260.774.
- High counterfactual vehicle-km: 62597.789.
- Low/baseline/high counterfactual vehicle-km per original CCNY delivery: 14.308477/20.089114/27.784194.
- CCNY low/baseline/high vehicle-km per original CCNY delivery: 4.519008/4.830221/5.300716.
- Low/baseline/high CCNY minus counterfactual vehicle-km per original CCNY delivery: -9.789469/-15.258893/-22.483478.
- Baseline store-trip component: 37451.051 vehicle-km.
- Baseline home-delivery component: 7809.723 vehicle-km.
- Baseline exploratory CCNY minus counterfactual vehicle-km difference: -34378.287.

## Where Results Are

- Decision-facing interpretation brief: `outputs/12_decision_outputs/briefs/customer_behavior_counterfactual_vehicle_km_first_pass.md`.
- Counterfactual vehicle-km table: `outputs/08_exploratory_analysis/customer_behavior/tables/counterfactual_vehicle_km_first_pass.csv`.
- CCNY versus counterfactual vehicle-km comparison: `outputs/08_exploratory_analysis/customer_behavior/tables/ccny_vs_counterfactual_vehicle_km_comparison.csv`.
- Pickup-point-to-IKEA routed distance audit: `outputs/08_exploratory_analysis/customer_behavior/tables/counterfactual_store_trip_distance_audit.csv`.

## Guardrails

- All rows are `ready_for_emissions_claim = FALSE`.
- The comparison file is a vehicle-km diagnostic only.
- Do not use these outputs as emissions estimates or final net-impact claims.
- The next step before claims is to review the routed pickup-point proxy against stronger customer-origin evidence and revisit zero-km treatment for post/parcel and other.
