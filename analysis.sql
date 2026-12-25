use sydney_rents;

-- Query 1: Median weekly rent by year (2-bedroom flats)

select
    year,
    max(weekly_rent) as median_rent
from (
    select
        year(lodgement_date) as year,
        weekly_rent,
        ntile(2) over (
            partition by year(lodgement_date)
            order by weekly_rent
        ) as half
    from bonds_sydney
    where dwelling_type = 'Flat'
      and bedrooms = 2
      and month(lodgement_date) <= 11
) as halves
where half = 1
group by year
order by year;

-- Query 2: Share of 2-bedroom flats at $600 a week or less

select
    year(lodgement_date) as year,
    sum(weekly_rent <= 600) as affordable,
    count(*) as total,
    round(100 * sum(weekly_rent <= 600) / count(*)) as affordable_pct
from bonds_sydney
where dwelling_type = 'Flat'
  and bedrooms = 2
  and month(lodgement_date) <= 11
group by year
order by year;

-- Query 3: Yearly change in median rent (2-bedroom flats)

with halves as (
    select
        year(lodgement_date) as year,
        weekly_rent,
        ntile(2) over (
            partition by year(lodgement_date)
            order by weekly_rent
        ) as half
    from bonds_sydney
    where dwelling_type = 'Flat'
      and bedrooms = 2
      and month(lodgement_date) <= 11
),
medians as (
    select
        year,
        max(weekly_rent) as median_rent
    from halves
    where half = 1
    group by year
),
with_previous as (
    select
        year,
        median_rent,
        lag(median_rent) over (order by year) as previous_rent
    from medians
)
select
    year,
    median_rent,
    previous_rent,
    round(100 * (median_rent - previous_rent) / previous_rent, 1) as change_pct
from with_previous
order by year;

-- Query 4: Postcodes losing affordable 2-bedroom flats fastest (2021 to 2026)

with yearly as (
    select
        postcode,
        main_area,
        year(lodgement_date) as year,
        count(*) as total,
        100 * sum(weekly_rent <= 600) / count(*) as affordable_pct
    from bonds_sydney
    where dwelling_type = 'Flat'
      and bedrooms = 2
      and month(lodgement_date) <= 11
    group by postcode, main_area, year
)
select
    a.postcode,
    a.main_area,
    round(a.affordable_pct) as pct_2021,
    round(b.affordable_pct) as pct_2026,
    round(a.affordable_pct - b.affordable_pct) as points_lost
from yearly as a
join yearly as b on a.postcode = b.postcode
where a.year = 2021
  and b.year = 2026
  and a.total >= 30
  and b.total >= 30
order by a.affordable_pct - b.affordable_pct desc
limit 10;

-- Query 5: Where $600 a week still gets a 2-bedroom flat (2026)

select
    postcode,
    main_area,
    region,
    count(*) as total,
    sum(weekly_rent <= 600) as affordable,
    round(100 * sum(weekly_rent <= 600) / count(*)) as affordable_pct
from bonds_sydney
where dwelling_type = 'Flat'
  and bedrooms = 2
  and year(lodgement_date) = 2026
group by postcode, main_area, region
having total >= 30
order by affordable_pct desc, total desc
limit 10;
