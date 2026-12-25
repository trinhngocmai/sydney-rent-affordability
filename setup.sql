-- Set up the database

create database if not exists sydney_rents;
use sydney_rents;
set global local_infile = 1;

-- Load the raw bonds

drop table if exists bonds_raw;
create table bonds_raw (
    source_file    varchar(20),
    lodgement_date varchar(20),
    postcode       varchar(10),
    dwelling_type  varchar(5),
    bedrooms       varchar(5),
    weekly_rent    varchar(20)
);

load data local infile '/Users/Shared/sydney_rents_raw.csv'
into table bonds_raw
fields terminated by ','
lines terminated by '\n'
ignore 1 lines;

-- Load the Sydney postcodes

drop table if exists postcodes;
create table postcodes (
    postcode  char(4) primary key,
    region    varchar(50),
    main_area varchar(100)
);

load data local infile '/Users/Shared/sydney_postcodes.csv'
into table postcodes
fields terminated by ','
lines terminated by '\n'
ignore 1 lines;

set global local_infile = 0;

-- Clean the bonds

drop table if exists bonds_clean;
create table bonds_clean (
    lodgement_date date,
    postcode       char(4),
    dwelling_type  varchar(10),
    bedrooms       tinyint,
    weekly_rent    int
);

insert into bonds_clean
select
    cast(lodgement_date as date),
    postcode,
    case dwelling_type
        when 'F' then 'Flat'
        when 'H' then 'House'
        when 'T' then 'Townhouse'
    end,
    cast(bedrooms as unsigned),
    cast(weekly_rent as unsigned)
from bonds_raw
where dwelling_type in ('F', 'H', 'T')
  and bedrooms in ('1', '2', '3', '4', '5')
  and weekly_rent <> 'U'
  and cast(weekly_rent as unsigned) between 100 and 5000;

-- Keep Sydney only, without the Central Coast

drop table if exists bonds_sydney;
create table bonds_sydney as
select b.*, p.region, p.main_area
from bonds_clean as b
join postcodes as p on b.postcode = p.postcode
where p.region <> 'Central Coast';

-- Row counts

select
    (select count(*) from bonds_raw) as raw_rows,
    (select count(*) from bonds_clean) as clean_rows,
    (select count(*) from bonds_sydney) as sydney_rows;

-- Check 1: Unknown values by year

select
    year(lodgement_date) as year,
    round(100 * avg(dwelling_type = 'U'), 1) as unknown_dwelling_pct,
    round(100 * avg(bedrooms = 'U'), 1) as unknown_bedrooms_pct,
    round(100 * avg(weekly_rent = 'U'), 1) as unknown_rent_pct
from bonds_raw
group by year
order by year;

-- Check 2: Dwelling mix by year

select
    year(lodgement_date) as year,
    round(100 * avg(dwelling_type = 'Flat'), 1) as flat_pct,
    round(100 * avg(dwelling_type = 'House'), 1) as house_pct,
    round(100 * avg(dwelling_type = 'Townhouse'), 1) as townhouse_pct
from bonds_sydney
group by year
order by year;

-- Check 3: Postcodes with too few leases (2-bedroom flats, 2026)

select
    count(*) as postcodes,
    sum(leases < 30) as under_30_leases
from (
    select postcode, count(*) as leases
    from bonds_sydney
    where dwelling_type = 'Flat'
      and bedrooms = 2
      and year(lodgement_date) = 2026
    group by postcode
) as postcode_counts;
