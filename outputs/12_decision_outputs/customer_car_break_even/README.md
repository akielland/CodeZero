# Customer-Car Break-Even Analysis

This folder contains the formal vehicle-kilometre break-even calculation for customer driving to central-seven CCNY pickup points.

- `tables/customer_car_break_even_scenarios.csv` gives exact thresholds for alternative average marginal customer-car distances.
- `tables/customer_car_break_even_in_zone_sensitivity.csv` gives a bounded fixed-gate sensitivity for the unknown share of customer car travel occurring inside the analytical seven-circle zone.
- `figures/customer_car_break_even_central7.png` shows how total CCNY vehicle-km changes as the share of car-using orders increases.
- `docs/customer_car_break_even_notes.md` records formulas, findings, interpretation, and guardrails.

The primary comparison is observed central-seven CCNY route km per delivery versus central 3 km home-delivery Level 3 route km per delivery. The full Oslo/pilot home comparison is included only as a geographically unmatched supporting benchmark.

This is exploratory vehicle-km arithmetic. It is not an emissions result, a congestion model, a causal estimate, or a final net-impact assessment.
