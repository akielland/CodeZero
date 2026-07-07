# Central 7 / 3 km Route-Efficiency Modeling Notes

## Purpose

This exploratory model tests whether the central 7 pickup-point / 3 km route-efficiency comparison still points in the same direction after simple route-level weight and week adjustment.

## Main Result

- Adjusted CCNY/home route-km-per-completed-delivery ratio: 0.537 (95% CI 0.455 to 0.633; p = 3.81e-13).

## Bootstrap Diagnostics

- Route km per completed delivery: home/CCNY ratio 5.9 (bootstrap diagnostic interval 5.24 to 6.67).
- Delivery-company vehicle minutes per completed delivery: home/CCNY ratio 2.71 (bootstrap diagnostic interval 2.36 to 3.09).
- Delivery-vehicle footprint-minutes per completed delivery: home/CCNY ratio 2.71 (bootstrap diagnostic interval 2.36 to 3.11).

## Scope Audit

- ccny: 204 routes, 2025 completed deliveries, 3.84 aggregate route km per delivery.
- home_delivery: 514 routes, 2589 completed deliveries, 22.663 aggregate route km per delivery.

## Guardrails

- This is an adjusted association, not a causal estimate.
- The home-delivery geography uses publishable postcode-centroid stop proxies, not exact home coordinates.
- The 3 km catchment is a straight-line circular catchment, not a walking-network service area and not clipped to an official Oslo boundary.
- Delivery-company time and congestion-pressure diagnostics exclude customer pickup travel and waiting time.
- Bootstrap intervals are route-level uncertainty diagnostics, not causal confidence intervals.
