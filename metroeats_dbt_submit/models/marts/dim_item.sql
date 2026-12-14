-- Item dimension, one row per menu item (Type 1).
select
    {{ surrogate_key(['item_id']) }} as item_key,
    item_id,
    item_name,
    item_category,
    case when item_category = 'Drink' then 'Beverage' else 'Food' end as item_type,
    list_price,
    case when list_price < 8  then 'Under 8'
         when list_price < 16 then '8 to 15.99'
         else '16 and over' end      as price_band
from {{ ref('stg_menu_items') }}
