# Driver Involvement In Central-7 Service Area

## Purpose

This note explains the exploratory driver-involvement comparison for home delivery and CCNY in the central-7 pickup-point service area. The area context is the same central-7 / 3 km catchment used in the delivery-time and pickup-area work.

The metric is `distinct driver-week units per completed delivery`. A driver-week unit means one distinct driver counted once in one observed week. The metric is about weekly driver involvement and fragmentation, not route duration, labor hours, payroll FTE, required staffing, concurrent vehicles, or final staffing requirements.

## Scope

- Area context: 66.439 km2.
- Home delivery scope: full Oslo/pilot-scope home-delivery routes where all classified stop proxies are inside the central-7 / 3 km catchment.
- CCNY scope: routes where all classified CCNY pickup stops are in the central 7 pickup points.

## Data Sources

- Home delivery uses the raw `Driver` variable, preserved in the harmonized table as `home_Driver` and carried to route level as `driver_id`.
- CCNY source rows do not contain equivalent driver IDs. The known count of two CCNY vehicles is not a driver count, so no CCNY driver KPI is calculated.

## Calculation

Define the weekly quantities first:

- `D_w` = distinct driver-week units in week `w`. For home delivery this is the count of distinct `driver_id` values observed in that week. It is unavailable for CCNY.
- `N_w` = completed deliveries in week `w`.

The headline KPI first calculates a rate for every observed home-delivery week:

`weekly driver units per 100 deliveries = 100 * D_w / N_w`

It then takes the unweighted arithmetic mean across the W observed weeks:

`mean weekly driver units per 100 deliveries = sum(100 * D_w / N_w) / W`

The pooled ratio `100 * sum(D_w) / sum(N_w)` is retained only as a delivery-volume-weighted diagnostic. No corresponding CCNY calculation is made without driver data.

The weekly-rate checks use each week's ratio separately:

`weekly driver involvement rate = D_w / N_w`

Weekly rates are reported as their arithmetic mean, median, and distribution. The arithmetic mean deliberately gives each observed week equal weight.

A separate whole-pilot context metric is also reported:

`full-period distinct driver units per delivery = distinct drivers observed at least once in the whole period / total completed deliveries`

This answers a narrower question: how many unique drivers appeared at least once during the whole pilot period, normalized by delivery volume. It ignores whether the same driver appeared in many weeks, so it is not the headline driver-involvement metric.

## Results

- Home delivery: 400 distinct driver-week units across 31 observed weeks and 2589 completed deliveries.
- CCNY: driver units are unavailable across 29 observed weeks because driver identifiers were not supplied.
- Home delivery averaged 83.5 deliveries/week and 12.9 distinct drivers/week.
- CCNY averaged 69.8 deliveries/week; the corresponding driver count is unavailable.
- Home delivery averaged 6.47 deliveries per involved driver-week.
- CCNY deliveries per driver-week cannot be calculated from a vehicle count.
- Home delivery full-period distinct drivers: 60 drivers, or 2.317 distinct drivers per 100 completed deliveries.
- CCNY full-period distinct drivers: not available.
- Home delivery involvement per completed delivery: 0.16731 distinct driver-week units.
- CCNY involvement per completed delivery: not available.
- No home/CCNY driver-involvement ratio is calculated.

## Recommended Reporting Unit

For stakeholder reporting, use the arithmetic mean of the weekly distinct-driver units per 100 completed deliveries.

- Home delivery: 16.731 distinct driver-week units per 100 completed deliveries.
- CCNY: not available.

The home value keeps the weekly denominator explicit. It is not comparable with CCNY until equivalent driver data are supplied.

Suggested wording: Across observed central-7 home-delivery weeks, the mean was 16.731 distinct driver units per 100 weekly deliveries. The corresponding CCNY KPI is unavailable because driver identifiers were not supplied.

## Why The 100-Delivery Example Looks High

For home delivery, 15.45 driver-week units per 100 deliveries is high because the observed data has many distinct drivers touching the area, not because each driver worked full time in the area.

- Home delivery observed distribution of distinct drivers/week: min 3, p25 10.5, median 13, p75 15.5, max 23.
- Home delivery median weekly driver units per 100 deliveries: 16.667.
- CCNY weekly driver units and their distribution are unavailable.

## Example: 100 Weekly Deliveries

If the central-7 area has 100 completed deliveries in a week and the observed pilot ratios are used as a simple normalization:

- Home delivery: `100 * 0.16731 = 16.731` distinct driver-week units.
- CCNY: cannot be calculated from the available data.

This should be read as driver involvement intensity, not a claim that fractional drivers can literally be scheduled or that the same value is valid outside the observed pilot operating pattern.

## Guardrails

- This is exploratory and not a final staffing model.
- Home delivery is source-observed through `home_Driver`; CCNY driver data are unavailable.
- The metric does not estimate driver hours, payroll FTE, concurrent vehicles, or wall-clock completion time.
- Do not describe this as drivers required or FTE needed.
- The result should not be used as a final net-impact claim.

## Source Outputs

- `outputs/08_exploratory_analysis/delivery_time/tables/home_delivery_driver_units_by_week_central7_3km.csv`
- `outputs/08_exploratory_analysis/delivery_time/tables/home_delivery_driver_units_summary_central7_3km.csv`
- `outputs/08_exploratory_analysis/delivery_time/tables/ccny_assumed_driver_units_by_week_central7.csv`
- `outputs/08_exploratory_analysis/delivery_time/tables/ccny_assumed_driver_units_summary_central7.csv`
- `outputs/08_exploratory_analysis/delivery_time/tables/driver_units_involvement_comparison_central7.csv`
- `outputs/08_exploratory_analysis/delivery_time/tables/driver_units_weekly_distribution_central7.csv`
