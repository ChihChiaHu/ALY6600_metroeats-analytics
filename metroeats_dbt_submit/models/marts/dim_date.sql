-- Date dimension, one row per calendar day covering every order month.
with bounds as (

    select
        date_trunc('month', min(order_date)) as first_day,
        last_day(max(order_date))            as last_day,
        max(order_date)                      as last_order_date
    from {{ ref('stg_orders') }}

),

days as (

    select
        cast(unnest(generate_series(
            cast(first_day as timestamp), cast(last_day as timestamp), interval 1 day
        )) as date) as full_date,
        last_order_date
    from bounds

)

select
    cast(strftime(full_date, '%Y%m%d') as integer) as date_key,
    full_date,
    isodow(full_date)             as day_of_week,   -- 1 = Monday
    dayname(full_date)            as day_name,
    isodow(full_date) >= 6        as is_weekend,
    month(full_date)              as month_number,
    monthname(full_date)          as month_name,
    strftime(full_date, '%Y-%m')  as year_month,
    quarter(full_date)            as quarter_number,
    year(full_date)               as year_number,
    -- FALSE for February 2025, where the data stops on the 4th
    last_day(full_date) <= last_order_date as is_complete_month
from days
