---
output:
  pdf_document: default
  html_document: default
---
# CCNY vs Home Delivery Area Efficiency Results Summary

## What This Table Answers

This note summarizes the route-only efficiency comparison between CCNY and filtered home delivery. It asks how much travelled route distance is needed to complete deliveries inside the same pickup-area footprint.

The four area definitions are all 10 pickup points with a 1 km catchment, all 10 pickup points with a 3 km catchment, central 7 pickup points with a 1 km catchment, and central 7 pickup points with a 3 km catchment.

For CCNY, `route_count` is treated as tours. For home delivery, `route_count` is also treated as tours after filtering to routes where all postcode-centroid stops are inside the selected catchment. `deliveries_per_route` is therefore the average number of deliveries per tour.

## Main Route-Only Results

| Delivery mode | Pickup-point group | Radius | Routes/tours | Deliveries | Deliveries per tour | Route km | Covered km2 | Km per delivery | Route km per km2 | Deliveries per km2 | Km per delivery per km2 |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| CCNY | All 10 pickup points | 1 km | 270 | 2,262 | 8.38 | 9833.503 | 26.226 | 4.347 | 374.952 | 86.250 | 0.165761 |
| Home delivery | All 10 pickup points | 1 km | 119 | 348 | 2.92 | 14898.190 | 26.226 | 42.811 | 568.069 | 13.269 | 1.632384 |
| CCNY | All 10 pickup points | 3 km | 270 | 2,262 | 8.38 | 9833.503 | 132.066 | 4.347 | 74.459 | 17.128 | 0.032917 |
| Home delivery | All 10 pickup points | 3 km | 808 | 4,227 | 5.23 | 91427.830 | 132.066 | 21.629 | 692.289 | 32.007 | 0.163778 |
| CCNY | Central 7 pickup points | 1 km | 204 | 2,025 | 9.93 | 7775.195 | 16.793 | 3.840 | 463.002 | 120.586 | 0.228643 |
| Home delivery | Central 7 pickup points | 1 km | 98 | 297 | 3.03 | 12194.880 | 16.793 | 41.060 | 726.188 | 17.686 | 2.445078 |
| CCNY | Central 7 pickup points | 3 km | 204 | 2,025 | 9.93 | 7775.195 | 66.439 | 3.840 | 117.028 | 30.479 | 0.057791 |
| Home delivery | Central 7 pickup points | 3 km | 514 | 2,589 | 5.04 | 58675.590 | 66.439 | 22.663 | 883.150 | 38.968 | 0.341116 |

## Result Highlights

- All 10 pickup points, 1 km: CCNY has 4.347 km per delivery and 8.38 deliveries per tour; filtered home delivery has 42.811 km per delivery and 2.92 deliveries per tour.
- All 10 pickup points, 3 km: CCNY has 4.347 km per delivery and 8.38 deliveries per tour; filtered home delivery has 21.629 km per delivery and 5.23 deliveries per tour.
- Central 7 pickup points, 1 km: CCNY has 3.840 km per delivery and 9.93 deliveries per tour; filtered home delivery has 41.060 km per delivery and 3.03 deliveries per tour.
- Central 7 pickup points, 3 km: CCNY has 3.840 km per delivery and 9.93 deliveries per tour; filtered home delivery has 22.663 km per delivery and 5.04 deliveries per tour.

Across these route-only comparisons, CCNY has lower km per delivery than filtered home delivery. CCNY also has higher deliveries per tour in the current area definitions, which is another route-efficiency indicator.

## How To Read The Efficiency Measures

- `km per delivery`: total route km divided by completed deliveries. Lower values mean less route distance per delivery.
- `deliveries per tour`: completed deliveries divided by routes/tours. Higher values mean more deliveries are completed per tour.
- `route km per km2`: total route km divided by covered area. This shows route effort relative to the size of the service footprint.
- `deliveries per km2`: completed deliveries divided by covered area. This shows delivery density inside the selected footprint.
- `km per delivery per km2`: km per delivery divided by covered area. This is the compact distance/delivery/area benchmark.

## Caveats

- This is a route-only benchmark. Customer travel to collect CCNY orders is reported separately in `ccny_customer_pickup_vehicle_km_area_sensitivity.csv`.
- Home-delivery filtering uses publishable postcode centroids, not exact home addresses.
- Pickup catchments are straight-line catchments, not walking-network or driving-network service areas.
- Catchments are not clipped to an official Oslo boundary.
- The output is exploratory decision support, not emissions modelling and not a final net-impact claim.
