-- One row per order. Collapses the order lines so that tip, payment and
-- status, which are order-level values, appear exactly once.
with order_lines as (

    select * from {{ ref('stg_orders') }}

)

select
    order_id,
    min(order_datetime)  as order_datetime,
    min(order_date)      as order_date,
    min(customer_id)     as customer_id,
    min(restaurant_id)   as restaurant_id,
    min(driver_id)       as driver_id,
    min(payment_method)  as payment_method,
    min(order_status)    as order_status,
    max(tip)             as tip_amount,      -- same on every line of the order
    count(*)             as line_count
from order_lines
group by order_id
