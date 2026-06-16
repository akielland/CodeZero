# CCNY Pickup Area Coverage

The analysis-ready site table stores parsed latitude/longitude and local projected metre coordinates used by the first-pass circular catchment estimate.

- `outputs/07_analysis_ready/data/pickup_area_coverage/ccny_pickup_points_with_coordinates.csv`: one row per CCNY pickup point.
- `outputs/08_exploratory_analysis/pickup_area_coverage/tables/ccny_pickup_area_coverage.csv`: gross and de-overlapped circular catchment areas.
- `outputs/08_exploratory_analysis/pickup_area_coverage/tables/ccny_pickup_area_pairwise_distances.csv`: pairwise straight-line distances between pickup points.
- `outputs/08_exploratory_analysis/pickup_area_coverage/figures/ccny_pickup_area_map_1km.png`: primary 1 km coverage map.
- `outputs/08_exploratory_analysis/pickup_area_coverage/figures/ccny_pickup_area_map_3km.png`: 3 km sensitivity coverage map.
- `outputs/08_exploratory_analysis/pickup_area_coverage/docs/ccny_pickup_area_coverage_notes.md`: interpretation caveats and next steps.
- `outputs/08_exploratory_analysis/pickup_area_coverage/docs/ccny_pickup_point_placement_optimization_notes.md`: methodology note for interpreting overlap metrics and planning future pickup-point placement optimization.

These outputs are not clipped to an official Oslo municipality boundary and should be treated as exploratory.
