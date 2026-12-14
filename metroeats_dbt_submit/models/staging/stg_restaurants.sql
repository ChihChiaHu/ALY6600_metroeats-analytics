-- One row per restaurant. Fixes the casing and spaces of rows 41 and 42.
with source as (

    select * from {{ source('raw', 'restaurants') }}

),

trimmed as (

    select
        *,
        trim(restaurant_name) as clean_name,
        trim(cuisine)         as clean_cuisine
    from source

)

select
    cast(restaurant_id as integer)        as restaurant_id,
    -- Only names written all upper or all lower case are re-cased
    case
        when clean_name in (upper(clean_name), lower(clean_name))
            then array_to_string(
                [upper(w[1]) || lower(w[2:]) for w in string_split(clean_name, ' ')], ' ')
        else clean_name
    end                                   as restaurant_name,
    case
        when clean_cuisine = lower(clean_cuisine)
            then upper(clean_cuisine[1]) || clean_cuisine[2:]
        else clean_cuisine                -- leaves BBQ as it is
    end                                   as cuisine,
    zip,
    trim(city)                            as city,
    upper(trim(state))                    as state,
    cast(commission_rate as decimal(4, 2)) as commission_rate,
    cast(is_active as integer) = 1        as is_active,
    cast('{{ var("extract_date") }}' as timestamp) as extracted_at
from trimmed
