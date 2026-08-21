# CCNY And Home Delivery Area-Normalized Benchmark

## Purpose

This note documents the first benchmark framework that combines distance, delivery volume, and covered area. The goal is to make the Oslo CCNY results easier to compare with other pickup-point, parcel-locker, microhub, and urban delivery studies.

The core benchmark is distance per delivery within a defined service footprint. The table also reports route kilometres per covered km2, deliveries per covered km2, and the same values rescaled to 30,000 m2.

Plain `km_per_delivery` is retained in the table for operational context. It does not change across 1 km versus 3 km radii within the same pickup-point group because the selected CCNY route kilometres and delivery count are unchanged by radius. It can differ between all 10 and central 7 because central-7 CCNY rows now filter to routes where all pickup stops are in the central 7. Area-sensitive comparison should use `route_km_per_covered_km2`, `deliveries_per_covered_km2`, `km_per_delivery_per_covered_km2`, or their 30,000 m2 rescaled versions.

The current CCNY/home-delivery area-normalized benchmark is route-only: it includes IKEA route kilometres, not customer travel to collect CCNY orders. Customer pickup car-km is therefore reported separately in `ccny_customer_pickup_vehicle_km_area_sensitivity.csv` and should be treated as an exploratory sensitivity layer.

The customer-car sensitivity table keeps completed delivery rows as the area-benchmark delivery denominator, but uses unique orders to estimate customer pickup car trips. It reports both completed-delivery and unique-order denominators so the two grains are not hidden.

The `above3_tail_sensitivity` row is based on survey car-mode travel-time rows classified as `above_3km` after the straight-line-equivalent circuity adjustment. It is an upper-tail vehicle-km sensitivity, not a new 5 km catchment and not a replacement for the 1 km/3 km headline structure.

None of the customer-pickup sensitivity rows are emissions estimates or claim-ready net-impact results.

## Current CCNY Primary Benchmark

- Primary catchment: all 10 pickup points, 1 km straight-line radius.
- Covered area: 26.226 km2, or 874.2 units of 30,000 m2.
- CCNY route km per delivery: 4.34726.
- CCNY route km per covered km2: 374.952452.
- CCNY deliveries per covered km2: 86.250286.

## CCNY Pickup-Point Group Filtering

For all-10 CCNY rows, the numerator is the observed CCNY route set in the selected operational scope. For central-7 CCNY rows, the numerator is restricted to routes where every classified CCNY pickup stop belongs to the central 7 pickup points.

Routes that mix central-7 and excluded pickup stops are audited in `ccny_pickup_point_route_audit.csv` and are not partially allocated in this first implementation. This mirrors the conservative home-delivery headline rule, where mixed inside/outside routes are not used in the primary comparison.

## Home-Delivery Spatial Filtering

Home delivery cannot be fairly area-normalized against the CCNY pickup footprint unless home-delivery routes are filtered to the same selected area coverage. The raw and feature data already contain home-delivery postcodes, which are sufficient as a non-address join key. The publishable track now uses official postcode polygon centroids before each postcode is tested against the pickup catchment circles.

When no manual postcode-centroid file is available, the pipeline uses Kartverket/Geonorge `Postnummerområder` polygons from the official WFS service. It sends no IKEA home addresses: the only join key is the postcode inventory already present in the route feature data.

Each matched `Postnummerområder` polygon is converted to the existing local Oslo metre projection, assigned a polygon centroid, and converted back to latitude/longitude for the reusable lookup. Postbox-only postcodes or postcodes not returned by the Oslo-area WFS extract are audited as missing rather than assigned fabricated coordinates.

These postcode centroids are public, postcode-level representative points; they are not exact home-delivery coordinates.

Routes with some stops inside and some stops outside the catchment are counted in the audit and in an `any_stop_inside_selected_catchment` sensitivity row, but the first implementation does not split route kilometres across individual stops.

The route audit also reports edge-sensitive postcode classifications. A postcode centroid is edge-sensitive when it falls within 100 m of the selected catchment radius, because small centroid or address-location differences can flip the inside/outside classification.

## Central 7 / 3 km Recorded-Distance Quality

The distance-quality reference population is restricted to 514 in-scope home-delivery routes whose publishable postcode-centroid stops all fall inside the central-7 / 3 km catchment; 504 have positive recorded distance.
The median recorded distance is 103.76 km, p95 is 227.21 km, and p99 is 269.09 km.
The high-tail review fence is raw-scale `Q3 + 1.5 * IQR` = 230.11 km. All routes above it are temporarily quarantined from distance outcomes pending source verification. Of these, 2 exceed both outer-fence checks and are treated as probable reporting errors; 17 remain unresolved scope/provenance cases rather than confirmed errors.
19 routes representing 63 completed deliveries and 6420.68 recorded km are excluded only from central-7 / 3 km distance calculations. Their routes remain available for time, coverage, recorded-distance sensitivity, and other non-distance analyses.
The largest retained distance is 229.62 km and the smallest excluded distance is 231.33 km, a gap of 1.71 km.
The source values are not silently corrected. A route can be reinstated only after its recorded value is confirmed as attributable to the observed central delivery task or a corrected source value is supplied.

## Geography Tracks

- Publishable postcode-centroid track status: `coordinate_input_loaded`. This track is intended for public or stakeholder reporting because it avoids home-address disclosure.
- Internal exact-coordinate track status: `coordinate_input_file_not_found`. This track is internal only and is labelled `internal_precision_not_for_public_address_disclosure` when available.

The privacy rule is that home addresses and exact home coordinates can be used only inside the local classification step and must not appear in generated outputs.

The pipeline never writes raw home addresses, exact home coordinates, or address-level geocoding strings to the generated benchmark outputs. Exact/geocoded stop coordinates, if supplied locally, are used only for classification and are not exported.

## Area Unit

`30,000 m2` is a rescaling of the same area denominator, not a separate method. The internationally readable metric remains per km2; the 30,000 m2 version is included because it can be easier to discuss with stakeholders.

## Caveats

- The pickup catchments are straight-line circles, not walking-network service areas.
- Areas are not clipped to an official Oslo boundary.
- postcode polygon centroids are approximate: they can classify a route differently from exact delivery-stop coordinates, especially near the edge of a catchment.
- Home-delivery route distance is route-level. Without a separate allocation model, mixed inside/outside routes should not have their kilometres split across stops.
- If local postcode-centroid or internal coordinate inputs are missing, home-delivery area-normalized rows are written as pending/NA with an explicit geography status rather than inferred from fabricated coordinates.

## Optional Local Inputs

- `data/raw/private_home_delivery_stop_coordinates.csv`: internal-only exact/geocoded stop coordinates. Expected columns include route key or route slug plus latitude and longitude.
- `data/raw/oslo_postcode_centroids.csv` or `data/metadata/oslo_postcode_centroids.csv`: optional manual postcode centroid coordinates. Expected columns include postcode, latitude, and longitude. The existing home-delivery `PostCode` values can be matched to this lookup without publishing home addresses.
- `outputs/08_exploratory_analysis/pickup_area_coverage/tables/home_delivery_postcode_centroids_kartverket.csv`: generated Kartverket/Geonorge official postcode polygon centroid cache.

## Recommended Next Step

Review the audited postcodes not returned by the official polygon service and decide whether they are postbox-only, outside the Oslo-area extract, or need a manual centroid override. If address-level geocoding is used internally, compare exact-coordinate and postcode-centroid classifications to quantify the proxy error before using postcode results in stakeholder material.
