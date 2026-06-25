# CCNY And Home Delivery Area-Normalized Benchmark

## Purpose

This note documents the first benchmark framework that combines distance, delivery volume, and covered area. The goal is to make the Oslo CCNY results easier to compare with other pickup-point, parcel-locker, microhub, and urban delivery studies.

The core benchmark is distance per delivery within a defined service footprint. The table also reports route kilometres per covered km2, deliveries per covered km2, and the same values rescaled to 30,000 m2.

Plain `km_per_delivery` is retained in the table for operational context, but it does not change across 7 versus 10 pickup points or 1 km versus 3 km catchments because the route kilometres and delivery count are unchanged. Area-sensitive comparison should use `route_km_per_covered_km2`, `deliveries_per_covered_km2`, `km_per_delivery_per_covered_km2`, or their 30,000 m2 rescaled versions.

## Current CCNY Primary Benchmark

- Primary catchment: all 10 pickup points, 1 km straight-line radius.
- Covered area: 26.226 km2, or 874.2 units of 30,000 m2.
- CCNY route km per delivery: 4.34726.
- CCNY route km per covered km2: 374.952452.
- CCNY deliveries per covered km2: 86.250286.

## Home-Delivery Spatial Filtering

Home delivery cannot be fairly area-normalized against the CCNY pickup footprint unless home-delivery routes are filtered to the same selected area coverage. The raw and feature data already contain home-delivery postcodes, which are sufficient as a non-address join key. The publishable track now uses official postcode polygon centroids before each postcode is tested against the pickup catchment circles.

When no manual postcode-centroid file is available, the pipeline uses Kartverket/Geonorge `Postnummerområder` polygons from the official WFS service. It sends no IKEA home addresses: the only join key is the postcode inventory already present in the route feature data.

Each matched `Postnummerområder` polygon is converted to the existing local Oslo metre projection, assigned a polygon centroid, and converted back to latitude/longitude for the reusable lookup. Postbox-only postcodes or postcodes not returned by the Oslo-area WFS extract are audited as missing rather than assigned fabricated coordinates.

These postcode centroids are public, postcode-level representative points; they are not exact home-delivery coordinates.

Routes with some stops inside and some stops outside the catchment are counted in the audit and in an `any_stop_inside_selected_catchment` sensitivity row, but the first implementation does not split route kilometres across individual stops.

The route audit also reports edge-sensitive postcode classifications. A postcode centroid is edge-sensitive when it falls within 100 m of the selected catchment radius, because small centroid or address-location differences can flip the inside/outside classification.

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
