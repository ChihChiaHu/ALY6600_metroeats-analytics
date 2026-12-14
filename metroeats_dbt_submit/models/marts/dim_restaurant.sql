-- Restaurant dimension, one row per restaurant VERSION.
-- Type 2 columns: commission_rate, is_active. Everything else is Type 1.
-- Loaded from the restaurants source, so 41 and 42 (no orders) are included.
with versions as (

    select
        *,
        row_number() over (
            partition by restaurant_id order by dbt_valid_from
        ) as version_number
    from {{ ref('snap_restaurants') }}

),

current_source as (

    select
        *,
        row_number() over (
            partition by restaurant_name order by restaurant_id
        ) as name_occurrence
    from {{ ref('stg_restaurants') }}

)

select
    {{ surrogate_key(['v.restaurant_id', 'v.version_number']) }} as restaurant_key,
    v.restaurant_id,
    -- 41 and 42 reuse the names of 1 and 2 at another zip. They are kept as
    -- separate branches and the zip is added to make the name unique.
    case when r.name_occurrence > 1
         then r.restaurant_name || ' (' || r.zip || ')'
         else r.restaurant_name end             as restaurant_name,
    string_split(r.restaurant_name, ' #')[1]    as brand_name,
    r.cuisine,
    r.zip,
    r.city,
    r.state,
    v.commission_rate,
    v.is_active,
    case when v.version_number = 1 then date '1900-01-01'
         else cast(v.dbt_valid_from as date) end as effective_date,
    coalesce(cast(v.dbt_valid_to as date) - 1, date '9999-12-31') as expiration_date,
    case when v.dbt_valid_to is null then 'Y' else 'N' end        as is_current
from versions v
left join current_source r on v.restaurant_id = r.restaurant_id
