-- One row per order line. Cleans casing, casts types and adds line_number.
-- The copied customer, restaurant and item attributes are dropped here:
-- they belong to the dimensions (Milestone 1, FD3 to FD7).
with source as (

    select * from {{ source('raw', 'orders') }}

)

select
    cast(order_id as integer)                    as order_id,
    -- (order_id, item_id) repeats in 23 orders, so a line number is needed
    row_number() over (
        partition by order_id
        order by cast(item_id as integer), cast(quantity as integer), discount
    )                                            as line_number,
    cast(order_datetime as timestamp)            as order_datetime,
    cast(cast(order_datetime as timestamp) as date) as order_date,
    cast(customer_id as integer)                 as customer_id,
    cast(restaurant_id as integer)               as restaurant_id,
    cast(driver_id as integer)                   as driver_id,
    cast(item_id as integer)                     as item_id,
    cast(unit_price as decimal(6, 2))            as unit_price,
    cast(quantity as integer)                    as quantity,
    cast(line_total as decimal(8, 2))            as line_total,
    -- NULL means "not recorded", so it is kept as NULL here
    cast(nullif(discount, '') as decimal(6, 2))  as discount,
    cast(nullif(tip, '') as decimal(6, 2))       as tip,
    case lower(trim(payment_method))
        when 'card'      then 'Card'
        when 'paypal'    then 'PayPal'
        when 'apple_pay' then 'Apple Pay'
        else payment_method
    end                                          as payment_method,
    case lower(trim(order_status))
        when 'delivered' then 'Delivered'
        when 'cancelled' then 'Cancelled'
        else order_status
    end                                          as order_status
from source
