# Customer Behavior Descriptive Notes

## Scope

- Survey responses: 122 total; 122 marked complete.
- Pickup-point context: 10 sites described.
- Driver observations: aggregated pickup-mode observations from the customer pickup logs.

## Main Descriptive Read

- Satisfaction is high: 85.8% selected 'Ganske fornøyd' or 'Svært fornøyd'.
- Net promoter score from the 0-10 recommendation question is 34.7.
- 50.8% said they would otherwise have gone to an IKEA store.
- 59.8% reported walking to the pickup point; 6.6% reported using a fossil car.
- Survey time-plus-mode support estimates, after city-circuity adjustment to straight-line equivalent distance, 51.2% within 1 km, 33.1% between 1 and 3 km, and 13.2% above 3 km among respondents with an answered travel-time bin.
- Pickup points are close to public transport in the context file: median closest PT distance is 83.5 meters.
- Driver observations cover 2457 observed orders and record 67% walking, 6.1% cycling, and 19.1% car.

## Output Tables

- `survey_response_overview.csv`
- `survey_single_choice_distributions.csv`
- `survey_checkbox_distributions.csv`
- `survey_pickup_time_mode_radius_support.csv`
- `survey_pickup_radius_support_summary.csv`
- `survey_pickup_time_mode_radius_support_unadjusted.png`
- `survey_pickup_radius_support_adjustment_comparison.png`
- `pickup_context_summary.csv`
- `pickup_context_sites.csv`
- `driver_observation_summary.csv`
- `driver_observation_location_summary.csv`

## Caveats

- Survey percentages are descriptive and use the 122 central-seven survey rows as the denominator for checkbox questions.
- The survey contains reported travel time to the pickup point, not direct distance in kilometers; mode-plus-time radius support uses assumed effective speeds and first-pass city-circuity factors to classify broad 1 km and 3 km straight-line-equivalent support categories.
- The radius-support categories are exploratory evidence for treating 1 km as conservative/local and 3 km as extended-access sensitivity; they are not exact customer distances, not observed address distances, and not walking-network catchments.
- Broad travel-time bins can cross the 1 km or 3 km threshold, so boundary-sensitive classifications should be interpreted cautiously.
- Driver-observation percentages use the aggregated order count as denominator and should be treated as observed pickup behavior, not a complete survey substitute.
- The linkage workbook identifies each respondent's pickup point for central-seven eligibility, but home coordinates and driver-observation records remain unlinked.
