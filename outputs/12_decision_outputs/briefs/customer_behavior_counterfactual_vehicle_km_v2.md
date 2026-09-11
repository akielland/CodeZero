# Customer Behavior Without-CCNY Counterfactual V2

## Purpose And Interpretation

This brief documents the complete arithmetic for the exploratory comparison between (a) the quantified current CCNY vehicle-km footprint and (b) the quantified vehicle-km associated with respondents' stated alternatives if CCNY had not been available. All reported distances are vehicle-km per original CCNY survey order-equivalent unless another unit is shown.

- Full Oslo/pilot: current CCNY footprint **5.83** versus without-CCNY counterfactual **10.154**; arithmetic difference **+4.323**.
- Central 7 / 3 km: current CCNY footprint **5.323** versus without-CCNY counterfactual **10.259**; arithmetic difference **+4.936**.
- A positive counterfactual-minus-current value means that the quantified without-CCNY scenario is higher. It is not an estimated causal effect, avoided-emissions estimate, or final net-impact result.

## Populations, Units, And Denominators

| Input | Population and denominator | Unit used here |
|---|---:|---|
| Without-CCNY choices | 141 survey respondents; all 141 checked at least one option | One respondent = one original CCNY order-equivalent |
| Current CCNY customer travel | 141 survey records; 140 mode-eligible; 139 in the primary calculation | Marginal customer car-km per eligible order-equivalent |
| Full Oslo/pilot Level 3 operations | 2262 CCNY deliveries and 4595 home deliveries | Observed route-km per completed delivery |
| Central 7 / 3 km Level 3 operations | 2025 CCNY deliveries and 347 home deliveries | Observed route-km per completed delivery |
| Driver/register observations | 374 rows | Kept separate and not used in this calculation |

The survey respondents, operational deliveries, and driver/register observations are not linked records and must not be interpreted as the same people or orders. Treating one survey respondent as one original CCNY order-equivalent is an explicit scaling assumption.

## Step 1: Questionnaire Answers And Fractional Allocation

> Original question: *Dersom Klikk og hent nær deg ikke var en mulighet, hvordan ville du ellers ha fått tak i produktet/disse produktene?*

Working translation: If Click and Collect Near You had not been an option, how would you otherwise have obtained the product(s)? The five alternatives were checkboxes, so respondents could select more than one.

For respondent `i`, let `k_i` be the number of checked alternatives. Each checked alternative receives weight `1 / k_i`. Therefore every respondent contributes total weight 1, whether they selected one option or several. The option weights sum to 141 order-equivalents and 100%.

| Alternative | Clean analysis column | Raw selectors | Raw checkbox share | Fractional order-equivalents | Fractional allocation |
|---|---|---:|---:|---:|---:|
| IKEA store trip | `counterfactual_ikea_store` | 72 | 51.1% | 60.833333 | 43.144208% |
| Home delivery | `counterfactual_home_delivery` | 48 | 34.0% | 33.333333 | 23.640662% |
| Post/parcel pickup | `counterfactual_post_or_parcel` | 31 | 22.0% | 17.500000 | 12.411348% |
| No IKEA purchase | `counterfactual_no_ikea_purchase` | 32 | 22.7% | 22.833333 | 16.193853% |
| Other | `counterfactual_other` | 7 | 5.0% | 6.500000 | 4.609929% |
| **Total fractional allocation** |  |  |  | **141.000000** | **100.000000%** |

Example: a respondent selecting two alternatives contributes 0.5 to each. Raw selector counts are shown for audit, but the vehicle-km calculation uses the fractional allocation.

## Step 2: Store-Trip Distance

IKEA Billingstad and IKEA Furuset are the two source-owner-approved provisional store alternatives for Oslo respondents. Because respondent home locations and pickup-point linkage are unavailable, each of the ten public CCNY pickup points is used as an origin proxy. OpenRouteService driving-car roundtrips are averaged without site weighting.

| Pickup-point origin proxy | Billingstad roundtrip | Furuset roundtrip | 50/50 store average |
|---|---:|---:|---:|
| Ullern Idrettspark | 25.195 | 36.790 | 30.9925 |
| Bjølsen | 40.661 | 17.165 | 28.9130 |
| Frognerbadet parkering | 27.557 | 30.106 | 28.8315 |
| Hauketo stasjon parkering | 50.679 | 28.099 | 39.3890 |
| Rosenholm | 56.510 | 33.931 | 45.2205 |
| Grønland | 37.427 | 17.643 | 27.5350 |
| Grûnerløkka | 38.909 | 18.511 | 28.7100 |
| Torshov | 42.685 | 16.814 | 29.7495 |
| Majorstuen | 32.116 | 22.494 | 27.3050 |
| Stortorvet | 34.542 | 21.395 | 27.9685 |
| **Unweighted mean** | **38.6281** | **24.2948** | **31.46145** |

Primary distance = `0.50 × 38.6281 + 0.50 × 24.2948 = 31.46145 km` per allocated store trip.

For the conservative central-seven sensitivity, each of the seven central pickup-point proxies is assigned to the nearer of Billingstad and Furuset; the resulting unweighted mean roundtrip is 20.225571 km.

These are routed proxy distances, not observed respondent trips. The primary calculation attributes the complete roundtrip to the store alternative because hypothetical counterfactual trip chaining was not measured.

## Step 3: Store Car-Participation Factor

The primary proxy uses the answer to *Har du tilgang til bil?* (Do you have access to a car?). Access includes own car, shared car, borrowing, or car share. Fractional option weights are retained when restricting to store selectors.

- Primary car-access proxy: `38.000000 / 60.833333 = 62.466%`, reported as **62.5%**. In raw respondent counts this is 44 of 72 store selectors.
- Lower current-pickup-car proxy: `24.833333 / 60.833333 = 40.822%`, reported as **40.8%**. This identifies car use on either observed CCNY pickup leg, not observed future store mode.
- Upper sensitivity: **100%** of allocated store alternatives use a car.

Primary vehicle-km per allocated store alternative = `31.46145 km × 0.625 = 19.663406 km`.

## Step 4: Primary Without-CCNY Component Calculation

For each alternative:

`weighted vehicle-km per original order-equivalent = fractional allocation share × physical distance × vehicle-activity factor`

The vehicle-activity factor is 0.625 for the primary store component, 1 for home delivery, and 0 for alternatives whose vehicle activity is not quantified.
Calculations use the underlying unrounded values; tables display six decimals, so recomputing exclusively from displayed rounded inputs can differ in the final decimal place.

### Full Oslo/pilot Level 3

| Alternative | Allocation | Physical distance | Activity factor | Km per allocated alternative | Weighted contribution | Contribution across 141 order-equivalents |
|---|---:|---:|---:|---:|---:|---:|
| IKEA store trip | 43.144208% | 31.461450 km | 0.625 | 19.663406 km | 8.483621 km/order-equivalent | 1196.190546 vehicle-km |
| Home delivery | 23.640662% | 7.065262 km | 1.000 | 7.065262 km | 1.670275 km/order-equivalent | 235.508742 vehicle-km |
| Post/parcel pickup | 12.411348% | 0.000000 km | 0.000 | 0.000000 km | 0.000000 km/order-equivalent | 0.000000 vehicle-km |
| No IKEA purchase | 16.193853% | 0.000000 km | 0.000 | 0.000000 km | 0.000000 km/order-equivalent | 0.000000 vehicle-km |
| Other | 4.609929% | 0.000000 km | 0.000 | 0.000000 km | 0.000000 km/order-equivalent | 0.000000 vehicle-km |

- Store contribution: `0.431442 × 19.663406 = 8.483621`.
- Home-delivery contribution: `0.236407 × 7.065262 = 1.670275`.
- Total without CCNY: `8.483621 + 1.670275 + 0 + 0 + 0 = 10.153896`.
- Survey-total check: `(1196.190546 store + 235.508742 home) / 141 = 10.153896 vehicle-km per order-equivalent`.

### Central 7 / 3 km Level 3

The survey and store terms are unchanged; only the scope-specific observed home-delivery route value changes.

| Alternative | Allocation | Physical distance | Activity factor | Km per allocated alternative | Weighted contribution | Contribution across 141 order-equivalents |
|---|---:|---:|---:|---:|---:|---:|
| IKEA store trip | 43.144208% | 31.461450 km | 0.625 | 19.663406 km | 8.483621 km/order-equivalent | 1196.190546 vehicle-km |
| Home delivery | 23.640662% | 7.507925 km | 1.000 | 7.507925 km | 1.774923 km/order-equivalent | 250.264170 vehicle-km |
| Post/parcel pickup | 12.411348% | 0.000000 km | 0.000 | 0.000000 km | 0.000000 km/order-equivalent | 0.000000 vehicle-km |
| No IKEA purchase | 16.193853% | 0.000000 km | 0.000 | 0.000000 km | 0.000000 km/order-equivalent | 0.000000 vehicle-km |
| Other | 4.609929% | 0.000000 km | 0.000 | 0.000000 km | 0.000000 km/order-equivalent | 0.000000 vehicle-km |

- Store contribution: `8.483621`.
- Home-delivery contribution: `0.236407 × 7.507925 = 1.774923`.
- Total without CCNY: `8.483621 + 1.774923 + 0 + 0 + 0 = 10.258544`.
- Survey-total check: `(1196.190546 store + 250.264170 home) / 141 = 10.258544 vehicle-km per order-equivalent`.

## Step 5: Current CCNY Comparator

The current-footprint calculation is separate from the without-CCNY allocation. It adds survey-estimated marginal customer car travel to the unchanged observed CCNY Level 3 route KPI.

### How customer travel to the CCNY pickup point is calculated

- **Dedicated car trips:** reported one-way travel-time band midpoint × 20 km/h × the observed number of car legs. A respondent using a car in both directions contributes two legs; a respondent using a car in only one direction contributes one leg.
- **Travel-time bands:** categorical times are converted to midpoints. The source-owner-approved primary interpretation treats SPSS code 4 as 21-40 minutes with a 30.5-minute midpoint.
- **Combined trips:** only the reported additional time attributable to collecting the CCNY order is counted: no extra time = 0, less than 10 minutes = 5 minutes, and more than 10 minutes = 15 minutes.
- **Mixed car/non-car combined trips:** 50% of additional time is assigned to car.

| Respondent contribution | Included respondents | Primary calculation rule | Total customer vehicle-km |
|---|---:|---|---:|
| No car on either pickup leg | 99 | 0 customer car-km | 0.000000 |
| Dedicated CCNY car trip | 27 | one-way time midpoint × 20 km/h × observed car legs | 193.666667 |
| Combined car trip: no extra time | 6 | 0 additional minutes | 0.000000 |
| Combined car trip: <10 extra minutes, all-car | 3 | 5 minutes × 20 km/h | 5.000000 |
| Combined car trip: <10 extra minutes, mixed car/non-car | 3 | 5 minutes × 20 km/h × 50% car attribution | 2.500000 |
| Combined car trip: >10 extra minutes | 1 | 15 minutes × 20 km/h | 5.000000 |
| **Total included** | **139** | Sum of respondent-level contributions | **206.166667** |

One additional mode-eligible car user had unknown dedicated/combined trip status and is excluded from the primary denominator. Thus, 99 non-car respondents plus 40 included car users give 139 eligible order-equivalents.

- Survey marginal customer travel: `206.166667 total vehicle-km / 139 eligible order-equivalents = 1.483213 km/order-equivalent`.
- Full Oslo/pilot current CCNY: `4.347260 observed route-km/delivery + 1.483213 customer km = 5.830473`.
- Central 7 / 3 km current CCNY: `3.839602 observed route-km/delivery + 1.483213 customer km = 5.322815`.

The current calculation uses 139 eligible responses, whereas the without-CCNY allocation uses all 141 counterfactual respondents. The denominators are deliberately reported separately and are not pooled.

## Step 6: Primary Comparison

| Scope | Current CCNY | Without CCNY | Without minus current | Current/without ratio |
|---|---:|---:|---:|---:|
| Full Oslo/pilot | 5.830473 | 10.153896 | **+4.323423** | 0.574210 |
| Central 7 / 3 km | 5.322815 | 10.258544 | **+4.935729** | 0.518867 |

## One-Factor Sensitivities

Only one store assumption changes at a time; the fractional questionnaire allocation and scope-specific home-delivery value remain fixed.

| Scenario | Full without CCNY | Full minus current | Central without CCNY | Central minus current |
|---|---:|---:|---:|---:|
| Primary: 50/50 stores, 62.5% car | 10.153896 | +4.323423 | 10.258544 | +4.935729 |
| 40.8% store-car participation | 7.208382 | +1.377909 | 7.313031 | +1.990216 |
| 100% store-car participation | 15.244068 | +9.413595 | 15.348717 | +10.025902 |
| All store allocation to Billingstad | 12.086392 | +6.255919 | 12.191041 | +6.868226 |
| All store allocation to Furuset | 8.221399 | +2.390926 | 8.326048 | +3.003233 |

- Central-seven nearest-store lower-bound sensitivity: 7.228775 without-CCNY vehicle-km per order-equivalent; counterfactual minus current = +1.905960.

All approved sensitivities retain a positive without-minus-current arithmetic difference. This demonstrates direction within the tested scenario set, not statistical or causal robustness.

## Zero-Coded Components And Omitted Activity

- **Post/parcel pickup:** 0 quantified km. Parcel-carrier vehicle-km and possible customer collection travel are omitted; zero does not mean no transport.
- **No IKEA purchase:** 0 quantified IKEA-related km. A substitute purchase or trip to another retailer is possible but unmeasured.
- **Other:** 0 quantified km. Seven respondents checked other, five supplied text, and no formal privacy-safe qualitative coding supports a distance estimate.
- **Non-car store trips:** outside this vehicle-km calculation.

When omitted activity would be non-negative, these zeros lower the quantified without-CCNY total. Other assumptions, including the full store roundtrip and origin proxies, should not be described as inherently conservative.

## Where Every Input Can Be Audited

- Questionnaire wording and source labels: `outputs/03_cleaned_data/audit/survey_question_map.csv`.
- Clean respondent-level analysis variables: `outputs/07_analysis_ready/data/customer_behavior/customer_survey_respondent_themes.csv`.
- Raw checkbox counts: `outputs/08_exploratory_analysis/customer_behavior/tables/counterfactual_choice_summary.csv`.
- Current-footprint respondent calculation: `outputs/08_exploratory_analysis/customer_behavior/current_footprint_v2/tables/customer_current_footprint_survey_scenarios.csv`.
- Billingstad/Furuset public routing values: `outputs/08_exploratory_analysis/customer_behavior/counterfactual_v2/audit/counterfactual_v2_store_route_audit.csv`.
- Store-distance summaries: `outputs/08_exploratory_analysis/customer_behavior/counterfactual_v2/tables/counterfactual_v2_store_distance_summary.csv`.
- Store car-share numerators and denominators: `outputs/08_exploratory_analysis/customer_behavior/counterfactual_v2/audit/counterfactual_v2_store_car_share_audit.csv`.
- Complete component arithmetic: `outputs/08_exploratory_analysis/customer_behavior/counterfactual_v2/tables/counterfactual_v2_components.csv`.
- Current/counterfactual comparison: `outputs/08_exploratory_analysis/customer_behavior/counterfactual_v2/tables/counterfactual_v2_level3_comparison.csv`.
- Canonical Level 3 inputs: `outputs/09_statistical_analysis/home_delivery_stop_number_sensitivity/tables/level3_p3_reporting_summary.csv`.

## Report-Writing Boundary

A defensible chapter description is that, under the approved exploratory assumptions, quantified current CCNY vehicle-km are lower than quantified without-CCNY vehicle-km in both operational scopes and all listed one-factor sensitivities. The chapter must also state the unlinked survey/order scaling, proxy origins, provisional 50/50 store split, car-participation proxy, and zero-coded omissions.

- Survey respondents are not linked to pickup points, orders, or the driver/register rows.
- The same Oslo survey allocation is transferred to both operational scopes.
- The Level 3 operational baseline and P3 are unchanged.
- This remains exploratory and is not ready for an emissions, causal, or final net-impact claim.
- The earlier Billingstad-only first-pass files remain historical and are not overwritten.
