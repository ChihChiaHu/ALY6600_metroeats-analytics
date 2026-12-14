-- One row per customer, typed and trimmed.
with source as (

    select * from {{ source('raw', 'customers') }}

)

select
    cast(customer_id as integer)  as customer_id,
    trim(first_name)              as first_name,
    trim(last_name)               as last_name,
    nullif(trim(email), '')       as email,
    nullif(trim(phone), '')       as phone,
    zip,                          -- text, so Boston 02108 keeps its zero
    trim(city)                    as city,
    upper(trim(state))            as state,
    trim(loyalty_tier)            as loyalty_tier,
    cast(signup_date as date)     as signup_date,
    cast('{{ var("extract_date") }}' as timestamp) as extracted_at
from source
