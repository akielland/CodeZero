# Purpose

This memo records the current evidence state for the CodeZero CCNY
evaluation. It is an interim orientation and decision-review document,
not the final report.

The project asks four linked questions:

1.  Does CCNY improve operational efficiency?
2.  Does CCNY plausibly reduce emissions and traffic?
3.  How do customers actually use and experience the service?
4.  What should be improved in future city implementations?

# Current Lifecycle Status

The descriptive evidence phase is mostly complete. First-pass emissions
arithmetic and statistical association modeling are implemented, but
neither is a final net-impact or causal result. Validation and
source-data review remain in progress.

<table>
<colgroup>
<col style="width: 45%" />
<col style="width: 54%" />
</colgroup>
<thead>
<tr>
<th style="text-align: left;">Area</th>
<th style="text-align: left;">Status</th>
</tr>
</thead>
<tbody>
<tr>
<td style="text-align: left;">Raw source inspection and cleaning</td>
<td style="text-align: left;">Implemented with audit outputs</td>
</tr>
<tr>
<td style="text-align: left;">Operational efficiency</td>
<td style="text-align: left;">Carry-forward descriptive finding</td>
</tr>
<tr>
<td style="text-align: left;">Payload harmonization</td>
<td style="text-align: left;">Carry-forward common-support finding</td>
</tr>
<tr>
<td style="text-align: left;">Customer behavior and counterfactual
vehicle-km</td>
<td style="text-align: left;">Exploratory first pass</td>
</tr>
<tr>
<td style="text-align: left;">Pickup area coverage</td>
<td style="text-align: left;">Exploratory first pass</td>
</tr>
<tr>
<td style="text-align: left;">Emissions</td>
<td style="text-align: left;">First-pass arithmetic; not final
emissions</td>
</tr>
<tr>
<td style="text-align: left;">Statistical modeling</td>
<td style="text-align: left;">H-A1 and central 7 / 3 km association
models implemented</td>
</tr>
<tr>
<td style="text-align: left;">Sensitivity and validation</td>
<td style="text-align: left;">Partial; targeted checks in progress</td>
</tr>
</tbody>
</table>

# Carry-Forward Findings

## Operational Efficiency

CCNY uses substantially fewer route kilometres per delivery than home
delivery in the observed Oslo/pilot-scope operation.

-   Full Oslo/pilot scope: CCNY has 4.35 route km per delivery across
    2262 deliveries; home delivery has 15.70 route km per delivery
    across 21169 deliveries.
-   On this aggregate measure, home delivery is 3.61 times higher than
    CCNY.

## Payload-Harmonized Comparison

The same direction holds after restricting the comparison to the
`ccny_p95` service envelope. This is an eligibility-style upper payload
restriction, not proof that the remaining mode-specific payload
distributions have common support or are balanced.

-   Payload-harmonized scope: CCNY has 4.45 route km per delivery across
    1991 retained deliveries.
-   Payload-harmonized home delivery has 16.01 route km per delivery
    across 8078 retained deliveries.
-   On this aggregate measure, home delivery is 3.60 times higher than
    CCNY.

Within this service-envelope scope, the CCNY delivery-row weight
distribution has a mean of 24.5 kg and a median of 13.5 kg. About 40.9%
of non-missing delivery rows weigh at most 10 kg, 53.2% at most 15 kg,
and 25.4% exceed 30 kg. The mean is therefore raised by a substantial
right tail; it is not a route-total average or the weight of a typical
delivery. These data also cannot determine active-transport suitability
from weight alone, because volume, package shape/count, pickup distance,
physical ability, and transport aids matter. The unit is a harmonized
shipment/delivery comparison row, not necessarily one unique customer
order.

The descriptive comparison is not causal. The current H-A1 v2 checkpoint
adjusts the route-km association for average weight and volume while
keeping the delivery-weighted KPI as its target scale. Full
interpretation and source-distance sensitivity results are maintained in
the living report and H-A1 v2 checkpoint notes.

The secondary route-size decomposition models route distance across the
shared 1–19 deliveries-per-route range. Its route-robust joint
mode-by-flexible-count test gives `p = 3.98e-05`. This supports
different associational route-size curves, but the high-count
home-delivery shape is sensitive to recorded distances above 500 km and
requires source verification. Pattern-aware uncertainty for the 17
recurring CCNY distance patterns is still pending, so the narrow p-value
is not publication-level evidence. The model is not a causal effect of
adding deliveries.

For the cleaned central 7 / 3 km population, the mode-only P0 model
reproduces the model-eligible delivery-weighted KPI and gives a
CCNY/home ratio of 0.182. It excludes 10 retained home-delivery routes
with nonpositive recorded distance because a Gamma outcome must be
positive. The primary P3 model controls for route-average delivery
weight and volume and gives 0.252 (95% route-robust CI 0.209 to 0.304).
Adding calendar-week fixed effects in P4 gives 0.258. The separate
equal-route route-size interaction model has a joint mode-by-count
`p = 1.12e-15`. These models use the 19-route distance quarantine for
central distance outcomes; they remain observational associations rather
than causal estimates.

# Exploratory Findings

## Customer Behavior And Counterfactual Vehicle-Km

The current counterfactual vehicle-km scenario compares observed CCNY
vehicle-km with a first-pass without-CCNY scenario based on survey
counterfactual choices.

-   Baseline CCNY vehicle-km per original CCNY delivery: 4.92.
-   Baseline counterfactual vehicle-km per original CCNY delivery:
    20.41.
-   Low/baseline/high counterfactual vehicle-km per original CCNY
    delivery: 14.62 / 20.41 / 28.13.
-   Baseline CCNY minus counterfactual vehicle-km per original CCNY
    delivery: -15.50.

This is vehicle-km arithmetic only. It is not an emissions estimate and
not a final net-impact claim.

## Pickup Area Coverage

Pickup area coverage is currently estimated as straight-line circular
catchments around pickup points, de-overlapped by grid-cell union.

For the central-7 / 3 km route-km comparison, home-delivery distance
quality is assessed only among routes whose publishable
postcode-centroid stops all fall inside that catchment. Of 514
central-area routes, 504 have positive distance. The area-specific
high-tail review temporarily excludes 19 routes (63 deliveries) above
230.11 km from distance calculations. Two are isolated probable
reporting errors; 17 are unresolved distance-scope/provenance cases
rather than confirmed errors. The routes remain in non-distance and
recorded-distance sensitivity analyses, and no corrected distance is
imputed.

-   All 10 pickup points, 1 km radius: 26.226 km2 after removing
    overlap.
-   All 10 pickup points, 3 km radius: 132.066 km2 after removing
    overlap.
-   Central 7 pickup points, 1 km radius: 16.793 km2 after removing
    overlap.
-   Closest pickup-point pair: Bjølsen and Torshov, about 600 m apart.
-   Pickup-point pairs with overlapping catchments: 8 at 1 km radius and
    24 at 3 km radius.

This is not a walking-network service area and is not clipped to an
official Oslo boundary.

# Guardrails

-   No final or customer-inclusive emissions estimate has been
    implemented.
-   No final net-impact claim should be made.
-   Counterfactual vehicle-km remains first-pass and
    assumption-sensitive.
-   Statistical models estimate adjusted associations, not causal
    effects.
-   Files under `ad_hoc/` are not authoritative analysis evidence.
-   Any result used for conclusions should be generated through the
    numbered `R/` pipeline and lifecycle `outputs/` structure.

# Existing Decision Briefs

-   `outputs/12_decision_outputs/briefs/operational_efficiency_payload_harmonized_milestone_ccny_p95.md`
-   `outputs/12_decision_outputs/briefs/customer_behavior_counterfactual_vehicle_km_first_pass.md`

# Key Evidence Files

<table>
<colgroup>
<col style="width: 100%" />
</colgroup>
<thead>
<tr>
<th style="text-align: left;">File</th>
</tr>
</thead>
<tbody>
<tr>
<td
style="text-align: left;">outputs/12_decision_outputs/tables/operational_efficiency_payload_harmonized_milestone_ccny_p95.csv</td>
</tr>
<tr>
<td
style="text-align: left;">outputs/12_decision_outputs/tables/operational_efficiency_descriptive_summary_ccny_p95.csv</td>
</tr>
<tr>
<td
style="text-align: left;">outputs/08_exploratory_analysis/customer_behavior/tables/ccny_vs_counterfactual_vehicle_km_comparison.csv</td>
</tr>
<tr>
<td
style="text-align: left;">outputs/08_exploratory_analysis/customer_behavior/tables/counterfactual_vehicle_km_first_pass.csv</td>
</tr>
<tr>
<td
style="text-align: left;">outputs/08_exploratory_analysis/pickup_area_coverage/tables/ccny_pickup_area_coverage.csv</td>
</tr>
<tr>
<td
style="text-align: left;">outputs/08_exploratory_analysis/pickup_area_coverage/docs/ccny_pickup_area_coverage_notes.md</td>
</tr>
<tr>
<td style="text-align: left;">vds/decision_log.md</td>
</tr>
<tr>
<td style="text-align: left;">vds/assumptions.yml</td>
</tr>
</tbody>
</table>

# Recommended Next Work

1.  Implement emissions only after emission-factor assumptions and
    marginal-trip rules are explicitly approved.
2.  Start statistical analysis/modeling in the formal pipeline, using
    `R/10_modeling.R`, `outputs/09_statistical_analysis`,
    `outputs/10_predictive_modeling`, and
    `outputs/11_sensitivity_validation`.
3.  Convert exploratory vehicle-km scenarios into stability checks
    before using them in any claim-level result.
4.  Upgrade pickup-area coverage with official boundary clipping and
    network service areas before making access or placement claims.
