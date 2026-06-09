# CCNY Route Distance Validation Figures

## Purpose

- Visualise the intermediate comparison between current recorded route-distance evidence and ORS routed distances.
- The unit is one unique CCNY route pattern, not one delivery row.
- ORS distances use the audited final coordinates in `ccny_route_pattern_address_geocoding_audit.csv` and assume return to origin.

## Current Summary

- Route patterns plotted: 19
- Small current-vs-OSM differences: 12
- Moderate current-vs-OSM differences: 5
- Large current-vs-OSM differences: 2

## Figures

- `ccny_recorded_vs_osm_route_distance.png`: recorded median distance versus ORS routed distance.
- `ccny_current_minus_osm_route_distance.png`: signed difference, recorded median minus ORS distance.
- `ccny_recorded_iqr_with_osm_distance.png`: route-day recorded distances as dots, empirical boxplots/IQR by route pattern, and ORS routed distance markers.
- `ccny_distance_reliability_vs_osm_difference.png`: absolute ORS difference by current-distance reliability flag.
