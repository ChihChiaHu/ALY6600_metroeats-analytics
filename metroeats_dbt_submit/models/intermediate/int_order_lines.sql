-- One row per order line with the business rules applied once, here,
-- instead of in every analytical query (Milestone 2, Evolution Note #1).
with order_lines as (

    select * from {{ ref('stg_orders') }}

)

select
    order_id,
    line_number,
    order_date,
    customer_id,
    restaurant_id,
    driver_id,
    item_id,
    payment_method,
    order_status,
    quantity,
    unit_price,
    line_total                           as gross_amount,
    discount                             as discount_amount,
    line_total - coalesce(discount, 0)   as net_amount,
    quantity = 99                        as is_quantity_outlier,
    -- The Milestone 1 revenue rule: delivered, and not a quantity-99 line
    order_status = 'Delivered' and quantity <> 99 as is_reportable_sale
from order_lines
