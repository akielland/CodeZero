# Executive Summary

This living report summarizes the current evidence from the CodeZero
CCNY pilot. It is designed for decision-makers considering whether
neighborhood pickup-point logistics could be useful in future city
logistics systems. It should be updated as analysis improves.

The most robust current finding is operational: CCNY used fewer route
kilometres per completed delivery than home delivery in the observed
Oslo/pilot data. In the full scoped comparison, CCNY used **4.35 km per
delivery** versus **15.70** for home delivery. The same direction holds
under the `ccny_p95` payload common-support rule: **4.45** versus
**16.01**.

The central urban case is the **7 central pickup points with a 3 km
straight-line catchment**. In this scope, CCNY used **3.84 route km per
delivery**, while filtered home-delivery routes used **20.69**. This is
the clearest current example of the consolidation pattern: concentrated
pickup locations appear to support much denser delivery-company routing.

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

-   **Carry-forward descriptive evidence:** route-km efficiency in full
    and payload-harmonized scopes.
-   **Adjusted association evidence:** H-A1 and the central 7 / 3 km
    route model.
-   **Exploratory first-pass evidence:** customer counterfactual
    vehicle-km, delivery-company time, driver-week involvement, PM/GHG
    arithmetic, and congestion-pressure proxy.
-   **Not claimed:** final net impact, final emissions reductions,
    causal effects, staffing requirements, or network congestion
    effects.

# Central 7 / 3 km Findings

![Central 7 pickup points with 3 km
catchments](figures/codezero_report/figure_01_central7_3km_oslo_map.png){width="90%"}

The central 7 / 3 km scope gives the most coherent current decision
story. It compares CCNY routes where all pickup stops are in the central
7 group with home-delivery routes whose publishable postcode-centroid
stop proxies all fall inside the same selected catchment.

Recorded home-delivery distance quality is assessed inside that same
geography, not across the full Oslo/pilot population. Among **514
central-area routes**, **504 have positive recorded distance**. The
area-specific high-tail review identifies **19 routes (63 deliveries)**
above **230.11 km**. Two are isolated statistical extremes and probable
reporting errors; the other 17 are unresolved distance-scope/provenance
cases, not confirmed errors. All 19 are temporarily excluded from
central route-km calculations pending source verification. The largest
retained value is **229.62 km**. The routes remain in time, coverage,
recorded-distance sensitivity, and other non-distance analyses, and no
replacement distance is imputed.

![Route kilometres per completed delivery across broad and central
scopes](figures/codezero_report/figure_02_route_km_per_delivery_comparison.png){width="90%"}

![Central 7 / 3 km operational
indicators](figures/codezero_report/figure_03_central7_3km_kpi_panel.png){width="95%"}

In the central 7 / 3 km scope:

-   CCNY route-km intensity is **5.39 times lower than home delivery on
    the home/CCNY ratio**.
-   Delivery-company vehicle time is **26.0 minutes per delivery for
    CCNY** versus **70.4** for home delivery.
-   Driver-week involvement is **2.86 driver-week units per 100
    deliveries for CCNY** versus **15.45** for home delivery. This is a
    fragmentation/involvement proxy, not a staffing requirement.
-   First-pass PM arithmetic is **0.096 g PM per delivery for CCNY**
    versus **0.517** for home delivery.
-   The delivery-vehicle footprint-minute proxy is **327.8 m2-min per
    delivery for CCNY** versus **887.0** for home delivery. This is not
    a network congestion model.

Route-level bootstrap diagnostics point in the same direction. The
home/CCNY ratio is **5.39** for route-km per delivery, **2.71** for
vehicle minutes per delivery, and **2.71** for delivery-vehicle
footprint-minutes. These intervals are uncertainty diagnostics only, not
causal confidence intervals.

# Statistical Evidence

The current H-A1 v2 primary sequence uses the **CCNY p95
service-envelope scope** and gives each route a delivery-count analysis
weight. This makes the mode coefficient target the same
delivery-weighted arithmetic scale as the reported KPI. After excluding
nonpositive-distance routes that cannot enter a Gamma model, the
mode-only P0 ratio is **0.273** (95% route-robust CI **0.222 to
0.335**). P0 exactly reproduces the model-eligible descriptive ratio; it
differs slightly from the all-retained-routes service-envelope ratio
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

The cleaned urban-core population now uses the same three-part model
logic agreed for this decision lens. Let $D_i$ be route distance, $N_i$
completed deliveries, $M_i$ the CCNY indicator, and $\bar W_i$ and
$\bar V_i$ average delivery weight and volume.

The mode-only KPI baseline is

$$
\log E(D_i) = \log(N_i) + \alpha + \beta M_i.
$$

It is fitted as a Gamma log-link model with delivery-count analysis
weight $N_i$. The equivalent implementation models $D_i/N_i$ with weight
$N_i$, so P0 reproduces the model-eligible aggregate
route-km-per-delivery ratio. Its CCNY/home ratio is **0.182** (95%
route-robust CI **0.164 to 0.203**). This differs slightly from the
all-retained descriptive ratio because **10 retained home-delivery
routes have nonpositive recorded distance** and cannot enter a Gamma
model.

The primary P3 model adds average payload controls:

$$
\log E(D_i) = \log(N_i) + \alpha + \beta M_i
+ \gamma_W\log(1+\bar W_i) + \gamma_V\log(1+\bar V_i).
$$

Its adjusted CCNY/home ratio is **0.252** (95% route-robust CI **0.209
to 0.304**). Standardized over the pooled delivery-weighted payload
distribution, the fitted means are **4.62 km per delivery for CCNY** and
**18.32 for home delivery**. The joint payload-control test has
`p = <2e-16`. Adding calendar-week fixed effects in P4 changes the ratio
to **0.258**. The former equal-route log-linear model is retained only
as a legacy sensitivity; its ratio is **0.541**.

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
uncertainty also does not account for reuse of recurring CCNY
route-distance patterns. P4 is a sensitivity rather than the preferred
model: its 30 week indicators make its information matrix substantially
more ill-conditioned, although its mode ratio remains close to P3.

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

The report therefore keeps two route-efficiency views. The full
Oslo/pilot-scope comparison answers what happened in the observed
operation. The payload-harmonized comparison answers a narrower
service-eligibility question: what happens after excluding routes that
carry deliveries outside the CCNY p95 service envelope? This restriction
does not by itself balance the remaining CCNY and home-delivery payload
distributions.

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

This calculation produces three report views: the full Oslo/pilot scope,
the payload-harmonized `ccny_p95` scope, and the central 7 / 3 km
urban-core scope. The central 7 / 3 km route-km comparison is especially
strong descriptively: **3.84 km per delivery for CCNY** versus **20.69
for home delivery**.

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

In the central 7 / 3 km comparison, home delivery has **70.4 minutes per
completed delivery**, while CCNY has **26.0**. Home-delivery timed-route
coverage is lower than CCNY coverage, so this remains exploratory.

## Calculation Of Customer Journey Kilometres

Customer journey kilometres are more involved and remain exploratory.
The first step adds possible customer pickup car-km to the observed CCNY
delivery-company route-km:

``` text
ccny_total_vehicle_km = ikea_ccny_route_km + customer_pickup_car_km
```

Customer pickup car-km is calculated from three assumption components:

``` text
customer_pickup_car_km =
  unique_orders
  * pickup_car_share
  * pickup_car_roundtrip_km
  * effective_marginal_trip_factor
```

The low/baseline/high pickup car shares come from the
survey-versus-driver reconciliation. The first-pass pickup car roundtrip
distance range is 1 / 3 / 6 km. Marginal trip factors distinguish
own-purpose pickup trips from combined trips: own trip is counted as 1,
combined trips with no extra time are counted as 0, and combined trips
with extra time are counted as 0.5.

For the central 7 / 3 km case, CCNY route-only is **3.84 vehicle-km per
delivery**. Under the baseline customer pickup car-km scenario, this
becomes **4.39 vehicle-km per delivery**.

The without-CCNY counterfactual uses a separate survey-based allocation.
The counterfactual survey question allowed multiple selections, so the
current scenario uses respondent-level fractional allocation: each
respondent contributes one total unit split across their selected
options. Store-trip distances use OpenRouteService/OpenStreetMap routed
roundtrips from CCNY pickup-point origin proxies to IKEA Billingstad.
Home-delivery equivalent uses the existing home-delivery route km per
order. Post/parcel pickup, no purchase, and other are set to 0 km in the
first pass.

The baseline without-CCNY scenario estimates **20.41 vehicle-km per
original CCNY delivery**, compared with **4.92** for observed CCNY plus
pickup assumptions. This is vehicle-km scenario evidence only, not an
emissions result and not a final net-impact claim.

  ----------------------------------------------------------------------------------------------------------------------
  Calculation      Formula                                  Report scope          Claim status       Guardrail
  ---------------- ---------------------------------------- --------------------- ------------------ -------------------
  Travelled        aggregate_km_per_delivery =              Full,                 Operational        Route distance is
  distance         total_route_km / completed_deliveries    payload-harmonized,   route-efficiency   route-level and
                                                            and central 7 / 3 km  evidence           must not be summed
                                                            route comparisons                        at stop/order
                                                                                                     grain.

  Delivery time    aggregate_minutes_per_delivery =         Central 7 / 3 km      Exploratory        Customer pickup
                   total_delivery_company_vehicle_minutes / delivery-company      delivery-company   time, waiting time,
                   completed_deliveries_with_time           route-window          time only          and customer time
                                                            comparison                               burden are
                                                                                                     excluded.

  Customer journey ccny_total_vehicle_km =                  Central 7 / 3 km CCNY Exploratory        Customer origin
  kilometres       ikea_ccny_route_km +                     customer pickup       vehicle-km         addresses are not
                   customer_pickup_car_km                   sensitivity and       scenario only      observed; pickup
                                                            full-scope first-pass                    distance is
                                                            comparison                               assumption-based.

  Without-CCNY     counterfactual_vehicle_km =              Full-scope first-pass Exploratory        Fractional survey
  counterfactual   sum(allocated_orders \*                  without-CCNY scenario vehicle-km         allocation is a
  kilometres       distance_km_per_counterfactual_order)                          scenario only      modelling
                                                                                                     convenience, not
                                                                                                     observed
                                                                                                     single-choice
                                                                                                     behavior.
  ----------------------------------------------------------------------------------------------------------------------

  : Calculation method summary.

# Customer Behavior And Vehicle-Km Scenarios

Driver observations show that most observed CCNY pickups were not by
car. The driver workbook records walking as the largest observed pickup
mode.

![Driver-observed pickup
modes](figures/codezero_report/figure_05_driver_observed_pickup_modes.png){width="80%"}

Customer-side vehicle-km remains exploratory. In the central 7 / 3 km
scope, CCNY route-only vehicle-km is **3.84 km per delivery**. Under the
baseline customer pickup car-km sensitivity, this becomes **4.39
vehicle-km per delivery**.

![Central 7 / 3 km CCNY vehicle-km
sensitivity](figures/codezero_report/figure_04_customer_vehicle_km_sensitivity.png){width="90%"}

The first-pass without-CCNY counterfactual estimates **20.41 vehicle-km
per original CCNY delivery** in the baseline scenario, compared with
**4.92** for observed CCNY plus pickup assumptions. This is useful
decision information, but it should stay as a scenario until customer
origins, marginal trip behavior, and alternative fulfillment assumptions
are improved.

# Environmental And Traffic Implications

The first-pass delivery-van GHG result uses electric-van route
kilometres, a baseline energy-use assumption of 0.40 kWh/km, and NVE's
2024 location-based physical electricity factor. In the full Oslo/pilot
scope, this gives **20.6 g CO2e per delivery for CCNY** and **74.4** for
home delivery.

This is delivery-van electricity arithmetic only. It excludes customer
pickup travel, without-CCNY counterfactual emissions, upstream vehicle
lifecycle emissions, and any final net-impact calculation. The PM and
congestion-pressure indicators follow route/time differences, but remain
first-pass arithmetic rather than final environmental or network-traffic
estimates.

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

Other evidence should keep being updated as the analysis matures:
customer pickup behavior, counterfactual vehicle-km, delivery-company
time, driver-week involvement, PM/GHG first-pass arithmetic, central 7 /
3 km modeling, and future geography/network-access upgrades.

The next useful analysis path is targeted, not broad. Priorities are:

-   Improve the central 7 / 3 km model with route-density, payload, and
    week sensitivity checks.
-   Replace straight-line catchments with walking-network service areas
    and official boundary clipping.
-   Improve customer travel assumptions with better origin and
    trip-chain evidence.
-   Validate PM/GHG factors and add customer-side emissions only when
    assumptions are approved.
-   Keep the report updated from generated tables and curated figures so
    it remains a living decision document.

# Key Tables

  ----------------------------------------------------------------------------------------
  Scope                    Mode          Routes   Deliveries   Km/delivery Status
  ------------------------ ----------- -------- ------------ ------------- ---------------
  Full Oslo/pilot scope    CCNY             270         2262          4.35 Carry-forward

  Full Oslo/pilot scope    Home            2995        21169         15.70 Carry-forward
                           delivery                                        

  Payload-harmonized       CCNY             245         1991          4.45 Carry-forward
  ccny_p95                                                                 

  Payload-harmonized       Home            1068         8078         16.01 Carry-forward
  ccny_p95                 delivery                                        

  Central 7 pickup points  CCNY             204         2025          3.84 Exploratory
  / 3 km                                                                   

  Central 7 pickup points  Home             495         2526         20.69 Exploratory
  / 3 km                   delivery                                        
  ----------------------------------------------------------------------------------------

  : Route-km comparison table used in this report.

  -------------------------------------------------------------------------------------------------------------------------------------
  Metric              Unit              Mode           Value Status
  ------------------- ----------------- ---------- --------- --------------------------------------------------------------------------
  Route km per        km/delivery       CCNY           3.840 Exploratory
  delivery                                                   

  Route km per        km/delivery       Home          20.687 Exploratory
  delivery                              delivery             

  Vehicle minutes per min/delivery      Home          70.400 Exploratory
  delivery                              delivery             

  Vehicle minutes per min/delivery      CCNY          26.013 Exploratory
  delivery                                                   

  Driver-week units   units/100         Home          15.450 Exploratory
  per 100 deliveries  deliveries        delivery             

  Driver-week units   units/100         CCNY           2.864 Exploratory
  per 100 deliveries  deliveries                             

  First-pass          g PM/delivery     CCNY           0.096 first_pass_delivery_van_pm_central7_3km_area_filter_not_final_net_impact
  delivery-van PM                                            

  First-pass          g PM/delivery     Home           0.517 first_pass_delivery_van_pm_central7_3km_area_filter_not_final_net_impact
  delivery-van PM                       delivery             

  Delivery-vehicle    m2-min/delivery   Home         887.039 First-pass
  footprint-minutes                     delivery             

  Delivery-vehicle    m2-min/delivery   CCNY         327.766 First-pass
  footprint-minutes                                          
  -------------------------------------------------------------------------------------------------------------------------------------

  : Central 7 / 3 km KPI table used in this report.
