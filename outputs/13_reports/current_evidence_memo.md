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

The project entered publication preparation after the Level 3
operational-efficiency checkpoint. Statistical association modeling is
aligned with the selected Level 3 comparisons. The existing first-pass
GHG, PM, and congestion-pressure arithmetic predates that selection and
remains historical until it is regenerated on the same Level 3
populations; it is not a final net-impact result. The first approved
questionnaire analysis now includes respondent-level current-footprint
and without-CCNY counterfactual v2 vehicle-km scenarios; driver/register
source reconciliation and predictive validation remain unfinished
workstreams.

<table>
<colgroup>
<col style="width: 34%" />
<col style="width: 65%" />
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
<td style="text-align: left;">Current Level 3 observed KPI
checkpoint</td>
</tr>
<tr>
<td style="text-align: left;">Payload harmonization</td>
<td style="text-align: left;">Historical service-envelope context; no
Level 3 p95 filter</td>
</tr>
<tr>
<td style="text-align: left;">Customer behavior and counterfactual
vehicle-km</td>
<td style="text-align: left;">Exploratory respondent-level current
footprint and counterfactual v2</td>
</tr>
<tr>
<td style="text-align: left;">Pickup area coverage</td>
<td style="text-align: left;">Exploratory first pass</td>
</tr>
<tr>
<td style="text-align: left;">Store-to-zone access distance</td>
<td style="text-align: left;">Exploratory fixed-gate Level 3 route
decomposition implemented</td>
</tr>
<tr>
<td style="text-align: left;">Emissions</td>
<td style="text-align: left;">First-pass arithmetic; not final
emissions</td>
</tr>
<tr>
<td style="text-align: left;">Statistical modeling</td>
<td style="text-align: left;">Current Level 3 P0-P4 checkpoint
implemented; older H-A1/central models retained as lineage</td>
</tr>
<tr>
<td style="text-align: left;">Sensitivity and validation</td>
<td style="text-align: left;">Operational checks implemented; predictive
and source-system validation incomplete</td>
</tr>
</tbody>
</table>

# Carry-Forward Findings

## Operational Efficiency

The current operational baseline uses Level 3 continuous
Pickup-to-Return home records and separates three questions rather than
treating one population pairing as universally representative.

-   Primary central 7 / 3 km Level 3: 3.840 km per delivery for
    central-seven CCNY and 7.508 for central home delivery; P3 ratio
    0.681 (0.517 to 0.896).
-   Supporting Oslo-wide benchmark: the same central-seven CCNY
    population remains at 3.840 km per delivery and is compared with
    7.065 for full Oslo/pilot home delivery; P3 ratio 0.801 (0.702 to
    0.914).
-   Historical all-ten-site context: observed ratio 0.615 and P3 ratio
    0.904 (0.795 to 1.029).

Observed arithmetic is primary; P3 is supporting payload-adjusted
evidence. The 3 km union is a home-comparison area, not a measured CCNY
customer catchment. The Oslo-wide benchmark responds to that limitation
but deliberately does not match destination geography. P3 does not
adjust geography, depot, route density, customer selection, or travel
mode. The comparisons reuse central CCNY and/or home routes, so they are
not independent replications. The three terminated edge sites remain in
historical context to preserve the whole pilot, but are not treated as
the continuing Oslo network.

<table>
<caption>Separated Level 3 comparison roles</caption>
<colgroup>
<col style="width: 4%" />
<col style="width: 9%" />
<col style="width: 9%" />
<col style="width: 33%" />
<col style="width: 42%" />
</colgroup>
<thead>
<tr>
<th style="text-align: left;">Status</th>
<th style="text-align: left;">CCNY population</th>
<th style="text-align: left;">Home population</th>
<th style="text-align: left;">Question</th>
<th style="text-align: left;">Main limitation</th>
</tr>
</thead>
<tbody>
<tr>
<td style="text-align: left;">primary</td>
<td style="text-align: left;">central-seven CCNY reference routes</td>
<td style="text-align: left;">central 7 / 3 km Level 3 home routes</td>
<td style="text-align: left;">How does central CCNY compare with
verified home delivery in the immediate central service vicinity?</td>
<td style="text-align: left;">The 3 km union is a home-delivery
comparison area, not an observed CCNY customer catchment; the selected
home subset is small and Billingstad/Furuset origins differ.</td>
</tr>
<tr>
<td style="text-align: left;">supporting_benchmark</td>
<td style="text-align: left;">the same central-seven CCNY reference
routes</td>
<td style="text-align: left;">full Oslo/pilot Level 3 home routes</td>
<td style="text-align: left;">Does the central CCNY route result remain
directionally favourable when benchmarked against verified home delivery
across Oslo rather than a 3 km vicinity?</td>
<td style="text-align: left;">Not a matched counterfactual: full Oslo
home routes have a broader destination and density distribution; P3
adjusts weight and volume but not geography, density, depot access, or
customer selection.</td>
</tr>
<tr>
<td style="text-align: left;">historical_context</td>
<td style="text-align: left;">all-ten-site CCNY reference routes</td>
<td style="text-align: left;">the same full Oslo/pilot Level 3 home
routes</td>
<td style="text-align: left;">What was observed across the complete
ten-site pilot, including the three later-terminated edge sites?</td>
<td style="text-align: left;">The three edge pickup points can serve
cross-boundary catchments, so all-ten CCNY is not a clean Oslo-only
comparator and is not the future-facing network configuration.</td>
</tr>
</tbody>
</table>

The central audit demonstrates that `RouteActualDistance` may describe a
fuller or unknown-scope route than the supplied visible
completed-delivery denominator. Because the same home-delivery source
files feed the historical full and payload-harmonized views, those broad
results remain recorded-file context until IKEA confirms the export and
distance semantics.

## Historical Payload-Harmonized Context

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

The central home-delivery route audit changes the status of the earlier
cleaned central model. Only 176 of 495 records contain stop 1, 53
contain the complete numbered sequence from 1 through the visible
maximum, and 48 can be certified as continuous Pickup-to-Return records.
An incomplete record cannot establish that every route stop is inside
the central catchment, and its recorded route distance may not
correspond to its visible completed-delivery denominator. The former
cleaned central P0-P4 and R1 results are therefore retained as
recorded-file sensitivities rather than the preferred internally valid
central analysis.

The current Level 3 models now use the visible-position denominator
throughout. In the primary central comparison, 48 home routes / 347
verified deliveries are compared with 204 CCNY routes / 2025 deliveries.
Observed aggregate intensity is 7.508 km per home delivery versus 3.840
for CCNY. Payload-adjusted P3 standardizes to 5.894 versus 4.011 and
gives a CCNY/home ratio of 0.681 (95% route-robust CI 0.517 to 0.896).
Holding those 204 central CCNY routes fixed and broadening home delivery
to 487 full Oslo/pilot routes gives a P3 ratio of 0.801 (0.702 to
0.914). The all-ten historical ratio is 0.904. These remain selected,
origin-unmatched associations; the earlier 345-delivery strict-model
files are retained as historical audit outputs.

A three-level StopNumber sensitivity now makes the denominator
uncertainty explicit. In the central visible-stop scope, L1 gives 20.98
km per visible numbered completed Delivery position. L2 assumes every
unexplained position before the final Return is a completed delivery
after subtracting visible pickups, returns, breaks, charging events, and
non-completed deliveries; this deliberately home-favourable bound gives
10.87. L3, the strict continuous-record subset, gives 7.51. The full
Oslo/pilot L3 extension gives 7.07 for home delivery versus 4.35 for
all-ten-site CCNY; this is historical whole-pilot denominator context.
The current Level 3 P0-P4 models use the same visible completed-position
N as these L3 descriptive rows, including completed positions without
shipment IDs. L2 is a bound, not a corrected delivery count, and L3
remains selected; neither resolves the geography of absent stops.

<table>
<caption>Current Level 3 observed and payload-adjusted route-efficiency
results</caption>
<colgroup>
<col style="width: 6%" />
<col style="width: 19%" />
<col style="width: 3%" />
<col style="width: 3%" />
<col style="width: 5%" />
<col style="width: 5%" />
<col style="width: 8%" />
<col style="width: 8%" />
<col style="width: 9%" />
<col style="width: 9%" />
<col style="width: 6%" />
<col style="width: 3%" />
<col style="width: 3%" />
<col style="width: 7%" />
</colgroup>
<thead>
<tr>
<th style="text-align: left;">Status</th>
<th style="text-align: left;">Scope</th>
<th style="text-align: right;">CCNY routes</th>
<th style="text-align: right;">Home routes</th>
<th style="text-align: right;">CCNY deliveries</th>
<th style="text-align: right;">Home deliveries</th>
<th style="text-align: right;">Observed CCNY km/delivery</th>
<th style="text-align: right;">Observed home km/delivery</th>
<th style="text-align: right;">P3 adjusted CCNY km/delivery</th>
<th style="text-align: right;">P3 adjusted home km/delivery</th>
<th style="text-align: right;">P3 CCNY/home ratio</th>
<th style="text-align: right;">P3 CI low</th>
<th style="text-align: right;">P3 CI high</th>
<th style="text-align: right;">P4 week-adjusted ratio</th>
</tr>
</thead>
<tbody>
<tr>
<td style="text-align: left;">primary</td>
<td style="text-align: left;">Central 7 / 3 km Level 3 home versus
central CCNY reference</td>
<td style="text-align: right;">204</td>
<td style="text-align: right;">48</td>
<td style="text-align: right;">2025</td>
<td style="text-align: right;">347</td>
<td style="text-align: right;">3.840</td>
<td style="text-align: right;">7.508</td>
<td style="text-align: right;">4.011</td>
<td style="text-align: right;">5.894</td>
<td style="text-align: right;">0.681</td>
<td style="text-align: right;">0.517</td>
<td style="text-align: right;">0.896</td>
<td style="text-align: right;">0.611</td>
</tr>
<tr>
<td style="text-align: left;">supporting_benchmark</td>
<td style="text-align: left;">Central 7 CCNY versus full Oslo/pilot
Level 3 home benchmark</td>
<td style="text-align: right;">204</td>
<td style="text-align: right;">487</td>
<td style="text-align: right;">2025</td>
<td style="text-align: right;">4595</td>
<td style="text-align: right;">3.840</td>
<td style="text-align: right;">7.065</td>
<td style="text-align: right;">5.090</td>
<td style="text-align: right;">6.355</td>
<td style="text-align: right;">0.801</td>
<td style="text-align: right;">0.702</td>
<td style="text-align: right;">0.914</td>
<td style="text-align: right;">0.789</td>
</tr>
<tr>
<td style="text-align: left;">historical_context</td>
<td style="text-align: left;">Full Oslo/pilot Level 3 home versus full
CCNY reference</td>
<td style="text-align: right;">270</td>
<td style="text-align: right;">487</td>
<td style="text-align: right;">2262</td>
<td style="text-align: right;">4595</td>
<td style="text-align: right;">4.347</td>
<td style="text-align: right;">7.065</td>
<td style="text-align: right;">5.699</td>
<td style="text-align: right;">6.304</td>
<td style="text-align: right;">0.904</td>
<td style="text-align: right;">0.795</td>
<td style="text-align: right;">1.029</td>
<td style="text-align: right;">0.890</td>
</tr>
</tbody>
</table>

The operational summary has therefore been rebuilt from one internally
consistent definition. The earlier draft mixed route counts from the
central sample with payload medians from a separate payload-harmonized
sample, labelled total km divided by total deliveries as a median, and
labelled mean deliveries per route as a median. The corrected values
are:

<table>
<caption>Level 3 operational summary and central CCNY
reference</caption>
<colgroup>
<col style="width: 18%" />
<col style="width: 3%" />
<col style="width: 4%" />
<col style="width: 4%" />
<col style="width: 7%" />
<col style="width: 11%" />
<col style="width: 11%" />
<col style="width: 12%" />
<col style="width: 12%" />
<col style="width: 13%" />
</colgroup>
<thead>
<tr>
<th style="text-align: left;">Delivery mode / scope</th>
<th style="text-align: right;">Routes</th>
<th style="text-align: right;">Deliveries</th>
<th style="text-align: right;">Total km</th>
<th style="text-align: right;">Median route km</th>
<th style="text-align: right;">Aggregate km per delivery</th>
<th style="text-align: right;">Mean deliveries per route</th>
<th style="text-align: right;">Median deliveries per route</th>
<th style="text-align: right;">Median delivery weight (kg)</th>
<th style="text-align: right;">Median total route weight (kg)</th>
</tr>
</thead>
<tbody>
<tr>
<td style="text-align: left;">Home Delivery (Full Oslo pilot; Level
3)</td>
<td style="text-align: right;">487</td>
<td style="text-align: right;">4595</td>
<td style="text-align: right;">32464.88</td>
<td style="text-align: right;">65.12</td>
<td style="text-align: right;">7.07</td>
<td style="text-align: right;">9.44</td>
<td style="text-align: right;">9</td>
<td style="text-align: right;">67.02</td>
<td style="text-align: right;">924.91</td>
</tr>
<tr>
<td style="text-align: left;">Home Delivery (Central 7 / 3 km; Level
3)</td>
<td style="text-align: right;">48</td>
<td style="text-align: right;">347</td>
<td style="text-align: right;">2605.25</td>
<td style="text-align: right;">53.12</td>
<td style="text-align: right;">7.51</td>
<td style="text-align: right;">7.23</td>
<td style="text-align: right;">6</td>
<td style="text-align: right;">76.28</td>
<td style="text-align: right;">938.29</td>
</tr>
<tr>
<td style="text-align: left;">CCNY (Central 7 pickup points)</td>
<td style="text-align: right;">204</td>
<td style="text-align: right;">2025</td>
<td style="text-align: right;">7775.20</td>
<td style="text-align: right;">38.91</td>
<td style="text-align: right;">3.84</td>
<td style="text-align: right;">9.93</td>
<td style="text-align: right;">9</td>
<td style="text-align: right;">13.90</td>
<td style="text-align: right;">227.73</td>
</tr>
</tbody>
</table>

For home delivery, N and payload both come from distinct visible
numbered completed Delivery positions on continuous Pickup-to-Return
records. Total route weight enters its median only for routes with
weight recorded on every selected position. CCNY is the central
reference rather than an L3 record because the source has no directly
analogous home-route completeness test. The two home rows are selected
subsets, and the central home comparison remains origin-unmatched
(Furuset versus Billingstad for CCNY).

The corresponding route-level file is
`outputs/09_statistical_analysis/home_delivery_stop_number_sensitivity/data/level3_operational_route_dataset.csv`.
It contains 487 full-pilot home L3 rows, 48 central-seven / 3 km home L3
rows, and 204 central CCNY reference rows. Because the central home
routes are members of the full-pilot group, `route_record_id` is the
unique long-form analysis identifier.

<table>
<caption>Level 3 operational service indicators with explicit
coverage</caption>
<colgroup>
<col style="width: 14%" />
<col style="width: 7%" />
<col style="width: 14%" />
<col style="width: 7%" />
<col style="width: 15%" />
<col style="width: 8%" />
<col style="width: 10%" />
<col style="width: 6%" />
<col style="width: 9%" />
<col style="width: 4%" />
</colgroup>
<thead>
<tr>
<th style="text-align: left;">Delivery mode / scope</th>
<th style="text-align: left;">Distinct driver units</th>
<th style="text-align: right;">Mean weekly driver units per 100
deliveries</th>
<th style="text-align: right;">Distinct vehicle units</th>
<th style="text-align: right;">Mean weekly vehicle units per 100
deliveries</th>
<th style="text-align: right;">Mean deliveries per tour</th>
<th style="text-align: right;">Median headline load factor (%)</th>
<th style="text-align: left;">Load-factor routes</th>
<th style="text-align: right;">Vehicle minutes per delivery</th>
<th style="text-align: left;">Timed routes</th>
</tr>
</thead>
<tbody>
<tr>
<td style="text-align: left;">Home Delivery (Full Oslo pilot; Level
3)</td>
<td style="text-align: left;">53 observed</td>
<td style="text-align: right;">7.51</td>
<td style="text-align: right;">31</td>
<td style="text-align: right;">7.20</td>
<td style="text-align: right;">9.44</td>
<td style="text-align: right;">78.78</td>
<td style="text-align: left;">151/487</td>
<td style="text-align: right;">32.76</td>
<td style="text-align: left;">475/487</td>
</tr>
<tr>
<td style="text-align: left;">Home Delivery (Central 7 / 3 km; Level
3)</td>
<td style="text-align: left;">22 observed</td>
<td style="text-align: right;">17.58</td>
<td style="text-align: right;">16</td>
<td style="text-align: right;">18.28</td>
<td style="text-align: right;">7.23</td>
<td style="text-align: right;">84.93</td>
<td style="text-align: left;">16/48</td>
<td style="text-align: right;">40.84</td>
<td style="text-align: left;">47/48</td>
</tr>
<tr>
<td style="text-align: left;">CCNY (Central 7 reference)</td>
<td style="text-align: left;">Not available</td>
<td style="text-align: right;">NA</td>
<td style="text-align: right;">2</td>
<td style="text-align: right;">3.48</td>
<td style="text-align: right;">9.93</td>
<td style="text-align: right;">23.97</td>
<td style="text-align: left;">197/204</td>
<td style="text-align: right;">26.01</td>
<td style="text-align: left;">204/204</td>
</tr>
</tbody>
</table>

<table>
<caption>Eligible vehicle departures at or above 75% of assumed carrying
capacity</caption>
<colgroup>
<col style="width: 26%" />
<col style="width: 15%" />
<col style="width: 11%" />
<col style="width: 12%" />
<col style="width: 13%" />
<col style="width: 20%" />
</colgroup>
<thead>
<tr>
<th style="text-align: left;">Delivery mode / scope</th>
<th style="text-align: right;">Capacity assumption (kg)</th>
<th style="text-align: right;">75% threshold (kg)</th>
<th style="text-align: left;">Eligible departures</th>
<th style="text-align: right;">At or above threshold</th>
<th style="text-align: right;">Share of eligible departures (%)</th>
</tr>
</thead>
<tbody>
<tr>
<td style="text-align: left;">Home Delivery (Full Oslo pilot; Level
3)</td>
<td style="text-align: right;">950</td>
<td style="text-align: right;">712.5</td>
<td style="text-align: left;">151/487</td>
<td style="text-align: right;">86</td>
<td style="text-align: right;">56.95</td>
</tr>
<tr>
<td style="text-align: left;">Home Delivery (Central 7 / 3 km; Level
3)</td>
<td style="text-align: right;">950</td>
<td style="text-align: right;">712.5</td>
<td style="text-align: left;">16/48</td>
<td style="text-align: right;">11</td>
<td style="text-align: right;">68.75</td>
</tr>
<tr>
<td style="text-align: left;">CCNY (Central 7 reference)</td>
<td style="text-align: right;">950</td>
<td style="text-align: right;">712.5</td>
<td style="text-align: left;">197/204</td>
<td style="text-align: right;">8</td>
<td style="text-align: right;">4.06</td>
</tr>
</tbody>
</table>

<table>
<caption>Delivery-company route-window time per completed
delivery</caption>
<colgroup>
<col style="width: 26%" />
<col style="width: 19%" />
<col style="width: 8%" />
<col style="width: 15%" />
<col style="width: 16%" />
<col style="width: 13%" />
</colgroup>
<thead>
<tr>
<th style="text-align: left;">Delivery mode / scope</th>
<th style="text-align: right;">Minutes per completed delivery</th>
<th style="text-align: left;">Timed routes</th>
<th style="text-align: right;">Timed-route coverage (%)</th>
<th style="text-align: right;">Deliveries on timed routes</th>
<th style="text-align: right;">Delivery coverage (%)</th>
</tr>
</thead>
<tbody>
<tr>
<td style="text-align: left;">Home Delivery (Full Oslo pilot; Level
3)</td>
<td style="text-align: right;">32.76</td>
<td style="text-align: left;">475/487</td>
<td style="text-align: right;">97.54</td>
<td style="text-align: right;">4482</td>
<td style="text-align: right;">97.54</td>
</tr>
<tr>
<td style="text-align: left;">Home Delivery (Central 7 / 3 km; Level
3)</td>
<td style="text-align: right;">40.84</td>
<td style="text-align: left;">47/48</td>
<td style="text-align: right;">97.92</td>
<td style="text-align: right;">333</td>
<td style="text-align: right;">95.97</td>
</tr>
<tr>
<td style="text-align: left;">CCNY (Central 7 reference)</td>
<td style="text-align: right;">26.01</td>
<td style="text-align: left;">204/204</td>
<td style="text-align: right;">100.00</td>
<td style="text-align: right;">2025</td>
<td style="text-align: right;">100.00</td>
</tr>
</tbody>
</table>

Full-period home driver counts are observed source IDs. CCNY driver
counts are unavailable: the project information concerns two vehicles,
which must not be converted into two drivers. The home KPI is the
arithmetic mean across observed weeks of
`100 * distinct weekly drivers / weekly completed deliveries`; it
measures involvement and fragmentation, not staffing or FTE. Home
headline load factor requires complete payload and exactly one visible
Pickup because multiple Pickups may represent reloading waves; CCNY
assumes one depot departure. Time is delivery-company route-window time
with route coverage reported, not customer time or wall-clock staffing.

The vehicle KPI uses the same weekly arithmetic-mean definition. Home
delivery counts distinct observed `home_VehicleName` values in each
week. CCNY uses the explicit project information that two vehicles
served the operation, applied as two vehicle units in each observed
week; contextual vehicle labels inherited from route-distance evidence
are not treated as physical vehicle IDs. This is a normalized
involvement indicator, not a vehicle-concurrency or minimum-fleet model.

The analysis uses the confirmed carrying capacity of 950 kg, making the
75% threshold 712.5 kg. For each eligible departure,
`load factor = complete route payload in kg / 950`; the KPI is
`departures with payload >= 712.5 kg / all eligible departures`. It
counts eligible departure records, not distinct physical vehicles. Home
routes require complete payload and exactly one visible Pickup;
complete-payload routes with multiple Pickups are excluded because total
route payload may span several warehouse departures. The central-home
estimate therefore has only 16/48 route-record coverage and should be
presented with that denominator.

Time per delivery is calculated as
`total eligible route-window minutes / completed deliveries on the same timed routes`.
It is a pooled vehicle/driver-time KPI, not the unweighted mean of
route-level time-per-delivery values. Home delivery uses strict
first-Pickup-to-final-Return elapsed time; CCNY uses valid
RouteStart-to-RouteEnd elapsed time. The result excludes customer time
and must not be interpreted as staffing time or literal wall-clock time
to complete one delivery.

Level 3 currently uses **no p95 payload exclusion**. The established
broader `ccny_p95` route-maximum cutoffs are 224.864 kg and 1.236699 m3.
Recalculated on the new 204-route central CCNY reference, the
route-maximum p95 values are 234.448 kg and 1.341978 m3;
individual-delivery-row p95 values are 97.108 kg and 0.494106 m3. These
recalculated values are audit context only and do not change route
selection.

<img src="/Users/anderskielland/Documents/CodeZero/CodeZero_Codex/outputs/09_statistical_analysis/home_delivery_stop_number_sensitivity/figures/level3_weight_overlap_by_mode.png" alt="Recorded delivery-weight overlap in the new central comparison. CCNY p95 lines are descriptive and are not applied as Level 3 filters." width="100%" />
<p class="caption">
Recorded delivery-weight overlap in the new central comparison. CCNY p95
lines are descriptive and are not applied as Level 3 filters.
</p>

Median individual delivery weight is 76.3 kg for central Level 3 home
delivery and 13.9 kg for CCNY. The descriptive CCNY delivery-row p95 is
97.1 kg, exceeded by 39.8% of finite positive central-home delivery
weights. At route-maximum grain, 62.5% of central-home route maxima
exceed the descriptive CCNY route p95. This material product-mix
difference is important context for stakeholders and supports
payload-adjusted and overlap-restricted sensitivity results; it is not
evidence that delivery mode causes product weight.

# Exploratory Findings

## Customer Behavior And Counterfactual Vehicle-Km

Counterfactual v2 compares the implemented respondent-level current CCNY
footprint with a without-CCNY scenario based on respondent-level
fractional allocation of the 141 survey answers. For publication, the
central comparison uses the seven central pickup-point proxies, assigns
each to the nearer of Billingstad or Furuset, and applies the resulting
20.225571 km mean routed roundtrip with a 62.5% car-participation proxy.
The earlier ten-site 50/50 scenario is retained as full-scope context
and analysis lineage, not as the chapter’s primary store-distance
assumption.

-   Earlier full Oslo/pilot 50/50 scenario, retained as context: current
    CCNY footprint 5.83 versus without-CCNY 10.15 vehicle-km per
    original order-equivalent; counterfactual minus current 4.32.
-   Publication-selected central 7 / 3 km scenario: current CCNY
    footprint 5.32 versus without-CCNY 7.23; counterfactual minus
    current 1.91.
-   Approved one-factor without-CCNY range: 7.21 to 15.24 in full
    Oslo/pilot and 7.23 to 15.35 in central 7 / 3 km.

Post/parcel, other, non-car store activity, and possible non-IKEA
substitution remain unquantified. Their zero entries are conservative
omissions, not evidence of no transport. This is vehicle-km arithmetic
only, not an emissions estimate, causal effect, or final net-impact
claim. The Level 3 operational baseline and P3 are unchanged.

## Store-To-Zone Access-Distance Sensitivity

This fixed-gate sensitivity removes the directional road distance
between each IKEA store and the first agreed crossing into the union of
the seven central 3 km circles. It uses only the selected 48 home Level
3 routes / 347 verified deliveries and 204 central CCNY routes / 2025
deliveries; the scope audit passes and no incomplete home route enters.

The fixed corridors are Billingstad to E18 at Sollerud (10.306 km
outward and 10.551 km back) and Furuset to Strømsveien at Ulven (4.193
km outward and 4.356 km back).

<img src="/Users/anderskielland/Documents/CodeZero/CodeZero_Codex/outputs/11_sensitivity_validation/store_zone_access/figures/store_zone_fixed_crossings_map.png" alt="Fixed directional IKEA-store access corridors to the union of the central-seven 3 km circles. Map tiles © OpenStreetMap contributors; routing OSRM." width="100%" />
<p class="caption">
Fixed directional IKEA-store access corridors to the union of the
central-seven 3 km circles. Map tiles © OpenStreetMap contributors;
routing OSRM.
</p>

Home stop sequences yield 78 Furuset departures and 78 returns after 15
documented route-boundary decisions; CCNY uses 204 Billingstad
departures and the same number of assumed returns. No selected route
physically visits both stores. After subtracting those access legs,
estimated in-zone distance is 1.738 km per CCNY delivery and 5.586 per
home delivery, a CCNY/home ratio of 0.311. The explicit-transition-only
check, before the 15 boundary decisions, gives a ratio of 0.301.

<img src="/Users/anderskielland/Documents/CodeZero/CodeZero_Codex/outputs/11_sensitivity_validation/store_zone_access/figures/store_zone_access_km_per_delivery.png" alt="Complete-route and estimated fixed-gate in-zone vehicle km per completed delivery." width="100%" />
<p class="caption">
Complete-route and estimated fixed-gate in-zone vehicle km per completed
delivery.
</p>

This is not GPS-observed in-zone movement. The circle union is neither
the Oslo municipal boundary nor a traffic-regulation boundary, and the
result remains origin- and measurement-unmatched: home distance is
recorded while CCNY distance is modelled. Route-engine access durations
are retained as reference metadata but are not subtracted from the
delivery-time KPI because home and CCNY use different route-time
windows. The observed Level 3 KPI and P3/P4 estimates remain unchanged.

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
-   Do not use the historical first-pass GHG, PM, or congestion-pressure
    numbers as current publication comparisons until they are
    regenerated from the selected Level 3 populations.
-   No final net-impact claim should be made.
-   Counterfactual v2 remains exploratory and assumption-sensitive
    despite stable direction across the approved one-factor scenarios.
-   The store-to-zone result is an exploratory fixed-gate route
    decomposition, not GPS-observed in-zone distance, a causal
    reduction, or a time/congestion/emissions result.
-   Statistical models estimate adjusted associations, not causal
    effects.
-   Files under `ad_hoc/` are not authoritative analysis evidence.
-   Any result used for conclusions should be generated through the
    numbered `R/` pipeline and lifecycle `outputs/` structure.

# Existing Decision Briefs

-   `outputs/12_decision_outputs/briefs/operational_efficiency_payload_harmonized_milestone_ccny_p95.md`
-   `outputs/12_decision_outputs/briefs/customer_behavior_counterfactual_vehicle_km_v2.md`
-   `outputs/12_decision_outputs/briefs/store_zone_access_sensitivity.md`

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
style="text-align: left;">outputs/08_exploratory_analysis/customer_behavior/counterfactual_v2/tables/counterfactual_v2_level3_comparison.csv</td>
</tr>
<tr>
<td
style="text-align: left;">outputs/08_exploratory_analysis/customer_behavior/counterfactual_v2/tables/counterfactual_v2_components.csv</td>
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
<td
style="text-align: left;">outputs/09_statistical_analysis/central7_3km_strict_record/docs/central7_3km_home_route_record_incompleteness_note.md</td>
</tr>
<tr>
<td
style="text-align: left;">outputs/09_statistical_analysis/home_delivery_stop_number_sensitivity/docs/home_delivery_stop_number_sensitivity_notes.md</td>
</tr>
<tr>
<td
style="text-align: left;">outputs/09_statistical_analysis/home_delivery_stop_number_sensitivity/tables/level3_p3_reporting_summary.csv</td>
</tr>
<tr>
<td
style="text-align: left;">outputs/11_sensitivity_validation/store_zone_access/docs/store_zone_access_methods_and_results.md</td>
</tr>
<tr>
<td
style="text-align: left;">outputs/11_sensitivity_validation/store_zone_access/tables/store_zone_access_comparison.csv</td>
</tr>
<tr>
<td
style="text-align: left;">outputs/12_decision_outputs/briefs/store_zone_access_sensitivity.md</td>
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

1.  Draft the scientific chapter from the current evidence hierarchy:
    route-record validity, observed Level 3 KPI, P3 supporting
    association, P4 sensitivity, and explicitly exploratory supporting
    indicators.
2.  Review the implemented questionnaire current-footprint and
    counterfactual v2 results before deciding whether any additional
    Family B descriptive analysis is chapter-relevant; keep
    driver/register work at its separate native grain.
3.  Reconcile the incomplete home-route export and `RouteActualDistance`
    semantics with IKEA before upgrading broad route-efficiency claims.
4.  Convert exploratory customer vehicle-km scenarios into stability
    checks before using them in any claim-level result.
5.  Upgrade pickup-area coverage with official boundary clipping and
    network service areas before making access or placement claims.
6.  Implement customer-inclusive emissions only after emission factors
    and marginal-trip rules are approved.
