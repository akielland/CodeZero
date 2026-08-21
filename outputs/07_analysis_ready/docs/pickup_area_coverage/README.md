# CCNY Pickup Area Coverage

The analysis-ready site table stores parsed latitude/longitude and local projected metre coordinates used by the first-pass circular catchment estimate.

- `outputs/07_analysis_ready/data/pickup_area_coverage/ccny_pickup_points_with_coordinates.csv`: one row per CCNY pickup point.
- `outputs/08_exploratory_analysis/pickup_area_coverage/tables/ccny_pickup_area_coverage.csv`: gross and de-overlapped circular catchment areas.
- `outputs/08_exploratory_analysis/pickup_area_coverage/tables/ccny_pickup_area_pairwise_distances.csv`: pairwise straight-line distances between pickup points.
- `outputs/08_exploratory_analysis/pickup_area_coverage/tables/ccny_home_delivery_area_normalized_benchmark.csv`: CCNY and home-delivery distance/delivery/area benchmark table.
- `outputs/08_exploratory_analysis/pickup_area_coverage/tables/ccny_home_delivery_area_normalized_summary.csv`: stakeholder-ready 8-row summary of CCNY versus filtered home delivery at 1 km and 3 km.
- `outputs/08_exploratory_analysis/pickup_area_coverage/tables/ccny_customer_pickup_vehicle_km_area_sensitivity.csv`: exploratory CCNY route-plus-customer-pickup-car-km sensitivity table; the route-only benchmark is unchanged.
- `outputs/08_exploratory_analysis/pickup_area_coverage/tables/ccny_pickup_point_route_audit.csv`: audit of CCNY route inclusion by pickup-point group, including central-only, mixed, and excluded pickup-point routes.
- `outputs/08_exploratory_analysis/pickup_area_coverage/tables/home_delivery_route_filtering_summary.csv`: simple summary of home-delivery routes inside the CCNY pickup catchment areas.
- `outputs/08_exploratory_analysis/pickup_area_coverage/tables/home_delivery_pickup_catchment_route_audit.csv`: home-delivery route counts by pickup-catchment spatial classification.
- `outputs/08_exploratory_analysis/pickup_area_coverage/tables/home_delivery_pickup_catchment_route_classifications.csv`: route-level home-delivery pickup-catchment classification without addresses or coordinates.
- `outputs/08_exploratory_analysis/pickup_area_coverage/audit/home_delivery_distance_outlier_audit_central7_3km.csv`: privacy-safe review of high and excluded recorded home-delivery distances in the central-7 / 3 km all-stops-inside scope.
- `outputs/08_exploratory_analysis/pickup_area_coverage/audit/home_delivery_distance_exclusion_review_central7_3km.csv`: canonical 19-route decision dataset with statistical and operational evidence, uncertainty, treatment, and reinstatement conditions.
- `outputs/08_exploratory_analysis/pickup_area_coverage/audit/home_delivery_distance_outlier_summary_central7_3km.csv`: area-specific distribution, fences, tail gap, and exclusion totals.
- `outputs/08_exploratory_analysis/pickup_area_coverage/audit/home_delivery_distance_exclusion_audit_note_central7_3km.md`: decision record explaining why the 19 reviewed routes are temporarily excluded, what remains uncertain, and how a route can be reinstated.
- `outputs/08_exploratory_analysis/pickup_area_coverage/tables/home_delivery_geography_track_audit.csv`: availability audit for internal exact-coordinate and publishable postcode-centroid geography tracks.
- `outputs/08_exploratory_analysis/pickup_area_coverage/tables/home_delivery_postcode_inventory.csv`: non-address inventory of home-delivery postcodes available for centroid matching.
- `outputs/08_exploratory_analysis/pickup_area_coverage/tables/home_delivery_postcode_centroids_kartverket.csv`: official Kartverket/Geonorge postcode-polygon centroid cache; no home addresses.
- `outputs/08_exploratory_analysis/pickup_area_coverage/tables/home_delivery_postcode_polygon_geography_audit.csv`: audit for postcode-polygon centroid matching and missing postcodes.
- `outputs/08_exploratory_analysis/pickup_area_coverage/figures/ccny_home_delivery_area_normalized_benchmark.png`: area-normalized benchmark figure for route km, deliveries, and km per delivery per 30,000 m2.
- `outputs/08_exploratory_analysis/pickup_area_coverage/figures/ccny_customer_pickup_vehicle_km_area_sensitivity.png`: exploratory figure comparing route-only CCNY km with route-plus-customer-pickup-car-km sensitivity scenarios.
- `outputs/08_exploratory_analysis/pickup_area_coverage/figures/home_delivery_route_filtering_summary.png`: simple stakeholder figure showing home-delivery route and delivery counts inside each CCNY catchment area.
- `outputs/08_exploratory_analysis/pickup_area_coverage/figures/ccny_pickup_area_map_1km.png`: primary 1 km coverage map.
- `outputs/08_exploratory_analysis/pickup_area_coverage/figures/ccny_pickup_area_map_3km.png`: 3 km sensitivity coverage map.
- `outputs/08_exploratory_analysis/pickup_area_coverage/figures/ccny_pickup_area_osm_map_all_10_1km.png`: stakeholder map with OpenStreetMap basemap, all 10 pickup points, 1 km radius.
- `outputs/08_exploratory_analysis/pickup_area_coverage/figures/ccny_pickup_area_osm_map_all_10_3km.png`: stakeholder map with OpenStreetMap basemap, all 10 pickup points, 3 km radius.
- `outputs/08_exploratory_analysis/pickup_area_coverage/figures/ccny_pickup_area_osm_map_central_7_1km.png`: stakeholder map with OpenStreetMap basemap, central 7 pickup points, 1 km radius.
- `outputs/08_exploratory_analysis/pickup_area_coverage/figures/ccny_pickup_area_osm_map_central_7_3km.png`: stakeholder map with OpenStreetMap basemap, central 7 pickup points, 3 km radius.
- `outputs/08_exploratory_analysis/pickup_area_coverage/docs/ccny_pickup_area_coverage_notes.md`: interpretation caveats and next steps.
- `outputs/08_exploratory_analysis/pickup_area_coverage/docs/ccny_home_delivery_area_normalized_benchmark_notes.md`: methodology note for the CCNY/home-delivery distance, delivery, and area benchmark.
- `outputs/08_exploratory_analysis/pickup_area_coverage/docs/ccny_area_benchmark_methodology_and_interpretation.md`: plain-language explanation of data sources, assumptions, values, and cautious conclusions for the area-normalized benchmark and customer pickup car-km sensitivity.
- `outputs/08_exploratory_analysis/pickup_area_coverage/docs/ccny_home_delivery_area_efficiency_results_summary.md`: stakeholder-readable results summary for route-only CCNY versus filtered home delivery efficiency by area definition.
- `outputs/08_exploratory_analysis/pickup_area_coverage/docs/ccny_pickup_point_placement_optimization_notes.md`: methodology note for interpreting overlap metrics and planning future pickup-point placement optimization.

The area-normalized benchmark uses de-overlapped pickup catchment area as the shared area denominator. Home-delivery catchment filtering uses two privacy-aware geography tracks when local inputs are available: internal exact/geocoded stop coordinates and publishable postcode centroids. No generated benchmark output contains raw home addresses or exact home coordinates.

The 8-row area-normalized summary is the simplest comparison table for stakeholders. CCNY all-10 rows use all observed CCNY routes, while CCNY central-7 rows include only routes where all CCNY pickup stops are in the central 7 pickup-point group. Mixed central/excluded CCNY routes are audited and not partially allocated. Home-delivery rows change because routes are filtered to the selected catchment area before calculating the benchmark.

The route-only area-normalized summary is not replaced by customer travel assumptions. Customer pickup car-km is handled in a separate exploratory sensitivity table. That table keeps the existing low/baseline/high customer car assumptions, adds a `catchment_average_distance_sensitivity` row derived from the selected 1 km or 3 km radius, and includes an `above3_tail_sensitivity` row based on survey car-mode responses classified as `above_3km`. It is vehicle-km arithmetic only, not an emissions claim.

`km_per_delivery_per_km2` is the preferred cross-study comparison metric for km/delivery/area because km2 is a standard area unit. The 30,000 m2 columns are retained as a local readability scale, but compound values per 30,000 m2 can be very small.

The simple route-filtering summary answers: which home-delivery routes are inside the CCNY pickup catchment areas? Postcode centroids are approximate, not exact home addresses. Mixed inside/outside routes are shown as sensitivity/audit rows and are not used in the primary comparison.

The customer survey supports the 1 km versus 3 km interpretation through travel time plus pickup mode, not direct distance in kilometers. See `outputs/08_exploratory_analysis/customer_behavior/tables/survey_pickup_radius_support_summary.csv`, `survey_pickup_time_mode_radius_support.csv`, and `outputs/08_exploratory_analysis/customer_behavior/docs/survey_pickup_time_mode_radius_support_notes.md`. These mode-plus-time estimates are adjusted with first-pass city-circuity factors to produce straight-line-equivalent radius categories. They support 1 km as a conservative/local catchment and 3 km as an extended-access sensitivity; they are not exact customer distances and not walking-network catchments.

If neither geography input is available, the benchmark still writes CCNY rows and an explicit home-delivery geography audit showing that home-delivery area-normalized rows are pending rather than estimated from fabricated coordinates.

Home-delivery raw and feature tables already contain postcodes. The publishable benchmark needs a postcode-to-coordinate centroid lookup before those postcodes can be tested against the pickup catchment circles.

Optional local geography inputs:

- `data/raw/private_home_delivery_stop_coordinates.csv`: internal-only exact/geocoded delivery-stop coordinates. Expected columns include route key or route slug plus latitude and longitude.
- `data/raw/oslo_postcode_centroids.csv` or `data/metadata/oslo_postcode_centroids.csv`: publishable postcode centroid file. Expected columns include postcode plus latitude and longitude.

When no manual postcode-centroid file exists, the pipeline can generate `home_delivery_postcode_centroids_kartverket.csv` from official Kartverket/Geonorge `Postnummerområder` polygons. It uses only the non-address postcode inventory, computes one polygon centroid per matched postcode, and caches results to avoid repeated WFS requests.

Kartverket/Geonorge polygon centroids are approximate postcode representative points, not exact delivery-stop coordinates. Postbox-only postcodes or postcodes not returned by the polygon service are audited and not silently fabricated.

OpenStreetMap stakeholder maps use cached raster tiles under `outputs/08_exploratory_analysis/pickup_area_coverage/cache/osm_tiles/` and include visible `© OpenStreetMap contributors` attribution.

These outputs are not clipped to an official Oslo municipality boundary and should be treated as exploratory.
