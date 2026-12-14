-- Main fact table. Grain: one row per order line item.
with order_lines as (

    select * from {{ ref('int_order_lines') }}

)

select
    {{ surrogate_key(['ol.order_id', 'ol.line_number']) }} as order_line_key,
    d.date_key,
    c.customer_key,
    r.restaurant_key,
    dr.driver_key,
    i.item_key,
    ol.order_id,                 -- degenerate dimension
    ol.line_number,              -- degenerate dimension
    ol.payment_method,           -- degenerate dimension
    ol.order_status,             -- degenerate dimension
    ol.is_quantity_outlier,
    ol.is_reportable_sale,
    ol.quantity,
    ol.unit_price,
    ol.gross_amount,
    ol.discount_amount,
    ol.net_amount,
    ol.gross_amount * r.commission_rate as commission_amount
from order_lines ol
left join {{ ref('dim_date') }} d
    on ol.order_date = d.full_date
-- Type 2 joins: pick the version that was valid on the order date
left join {{ ref('dim_customer') }} c
    on  ol.customer_id = c.customer_id
    and ol.order_date between c.effective_date and c.expiration_date
left join {{ ref('dim_restaurant') }} r
    on  ol.restaurant_id = r.restaurant_id
    and ol.order_date between r.effective_date and r.expiration_date
left join {{ ref('dim_driver') }} dr
    on ol.driver_id = dr.driver_id
left join {{ ref('dim_item') }} i
    on ol.item_id = i.item_id
