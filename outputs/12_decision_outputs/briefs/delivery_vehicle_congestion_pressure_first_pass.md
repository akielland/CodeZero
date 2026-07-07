# Delivery-Vehicle Congestion Pressure First Pass

## Finding

- Baseline delivery-van road occupancy is 12.6 m2, calculated as 6 m length * 2.1 m width.
- Home delivery: 887.04 m2-min per completed delivery.
- CCNY: 327.77 m2-min per completed delivery.
- Equivalent square-metre-hour values: home delivery 14.78 sqm-hour per completed delivery; CCNY 5.46 sqm-hour per completed delivery.
- Home delivery is 2.71 times higher than CCNY on this first-pass delivery-vehicle congestion-pressure index.

## Method In Brief

- Formula: `I = sum_i(T_i * OccV_i)`.
- `T_i` is delivery-company vehicle minutes from the existing central-7 delivery-time comparison.
- `OccV_i` is vehicle footprint area for delivery vans.
- The first version includes delivery vehicles only; customer pickup cars and without-CCNY counterfactual traffic are excluded.

## Guardrails

- This is exploratory footprint-minute arithmetic, not a network congestion model.
- It does not estimate queue formation, delay, traffic speed, lane capacity, or final net impact.
- Vehicle dimensions are first-pass analyst assumptions pending operator vehicle-spec data.

## Where To Find Details

- `outputs/08_exploratory_analysis/traffic_congestion/tables/delivery_vehicle_congestion_pressure_central7.csv`
- `outputs/08_exploratory_analysis/traffic_congestion/tables/delivery_vehicle_congestion_pressure_comparison.csv`
- `outputs/08_exploratory_analysis/traffic_congestion/docs/delivery_vehicle_congestion_pressure_notes.md`
