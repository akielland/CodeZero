# Central 7 / 3 km Home-Delivery Distance Exclusion Audit Note

## Decision

Temporarily exclude 19 reviewed home-delivery routes representing 63 completed deliveries and 6420.68 recorded km from central-seven / 3 km distance arithmetic and modeling.
The routes remain in delivery counts, time, geography, driver-involvement, and other non-distance analyses. The original recorded values remain in this audit for sensitivity analysis and possible reinstatement.

## Scope

The reference population contains home-delivery routes for which every publishable postcode-centroid delivery-stop proxy lies inside the combined 3 km straight-line catchment around the seven central CCNY pickup points.
This is an outcome-specific data-quality decision. It is not a global deletion from the source data or from the full Oslo/pilot route population.

## Two Evidence Tiers

- 2 isolated statistical extremes exceed both area-specific outer-fence checks. They are treated as probable reporting errors, but no decimal shift or replacement value is imputed without source confirmation.
- 17 additional routes exceed the high-tail review fence of 230.107 km. They are not labelled confirmed errors. Their recorded distance cannot currently be attributed adequately to the observed central delivery task and may include unobserved work, whole-shift movement, unusual operations, or a source-system issue.

## Evidence Available Per Route

The companion `home_delivery_distance_exclusion_review_central7_3km.csv` records the route identifier and date, completed-delivery count, recorded distance, statistical tier, source-distance provenance, planned-leg and driving-time telemetry when available, arguments for exclusion, uncertainty, treatment, and reinstatement condition.
Stop telemetry is supporting evidence only because pickup/return and other route activity are incomplete for many routes. It must not be used as a complete reconstructed route distance.
The public audit intentionally omits home addresses, postcodes, customer details, driver identifiers, and vehicle names.

## Reinstatement

A route can be reinstated with its recorded value if the source owner confirms that the value represents the complete distance attributable to the observed central delivery task. It can instead be reinstated with a corrected value if the correction is source-confirmed and documented. Until then, no replacement distance is imputed.

## Guardrail

Report both the temporarily quarantined primary distance result and a recorded-distance sensitivity when the distinction is decision-relevant. Do not describe all 19 routes as confirmed errors.
