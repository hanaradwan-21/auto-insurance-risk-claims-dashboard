-- q1: top loss states share of total claims
with  state_claims as (
    select
	   loss_state,
	   count(*) as claim_count,
	   cast(sum(claim_amount) as decimal(14,2)) as total_claim_amount
	from dbo.claims
	where loss_state is not null
	group by loss_state
	)
select top 5
   loss_state,
   claim_count,
   total_claim_amount,
   cast(
     100.0*total_claim_amount /nullif(sum(total_claim_amount) over(),0) as decimal(5,2)
	 ) as pst_of_total_claims,
	 rank() over(order by total_claim_amount desc) as risk_rank
from state_claims
order by total_claim_amount desc;
-- q2: claims vs annual premiums by peril (case classification)

with peril_economics as (
    select
	     c.peril,
		 count(*) as claim_count,
		 cast(sum(c.claim_amount) as decimal(14,2)) as total_claim_amount,
		 cast(sum(p.annual_premium) as decimal(14,2)) as total_annual_premium
     from dbo.claims c
	 join dbo.policies p on c.policy_id=p.policy_id
	 where c.peril is not null
	 group by c.peril
)
select 
   peril,
   claim_count,
   total_claim_amount,
   total_annual_premium,
   cast(total_annual_premium-total_claim_amount as decimal(14,2)) as net_margin,
   case
       when total_annual_premium <total_claim_amount then 'deficit'
	   else 'surplus'
   end as margin_status
from peril_economics
order by net_margin asc;


-- q3: monthly seasonality and reporting lag
select
    year(loss_date) as loss_year,
    month(loss_date) as loss_month,
    count(*) as claim_count,
    cast(sum(claim_amount) as decimal(14,2)) as total_claim_amount,
    avg(cast(datediff(day, loss_date, reported_on) as decimal(10,2))) as avg_reporting_lag_days
from dbo.claims
where loss_date is not null
  and reported_on is not null
group by year(loss_date), month(loss_date)
order by loss_year, loss_month;



-- q4: claims exceeding vehicle market value & reserve pressure by peril
;with leakage_check as (
    select
        c.peril,
        count(*) as total_claims,
        sum(case when c.claim_amount > v.market_value then 1 else 0 end) as over_market_count,
        cast(sum(c.reserve_amount) as decimal(14,2)) as total_reserve_amount
    from dbo.claims c
    join dbo.policies p on c.policy_id = p.policy_id
    join dbo.vehicles v on p.vehicle_id = v.vehicle_id
    where c.peril is not null
      and v.market_value is not null
    group by c.peril
)
select
    peril,
    total_claims,
    over_market_count,
    cast(
        100.0 * over_market_count / nullif(total_claims, 0)
        as decimal(5,2)
    ) as pct_over_market,
    total_reserve_amount
from leakage_check
order by pct_over_market desc;




-- q5: claims frequency & severity by policyholder credit_band
;with credit_claims as (
    select
        ph.credit_band,
        count(*) as claim_count,
        cast(sum(c.claim_amount) as decimal(14,2)) as total_claim_amount,
        cast(avg(c.claim_amount) as decimal(12,2)) as avg_claim_amount
    from dbo.claims c
    join dbo.policies p on c.policy_id = p.policy_id
    join dbo.policyholders ph on p.policyholder_id = ph.policyholder_id
    where ph.credit_band is not null
    group by ph.credit_band
)
select
    credit_band,
    claim_count,
    total_claim_amount,
    avg_claim_amount,
    cast(
        100.0 * total_claim_amount / nullif(sum(total_claim_amount) over (), 0)
        as decimal(5,2)
    ) as pct_of_total_claims,
    dense_rank() over (order by avg_claim_amount desc) as severity_rank
from credit_claims
order by avg_claim_amount desc;


-- q6: claims frequency & severity by vehicle body_type
;with body_claims as (
    select
        v.body_type,
        count(*) as claim_count,
        cast(sum(c.claim_amount) as decimal(14,2)) as total_claim_amount,
        cast(avg(c.claim_amount) as decimal(12,2)) as avg_claim_amount
    from dbo.claims c
    join dbo.policies p on c.policy_id = p.policy_id
    join dbo.vehicles v on p.vehicle_id = v.vehicle_id
    where v.body_type is not null
    group by v.body_type
)
select
    body_type,
    claim_count,
    total_claim_amount,
    avg_claim_amount,
    cast(
        100.0 * total_claim_amount / nullif(sum(total_claim_amount) over (), 0)
        as decimal(5,2)
    ) as pct_of_total_claims,
    dense_rank() over (order by avg_claim_amount desc) as severity_rank
from body_claims
order by avg_claim_amount desc;

-- q7: claim status mix, average claim amount, and reserve burden
;with status_summary as (
    select
        status,
        count(*) as claim_count,
        cast(sum(claim_amount) as decimal(14,2)) as total_claim_amount,
        cast(avg(claim_amount) as decimal(12,2)) as avg_claim_amount,
        cast(sum(reserve_amount) as decimal(14,2)) as total_reserve_amount
    from dbo.claims
    where status is not null
    group by status
)
select
    status,
    claim_count,
    cast(
        100.0 * claim_count / nullif(sum(claim_count) over (), 0)
        as decimal(5,2)
    ) as pct_of_claims,
    total_claim_amount,
    avg_claim_amount,
    total_reserve_amount,
    cast(
        100.0 * total_reserve_amount / nullif(sum(total_reserve_amount) over (), 0)
        as decimal(5,2)
    ) as pct_of_reserves
from status_summary
order by total_reserve_amount desc;





