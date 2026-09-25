# Customer Current-Footprint Vehicle-Km, Respondent-Level Survey Scenario

## Purpose And Status

This exploratory analysis estimates marginal customer car vehicle-km per CCNY order from respondent-level survey answers, then adds that amount to the observed Level 3 CCNY route-km KPI. It is not an emissions estimate, a causal effect, or a final net-impact claim.

## Survey Denominators

- Survey records: 122.
- Records with both outward and return mode groups answered: 121.
- Primary analysis denominator after applying the unknown-trip-type rule: 121; excluded mode-eligible car users with unknown trip type: 0.
- Any car on either leg: 25; both car legs: 21; one car leg: 4.
- Dedicated car trips: 18; combined car trips: 7; unknown trip type: 0.

## Primary Rules

- One eligible survey pickup response is treated as one CCNY order-equivalent. The linkage workbook verifies pickup-point eligibility and OrderId, but the scaling calculation is not an individual-level merge to operational route records.
- SPSS travel-time code 4 is analytically interpreted as 21-40 minutes with a 30.5-minute midpoint. The original raw code and source label remain unchanged; the literal 21-30 interpretation is retained as a sensitivity.
- The travel-time question is treated as one-way time to the pickup point. Dedicated trips count the observed number of car legs.
- Effective urban car speed is 20 km/h, with 15 and 25 km/h sensitivities.
- Combined trips use reported additional time: no extra = 0; less than 10 minutes = 5-minute midpoint; more than 10 minutes = 15 minutes with 10/30-minute sensitivities.
- Mixed car/non-car combined trips allocate 50% of additional time to car, with 0%/100% sensitivities.
- The survey is the primary respondent-level source. Driver/register rows remain separate and are not averaged into this estimate.

## Formula

- Dedicated trip: `one_way_time_midpoint_hours * car_speed_kmh * observed_car_legs`.
- Combined trip: `additional_time_hours * car_speed_kmh * car_time_share`.
- Survey marginal customer car km/order: `sum(respondent_marginal_car_km) / eligible_survey_order_equivalents`.
- Current CCNY footprint: `observed_level3_ccny_route_km_per_delivery + survey_marginal_customer_car_km_per_order`.

## Primary Current-Footprint Scenario

- Survey-derived marginal customer car travel: 1.088154 km per CCNY order-equivalent.
- Full Oslo/pilot Level 3: route-only 4.347 plus customer 1.088 = 5.435 km per delivery; home route-only reference 7.065.
- Central 7 / 3 km Level 3: route-only 3.84 plus customer 1.088 = 4.928 km per delivery; home route-only reference 7.508.
- The central result uses only respondents verified at the seven central pickup points. It remains a scenario because customer home origins and individual operational routes are not matched.

## Level 3 Guardrail

The canonical observed Level 3 route-only KPIs and P3 results are copied unchanged for context. The customer add-on is applied only to the observed CCNY KPI. P3 is not refit, modified, or reinterpreted.

## Scope Boundary

This output addresses the current CCNY footprint only. The without-CCNY counterfactual remains a separate exploratory analysis and is not recalculated here. The older 1/3/6 km first-pass customer-distance scenario remains historical sensitivity context.
