-- Second fact table. Grain: one row per order.
-- Exists because tip is paid once per order: on fct_order_line it would be
-- repeated on every line and SUM(tip) would nearly double.
with orders as (

    select * from {{ ref('int_orders') }}

)

select
    o.order_id,                  -- degenerate dimension and primary key
    d.date_key,
    c.customer_key,
    r.restaurant_key,
    dr.driver_key,
    o.payment_method,            -- degenerate dimension
    o.order_status,              -- degenerate dimension
    o.order_datetime,
    o.line_count,
    o.tip_amount
from orders o
left join {{ ref('dim_date') }} d
    on o.order_date = d.full_date
left join {{ ref('dim_customer') }} c
    on  o.customer_id = c.customer_id
    and o.order_date between c.effective_date and c.expiration_date
left join {{ ref('dim_restaurant') }} r
    on  o.restaurant_id = r.restaurant_id
    and o.order_date between r.effective_date and r.expiration_date
left join {{ ref('dim_driver') }} dr
    on o.driver_id = dr.driver_id
