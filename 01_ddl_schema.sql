create database AutoInsuranceRiskDB;
use AutoInsuranceRiskDB;
--create tables
--1)
create table policyholders(
policyholder_id int primary key,
full_name nvarchar(150) not null,
date_of_birth  date  null,
state char(2) null,
city nvarchar(100) null,
zip_code varchar(15) null,
licensed_since date null,
credit_band varchar(20) null
)
--2)
create table vehicles(
vehicle_id int primary key,
vin varchar(17) unique not null,
make varchar(50) null,
model varchar(80) null,
model_year smallint null, --smallint(2 byte)
body_type varchar(30) null,
market_value decimal(12,2) null
)
--3)
create table policies(
policy_id int primary key,
policy_number varchar(30) unique not null,
policyholder_id int not null,
vehicle_id int not null,
coverage varchar(30) null, --( äæÚ ÇáÊÛØíÉ (ÔÇãá¡ ÊÕÇÏã¡ ãÓÄæáíÉ ãÏäíÉ
deductible  decimal(10,2) null, --(ãÈáÛ ÇáÊÍãá (ÇáÎÕã ÇáĞÇÊí Úáì ÇáÚãíá
annual_premium decimal(12,2) null ,--( ÇáŞÓØ ÇáÓäæí (ÃÓÇÓ ÍÓÇÈ Loss Ratio
start_date date null,
end_date date null,
status varchar(30) null,
constraint FK_policies_policyholders
   foreign key (policyholder_id) references policyholders(policyholder_id),
constraint FK_policies_vehicles
   foreign key (vehicle_id) references vehicles(vehicle_id)
   )
--4)
create table claims(
claim_id int primary key,
claim_number varchar(30) unique not null,
policy_id int not null,
loss_date date null,-- ÊÇÑíÎ æŞæÚ ÇáÍÇÏË
reported_on date null,-- (ÊÇÑíÎ ÇáÅÈáÇÛ Úä ÇáÍÇÏË (áİÍÕ ÇáÊÃÎíÑ
loss_state char(2) null,-- æáÇíÉ æŞæÚ ÇáÍÇÏË
peril varchar(30) null,--( äæÚ ÇáÎØÑ (ÊÕÇÏã¡ ÈÑÏ¡ ÓÑŞÉ¡ ÍÑíŞ¡ İíÖÇä
status varchar(20) null,--( ÍÇáÉ ÇáãØÇáÈÉ (ãİÊæÍÉ¡ ãÛáŞÉ¡ ãÑİæÖÉ
claim_amount decimal(12,2) null,-- ÅÌãÇáí ŞíãÉ ÇáãØÇáÈÉ
reserve_amount decimal(12,2) null,-- ÇáÇÍÊíÇØí ÇáãÍÌæÒ ááãØÇáÈÉ
paid_total decimal (12,2) null,-- ÅÌãÇáí ÇáãÈÇáÛ ÇáãÏİæÚÉ İÚáíÇğ
constraint FK_claims_policies
  foreign key (policy_id) references policies(policy_id)
)

--5)
create table claim_payments(
payment_id int primary key,
claim_id int  not null,
paid_on date null,
amount decimal(12,2) null,
payee varchar(40) null,
method varchar(30) null,
CONSTRAINT FK_claim_payments_claims
        FOREIGN KEY (claim_id) REFERENCES claims(claim_id)
)


