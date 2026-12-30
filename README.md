# Auto Insurance Risk & Claim Analysis

End-to-end analytics project on auto insurance claims: loading and validating data in SQL Server, exploring it, answering business questions with T-SQL, and presenting the results in Power BI.

## Objective
Understand where claim cost comes from (peril, state, vehicle type, credit band), how much is still open, and which claims deserve a closer review.

## Tools
- SQL Server (T-SQL): staging, data quality checks, analysis, views
- Power BI: interactive dashboard

## Pipeline
`Staging tables (stg_*)` → `Quality checks` → `Core tables` → `EDA` → `Business questions` → `Views` → `Power BI`

## Data model
| Table | Grain | Links to |
|---|---|---|
| policyholders | one row per customer | |
| vehicles | one row per vehicle | |
| policies | one row per policy | policyholders, vehicles |
| claims | one row per claim | policies |
| claim_payments | one row per payment | claims |

## Repository structure
| File | Content |
|---|---|
| `02_data_loading_checks.sql` | Row counts, duplicate and orphan-record checks, type conversion, staging-to-core load, reconciliation, sanity checks |
| `03_eda_and_stats.sql` | Data dictionary, distribution by peril and status, reporting lag, null and text-hygiene checks |
| `04_business_questions.sql` | Seven business questions using CTEs and window functions |
| `05_powerbi_views.sql` | `vw_claims_fact` (one row per claim) and `vw_peril_economics` (one row per peril) |

## Business questions
1. Which loss states account for the largest share of claim amount?
2. How do claim amounts compare with premiums by peril?
3. How do claim volume and reporting lag change by month?
4. How often do claims exceed vehicle market value, by peril?
5. How do claim frequency counts and severity differ by credit band?
6. How do they differ by vehicle body type?
7. What is the claim status mix and reserve burden?

## Dashboard
1. **Overview:** headline KPIs, yearly and monthly claim counts, open reserves by status, claim amount by state
2. **Peril analysis:** claim amount and over-market share by peril
3. **Claims detail:** open claims, reserves, claim-level table, claims by body type

## Key figures
| Metric | Value |
|---|---|
| Claims | 50K |
| Total claim amount | 369.14M |
| Average severity | 7.38K |
| Open claims | ~6K |
| Open reserves | 41.96M |
| Collision share of claim amount | ~58% |
| TX, CA and FL share of claim amount | ~46% |
| Claims above vehicle market value | 9.4% (4,713 claims) |
| Claim count, Jan–Sep 2026 vs Jan–Sep 2025 | +38% (14,515 vs 10,503) |
| Maximum reporting lag | 10 days |

Other findings:
- Glass has no claims above market value; the other perils range from 10.4% to 12.0%, with fire highest.
- Average severity is similar across credit bands (7.25K–7.45K) and body types (7.29K–7.54K).
- Loss dates run from January 2023 to September 2026. Volume ramps up during 2023.

Notes on reading these:
- Claim amount is the amount claimed across all statuses, including denied claims. It is not the amount paid.
- The state chart uses the policyholder's state. Question 1 in SQL uses the loss state.
- A claim above market value is a flag for review, not evidence of fraud.

## Known limitations
- **Premium vs. claims is not a loss ratio.** The current query and view sum `annual_premium` after joining to claims. This repeats the premium for policies with several claims, leaves out policies with no claims, and compares one annual premium with several years of losses. The net margin and surplus/deficit outputs should not be used until this is rebuilt on earned premium across all policies.
- **Time trends need like-for-like periods.** 2026 runs to September only, and 2023 is a ramp-up year. A month-of-year total across all years is therefore not a measure of seasonality.
- The rise in 2026 claim count is not adjusted for the number of policies in force.
- Frequency by segment is a claim count. It is not adjusted for the number of policies in each segment.

## How to run
1. Create the staging (`stg_*`) and core tables, then load the source data into staging.
2. Run scripts `02` to `05` in order.
3. Connect Power BI to the two views.
