# Customer Travel Arithmetic Specification

## Purpose

This specification defines the arithmetic bridge from survey/driver assumptions to later customer-travel calculations. It does not calculate final vehicle kilometres or emissions.

## First-Pass Mode Rules

- Active mode combines walking and cycling: baseline 65.2%, range 57.4-73.1%.
- Pickup car share remains the customer-driving input: baseline 23.4%, range 19.1-27.7%.
- Public transport is retained as context at 17% but is excluded from first-pass customer-emissions arithmetic.
- Survey assumptions are not distributed across pickup points or dates in this first specification because the survey lacks a reliable pickup-point/date link.

## Formula Guardrails

- `customer_pickup_car_trips = N_ccny_orders * p_pickup_car`.
- `customer_pickup_car_km = customer_pickup_car_trips * d_pickup_car_roundtrip * marginal_trip_factor`.
- `counterfactual_vehicle_km = N_ccny_orders * weighted counterfactual distances`.
- Later comparison is `ccny_total_vehicle_km - counterfactual_vehicle_km`, but this remains undefined until missing distance assumptions are supplied.

## Counterfactual Allocation

- Respondent-level fractional counterfactual allocation sums to approximately 100%.
- The fractional allocation is a candidate modelling allocation, not observed single-choice behavior.

## Not Ready Yet

- Formula variables missing required assumptions: 2.
- No arithmetic-spec row is approved for calculation or emissions claims.
