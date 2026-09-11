# Executive Summary

This living report summarizes the current evidence from the CodeZero
CCNY pilot. It is designed for decision-makers considering whether
neighborhood pickup-point logistics could be useful in future city
logistics systems. It should be updated as analysis improves.

The primary central urban case compares the **7 continuing central
pickup points** with verified Level 3 home routes whose visible delivery
proxies lie within the **3 km central union**. Only **48 of 495**
cleaned home records enter that comparison, contributing **347 verified
deliveries**. Observed intensity is **3.840 km per delivery for CCNY**
versus **7.508 for home delivery**; P3 gives a CCNY/home ratio of
**0.681** (95% route-robust CI **0.517 to 0.896**).

Because the 3 km union is a home-delivery comparison area---not an
observed boundary on who used the central pickup points---the same
central-seven CCNY routes are also compared with all **487 full
Oslo/pilot Level 3 home routes / 4595 verified deliveries**. This
Oslo-wide benchmark has an observed ratio of **0.543** and a P3 ratio of
**0.801** (95% robust CI **0.702 to 0.914**). It is useful sensitivity
evidence, but it deliberately does not match destination geography. The
all-ten-site comparison is retained as historical whole-pilot context
rather than the headline Oslo comparison.

The report does **not** make a final emissions, congestion, staffing, or
net-impact claim. Customer pickup travel, without-CCNY behavior, exact
address geography, network walking access, and causal identification all
remain limitations.

# Pilot Scope And Guardrails

The CCNY pilot is compared with home delivery using route-level
operational data, payload features, survey data, driver observations,
and first-pass geographic catchment analysis. The main reporting lens is
the central 7 / 3 km scope because it is dense, understandable, and
decision-relevant for urban logistics.

The central 7 / 3 km area covers **66.439 km2** after de-overlapping the
circular catchments. The circles are straight-line catchments, not
walking-network service areas, and they are not clipped to an official
Oslo municipal boundary.

Evidence status:

-   **Primary current operational evidence:** observed Level 3 aggregate
    km per verified completed delivery in the central-seven / central 3
    km comparison.
-   **Supporting Oslo-wide benchmark:** the same central-seven CCNY
    population versus all full Oslo/pilot Level 3 home routes.
-   **Supporting current adjusted evidence:** Level 3 P3
    payload-adjusted associations, with P4 as a week sensitivity.
-   **Data-validity finding:** most central home-delivery records cannot
    be certified as complete route logs; broad central route-km results
    are recorded-file sensitivities.
-   **Historical context and model lineage:** earlier full, `ccny_p95`,
    H-A1, broad-central, R1, and 345-delivery strict-model outputs.
-   **Exploratory supporting evidence:** respondent-level
    current-footprint and counterfactual v2 vehicle-km, Level 3
    delivery-company time, and driver/vehicle-week involvement.
-   **Historical first-pass arithmetic requiring Level 3 regeneration:**
    delivery-van GHG, PM, and the congestion-pressure proxy.
-   **Not claimed:** final net impact, final emissions reductions,
    causal effects, staffing requirements, or network congestion
    effects.

## Why The Comparisons Are Separated

No single pairing answers every relevant question. The comparison ladder
therefore fixes the populations first and gives each result a distinct
role:

  ------------------------------------------------------------------------------------------------------------------------------------------
  Role                                        CCNY population Home         Question             Geography status   Main limitation
                                                              population
  ------------------------------------------- --------------- ------------ -------------------- ------------------ -------------------------
  primary_geographically_focused_comparison   central-seven   central 7 /  How does central     destination-area   The 3 km union is a
                                              CCNY reference  3 km Level 3 CCNY compare with    focused but depot  home-delivery comparison
                                              routes          home routes  verified home        origin unmatched   area, not an observed
                                                                           delivery in the                         CCNY customer catchment;
                                                                           immediate central                       the selected home subset
                                                                           service vicinity?                       is small and
                                                                                                                   Billingstad/Furuset
                                                                                                                   origins differ.

  secondary_oslo_wide_benchmark               the same        full         Does the central     destination        Not a matched
                                              central-seven   Oslo/pilot   CCNY route result    geography          counterfactual: full Oslo
                                              CCNY reference  Level 3 home remain directionally deliberately       home routes have a
                                              routes          routes       favourable when      unmatched broad    broader destination and
                                                                           benchmarked against  benchmark          density distribution; P3
                                                                           verified home                           adjusts weight and volume
                                                                           delivery across Oslo                    but not geography,
                                                                           rather than a 3 km                      density, depot access, or
                                                                           vicinity?                               customer selection.

  historical_all_site_pilot_context           all-ten-site    the same     What was observed    pilot network and  The three edge pickup
                                              CCNY reference  full         across the complete  home geography not points can serve
                                              routes          Oslo/pilot   ten-site pilot,      coextensive        cross-boundary
                                                              Level 3 home including the three                     catchments, so all-ten
                                                              routes       later-terminated                        CCNY is not a clean
                                                                           edge sites?                             Oslo-only comparator and
                                                                                                                   is not the future-facing
                                                                                                                   network configuration.
  ------------------------------------------------------------------------------------------------------------------------------------------

  : Why the three Level 3 comparisons are kept separate.

The analytical reasons are:

1.  **The continuing intervention is the central seven.** These sites
    are the future-facing network configuration, so they remain fixed on
    the CCNY side of both publication-facing comparisons.
2.  **The 3 km area defines the focused home comparator, not the
    customer catchment.** It gives the best available dense-urban
    destination alignment, but it must not be read as evidence that all
    central-site users live within 3 km.
3.  **Observed customer access plausibly extends beyond 3 km.** The
    survey time-plus-mode proxy places **49.3% within 1 km**, **32.1%
    between 1 and 3 km**, and **15.7% above 3 km**. This supports an
    Oslo-wide sensitivity, but respondents are not linked to home
    addresses or pickup sites and the proxy is not a routed distance.
4.  **Central and edge sites have different observed access patterns.**
    Across **2216 orders** at the central seven, walking plus cycling
    accounts for **75.7%** and car for **16.4%**. Across **241 orders**
    at the three edge sites, the corresponding shares are **49.0%** and
    **43.6%**. Pooling them would mix materially different site
    contexts.
5.  **The three edge sites are not a clean Oslo-only comparator.** Their
    location near the municipal edge allows catchments to cross the Oslo
    boundary. They were also terminated, making the all-ten network less
    relevant to a continuing-design question.
6.  **Terminated sites must still remain auditable.** Removing them from
    all history after observing their outcomes would hide part of the
    implemented pilot. The all-ten result is therefore retained,
    explicitly labelled historical whole-pilot context.
7.  **The Oslo-wide benchmark asks a sensitivity question, not a
    matched-counterfactual question.** Holding central CCNY fixed while
    broadening only the home population shows whether the central result
    depends entirely on the narrow home-area filter. It does not
    estimate how the same Oslo customers would have been served under
    each mode.
8.  **The operational estimand excludes customer access travel.** Route
    km per completed delivery measures the delivery-company route.
    Customer walking, cycling, public transport, and car travel belong
    in a separate customer-footprint analysis and cannot be repaired by
    changing the operational comparison population.
9.  **P3 adjusts payload only.** It controls route-average recorded
    weight and volume; it does not balance destination geography, stop
    density, depot access, route planning, time, customer selection, or
    travel mode. Its standardized mode means use the pooled
    delivery-weighted payload distribution within each comparison, so
    those adjusted means should not be compared across scopes even
    though the central CCNY routes are reused.
10. **Origin and route construction still differ.** The retained central
    home routes originate at Furuset, while the central CCNY reference
    patterns originate at Billingstad; home distances are recorded
    routes and CCNY distances use recurring modelled/reference patterns.
    Neither current comparison removes that discrepancy.
11. **Level 3 improves alignment but is selected.** Full Oslo/pilot
    Level 3 uses **487 of 2910 positive-distance broad-visible home
    routes**, while the central comparison uses only **48**. It is
    internally safer for numerator-denominator alignment, not
    automatically representative of all home delivery.
12. **The results are dependent.** The focused and Oslo-wide comparisons
    reuse the same 204 central CCNY routes, and the 48 central home
    routes are nested within the 487-home population. The all-ten
    comparison reuses those full home routes. These are complementary
    views, not independent replications or three separate confirmations.

This hierarchy prevents two opposite errors: assuming the 3 km home area
is the true CCNY customer catchment, and treating the three terminated
edge sites as if they represent the continuing central network.

# Central 7 / 3 km Findings

![Central 7 pickup points with 3 km
catchments](figures/codezero_report/figure_01_central7_3km_oslo_map.png){width="90%"}

The central 7 / 3 km scope is the main urban-core decision lens. CCNY
routes can be classified from their complete pickup-point pattern. For
home delivery, the original broad filter establishes only that all
*visible* publishable postcode-centroid stop proxies fall inside the
selected catchment; it does not establish that every operational stop on
an incomplete route lies inside it.

## Home-Delivery Route-Record Completeness

The delivered home-route files contain a systematic route-context
problem. Among **495 cleaned central home records**, **176 contain stop
1**, **53 contain every numbered position from 1 through the visible
maximum**, and only **48 are certifiable continuous Pickup-to-Return
records**. **241 routes contain internal numbered gaps**, comprising
**842 absent positions between the first and last visible stops**.

This was not introduced by the analytical cleaning. The raw workbooks
and the row-preserving harmonized table both contain **3440 rows** for
these routes, and **0 routes** have a raw-versus-harmonized row-count
difference. The separate RouteOrders workbook covers **258 routes** but
supplies a missing numbered position for **0**.

The problem has two direct consequences. First, absent stops may lie
outside the central catchment, so an incomplete route cannot be
certified as a complete central-area route. Second,
`RouteActualDistance` may describe a fuller vehicle route than the
visible completed-delivery rows. The relevant observed calculation can
therefore be `D_full_or_unknown / N_visible`, rather than the intended
`D_central / N_central`. The visible N is correctly counted from
received rows; it is not verified as the denominator corresponding to
the recorded distance.

::: figure
`<img src="/Users/anderskielland/Documents/CodeZero/CodeZero_Codex/outputs/09_statistical_analysis/central7_3km_strict_record/figures/central7_3km_recorded_distance_vs_visible_deliveries.png" alt="Recorded distance versus visible completed deliveries. Points in panel A are individual positive-distance home-route records; panel B shows medians and interquartile ranges by visible N. The plot illustrates the analytical consequence of incomplete records; the raw numbered gaps and source reconciliation are the primary evidence of missing route context." width="100%" />`{=html}
<p class="caption">
Recorded distance versus visible completed deliveries. Points in panel A
are individual positive-distance home-route records; panel B shows
medians and interquartile ranges by visible N. The plot illustrates the
analytical consequence of incomplete records; the raw numbered gaps and
source reconciliation are the primary evidence of missing route context.
</p>
:::

This is an important data-validity result rather than a minor
limitation. It affects central geography, km per delivery, payload
controls, route-size models, outlier interpretation, and any time, GHG,
PM, congestion, or other indicator divided by visible deliveries. Model
confidence intervals condition on the supplied records and do not
include this systematic uncertainty. Stop-number maxima cannot be used
to replace the observed delivery count as if the missing positions were
known. They can, however, support a deliberately optimistic bound when
that assumption is made explicit.

## Three-Level StopNumber Sensitivity

The home-delivery data are therefore compared at three evidence levels.
**L1** divides recorded distance by visible completed deliveries. **L2**
is restricted to records whose final visible numbered stop is Return and
calculates a maximum potentially completed-delivery denominator: the
final Return StopNumber minus distinct visible Pickup, Return, Break,
Charging, and visibly non-completed Delivery positions. Every remaining
unexplained position is assumed to be a completed delivery, making L2
deliberately favourable to home delivery. **L3** uses only continuous
Pickup-to-Return records and retains the observed completed-delivery
count.

The earlier descriptive table mixed central-area route counts with
payload medians from a different common-support sample. The corrected
table below recalculates every metric from the selected L3 home records
and the corresponding central CCNY reference. "Aggregate km per
delivery" is total route km divided by total deliveries; it is not a
median. The table shows both the mean and median delivery count per
route because the earlier values labelled as medians were actually
means.

  ------------------------------------------------------------------------------------------------------------------
  Delivery mode   Routes   Deliveries   Total km   Median   Aggregate         Mean       Median     Median    Median
  / scope                                        route km      km per   deliveries   deliveries   delivery     total
                                                             delivery    per route    per route     weight     route
                                                                                                      (kg)    weight
                                                                                                                (kg)
  ------------- -------- ------------ ---------- -------- ----------- ------------ ------------ ---------- ---------
  Home Delivery      487         4595   32464.88    65.12        7.07         9.44            9      67.02    924.91
  (Full Oslo
  pilot; Level
  3)

  Home Delivery       48          347    2605.25    53.12        7.51         7.23            6      76.28    938.29
  (Central 7 /
  3 km; Level
  3)

  CCNY (Central      204         2025    7775.20    38.91        3.84         9.93            9      13.90    227.73
  7 pickup
  points)
  ------------------------------------------------------------------------------------------------------------------

  : Level 3 operational summary and central CCNY reference

For home delivery, payload medians use weights attached to the same
visible numbered completed Delivery positions used for N. Total route
weight is included in its median only when every selected delivery
position on the route has a weight. Weight is present for 6850 of 6967
displayed deliveries, and 654 of 739 displayed route rows have complete
payload. CCNY is a central reference rather than an L3 record: the
home-specific StopNumber completeness rule has no direct CCNY analogue,
and CCNY route distance is constructed differently.

The reusable route-level source for this table is
`outputs/09_statistical_analysis/home_delivery_stop_number_sensitivity/data/level3_operational_route_dataset.csv`.
It contains one row per route per reporting group. The 48 central home
routes also occur within the broader full-pilot group, so
`route_record_id`, rather than `route_key`, is unique across the
long-form file.

### Level 3 Workforce, Load, Tour Size, and Time

  -------------------------------------------------------------------------------------------------------------------------------------
  Delivery     Distinct     Mean weekly   Distinct  Mean weekly         Mean       Median     Median Load-factor      Vehicle Timed
  mode / scope driver      driver units    vehicle      vehicle   deliveries   deliveries   headline routes           minutes routes
               units            per 100      units    units per     per tour     per tour       load                      per
                             deliveries                     100                           factor (%)                 delivery
                                                     deliveries
  ------------ ----------- ------------ ---------- ------------ ------------ ------------ ---------- ------------- ---------- ---------
  Home         53 observed         7.51         31         7.20         9.44            9      78.78 151/487            32.76 475/487
  Delivery
  (Full Oslo
  pilot; Level
  3)

  Home         22 observed        17.58         16        18.28         7.23            6      84.93 16/48              40.84 47/48
  Delivery
  (Central 7 /
  3 km; Level
  3)

  CCNY         Not                   NA          2         3.48         9.93            9      23.97 197/204            26.01 204/204
  (Central 7   available
  reference)
  -------------------------------------------------------------------------------------------------------------------------------------

  : Level 3 operational service indicators with explicit coverage

  -----------------------------------------------------------------------------------
  Delivery mode /        Capacity         75% Eligible     At or above       Share of
  scope                assumption   threshold departures     threshold       eligible
                             (kg)        (kg)                          departures (%)
  ------------------ ------------ ----------- ------------ ----------- --------------
  Home Delivery               950       712.5 151/487               86          56.95
  (Full Oslo pilot;
  Level 3)

  Home Delivery               950       712.5 16/48                 11          68.75
  (Central 7 / 3 km;
  Level 3)

  CCNY (Central 7             950       712.5 197/204                8           4.06
  reference)
  -----------------------------------------------------------------------------------

  : Eligible vehicle departures at or above 75% of assumed carrying
  capacity

  --------------------------------------------------------------------------------
  Delivery mode /      Minutes per Timed       Timed-route   Deliveries   Delivery
  scope                  completed routes     coverage (%)     on timed   coverage
                          delivery                               routes        (%)
  ------------------ ------------- --------- ------------- ------------ ----------
  Home Delivery              32.76 475/487           97.54         4482      97.54
  (Full Oslo pilot;
  Level 3)

  Home Delivery              40.84 47/48             97.92          333      95.97
  (Central 7 / 3 km;
  Level 3)

  CCNY (Central 7            26.01 204/204          100.00         2025     100.00
  reference)
  --------------------------------------------------------------------------------

  : Delivery-company route-window time per completed delivery

The driver count is 53 observed IDs in the full home L3 sample and 22 in
the central home L3 sample. CCNY driver counts are not available: the
documented value of two refers to vehicles, not drivers. For home
delivery, the reported KPI first calculates
`100 * distinct drivers / completed deliveries` within each observed
week and then takes the arithmetic mean across weeks. It describes
involvement and fragmentation, not staffing, payroll FTE, or
simultaneous drivers.

The vehicle KPI is calculated in the same way. Home delivery counts
distinct observed `home_VehicleName` values within each week. CCNY uses
the project information that two vehicles served the operation, applied
as two vehicle units in every observed week; route-level contextual
vehicle labels inherited from route-distance evidence are not treated as
verified physical vehicle IDs. This measures normalized weekly vehicle
involvement, not minimum fleet size or simultaneous vehicle
requirements.

For the load-threshold KPI, the confirmed vehicle carrying capacity is
**950 kg**, so 75% equals **712.5 kg**. For each eligible departure,
`load factor = complete route payload in kg / 950`; the KPI is
`departures with payload >= 712.5 kg / all eligible departures`. The
unit is an eligible departure record, not a distinct physical vehicle.
Home records require complete payload and exactly one visible Pickup;
multiple-Pickup routes are excluded because their route-total payload
may span several warehouse loading waves. CCNY requires complete payload
and assumes one depot departure per route record. This leaves only **16
of 48** central home route records eligible, so the percentage must
always be reported with its denominator.

Time per completed delivery is calculated as
`total eligible route-window minutes / completed deliveries on the same timed routes`.
This is the pooled delivery-company vehicle/driver-time requirement per
delivery, not the unweighted mean of route-level ratios. Home delivery
uses strict first-Pickup-to-final-Return elapsed time; CCNY uses valid
RouteStart-to-RouteEnd elapsed time. The metric excludes customer time
and is not a staffing estimate or the literal wall-clock time required
to finish one delivery.

Level 3 currently applies **no p95 payload exclusion**. The established
broader `ccny_p95` route-maximum thresholds are **224.864 kg** and
**1.236699 m3**. Recalculating the same route-maximum percentiles on the
new 204-route central CCNY reference gives **234.448 kg** and **1.341978
m3**. At individual-delivery-row grain, the corresponding p95 values are
**97.108 kg** and **0.494106 m3**. These values are documented for audit
context only and do not alter the current Level 3 selection.

::: figure
`<img src="/Users/anderskielland/Documents/CodeZero/CodeZero_Codex/outputs/09_statistical_analysis/home_delivery_stop_number_sensitivity/figures/level3_weight_overlap_by_mode.png" alt="Recorded delivery-weight overlap in the new central comparison. Density curves are normalized within mode; CCNY p95 lines are descriptive and are not applied as Level 3 filters." width="100%" />`{=html}
<p class="caption">
Recorded delivery-weight overlap in the new central comparison. Density
curves are normalized within mode; CCNY p95 lines are descriptive and
are not applied as Level 3 filters.
</p>
:::

The product-weight distributions differ materially. Median individual
delivery weight is **76.3 kg for central Level 3 home delivery** and
**13.9 kg for CCNY**. The descriptive CCNY delivery-row p95 is **97.1
kg**, exceeded by **39.8%** of finite positive central-home delivery
weights. At route-maximum grain, median maximum weight is **371.9 kg for
home** and **73.4 kg for CCNY**; **62.5%** of central-home route maxima
exceed the descriptive CCNY route p95.

This is important stakeholder context: observed home delivery handled a
substantially heavier product mix, so the unadjusted mode comparison is
partly a comparison of different shipments. It supports reporting
payload-adjusted models and overlap-restricted sensitivities alongside
descriptive results. It does not show that delivery mode causes heavier
products, and it does not justify deleting heavy deliveries from the
Level 3 dataset.

Home headline load factor is limited to complete-payload routes with
exactly one visible Pickup: multiple Pickup positions can represent
reloading waves, making total route payload divided by one 950 kg
vehicle capacity misleading. CCNY uses complete-payload routes under a
one-depot-departure assumption. Home time uses strict
first-Pickup-to-final-Return elapsed time, while CCNY uses
RouteStart-to-RouteEnd. Both measure delivery-company vehicle/driver
route-window time and exclude customer pickup time.

::: figure
`<img src="/Users/anderskielland/Documents/CodeZero/CodeZero_Codex/outputs/09_statistical_analysis/home_delivery_stop_number_sensitivity/figures/home_delivery_stop_number_three_level_km_per_n.png" alt="Home-delivery route km per N under three StopNumber interpretations. L2 is an optimistic bound, not a corrected delivery count; the levels use different route subsets." width="100%" />`{=html}
<p class="caption">
Home-delivery route km per N under three StopNumber interpretations. L2
is an optimistic bound, not a corrected delivery count; the levels use
different route subsets.
</p>
:::

In the central visible-stop scope, L1 gives **20.98 km per visible
numbered completed Delivery position** across **485 positive-distance
routes**. Restricting to the **215 terminal-Return-eligible routes**
gives **18.74** with the visible stop-position denominator. Replacing
that denominator with the deliberately optimistic L2 upper count gives
**10.87 km per potentially completed delivery**, or **2.83 times the
central CCNY reference**. L3 gives **7.51** across **48 strict
records**. The current Level 3 P0-P4 models use this same visible
completed-position denominator, including two central positions that
lacked shipment IDs in the earlier primary analysis table.

Applying the strict L3 sequence rule across the full Oslo/pilot visible
scope retains **487 positive-distance home routes** and gives **7.07 km
per visible numbered completed Delivery position**, versus **4.35** for
all-ten-site CCNY. This is retained as historical whole-pilot
denominator context, not the main future-facing comparison. The
full-scope L2 calculation also retains an unverified recorded distance
above 500 km and is therefore a sensitivity rather than a preferred
result.

The comparison supports a robust directional interpretation: even the
maximally home-favourable central L2 bound remains above the CCNY
reference. It does not identify the true missing-delivery count or prove
that missing positions were inside the central catchment.

The current internally safer central comparison therefore retains all
**204 CCNY routes / 2025 deliveries** but restricts home delivery to
**48 continuous Pickup-to-Return records / 347 verified deliveries**.
Observed intensity is **3.840 km per delivery for CCNY** and **7.508 for
home delivery**. Payload-adjusted P3 gives a CCNY/home ratio of
**0.681** (95% route-robust CI **0.517 to 0.896**) and standardized
means of **4.011 for CCNY** and **5.894 for home delivery**. P4 gives
**0.611**.

In the supporting Oslo-wide benchmark, the same central-seven CCNY
population is compared with the full Level 3 home population. Observed
intensity is **3.840 for CCNY** versus **7.065 for home delivery**. P3
gives **0.801** (95% route-robust CI **0.702 to 0.914**) with
standardized means of **5.090** and **6.355**, respectively. This
deliberately unmatched benchmark broadens the home-delivery geography;
it does not turn the central network into an Oslo-wide matched
counterfactual.

For historical completeness, the all-ten-site CCNY versus full home
comparison has an observed ratio of **0.615** and a P3 ratio of
**0.904** (95% route-robust CI **0.795 to 1.029**). Its interval
includes one. It remains in the audit table because it describes the
implemented pilot, but it is not the headline comparison for the
continuing central-seven design.

  --------------------------------------------------------------------------------------------------------------------------------------------------------------------------
  Status                 Scope               CCNY     Home         CCNY         Home Observed CCNY Observed home   P3 adjusted   P3 adjusted      P3   P3 CI   P3 CI      P4
                                           routes   routes   deliveries   deliveries   km/delivery   km/delivery          CCNY          home   ratio     low    high   ratio
                                                                                                                   km/delivery   km/delivery
  ---------------------- --------------- -------- -------- ------------ ------------ ------------- ------------- ------------- ------------- ------- ------- ------- -------
  primary                Central 7 / 3        204       48         2025          347         3.840         7.508         4.011         5.894   0.681   0.517   0.896   0.611
                         km Level 3 home
                         versus central
                         CCNY reference

  supporting_benchmark   Central 7 CCNY       204      487         2025         4595         3.840         7.065         5.090         6.355   0.801   0.702   0.914   0.789
                         versus full
                         Oslo/pilot
                         Level 3 home
                         benchmark

  historical_context     Full Oslo/pilot      270      487         2262         4595         4.347         7.065         5.699         6.304   0.904   0.795   1.029   0.890
                         Level 3 home
                         versus full
                         CCNY reference
  --------------------------------------------------------------------------------------------------------------------------------------------------------------------------

  : Current Level 3 observed and payload-adjusted route-efficiency
  results.

These strict results are still selected and origin-unmatched. All
retained central home routes are Furuset / sender 095, while current
central CCNY route patterns originate at Billingstad; no Billingstad /
sender-091 home record passes the completeness rule. The Oslo-wide
benchmark also retains depot, destination-density, and
route-construction differences. Level 3 is stronger internal evidence of
numerator-denominator alignment, not proof of representativeness or
causality. The earlier broad central results remain in the audit trail
as recorded-file sensitivities pending an IKEA source-system
reconciliation.

The earlier distance-tail audit remains relevant but should now be
interpreted in this wider context. Among **514 visible-stop central
records**, **504 have positive recorded distance**. The area-specific
high-tail review identifies **19 routes (63 visible deliveries)** above
**230.11 km**. Two are isolated statistical extremes and probable
reporting errors; the other 17 may reflect distance-scope or attribution
problems rather than incorrect distance values. No replacement distance
is imputed.

![Route kilometres per completed delivery for the focused and Oslo-wide
central-seven
benchmarks](figures/codezero_report/figure_02_route_km_per_delivery_comparison.png){width="90%"}

![Central 7 / 3 km operational
indicators](figures/codezero_report/figure_03_central7_3km_kpi_panel.png){width="95%"}

In the central 7 / 3 km scope:

-   Observed CCNY route-km intensity is **3.84 km per delivery** versus
    **7.51** for Level 3 home delivery, a CCNY/home ratio of **0.511**.
-   Delivery-company vehicle time is **26.0 minutes per delivery for
    CCNY** versus **40.8** for home delivery.
-   Mean weekly driver involvement is **not available for CCNY** because
    driver IDs were not supplied. For Level 3 central home delivery it
    is **17.58 driver units per 100 weekly deliveries**. This is a
    fragmentation/involvement proxy, not a staffing requirement.
-   Mean weekly vehicle involvement is **3.48 vehicle units per 100
    weekly deliveries for CCNY** versus **18.28 for Level 3 central home
    delivery**. The CCNY value assumes both project vehicles in every
    observed week; the home value uses observed vehicle names.

The earlier PM, GHG, and delivery-vehicle footprint-minute outputs use
pre-Level 3 home-delivery denominators. They remain in the audit trail,
but their numeric comparisons are not carried into this current-evidence
panel. They must be regenerated from the selected Level 3 route
populations before publication-facing use.

# Statistical Evidence

The publication-facing statistical evidence is the Level 3 P0-P4
sequence reported above. The earlier H-A1 v2 service-envelope sequence
is retained here as historical model lineage and sensitivity context; it
is not the current operational baseline. It uses the **CCNY p95
service-envelope scope** and gives each route a delivery-count analysis
weight. After excluding nonpositive-distance routes that cannot enter a
Gamma model, its mode-only P0 ratio is **0.273** (95% route-robust CI
**0.222 to 0.335**). P0 reproduces the model-eligible descriptive ratio;
it differs slightly from the all-retained-routes service-envelope ratio
because 15 retained home-delivery routes have nonpositive recorded
distance.

The primary adjusted P3 model adds route-average delivery weight and
volume. Its CCNY/home ratio is **0.268** (95% route-robust CI **0.212 to
0.340**). Standardized over the pooled delivery-weighted payload
distribution, the fitted means are **4.39 km per delivery for CCNY** and
**16.35 for home delivery**. Weight and volume are not jointly
informative in this model (`p = 0.927`), and adjustment barely changes
the mode ratio. This suggests that average payload does not explain the
observed route-efficiency difference in this specification; it does not
prove that payload is irrelevant to logistics generally.

Adding week fixed effects changes the ratio to **0.292**. A post-audit
source-plausibility sensitivity that excludes recorded route distances
above 500 km changes the P3 ratio to **0.326**. Five primary-scope
home-delivery routes exceed that distance, including source values of
11,120.93 km and 4,467.60 km; those records require source verification
before publication. The 500 km threshold is a transparent diagnostic
rule introduced after detecting these values, not a validated correction
or a pre-specified exclusion. The direction remains the same in the
sensitivity.

The previous equal-route log-linear H-A1 model remains in the audit
trail as a complementary route-level estimand, not the current primary
result. It estimated a ratio of **0.590** after average/max weight and
week adjustment.

## Route-Size Decomposition

The secondary route-size model asks a different question: how does route
distance vary when CCNY and home-delivery routes are compared at the
same completed-delivery count? It models route distance without an
offset or delivery-count weights and allows a three-degree
natural-spline count curve for each mode. Predictions are restricted to
the empirically shared range of 1--19 deliveries and standardized over
one common route-level average weight and volume distribution.

The mode-by-flexible-count terms are jointly associated with route
distance (`p = 3.98e-05`). In the recorded-distance model, the
standardized CCNY/home route-distance ratio is **0.213 at one
delivery**, **0.397 at ten deliveries**, and **0.247 at nineteen
deliveries**. Ratios below one indicate shorter predicted CCNY route
distance at that route size.

The exact high-count shape is not stable. At nineteen deliveries,
excluding the five post-audit home-delivery distance records above 500
km changes the ratio to **0.526**. The recorded-distance model shows an
upward home-delivery turn at large route sizes, while the diagnostic
sensitivity does not. This tail should not be interpreted operationally
until the source distances are verified. The decomposition remains
observational and does not estimate what would causally happen if
deliveries were added to a route.

::: figure
`<img src="/Users/anderskielland/Documents/CodeZero/CodeZero_Codex/outputs/09_statistical_analysis/h_a1_operational_efficiency/v2/figures/h_a1_v2_route_size_decomposition.png" alt="H-A1 v2 route-size decomposition. Point size shows observed route counts; shaded bands are pointwise route-level robust intervals." width="100%" />`{=html}
<p class="caption">
H-A1 v2 route-size decomposition. Point size shows observed route
counts; shaded bands are pointwise route-level robust intervals.
</p>
:::

The reported interaction test and pointwise intervals use route-level
robust uncertainty. They do not yet account for CCNY distance reuse
within 17 recurring route patterns. Pattern-aware resampling remains
required before treating the narrow p-value as publication-level
evidence.

## Central 7 / 3 km Model Family

The agreed three-part model logic is retained, but the former cleaned
urban-core population is now a **recorded-file sensitivity** because
most home records do not establish complete route geography or
denominator alignment. The strict-record P0-P4 results above are the
preferred internal-validity analysis. The equations below document the
common model family and the earlier broad sensitivity. Let $D_i$ be
route distance, $N_i$ visible completed deliveries, $M_i$ the CCNY
indicator, and $\bar W_i$ and $\bar V_i$ average visible delivery weight
and volume.

The mode-only KPI baseline is

$$
\log E(D_i) = \log(N_i) + \alpha + \beta M_i.
$$

It is fitted as a Gamma log-link model with delivery-count analysis
weight $N_i$. The equivalent implementation models $D_i/N_i$ with weight
$N_i$, so P0 reproduces the model-eligible aggregate
recorded-distance-per-visible-delivery ratio. In the earlier broad
sensitivity its CCNY/home ratio is **0.182** (95% route-robust CI
**0.164 to 0.203**). This estimate is not preferred because incomplete
home-route records may pair whole- or unknown-scope distance with only
visible deliveries.

The primary P3 model adds average payload controls:

$$
\log E(D_i) = \log(N_i) + \alpha + \beta M_i
+ \gamma_W\log(1+\bar W_i) + \gamma_V\log(1+\bar V_i).
$$

Its broad-sensitivity adjusted CCNY/home ratio is **0.252** (95%
route-robust CI **0.209 to 0.304**). These payload controls may
themselves be incomplete if omitted deliveries also carry omitted weight
and volume. The broad P3, P4, legacy OLS, and R1 results are therefore
retained for source reconciliation, not as the headline central
estimates.

The separate R1 route-size model uses route distance as the outcome,
equal route weights, no offset, and a three-degree natural spline for
$\log N_i$ interacted with delivery mode, plus average weight and
volume. Its joint mode-by-count test has `p = 1.12e-15`. The
standardized CCNY/home route-distance ratio is **0.273 at one
delivery**, **0.417 at ten deliveries**, and **0.518 at 15 deliveries**,
the largest count shared by both modes.

::: figure
`<img src="/Users/anderskielland/Documents/CodeZero/CodeZero_Codex/outputs/09_statistical_analysis/central7_3km_route_efficiency/figures/central7_3km_route_size_decomposition.png" alt="Central 7 / 3 km route-size decomposition after the audited distance exclusions. Shaded bands are pointwise route-level robust intervals." width="100%" />`{=html}
<p class="caption">
Central 7 / 3 km route-size decomposition after the audited distance
exclusions. Shaded bands are pointwise route-level robust intervals.
</p>
:::

All models are observational adjusted associations. They do not prove
that CCNY caused the difference, because delivery mode is still
entangled with geography, route planning, service eligibility, product
mix, customer selection, and pilot operations. The route-level robust
uncertainty also does not account for incomplete home-route context or
reuse of recurring CCNY route-distance patterns.

# Payload And Filtering

Payload matters because CCNY and home delivery do not carry the same mix
of items. CCNY deliveries are generally lighter and smaller than
home-delivery deliveries. In the full-scope payload table, CCNY delivery
weight has median/p95/max values of **13.9 / 101.421 / 481.59 kg**,
while home-delivery delivery weight has **66.515 / 357.3895 / 2067.05
kg**. The route-level pattern is similar: the maximum single-delivery
weight on a route is much higher for home delivery than for CCNY.

Within the narrower **CCNY p95 service-envelope scope**, the
delivery-count-weighted mean CCNY weight is **24.5 kg per harmonized
shipment/delivery row**, but the median is only **13.5 kg**. The
difference shows a right-skewed distribution: relatively heavy
deliveries pull the mean upward. About **40.9%** of non-missing CCNY
delivery rows weigh at most 10 kg, **53.2%** at most 15 kg, **74.6%** at
most 30 kg, and **25.4%** exceed 30 kg. Therefore, 24.5 kg is a
per-delivery-row arithmetic mean, not a route-total average and not the
weight of a typical delivery.

These operational records do not establish whether an item was
practically suitable for walking, cycling, or public transport.
Carryability also depends on volume, shape, number of packages,
distance, physical ability, and access to aids. The harmonized row is a
shipment/delivery comparison row and is not guaranteed to represent
exactly one unique customer order.

The report therefore keeps a three-part current comparison hierarchy:
the focused central-seven / central 3 km result is primary;
central-seven CCNY versus full Oslo Level 3 home delivery is a
supporting broad benchmark; and all-ten CCNY versus full home delivery
is historical pilot context. The older payload-harmonized comparison
answers a different service-eligibility question: what happens after
excluding routes carrying deliveries outside the CCNY p95 service
envelope? That restriction does not by itself balance the remaining CCNY
and home-delivery payload distributions and is not part of the current
Level 3 selection rule.

The selected service-envelope rule is `ccny_p95`. A route is retained
when its maximum single delivery is within both CCNY p95 thresholds:

-   maximum single-delivery weight \<= **224.864 kg**;
-   maximum single-delivery volume \<= **1.236699 m3**.

This is not deletion of raw data and not a claim that all large
deliveries are irrelevant. It is a route-level comparison filter. Route
distance is measured at route level, so the filter is also route-level:
a route is retained only when the route's largest delivery is within the
CCNY p95 weight and volume support. Under this rule, **245 of 270 CCNY
routes** and **1068 of 2995 home-delivery routes** are retained.

![Payload common-support route retention by
rule](figures/codezero_report/figure_06_payload_common_support_retention.png){width="90%"}

  -------------------------------------------------------------------------------------------
  Level      Measure                 Mode           Median       P95        Max Status
  ---------- ----------------------- ----------- --------- --------- ---------- -------------
  Delivery   Delivery weight, kg     CCNY           13.900   101.421    481.590 Descriptive

  Delivery   Delivery volume, m3     CCNY            0.068     0.512      5.284 Descriptive

  Delivery   Delivery weight, kg     Home           66.515   357.390   2067.050 Descriptive
                                     delivery

  Delivery   Delivery volume, m3     Home            0.295     1.686      9.726 Descriptive
                                     delivery

  Route      Route max delivery      CCNY           65.840   224.864    481.590 Descriptive
             weight, kg

  Route      Route max delivery      CCNY            0.293     1.237      5.284 Descriptive
             volume, m3

  Route      Route max delivery      Home          231.520   725.875   2067.050 Descriptive
             weight, kg              delivery

  Route      Route max delivery      Home            1.223     2.925      9.726 Descriptive
             volume, m3              delivery
  -------------------------------------------------------------------------------------------

  : Payload summary used to explain comparability.

  --------------------------------------------------------------------------------------
  Mode         Routes   Routes   Routes   Deliveries   Deliveries   Deliveries Status
                 kept    total   kept %         kept        total       kept %
  ---------- -------- -------- -------- ------------ ------------ ------------ ---------
  CCNY            245      270     90.7         1991         2262         88.0 Common
                                                                               support

  Home           1068     2995     35.7         8078        21169         38.2 Common
  delivery                                                                     support
  --------------------------------------------------------------------------------------

  : Payload-harmonized ccny_p95 retention.

# Calculation Methods

## Calculation Of Travelled Distance

Travelled distance is calculated at **route level**. This is important:
one route has one route distance, and that distance should not be
repeated and summed across stop rows or order rows. The main reported
metric is:

``` text
aggregate_km_per_delivery = total_route_km / completed_deliveries
```

For home delivery, `route_distance_km` uses recorded route distance from
the home-delivery operational data. For CCNY, route distance uses
route-level matched or modelled route evidence: observed or context
route distance is used where available, and remaining CCNY route
patterns are supported by routed route-pattern evidence. Source and
quality fields are kept upstream so observed-only and
observed-plus-modelled sensitivity checks can be audited.

For the central 7 / 3 km view, the home-delivery distance screen is
area-specific. Positive recorded distances above
`exp(Q3(log(distance)) + 3 * IQR(log(distance)))` are excluded from
distance calculations only; the raw-scale `Q3 + 3 * IQR` cross-check
identifies the same two records. Candidate source-entry corrections,
including a possible decimal shift, are not applied without source
confirmation.

This calculation produces full Oslo/pilot, payload-harmonized, and
central recorded-file views. The broad central value of **3.84 km per
delivery for CCNY** versus **7.51 for home delivery** is no longer
treated as the internally valid central headline because most home
routes have incomplete stop context. The strict-record comparison is
reported in the central findings section; the broad value remains an
audit sensitivity.

## Calculation Of Delivery Time

Delivery time is currently a delivery-company route-window metric. It
does not include customer travel time, customer waiting time, or
customer time burden.

For home delivery in the central 7 / 3 km scope, the primary time
estimate uses strict Pickup-to-Return elapsed time:

``` text
home_delivery_elapsed_minutes = last Return ActualArrival - first Pickup ActualArrival
```

Only routes passing the strict screen are used for the primary time
numerator: timestamps must be present, elapsed time must be positive and
plausible, Return should be final, Return should not precede the last
delivery timestamp, and elapsed time above 12 hours is excluded. This
gives a conservative time estimate from a subset of the selected area
routes.

For CCNY, route-level `RouteStart` and `RouteEnd` timestamps are grouped
to the operational route key. The calculation is:

``` text
ccny_elapsed_minutes = RouteEnd - RouteStart
```

The headline unit is:

``` text
aggregate_minutes_per_delivery = total_delivery_company_vehicle_minutes / completed_deliveries_with_time
```

In the central 7 / 3 km comparison, home delivery has **40.8 minutes per
completed delivery**, while CCNY has **26.0**. Home-delivery timed-route
coverage is lower than CCNY coverage, so this remains exploratory.

## Calculation Of Customer Journey Kilometres

Customer journey kilometres are more involved and remain exploratory.
The respondent-level current-footprint analysis adds survey-derived
marginal customer car-km to the observed CCNY delivery-company route-km:

``` text
ccny_total_vehicle_km = ikea_ccny_route_km + customer_pickup_car_km
```

Customer pickup car-km is calculated from three assumption components:

``` text
marginal_customer_car_km =
  dedicated_trip_car_km
  + combined_trip_additional_car_km
```

Dedicated trips use the reported one-way travel-time category, the
observed number of car legs, and a 20 km/h effective urban speed.
Combined trips use the directly reported additional time: zero
additional time contributes zero marginal distance, less than 10 minutes
uses a 5-minute midpoint, and more than 10 minutes uses 15 minutes. The
formal one-factor sensitivities vary speed, the corrected 21-40-minute
category, open-ended additional time, mixed-mode car attribution, and
the one unknown trip type.

For the central 7 / 3 km case, the canonical observed Level 3 CCNY
route-only value is **3.84 vehicle-km per delivery**. Adding the primary
respondent-level customer estimate gives **5.32 vehicle-km per original
order-equivalent**. The Level 3 route-only value and P3 are unchanged.

The without-CCNY counterfactual uses a separate respondent-level
fractional allocation: each of the 141 respondents contributes one total
unit split across selected options. For the publication-facing central
scenario, the seven central pickup-point locations are used as origin
proxies and each is assigned to the nearer of IKEA Billingstad or IKEA
Furuset. Their unweighted mean routed roundtrip is 20.225571 km. The
calculation applies a 62.5% car-participation proxy based on
fractional-weighted car access among store selectors. Home delivery uses
the central Level 3 route-km value. Post/parcel and other are
unquantified conservative zeros; no IKEA purchase is zero IKEA-related
km while possible substitution elsewhere remains outside the measured
scenario. The earlier ten-site 50/50 store scenario remains analysis
lineage and sensitivity context.

The central primary without-CCNY scenario estimates **7.23 vehicle-km
per original order-equivalent**, compared with **5.32** for the
implemented current CCNY footprint. This is vehicle-km scenario evidence
only, not an emissions result, causal effect, or final net-impact claim.

  -------------------------------------------------------------------------------------------------------------------------------
  Calculation      Formula                                  Report scope           Claim status       Guardrail
  ---------------- ---------------------------------------- ---------------------- ------------------ ---------------------------
  Travelled        aggregate_km_per_delivery =              Central-seven CCNY     Operational        Route distance is
  distance         total_route_km / completed_deliveries    versus central 3 km    route-efficiency   route-level and must not be
                                                            home (primary) and     evidence           summed at stop/order grain.
                                                            full Oslo/pilot home
                                                            (supporting benchmark)

  Delivery time    aggregate_minutes_per_delivery =         Central 7 / 3 km Level Exploratory        Customer pickup time,
                   total_delivery_company_vehicle_minutes / 3 delivery-company     delivery-company   waiting time, and customer
                   completed_deliveries_with_time           route-window           time only          time burden are excluded.
                                                            comparison

  Customer journey current_ccny_footprint_km/order =        Full and central Level Exploratory        Customer origin addresses
  kilometres       observed_ccny_route_km/delivery +        3 respondent-level     vehicle-km         are not observed; travel
                   marginal_customer_car_km/order           current-footprint      scenario only      time is converted under
                                                            scenarios                                 explicit speed and
                                                                                                      trip-chain assumptions.

  Without-CCNY     counterfactual_km/order =                Publication-selected   Exploratory        Central-seven origin
  counterfactual   sum(fractional_option_share \*           central 7 / 3 km       vehicle-km         proxies, nearest-store
  kilometres       quantified_vehicle_km_per_option)        without-CCNY scenario  scenario only      assignment, store-car
                                                                                                      participation, and omitted
                                                                                                      alternatives are scenario
                                                                                                      assumptions rather than
                                                                                                      observed counterfactual
                                                                                                      behavior.
  -------------------------------------------------------------------------------------------------------------------------------

  : Calculation method summary.

# Customer Behavior And Vehicle-Km Scenarios

Driver observations show that most observed CCNY pickups were not by
car. The driver workbook records walking as the largest observed pickup
mode.

![Driver-observed pickup
modes](figures/codezero_report/figure_05_driver_observed_pickup_modes.png){width="80%"}

Customer-side vehicle-km remains exploratory. In the central 7 / 3 km
scope, the primary respondent-level current CCNY footprint is **5.32
vehicle-km per original order-equivalent**.

![Central 7 / 3 km CCNY vehicle-km
sensitivity](figures/codezero_report/figure_04_customer_vehicle_km_sensitivity.png){width="90%"}

Counterfactual v2 estimates **7.23 vehicle-km per original
order-equivalent** in the central primary scenario, compared with
**5.32** for the current CCNY footprint. It remains a scenario until
customer origins, store choice, hypothetical store mode, and
alternative-fulfilment activity are measured more directly.

# Environmental And Traffic Implications

The existing delivery-van GHG, PM, and congestion-pressure files are
historical first-pass arithmetic based on the earlier broad
home-delivery denominator. They are not numerically reported here
because they are not aligned with the selected Level 3 comparison
populations.

Before these indicators return to the publication-facing report, they
must be regenerated through the formal pipeline from the same Level 3
route populations and retain their original guardrails: delivery-van
electricity or PM arithmetic is not a customer-inclusive lifecycle
result, and footprint-minutes are not a network congestion model. No
final emissions reduction or net-impact claim is made.

# Decision Information For Future Logistics

The current evidence supports treating CCNY-style pickup as a promising
urban consolidation approach under the right conditions:

1.  Pickup points should be dense enough to create short, repeated
    delivery-company routes.
2.  The service is most defensible for orders within a CCNY-plausible
    payload envelope.
3.  Customer pickup modes matter. The logistics benefit is strongest
    when pickup can happen by walking, cycling, public transport, or
    low-marginal-distance combined trips.
4.  Future pilots should collect route telemetry, charger/energy data,
    exact service eligibility, pickup-point assignment, customer origin
    zones, and observed customer trip chaining.
5.  City-facing claims should distinguish operational efficiency from
    final environmental impact.

# Next Analysis Work

The project is now in publication preparation. The operational Level 3
checkpoint should remain fixed unless a verified source correction or a
specific publication requirement warrants a formal pipeline update.

The next work is split into two focused streams:

-   Scientific book-chapter writing should freeze an evidence-and-claim
    matrix, draft methods and limitations before results, and source
    every value from the canonical generated outputs.
-   Questionnaire/register-data analysis should begin with source
    meaning, native row grain, missingness, checkbox denominators, and
    linkage feasibility before selecting a compact model set.

Later priorities remain IKEA source reconciliation, walking-network and
official-boundary geography, improved customer-origin and trip-chain
evidence, predictive validation, and customer-inclusive emissions after
assumptions are approved.

# Key Tables

  ----------------------------------------------------------------------------------------
  Scope                Mode         Routes   Deliveries   Km/delivery Status
  -------------------- ---------- -------- ------------ ------------- --------------------
  Central 7 pickup     CCNY            204         2025          3.84 Primary current
  points / 3 km

  Central 7 pickup     Home             48          347          7.51 Primary current
  points / 3 km        delivery

  Central 7 / full     CCNY            204         2025          3.84 Supporting unmatched
  Oslo home                                                           benchmark

  Central 7 / full     Home            487         4595          7.07 Supporting unmatched
  Oslo home            delivery                                       benchmark
  ----------------------------------------------------------------------------------------

  : Route-km comparison table used in this report.

  --------------------------------------------------------------------------------
  Metric                          Unit           Mode          Value Status
  ------------------------------- -------------- ---------- -------- -------------
  Route km per delivery           km/delivery    CCNY          3.840 Primary
                                                                     current

  Route km per delivery           km/delivery    Home          7.508 Primary
                                                 delivery            current

  Vehicle minutes per delivery    min/delivery   Home         40.840 Exploratory
                                                 delivery

  Vehicle minutes per delivery    min/delivery   CCNY         26.013 Exploratory

  Mean weekly driver units per    units/100      Home         17.581 Exploratory
  100 deliveries                  deliveries     delivery

  Mean weekly driver units per    units/100      CCNY             NA Not available
  100 deliveries                  deliveries

  Mean weekly vehicle units per   units/100      Home         18.280 Exploratory
  100 deliveries                  deliveries     delivery

  Mean weekly vehicle units per   units/100      CCNY          3.475 Exploratory
  100 deliveries                  deliveries
  --------------------------------------------------------------------------------

  : Central 7 / 3 km KPI table used in this report.
