--make sure that all tabels are full
select 'stg_policyholder' as table_name,count(*)as row_count from dbo.stg_policyholders
union all
select'stg_vehicles' ,count(*) from dbo.stg_vehicles
union all
select 'stg_policies' ,count(*) from dbo.stg_policies
union all
select 'stg_claims' ,count(*) from dbo.stg_claims
union all
select 'stg_claim_payments',count(*) from dbo.stg_claim_payments

-- check duplicates
--1
select policyholder_id,count(*) as dup_count
from dbo.stg_policyholders
group by policyholder_id
having count(*)>1
--2
select vehicle_id , count(*) as dup_count
from dbo.stg_vehicles
group by vehicle_id
having count(*)>1
--3
select policy_id , count(*) as dup_count
from dbo.stg_policies
group by policy_id
having count(*)>1
--4
select claim_id , count(*) as dup_count
from dbo.stg_claims
group by claim_id
having count(*)>1
--5
select payment_id , count(*) as dup_count
from dbo.stg_claim_payments
group by payment_id
having count(*)>1
-- ›Ì «·Ãœ«Ê· «·›—⁄Ì… ·ÌÂ √’· „ÊÃÊœ ›Ì «·ÃœÊ· «·√» FOREIGN KEY‰ √ﬂœ ≈‰ ﬂ·  
--policy without client
select count(*) as orphan_polices_holder
from dbo.stg_policies p
where not exists(
   select 1 from dbo.stg_policyholders h
   where h.policyholder_id=p.policyholder_id
   )
--policy without vehicle
select count(*) as orphan_policies_vehicle
from dbo.stg_policies p
where not exists(
   select 1 from dbo.stg_vehicles v
   where v.vehicle_id=p.vehicle_id
   )
--claims without policies
select count(*) as orphan_claims_policy
from dbo.stg_claims c
where not exists(
   select 1 from dbo.stg_policies p
   where p.policy_id=c.policy_id
   )
--payments without claims
select count(*) as  orphan_payments_claim
from dbo.stg_claim_payments cp
where not exists(
    select 1  from dbo.stg_claims c
	where c.claim_id=cp.claim_id
	) 
 --    «·Ì «·Ãœ«Ê· «·√”«”Ì…staging   ‰ﬁ· «·œ« « „‰ Ãœ«Ê· «· 
 --1
 insert into dbo.policyholders(
     policyholder_id,
	 full_name,
	 date_of_birth,
	 state,
	 city,
	 zip_code,
	 licensed_since,
	 credit_band
 )
 select 
  CAST(policyholder_id as int),
  full_name,
  TRY_CONVERT(date,date_of_birth),
  state,
  city,
  CAST(zip_code as varchar(20)),
  TRY_CONVERT(date,licensed_since),
  credit_band
  from dbo.stg_policyholders

--2
insert into dbo.vehicles(
   vehicle_id,
   vin,
   make,
   model,
   model_year,
   body_type,
   market_value
)
select
   CAST(vehicle_id as int),
   vin,
   make,
   model,
   CAST(model_year as smallint),
   body_type,
   CAST(market_value as decimal(12,2))
from dbo.stg_vehicles

--3
insert into dbo.policies(
   policy_id,
   policy_number,
   policyholder_id,
   vehicle_id,
   coverage,
   deductible,
   annual_premium,
   start_date,
   end_date,
   status
)
select
   cast(policy_id as int),
   policy_number,
   cast(policyholder_id as int),
   cast(vehicle_id as int),
   coverage,
   cast(deductible as int),
   cast(annual_premium as decimal(12,2)),
   try_convert(date, start_date),
   try_convert(date, end_date),
   status
from dbo.stg_policies;
--4
insert into dbo.claims(
   claim_id,
   claim_number,
   policy_id,
   loss_date,
   reported_on,
   loss_state,
   peril,
   status,
   claim_amount,
   reserve_amount,
   paid_total
)
select
   cast(claim_id as int),
   claim_number,
   cast(policy_id as int),
   try_convert(date, loss_date),
   try_convert(date, reported_on),
   loss_state,
   peril,
   status,
   cast(claim_amount as decimal(12,2)),
   cast(reserve_amount as decimal(12,2)),
   cast(paid_total as decimal(12,2))
from dbo.stg_claims;
--5
insert into dbo.claim_payments(
   payment_id,
   claim_id,
   paid_on,
   amount,
   payee,
   method
)
select
   cast(payment_id as int),
   cast(claim_id as int),
   try_convert(date, paid_on),
   cast(amount as decimal(12,2)),
   payee,
   method
from dbo.stg_claim_payments;


--«· Õﬁﬁ «·‰Â«∆Ì „‰ «·‰ﬁ· (Post-Load Reconciliation)
select 'policyholders' as tbl,
       (select count(*) from dbo.stg_policyholders) as stg_cnt,
       (select count(*) from dbo.policyholders)     as core_cnt
union all
select 'vehicles',
       (select count(*) from dbo.stg_vehicles),
       (select count(*) from dbo.vehicles)
union all
select 'policies',
       (select count(*) from dbo.stg_policies),
       (select count(*) from dbo.policies)
union all
select 'claims',
       (select count(*) from dbo.stg_claims),
       (select count(*) from dbo.claims)
union all
select 'claim_payments',
       (select count(*) from dbo.stg_claim_payments),
       (select count(*) from dbo.claim_payments);

--›Õ’ ÃÊœ… ”—Ì⁄ »⁄œ «· Õ„Ì· ⁄·Ï «· Ê«—ÌŒ Ê«·√—ﬁ«„ «·Õ—Ã… (Post-Load Sanity Check)
--(⁄‘«‰ ‰ √ﬂœ ≈‰ try_convert „« ÷Ì¯⁄‘  Ê«—ÌŒ „Â„… √Ê Œ·¯Ï „»«·€ ”«·»… „‰ €Ì— ﬁ’œ)
select
   min(date_of_birth) as min_dob,
   max(date_of_birth) as max_dob,
   sum(case when date_of_birth is null then 1 else 0 end) as null_dob
from dbo.policyholders;

select
   min(start_date) as min_start,
   max(end_date)   as max_end,
   sum(case when annual_premium < 0 then 1 else 0 end) as neg_premium
from dbo.policies;

select
   sum(case when claim_amount < 0 then 1 else 0 end) as neg_claim,
   sum(case when paid_total < 0 then 1 else 0 end)   as neg_paid
from dbo.claims;