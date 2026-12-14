-- Customer dimension, one row per customer VERSION.
-- Type 2 columns (address, loyalty_tier) come from the snapshot.
-- Type 1 columns (name, email, phone) come from the current source row, so
-- a correction overwrites every version.
with versions as (

    select
        *,
        row_number() over (
            partition by customer_id order by dbt_valid_from
        ) as version_number
    from {{ ref('snap_customers') }}

),

current_source as (

    select * from {{ ref('stg_customers') }}

)

select
    {{ surrogate_key(['v.customer_id', 'v.version_number']) }} as customer_key,
    v.customer_id,
    c.first_name,
    c.last_name,
    c.first_name || ' ' || c.last_name          as customer_name,
    c.email,
    c.phone,
    v.zip,
    v.city,
    v.state,
    v.loyalty_tier,
    c.signup_date,
    -- The first version is backdated: it is the only value known for all
    -- earlier orders. signup_date cannot be used because 45.2% of order
    -- lines are dated before it.
    case when v.version_number = 1 then date '1900-01-01'
         else cast(v.dbt_valid_from as date) end as effective_date,
    coalesce(cast(v.dbt_valid_to as date) - 1, date '9999-12-31') as expiration_date,
    case when v.dbt_valid_to is null then 'Y' else 'N' end        as is_current
from versions v
left join current_source c on v.customer_id = c.customer_id
