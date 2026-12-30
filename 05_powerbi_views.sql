-- ============================================================
-- View 1: Main claims fact view (one row per claim)
-- Connects claims -> policies -> vehicles & policyholders
-- ============================================================
create or alter view dbo.vw_claims_fact as
select
    -- 1. Keys (for counting & future relationships)
    c.claim_id,
    c.policy_id,
    p.vehicle_id,
    p.policyholder_id,

    -- 2. Categorical dimensions (for slicers, maps & grouping)
    c.peril,
    c.status,
    v.body_type,
    ph.credit_band,
    ph.state,

    -- 3. Dates & reporting lag (for seasonality & SLA tracking)
    c.loss_date,
    c.reported_on,
    datediff(day, c.loss_date, c.reported_on) as reporting_lag_days,
    year(c.loss_date) as loss_year,
    month(c.loss_date) as loss_month,

    -- 4. Core financial metrics (standardized decimals)
    cast(c.claim_amount as decimal(14,2)) as claim_amount,
    cast(c.reserve_amount as decimal(14,2)) as reserve_amount,
    cast(p.annual_premium as decimal(14,2)) as annual_premium,
    cast(v.market_value as decimal(14,2)) as market_value,

    -- 5. Business flags (ready-made indicators for Power BI)
    case
        when v.market_value is not null and c.claim_amount > v.market_value then 1
        else 0
    end as is_over_market,
    case
        when c.status in ('investigation', 'under_review', 'filed') then 1
        else 0
    end as is_open_claim

from dbo.claims c
join dbo.policies p on c.policy_id = p.policy_id
left join dbo.vehicles v on p.vehicle_id = v.vehicle_id
left join dbo.policyholders ph on p.policyholder_id = ph.policyholder_id;


go
-- ============================================================
-- View 2: Peril economics & leakage summary (one row per peril)
-- Powers Q2 (deficit/surplus) & Q4 (over-market % & reserves)
-- ============================================================
create or alter view dbo.vw_peril_economics as
with base as (
    select
        c.peril,
        count(*) as claim_count,
        cast(sum(c.claim_amount) as decimal(14,2)) as total_claim_amount,
        cast(sum(p.annual_premium) as decimal(14,2)) as total_annual_premium,
        cast(sum(c.reserve_amount) as decimal(14,2)) as total_reserve_amount,
        sum(case
            when v.market_value is not null and c.claim_amount > v.market_value then 1
            else 0
        end) as over_market_count
    from dbo.claims c
    join dbo.policies p on c.policy_id = p.policy_id
    left join dbo.vehicles v on p.vehicle_id = v.vehicle_id
    where c.peril is not null
    group by c.peril
)
select
    peril,
    claim_count,
    total_claim_amount,
    total_annual_premium,
    cast(total_annual_premium - total_claim_amount as decimal(14,2)) as net_margin,
    case
        when total_annual_premium < total_claim_amount then 'deficit'
        else 'surplus'
    end as margin_status,
    over_market_count,
    cast(100.0 * over_market_count / nullif(claim_count, 0) as decimal(5,2)) as pct_over_market,
    total_reserve_amount
from base;



