# Pickup-Point Placement Optimization: Methodology Roadmap

## Purpose

This note explains why the current pickup-area coverage outputs report gross area, de-overlapped union area, and overlap removed. It also outlines how those descriptive metrics could become inputs to a future optimization analysis for CCNY pickup-point placement in Oslo.

This is a methodology roadmap only. It does not recommend new pickup-point locations and does not run an optimization model.

## Why Gross Area Is Calculated

Gross circular area is the theoretical area covered if every pickup-point catchment were separate and did not overlap with any other pickup point.

For a fixed catchment radius, the formula is:

```text
gross area = number of pickup points * pi * radius^2
```

This value is useful as a benchmark. It tells us the maximum possible geometric area from the chosen number of pickup points and catchment radius before accounting for clustering or overlap.

## Why De-Overlapped Union Area Is Calculated

De-overlapped union area is the estimated area covered by at least one pickup point. If a grid cell falls inside two or more pickup-point catchments, it is still counted only once.

This is the better measure of actual geographic reach, because customers living in an overlapping area are not new area coverage for the second or third pickup point.

## What Overlap Removed Means

Overlap removed is calculated as:

```text
overlap removed = gross area - de-overlapped union area
```

This should be read as a redundancy or clustering indicator, not as a quality score by itself. A high overlap removed value means the pickup points are geographically close enough that part of their catchments serve the same area.

Overlap is not automatically bad:

- In central Oslo, overlap can be useful if demand density is high, customers walk or cycle, and multiple nearby pickup options reduce inconvenience.
- In edge areas, overlap may be less useful if the goal is maximum geographic expansion.
- If the goal is operational reliability, some overlap may provide resilience when one stop is unavailable or overloaded.
- If the goal is broad access, high overlap can signal that some pickup points might be moved to increase coverage.

The current overlap metrics therefore support discussion about placement, but they do not decide placement alone.

## Optimization Methods To Consider

### Maximal Covering Location Problem (MCLP)

MCLP is the most natural first model for this project. It chooses a fixed number of pickup points to maximize weighted demand covered within a service radius, for example 1 km or 3 km.

A simple version is:

```text
choose k pickup locations
maximize sum of demand covered within radius R
```

This matches the current coverage logic, but upgrades grid cells from equal area units to weighted demand units. The model can compare the current CCNY layout with optimized alternatives for k = 7, k = 10, or k = 12.

### p-Median

The p-median problem chooses p facilities to minimize average demand-weighted travel distance. This is useful if the objective is not just coverage within a threshold, but reducing typical customer travel burden.

### p-Center / k-Center

The p-center or k-center problem chooses locations to minimize the worst-case distance from demand points to the nearest pickup point. This is useful for fairness or access guarantees, but it can place too much weight on remote low-demand areas unless demand and feasibility constraints are handled carefully.

### Capacitated Facility Location

A capacitated facility-location model adds operational constraints such as daily order capacity, van route time, loading feasibility, or service-window limits. This is more realistic for IKEA operations, but it requires more data and stronger assumptions.

### Network Isochrone Analysis

The current coverage estimate uses straight-line circular distance. A stronger future analysis should use walking-network distance or travel time, producing service areas based on the street network rather than circles. This matters because water, rail corridors, highways, steep terrain, and street layout can make straight-line distances misleading.

## Data Needed For Future Optimization

### Demand Data

- Customer origins, postcode centroids, or population grid cells.
- Weights for IKEA-relevant demand, not only total population.
- Observed CCNY order volumes by pickup point.
- Optional segmentation by order size, pickup mode, car access, or customer travel tolerance.

### Candidate Location Data

- Current pickup points.
- Feasible van stopping and loading sites.
- Potential future sites near transit, dense residential areas, high-order zones, or existing parking/loading infrastructure.
- Site exclusion rules for unsafe, inaccessible, illegal, or operationally unsuitable stops.

### Accessibility Data

- Walking-network distances or travel times.
- Public transport proximity.
- Cycling accessibility if cycling is a relevant pickup mode.
- Barriers such as water, rail, highways, steep terrain, and disconnected street networks.

### Operational Constraints

- Van route time and route sequencing constraints.
- Daily order capacity at each pickup point.
- Parking and loading feasibility.
- Allowed service windows.
- Staff/driver time and stop setup requirements.

### Boundary And Geography Data

- Official Oslo municipality or Oslo-region boundary.
- Optional clipping of coverage areas outside the target region.
- A documented rule for whether edge locations outside Oslo should count if they serve Oslo customers.

## Suggested Analysis Roadmap

### Phase 1: Improve Current Descriptive Coverage

- Add Oslo boundary clipping.
- Add population or demand weighting to grid cells.
- Compare all 10 pickup points versus the central 7 at 1 km and 3 km.
- Keep overlap removed as a descriptive redundancy metric, not as a standalone success metric.

### Phase 2: Build A Simple Optimization Prototype

- Define a candidate set of feasible pickup locations.
- Use weighted grid cells or postcode centroids as demand points.
- Run MCLP for k = 7, k = 10, and possibly k = 12.
- Compare optimized layouts against the current CCNY layout using covered demand, area covered, overlap removed, and changes in central versus edge access.

### Phase 3: Upgrade Realism

- Replace straight-line distance with walking-network distance.
- Add van feasibility and capacity constraints.
- Run sensitivity analysis for 1 km, 2 km, and 3 km catchments.
- Test whether conclusions change under population weights, observed-order weights, and scenario-based future-demand weights.

### Phase 4: Build Decision Support

- Produce maps showing current versus optimized layouts.
- Report added coverage, lost coverage, overlap, demand served, and operational feasibility.
- Flag tradeoffs explicitly: broad geographic reach, central convenience, operational simplicity, route efficiency, and equity of access.
- Treat outputs as scenario evidence, not final site recommendations.

## Critical Caveats

- Optimizing only area covered can be misleading because it treats parks, water, low-demand areas, and dense residential areas equally.
- Optimizing only population can be misleading because IKEA demand is not the same as total population.
- Optimizing only current order volume can reinforce the current pilot design and miss latent demand in unserved areas.
- Optimization results are only as credible as the candidate locations, demand weights, and distance assumptions.
- Operational feasibility must be included before using any optimized layout as a real implementation recommendation.

## Useful Methodology Links

- [Google OR-Tools](https://developers.google.com/optimization): general-purpose optimization toolkit that can support integer programming and constraint optimization workflows.
- [OSMnx street-network analysis](https://arxiv.org/abs/1611.01890): Python toolkit and paper for acquiring, constructing, analyzing, and visualizing OpenStreetMap street networks.
- [Walkable/drivable network circuity](https://arxiv.org/abs/1708.00836): paper showing why network distance can differ from straight-line distance and why walking/driving networks should be distinguished.
- [Maximal covering location problem example literature](https://arxiv.org/abs/2509.23334): example of MCLP framed as maximizing covered demand under location constraints.

## Recommended Next Step

For CodeZero, the most defensible next optimization step is not a full operational optimizer. It is a transparent MCLP prototype using candidate pickup sites and weighted demand cells, first with straight-line distance and then with walking-network distance when the necessary GIS/network data are available.
