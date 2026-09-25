# Survey Pickup Time-Plus-Mode Radius Support Notes

## Purpose

This note documents how the survey travel-time and transport-mode answers are converted into broad support categories for the 1 km and 3 km pickup catchment discussion.

The output is interpretive evidence for choosing and explaining catchment radii. It is not an observed customer-address distance, not an emissions estimate, and not a claim-ready access measure.

## Source Inputs

- Respondent-level survey table: `outputs/07_analysis_ready/data/customer_behavior/customer_survey_respondent_themes.csv`.
- Travel-time field: `pickup_travel_time`, from the survey question asking respondents to estimate travel time to the pickup point.
- Pickup-mode fields: car, public transport, bicycle/e-bike/micromobility, walk, and other/not relevant flags.

The survey asks for time, not kilometers. The distance categories are therefore estimated from time plus mode assumptions.

## Mode Precedence

Some respondents selected more than one mode. The analysis assigns one dominant mode using this precedence:

1. any car
2. public transport
3. bicycle/e-bike/micromobility
4. walk
5. missing or ambiguous

This precedence is intentionally conservative for distance because motorized modes generally imply a wider feasible catchment than walking.

## Time, Speed, And Circuity Assumptions

Each travel-time bin is converted to a midpoint. The midpoint is multiplied by a mode-specific effective path speed:

- walk: 4.8 km/h
- bicycle/e-bike/micromobility: 12 km/h
- public transport: 12 km/h effective speed, including waiting and transfer friction
- car: 20 km/h urban effective speed

The resulting value is an estimated one-way travel-path distance proxy. This is the distance a person might move through streets, paths, or transit, not the direct straight-line distance used by the circular catchment maps.

To compare the survey proxy with straight-line catchment circles, the method then applies a first-pass city-circuity correction:

`straight_line_equivalent_km = estimated_path_distance_km / circuity_factor`

The first-pass circuity factors are:

- walk: 1.2
- bicycle/e-bike/micromobility: 1.2
- public transport: 1.35
- car: 1.35

For example, a 1 km straight-line walking catchment can correspond to about 1.2 km of actual walking path when the walking circuity factor is 1.2. A respondent with an estimated walking path of 1.2 km is therefore still consistent with being inside a 1 km straight-line pickup circle.

## Radius Categories

The headline radius category uses the straight-line-equivalent midpoint distance:

- `within_1km` when the straight-line-equivalent midpoint estimate is <= 1 km
- `between_1_and_3km` when the straight-line-equivalent midpoint estimate is > 1 km and <= 3 km
- `above_3km` when the straight-line-equivalent midpoint estimate is > 3 km
- `missing_or_ambiguous` when travel time or mode is not usable

The unadjusted path-distance category is kept in `survey_pickup_time_mode_radius_support.csv` as an audit field named `unadjusted_path_radius_category`.

The current summary among respondents with answered travel-time bins is:

- within 1 km: 62 respondents, 51.2%.
- 1-3 km: 40 respondents, 33.1%.
- above 3 km: 16 respondents, 13.2%.
- missing or ambiguous: 3 respondents, 2.5%.

## Straight-Line Versus City Movement

The first calculation is not a straight-line distance. It is an effective travel-path distance proxy inferred from time and mode. The headline category then converts that proxy to a straight-line-equivalent estimate using the circuity factor.

The pickup-area maps and area tables use straight-line circular radii around pickup points. Those circles are simple geographic catchments, not walking, cycling, public-transport, or driving service areas.

The circuity correction is a simple first-pass adjustment. It does not model the actual street network, intersections, barriers, gradients, public-transport routes, waiting time, parking/search time, or route choice.

Because city travel paths are usually longer than straight-line distance, the straight-line-equivalent category is more comparable to the 1 km and 3 km circles than the raw path-distance proxy. It is still approximate and should not be treated as a routed-network result.

## Boundary Sensitivity

The analysis also checks whether the lower, midpoint, and upper ends of each time bin would fall in the same straight-line-equivalent radius category. If they do not, the row is marked as boundary sensitive.

Boundary-sensitive rows should not be over-interpreted. They are useful for showing that the broad time bins create uncertainty near the 1 km and 3 km thresholds.

## Interpretation For 1 km Versus 3 km

- Use 1 km as the conservative/local catchment in headline reporting.
- Keep 3 km as an extended-access sensitivity because a meaningful share of respondents report mode-plus-time combinations consistent with distances beyond 1 km.
- Do not choose 3 km as the only headline radius without stronger address-level or network-distance evidence.

## Future Upgrade

A stronger version would replace this time-plus-mode proxy and simple circuity correction with network-distance or isochrone analysis. For example, walking-network, cycling-network, public-transport, and driving travel-time surfaces could be estimated from official network data or OpenStreetMap-derived routing. That would make the access estimate more comparable to actual movement in Oslo than straight-line circles.

## Outputs

- `outputs/08_exploratory_analysis/customer_behavior/tables/survey_pickup_radius_support_summary.csv`
- `outputs/08_exploratory_analysis/customer_behavior/tables/survey_pickup_time_mode_radius_support.csv`
- `outputs/08_exploratory_analysis/customer_behavior/figures/survey_pickup_time_mode_radius_support_unadjusted.png`
- `outputs/08_exploratory_analysis/customer_behavior/figures/survey_pickup_time_mode_radius_support.png`: adjusted straight-line-equivalent mode-by-radius chart.
- `outputs/08_exploratory_analysis/customer_behavior/figures/survey_pickup_radius_support_adjustment_comparison.png`
