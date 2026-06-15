# Operational Efficiency Exploration Notes

## Input

- Analysis starts from `outputs/07_analysis_ready/data/operational_efficiency/operational_efficiency_routes.csv`, the primary Oslo/pilot-scope route table.
- The input is route-level, not shipment-level. `ShipmentId` duplicates are handled upstream and should not be deduplicated here.
- CCNY `route_distance_km` uses ORS/openrouteservice route-pattern distance. Home delivery `route_distance_km` uses recorded route distance.
- Routes outside the Oslo/pilot scope are not part of this primary descriptive comparison; they are preserved upstream in `outputs/07_analysis_ready/data/operational_efficiency/operational_efficiency_routes_all.csv` and audited in `outputs/07_analysis_ready/audit/operational_efficiency/operational_efficiency_pilot_scope_audit.csv`.

## Descriptive Comparison

- CCNY routes: 270; home-delivery routes: 2995.
- CCNY total deliveries: 2262; home-delivery total deliveries: 21169.
- CCNY aggregate km per delivery: 4.34726.
- Home-delivery aggregate km per delivery: 15.696061.
- CCNY median route distance: 37.544 km.
- Home-delivery median route distance: 98.06 km.

## Outlier Influence

- IQR extreme-route audit rows: 1939.
- CCNY extreme routes excluded in sensitivity: 49.
- Home-delivery extreme routes excluded in sensitivity: 561.
- CCNY km-per-delivery change after excluding extreme routes: -10.342%.
- Home-delivery km-per-delivery change after excluding extreme routes: -27.262%.

## Interpretation Guardrails

- These are operational distance-efficiency results only; CO2 calculations are intentionally not included.
- Home-delivery OSM routing is intentionally not included in this first analysis.
- Oslo/pilot-scope restrictions are applied before this stage. Future sensitivity work can compare against the all-routes table.
- The outlier tables should be reviewed before using means or aggregate ratios as final claims.

## Outputs

- `outputs/08_exploratory_analysis/tables/operational_efficiency_mode_summary.csv`
- `outputs/08_exploratory_analysis/tables/operational_efficiency_distribution_summary.csv`
- `outputs/08_exploratory_analysis/tables/operational_efficiency_outlier_influence_summary.csv`
- `outputs/08_exploratory_analysis/audit/operational_efficiency_outlier_routes.csv`
- `outputs/08_exploratory_analysis/audit/operational_efficiency_top_extreme_routes.csv`
- `outputs/08_exploratory_analysis/figures/`
