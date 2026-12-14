-- Business rule: a customer can have only one valid version on any day.
-- Why it matters here: fct_order_line finds the customer by date range. Two
-- overlapping versions would match the same order twice and double revenue.
with versions as (

    select
        customer_id,
        effective_date,
        expiration_date,
        lead(effective_date) over (
            partition by customer_id order by effective_date
        ) as next_effective_date
    from {{ ref('dim_customer') }}

)

select *
from versions
where next_effective_date <= expiration_date
   or expiration_date < effective_date
