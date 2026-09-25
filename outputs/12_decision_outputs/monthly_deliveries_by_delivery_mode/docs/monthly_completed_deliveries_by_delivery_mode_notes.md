# Monthly Completed Deliveries By Delivery Mode

## Figure Design

Each calendar month has two adjacent bars. The blue bar is central-seven CCNY. The complete home-delivery bar is the full Oslo/pilot Level 3 total; the red lower segment is the central 7 / 3 km Level 3 route subset and the yellow upper segment is the arithmetic remainder.

## Count And Population Definitions

A delivery is one verified completed-delivery position used as N in the current operational Level 3 analysis. It is an operational order proxy, not a count of unique commercial OrderIds.

- Central-seven CCNY: 2025 completed deliveries.
- Full Oslo/pilot home Level 3: 4595 completed deliveries.
- Central 7 / 3 km home Level 3 route subset: 347 completed deliveries.
- Arithmetic remainder of the full home population: 4248 completed deliveries.

The 48 central home routes are exact members of the 487-route full home population and reconcile on route key, date, and delivery count before subtraction. The central definition is route-based: all visible geocodable delivery stops on the selected route are inside the seven-circle area. The remainder must not be described as a count of individually verified stops outside the area, because mixed-geography routes can remain in it.

## Calendar Coverage

Calendar months run from October 2025 through May 2026. Observed selected route dates cover 13 October 2025 through 02 May 2026 for CCNY and 01 October 2025 through 30 April 2026 for home delivery. May is partial: the selected data contain two central-seven CCNY routes dated 2 May and no selected home route in that month. Missing selected group-months are left missing rather than interpreted as zero service.

## Interpretation Guardrails

The chart describes selected Level 3 analytical populations. It is not a count of all commercial demand, a mode-share estimate, a balanced panel, or causal evidence. Home delivery is subject to the strict continuous Pickup-to-Return record rule; CCNY has no directly analogous completeness screen. The CCNY bar covers the seven central sites, not the historical all-ten-site pilot population.

## Outputs

- `tables/monthly_completed_deliveries_by_delivery_mode.csv`
- `tables/monthly_completed_deliveries_bar_segments.csv`
- `figures/monthly_completed_deliveries_by_delivery_mode.png`
- `figures/monthly_completed_deliveries_ccny_only.png` (October-April only)
