-- One row per menu item. restaurant_id is left out on purpose: it conflicts
-- with the order's restaurant on 97.4% of lines (Milestone 1, query o3).
with source as (

    select * from {{ source('raw', 'menu_items') }}

)

select
    cast(item_id as integer)          as item_id,
    trim(item_name)                   as item_name,
    trim(item_category)               as item_category,
    cast(base_price as decimal(6, 2)) as list_price
from source
