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
- CCNY source rows do not contain equivalent driver IDs. CCNY therefore uses the explicit project-information assumption that 2 drivers were used for the central-7 CCNY pilot group.

## Calculation

Define the weekly quantities first:

- `D_w` = distinct driver-week units in week `w`. For home delivery this is the count of distinct `driver_id` values observed in that week. For CCNY this is fixed at 2 by assumption.
- `N_w` = completed deliveries in week `w`.

The headline rate is a pooled rate across the whole observed period:

`pooled driver involvement per delivery = sum(D_w) / sum(N_w)`

For stakeholder reporting, this is multiplied by 100:

`pooled driver-week units per 100 deliveries = 100 * sum(D_w) / sum(N_w)`

For home delivery, `sum(D_w)` is the sum of each week's distinct driver count. For CCNY, `sum(D_w)` is `2 * observed CCNY weeks` because the CCNY driver IDs are unavailable and the central-7 group is assumed to have used 2 drivers.

The weekly-rate checks use each week's ratio separately:

`weekly driver involvement rate = D_w / N_w`

Those weekly rates are reported as mean, median, and distribution diagnostics. They should not be summed directly: `sum(D_w / N_w)` is not an interpretable headline metric because it adds ratios with no delivery-volume weighting.

A separate whole-pilot context metric is also reported:

`full-period distinct driver units per delivery = distinct drivers observed at least once in the whole period / total completed deliveries`

This answers a narrower question: how many unique drivers appeared at least once during the whole pilot period, normalized by delivery volume. It ignores whether the same driver appeared in many weeks, so it is not the headline driver-involvement metric.

## Results

- Home delivery: 400 distinct driver-week units across 31 observed weeks and 2589 completed deliveries.
- CCNY: 58 assumed driver-week units across 29 observed weeks and 2025 completed deliveries.
- Home delivery averaged 83.5 deliveries/week and 12.9 distinct drivers/week.
- CCNY averaged 69.8 deliveries/week and 2 assumed drivers/week.
- Home delivery averaged 6.47 deliveries per involved driver-week.
- CCNY averaged 34.91 deliveries per assumed driver-week.
- Home delivery full-period distinct drivers: 60 drivers, or 2.317 distinct drivers per 100 completed deliveries.
- CCNY full-period assumed distinct drivers: 2 drivers, or 0.099 assumed distinct drivers per 100 completed deliveries.
- Home delivery involvement per completed delivery: 0.1545 distinct driver-week units.
- CCNY involvement per completed delivery: 0.028642 assumed driver-week units.
- Home delivery is 5.394 times higher than CCNY on this normalized driver-involvement metric.

## Recommended Reporting Unit

The per-delivery values are mathematically correct but hard to read because they are small decimals. For stakeholder reporting, use distinct driver-week units per 100 completed deliveries.

- Home delivery: 15.45 distinct driver-week units per 100 completed deliveries.
- CCNY: 2.864 assumed driver-week units per 100 completed deliveries.

This is easier to explain than saying `0.1545` or `0.028642` driver units per one delivery. It also keeps the denominator explicit and comparable across the two delivery modes.

Suggested wording: In the observed central-7 area, home delivery involved about 15.45 distinct driver-week units per 100 deliveries, compared with 2.86 assumed CCNY driver-week units per 100 deliveries. This indicates much higher driver fragmentation for home delivery in this area, not necessarily higher full-time staffing need.

## Why The 100-Delivery Example Looks High

For home delivery, 15.45 driver-week units per 100 deliveries is high because the observed data has many distinct drivers touching the area, not because each driver worked full time in the area.

- Home delivery observed distribution of distinct drivers/week: min 3, p25 10.5, median 13, p75 15.5, max 23.
- Home delivery median weekly driver units per 100 deliveries: 16.667.
- CCNY weekly driver units are fixed at 2 by assumption; median weekly driver units per 100 deliveries is 2.985.
- The CCNY per-100 value is above 2 because the observed CCNY central-7 volume averaged below 100 deliveries/week.

## Example: 100 Weekly Deliveries

If the central-7 area has 100 completed deliveries in a week and the observed pilot ratios are used as a simple normalization:

- Home delivery: `100 * 0.1545 = 15.45` distinct driver-week units.
- CCNY: `100 * 0.028642 = 2.864` assumed driver-week units.

This should be read as driver involvement intensity, not a claim that fractional drivers can literally be scheduled or that the same value is valid outside the observed pilot operating pattern.

## Guardrails

- This is exploratory and not a final staffing model.
- Home delivery is source-observed through `home_Driver`; CCNY is assumption-based.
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
