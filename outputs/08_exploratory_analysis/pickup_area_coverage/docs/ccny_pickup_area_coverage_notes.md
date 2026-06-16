# CCNY Pickup Area Coverage: First-Pass Estimate

## Definition

Coverage is estimated as the union of straight-line circular catchments around the ten CCNY pickup points. This is a geographic approximation, not a walking-network or driving-network service area.

The primary reporting radius is 1 km. A 3 km sensitivity radius is included because some survey responses indicate longer pickup travel distances.

## Headline Estimates

- All 10 pickup points, 1 km radius: 26.226 km2 after removing overlap; gross circular area is 31.416 km2.
- All 10 pickup points, 3 km radius: 132.066 km2 after removing overlap; gross circular area is 282.743 km2.
- Central 7 pickup points, 1 km radius: 16.793 km2 after removing overlap; gross circular area is 21.991 km2.
- Central 7 pickup points, 3 km radius: 66.439 km2 after removing overlap; gross circular area is 197.92 km2.
- For all 10 pickup points at 1 km radius, overlap removes 5.19 km2, or 16.5% of gross circular area.
- The closest pair is Bjølsen and Torshov at about 600 m straight-line distance.
- 8 pickup-point pairs have overlapping 1 km circular catchments.
- 24 pickup-point pairs have overlapping 3 km circular catchments.

## Grid Algorithm

- Pickup-point latitude/longitude coordinates are converted to local metre coordinates using an Oslo-centred equirectangular approximation.
- The calculation creates a grid of 25 m by 25 m cells around the pickup points.
- For each cell, the algorithm measures the distance from the cell centre to every pickup point in the current group.
- A cell is marked as covered if its centre is within the selected radius of at least one pickup point.
- Each covered cell is counted once, even when it falls inside multiple overlapping pickup-point circles.
- De-overlapped union area is calculated as covered cells multiplied by 625 m2, converted to km2.
- Gross circular area is calculated separately as number of pickup points times pi times radius squared; overlap removed is gross area minus de-overlapped union area.

## Caveats

- The estimate is not clipped to an official Oslo municipality or Oslo-region boundary. Edge catchments near Hauketo/Rosenholm can extend outside the municipality or outside the operational Oslo framing.
- Subtracting areas outside Oslo would require an official Oslo boundary polygon and GIS clipping, for example with `sf::st_intersection()` after creating proper buffer polygons.
- Straight-line circles overstate reachable walking area where barriers, water, rail corridors, or street layout matter.
- Population counts in the pickup-context source are point-level counts and can double count people where catchments overlap; this coverage table only de-overlaps area.
- The grid approximation uses 25 m cells by default. This is sufficient for first-pass area estimates, but not a cadastral/GIS-quality measurement.

## Next Step For A Stronger Claim

Use an official Oslo boundary polygon and a walking-network isochrone source, then compute clipped service-area unions with `sf` or an equivalent GIS workflow.
