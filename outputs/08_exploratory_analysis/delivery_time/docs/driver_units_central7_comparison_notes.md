# Driver Units In Central-7 Service Area

## Purpose

This note explains the exploratory driver-unit comparison for home delivery and CCNY in the central-7 pickup-point service area. The area context is the same central-7 / 3 km catchment used in the delivery-time and pickup-area work.

The metric is `driver-week units per completed delivery`. A driver-week unit means one distinct driver counted once in one observed week. The metric is about weekly driver involvement, not route duration, labor hours, payroll FTE, or final staffing requirements.

## Scope

- Area context: 66.439 km2.
- Home delivery scope: full Oslo/pilot-scope home-delivery routes where all classified stop proxies are inside the central-7 / 3 km catchment.
- CCNY scope: routes where all classified CCNY pickup stops are in the central 7 pickup points.

## Data Sources

- Home delivery uses the raw `Driver` variable, preserved in the harmonized table as `home_Driver` and carried to route level as `driver_id`.
- CCNY source rows do not contain equivalent driver IDs. CCNY therefore uses the explicit project-information assumption that 2 drivers were used for the central-7 CCNY pilot group.

## Calculation

For home delivery, the calculation counts distinct `driver_id` values per observed ISO week, then sums those weekly counts. This avoids the incorrect shortcut of dividing full-period distinct drivers by weeks.

`home driver units per delivery = total weekly distinct driver counts / total completed deliveries`

For CCNY, the calculation assigns 2 assumed driver units to each observed CCNY week with central-7 routes.

`CCNY assumed driver units per delivery = 2 * observed CCNY weeks / total completed CCNY deliveries`

## Results

- Home delivery: 400 driver-week units across 31 observed weeks and 2589 completed deliveries.
- CCNY: 58 assumed driver-week units across 29 observed weeks and 2025 completed deliveries.
- Home delivery per completed delivery: 0.1545 driver-week units.
- CCNY per completed delivery: 0.028642 assumed driver-week units.
- Home delivery is 5.394 times higher than CCNY on this normalized driver-unit metric.

## Recommended Reporting Unit

The per-delivery values are mathematically correct but hard to read because they are small decimals. For stakeholder reporting, use driver-week units per 100 completed deliveries.

- Home delivery: 15.45 driver-week units per 100 completed deliveries.
- CCNY: 2.864 assumed driver-week units per 100 completed deliveries.

This is easier to explain than saying `0.1545` or `0.028642` driver units per one delivery. It also keeps the denominator explicit and comparable across the two delivery modes.

## Example: 100 Weekly Deliveries

If the central-7 area has 100 completed deliveries in a week and the observed pilot ratios are used as a simple normalization:

- Home delivery: `100 * 0.1545 = 15.45` driver-week units.
- CCNY: `100 * 0.028642 = 2.864` assumed driver-week units.

This should be read as driver involvement intensity, not a claim that fractional drivers can literally be scheduled or that the same value is valid outside the observed pilot operating pattern.

## Guardrails

- This is exploratory and not a final staffing model.
- Home delivery is source-observed through `home_Driver`; CCNY is assumption-based.
- The metric does not estimate driver hours, payroll FTE, concurrent vehicles, or wall-clock completion time.
- The result should not be used as a final net-impact claim.

## Source Outputs

- `outputs/08_exploratory_analysis/delivery_time/tables/home_delivery_driver_units_by_week_central7_3km.csv`
- `outputs/08_exploratory_analysis/delivery_time/tables/home_delivery_driver_units_summary_central7_3km.csv`
- `outputs/08_exploratory_analysis/delivery_time/tables/ccny_assumed_driver_units_by_week_central7.csv`
- `outputs/08_exploratory_analysis/delivery_time/tables/ccny_assumed_driver_units_summary_central7.csv`
