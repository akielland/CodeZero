# Electric Van GHG First Pass

## Finding

- Full Oslo/pilot scope baseline: CCNY is 20.6 g CO2e per delivery; home delivery is 74.4 g CO2e per delivery.
- The baseline electric-van intensity is 4.74 g CO2e/km, which is 3.2% of the retained 146 g/km fossil comparator.
- Winter/load sensitivity using the same NVE 2024 grid factor gives CCNY 25.8 g CO2e per delivery and home delivery 93.0 g CO2e per delivery.
- Payload-harmonized baseline sensitivity: CCNY is 21.1 g CO2e per delivery; home delivery is 75.9 g CO2e per delivery.

## Method

- All pilot delivery vans are treated as electric using `analyst_override_all_pilot_vans_electric`, because project information says the pilot used electric vans even though source route tags are inconsistent.
- Baseline electric van energy use is 0.40 kWh/km. Winter/load sensitivity is 0.50 kWh/km.
- Baseline electricity factor is 11.85 g CO2e/kWh from NVE's 2024 klimadeklarasjon for fysisk levert strøm.
- Formula: `van_gCO2e_per_km = kWh_per_km * grid_gCO2e_per_kWh`; `van_gCO2e_per_delivery = total_van_gCO2e / completed_deliveries`.
- Electric van tailpipe emissions are reported as 0 g CO2e/km; electricity-related emissions are reported separately.

## Comparator

- The 146 g/km value is not applied to electric vans. It is retained only as a fossil vehicle comparator for context.
- NVE's klimadeklarasjon is used for the headline because it represents location-based physical electricity. NVE's varedeklarasjon is not used as the headline because it is market/residual accounting and does not describe the physical electricity in the socket.

## Guardrails

- This is a first-pass delivery-van GHG estimate only.
- It is not a final net-impact result because customer pickup travel and without-CCNY counterfactual emissions are not included here.
- Replace the kWh/km assumptions with charger-meter or Ford telematics data if those become available.

## Files

- `outputs/12_decision_outputs/tables/electric_van_ghg_by_mode.csv`
- `outputs/12_decision_outputs/tables/electric_van_ghg_assumptions.csv`
- `outputs/12_decision_outputs/tables/electric_van_ghg_route_detail.csv`
