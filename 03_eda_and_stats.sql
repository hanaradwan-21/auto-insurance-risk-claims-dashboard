 -- Make a  Data Dictionary
 select 
   t.name as table_name,
   c.name as column_name,
   ty.name as data_type,
   c.max_length,
   c.precision,
   c.scale,
   c.is_nullable
 from sys.tables t
 join sys.columns c on t.object_id=c.object_id
 join sys.types ty on c.user_type_id=ty.user_type_id
 where t.name in('policyholders','vehicles','policies','claims','claim_payments')
order by t.name, c.column_id;



--(EDA)
--1) claims distribution & stats by peril
select
   peril,
   count(*) as claim_count,
   cast(sum(claim_amount) as decimal(14,2)) as total_claim_amount,
   cast(avg(claim_amount) as decimal(12,2)) as avg_claim_amount,
   cast(stdev(claim_amount) as decimal(12,2)) as std_claim_amount
from dbo.claims
group by peril
order by total_claim_amount desc;

-- 2) Claims status & financial coverage overview
select
   status,
   count(*) as claim_count,
   cast(sum(claim_amount) as decimal(14,2)) as total_claim_amount,
   cast(sum(reserve_amount) as decimal(14,2)) as total_reserve_amount,
   cast(sum(paid_total) as decimal(14,2)) as total_paid_amount
from dbo.claims
group by status
order by total_claim_amount desc;

-- 3) Anomaly indicators: reporting lag & claim-to-value ratio
select
   count(*) as total_claims,
   sum(case when datediff(day, c.loss_date, c.reported_on) < 0 then 1 else 0 end) as neg_report_lag,
   sum(case when datediff(day, c.loss_date, c.reported_on) > 30 then 1 else 0 end) as delayed_over_30d,
   sum(case when c.claim_amount > v.market_value then 1 else 0 end) as claim_above_market_value,
   cast(max(datediff(day, c.loss_date, c.reported_on)) as int) as max_report_lag_days
from dbo.claims c
join dbo.policies p on c.policy_id = p.policy_id
join dbo.vehicles v on p.vehicle_id = v.vehicle_id;


-- 4) quick null check on key analytical columns
select
   sum(case when peril is null then 1 else 0 end) as null_peril,
   sum(case when loss_state is null then 1 else 0 end) as null_loss_state,
   sum(case when status is null then 1 else 0 end) as null_status,
   sum(case when claim_amount is null then 1 else 0 end) as null_claim_amount,
   sum(case when reserve_amount is null then 1 else 0 end) as null_reserve_amount,
   sum(case when paid_total is null then 1 else 0 end) as null_paid_total
from dbo.claims;

-- 5) quick text-hygiene check on categorical columns
select 'peril' as col_name, count(distinct peril) as raw_distinct,
       count(distinct lower(ltrim(rtrim(peril)))) as clean_distinct
from dbo.claims
union all
select 'status', count(distinct status),
       count(distinct lower(ltrim(rtrim(status))))
from dbo.claims
union all
select 'loss_state', count(distinct loss_state),
       count(distinct upper(ltrim(rtrim(loss_state))))
from dbo.claims;