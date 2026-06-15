# CCNY Customer Pickup Vehicle-Km First-Pass Test

## Purpose

This is the first test calculation of CCNY driving length after adding customer car travel to pickup points. It is an exploratory vehicle-km scenario, not an emissions estimate and not a net-impact claim.

## Scope

- IKEA CCNY route distance comes from `outputs/07_analysis_ready/data/operational_efficiency/operational_efficiency_routes.csv`, filtered to `delivery_mode == "ccny"`.
- CCNY route count: 270.
- CCNY order multiplier: 2253 unique orders in the operational route table.
- IKEA CCNY route distance before customer travel: 9833.503 vehicle-km.

## Formula

- `customer_pickup_car_trips = N_ccny_orders * pickup_car_share`.
- `customer_pickup_car_km = customer_pickup_car_trips * pickup_car_roundtrip_km * effective_marginal_trip_factor`.
- `ccny_total_vehicle_km = ikea_ccny_route_km + customer_pickup_car_km`.

## Assumptions Used

- Pickup car share uses the survey/driver midpoint baseline: 23.4%, with low/high 19.1-27.7%.
- Pickup car roundtrip distance uses the approved first-pass range 1/3/6 km.
- Effective marginal-trip factor: 0.78775.
- The marginal factor counts own pickup trips as 1, combined trips with no extra time as 0, and combined trips with extra time as 0.5.
- Known combined-trip extra-time answers are normalized within answered combined-trip categories before applying the combined-trip factor.
- Public transport is excluded from first-pass customer vehicle-km.
- The survey assumptions are not distributed across pickup points or dates.

## First-Pass Result

- Low scenario customer pickup car travel: 338.987 vehicle-km; total CCNY vehicle-km: 10172.49.
- Baseline scenario customer pickup car travel: 1245.91 vehicle-km; total CCNY vehicle-km: 11079.413.
- High scenario customer pickup car travel: 2949.719 vehicle-km; total CCNY vehicle-km: 12783.222.
- Baseline customer pickup travel adds 11.245% of the first-pass total CCNY vehicle-km.

## Guardrails

- This table answers only: how much larger does CCNY vehicle-km become when first-pass customer pickup car travel is added?
- It does not compare against what customers would have done without CCNY.
- It does not estimate emissions, fuel-specific emissions, public transport emissions, or final net impact.
- The next comparison step should add the counterfactual vehicle-km scenario separately, then compare it with this CCNY total.
